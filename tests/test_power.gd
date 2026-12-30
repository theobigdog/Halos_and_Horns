# Powerables (power_triggers.gd, power_links.gd; Ted, Dec 10):
#   godot --headless -s res://tests/test_power.gd
# The map key keeps its link, a trigger toggles every target in its link, several triggers in one link (only the one
# worked moves: a 3-way switch, and joiners are told where each lever stands), plates by contact
# along their own face (floor, wall, ceiling), the host's reach check, every round starting with links off, linked
# props can't be possessed, and linking / unlinking / copying in Creative.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const Triggers = preload("res://scripts/power_triggers.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261213)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame
	for i in 2:   # (a lamp, a hidden thing: they change per picture, and a busy PC does several steps between two)
		await process_frame


func trig(kind: String, pos: Array, link := 0, rot := [0, 0, 0]) -> Dictionary:
	var p := {"type": "building", "kind": kind, "pos": pos, "rot": rot}
	if link > 0:
		p["power"] = link
	return p


# Is a ride switched so that it stands, or is coming to a stop? (rides.gd: which way its last switch goes)
func stands(ride) -> bool:
	return ride.starts_still == (ride._marks.is_empty() or float(ride._marks[-1][3]) == 0.0)


func find_trigger(kind: String) -> Node3D:
	for tr in PowerLinks.all_triggers():
		if tr.kind == kind:
			return tr
	return null


func link_nodes(link: int, type: String) -> Array:
	for t: Dictionary in PowerLinks.links[link]["targets"]:
		if t["p"]["type"] == type and t.has("nodes"):
			return t["nodes"]
	return []


func prop_presses(i: int) -> int:
	var prop = main.props[i]
	for c in prop.get_children():
		var a = c.get_node_or_null("PropAnim") if c is Node3D else null
		if a != null:
			return a.presses
	return 0


# A devil ducky laughs another way at every other press. One on a lever has been worked any number of times when a demon in one like it (a loose
# one: a linked one can't be possessed) joins in: he laughs as it just did, however often he did before.
func _joins_in() -> void:
	var Pool = load("res://scripts/pool_props.gd")
	var Animator = load("res://scripts/prop_animator.gd")
	main.load_map(MapData.clean({"pieces": [trig("power_lever_wall_modern", [0, 1.0, 10], 1), {"type": "prop", "prop": "pool_ducky_devil", "pos": [0, 0, 14], "power": 1},
			{"type": "prop", "prop": "pool_ducky_devil", "pos": [3, 0, 14]}], "time": "day"}))
	main.role = "demon"
	main.start_practice()
	await frames(6)
	var real := -1
	for t: Dictionary in PowerLinks.links[1]["targets"]:
		real = int(t.get("prop", real))
	var p = main.player
	p.force_possess("pool_ducky_devil")
	await frames(3)
	var said := {}
	Animator.ear = func(a: Node, what: String, _db: float) -> void: said["real" if main.props[real].is_ancestor_of(a) else ("his" if p.is_ancestor_of(a) else "?")] = what
	var his := []
	for i in 2:   # (alone: by turns)
		p._anim_cd = 0.0
		p.try_animate()
		await frames(12)   # (it starts 0.06 s after the press)
		his.append(said.get("his", ""))
	check(his == [Pool.LAUGHS[0][0], Pool.LAUGHS[1][0]], "a demon in a devil ducky laughs, one way and then the other (%s)" % [his])
	var both := []
	for i in 7:
		said.clear()
		PowerLinks.host_fire(find_trigger("power_lever_wall_modern"))
		await frames(3)
		if i in [2, 5]:
			await frames(12)
			continue   # (he lets one go by)
		p._anim_cd = 0.0
		p.try_animate()
		await frames(12)
		both.append([said.get("real", ""), said.get("his", "")])
	Animator.ear = Callable()
	check(both.size() == 5 and both.all(func(b: Array) -> bool: return b[0] != "" and b[0] == b[1]) and both[0] != both[1], "...and with one on a lever just as that one does, every time (%s)" % [both])
	check(PowerLinks.next_press("pool_ducky_yellow", 4) == 5 and PowerLinks.next_press("band_snare", 1) == 2, "...anything else counts on by one")
	p.unpossess()


# A wooden cutout says whatever its presser's own dice choose, never the same twice running. But a demon in one joins in with what one on a lever
# has just said, once a pull: pressed again he chooses for himself.
func _cutout_joins_in() -> void:
	var Animator = load("res://scripts/prop_animator.gd")
	main.load_map(MapData.clean({"pieces": [trig("power_lever_wall_modern", [0, 1.0, 10], 1), {"type": "prop", "prop": "cutout_demon_modern", "pos": [0, 0, 14], "power": 1},
			{"type": "prop", "prop": "cutout_demon_modern", "pos": [3, 0, 14]}], "time": "day"}))
	main.role = "demon"
	main.start_practice()
	await frames(6)
	var real := -1
	for t: Dictionary in PowerLinks.links[1]["targets"]:
		real = int(t.get("prop", real))
	var p = main.player
	p.force_possess("cutout_demon_modern")
	await frames(3)
	var said := {}
	Animator.ear = func(a: Node, what: String, _db: float) -> void:
		if what.begins_with("cut_"):   # (not the knocks it comes to rest with)
			said["real" if main.props[real].is_ancestor_of(a) else ("his" if p.is_ancestor_of(a) else "?")] = what
	var his := []
	for i in 6:
		said.clear()
		p._anim_cd = 0.0
		p.try_animate()
		await frames(12)
		his.append(said.get("his", ""))
	check(his.all(func(s: String) -> bool: return s.begins_with("cut_demon_")) and range(1, 6).all(func(i: int) -> bool: return his[i] != his[i - 1]), "a demon in a wooden cutout taunts, never the same twice running (%s)" % [his])
	var both := []
	var then := []
	for i in 6:
		said.clear()
		PowerLinks.host_fire(find_trigger("power_lever_wall_modern"))
		await frames(3)
		p._anim_cd = 0.0
		p.try_animate()
		await frames(12)
		both.append([said.get("real", ""), said.get("his", "")])
		said.clear()
		p._anim_cd = 0.0
		p.try_animate()
		await frames(12)
		then.append([said.get("real", ""), said.get("his", "")])
	Animator.ear = Callable()
	check(both.all(func(b: Array) -> bool: return b[0] != "" and b[0] == b[1]) and both[0] != both[1], "...says what one on a lever has just said, every time (%s)" % [both])
	check(range(6).all(func(i: int) -> bool: return then[i][0] == "" and then[i][1] != "" and then[i][1] != both[i][1]), "...and pressed again something of his own (%s)" % [then])
	p.unpossess()


func _run() -> void:
	await frames(5)
	# ---- the map format ----
	var cleaned: Dictionary = MapData.clean({"pieces": [trig("power_lever_wall_modern", [1, 2, 3], 7), {"type": "prop", "prop": "band_snare", "pos": [0, 0, 0], "power": 7.0},
			{"type": "effect", "kind": "sparkles", "pos": [0, 1, 0], "power": "junk"}, {"type": "light", "pos": [0, 2, 0], "power": 99999}]})
	var ps: Array = cleaned["pieces"]
	check(ps.size() >= 4 and ps[0].get("power") == 7 and ps[0]["kind"] == "power_lever_wall_modern" and ps[1].get("power") == 7
			and not ps[2].has("power") and not ps[3].has("power"), "a map keeps a piece's power link (1..9999), drops junk (%s)" % [ps])
	var again: Dictionary = MapData.clean(MapData.from_text(MapData.to_text(cleaned)))
	check(again["pieces"].slice(0, 4) == cleaned["pieces"].slice(0, 4), "...and it saves and loads unchanged")
	check(HollowBuildings.KINDS.size() > 0 and Triggers.KINDS.keys().all(func(k): return HollowBuildings.KINDS.get(k) == Triggers.KINDS[k]),
			"every trigger kind is a building kind with the same name")

	# ---- a round ----
	var pieces := [
		trig("power_lever_wall_modern", [0, 1.0, 10], 1),
		trig("power_plate_modern", [4, 0, 10], 1),
		trig("power_lever_wall_medieval", [-4, 1.0, 10], 1),
		{"type": "prop", "prop": "band_snare", "pos": [0, 0, 14], "power": 1},
		{"type": "light", "pos": [2, 2, 14], "always": true, "power": 1},
		{"type": "effect", "kind": "sparkles", "pos": [-2, 1, 14], "power": 1},
		{"type": "building", "kind": "merry_go_round", "pos": [12, 0, 24], "power": 1},
		{"type": "model", "model": "dungeon/wall_door", "pos": [-10, 0, 24], "power": 1},
		trig("power_plate_wall_modern", [24, 0, 10], 2),
		trig("power_plate_ceiling_modern", [20, 2.6, 10], 2),
		{"type": "effect", "kind": "sparkles", "pos": [22, 1, 14], "power": 2},
		trig("power_lever_floor_medieval", [8, 0, 4]),
		trig("power_button_modern", [30, 0, 10], 3),
		trig("mu_bell", [30, 2, 14], 3),
		trig("power_button_bell", [-30, 0, 4]).merged({"size": [10, 10, 10]}),
		trig("power_button_bell", [-24, 1, 4]).merged({"size": [0.4, 0.4, 0.4]}),
		trig("power_button_modern", [-20, 1, 4]).merged({"size": [3, 3, 3]}),
	]
	main.load_map(MapData.clean({"pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(10)
	var L1: Dictionary = PowerLinks.links.get(1, {})
	var L2: Dictionary = PowerLinks.links.get(2, {})
	check(not L1.is_empty() and L1["triggers"].size() == 3 and L1["targets"].size() == 5, "link 1: three triggers, five targets (%s)" % [[L1.get("triggers", []).size(), L1.get("targets", []).size()]])
	check(not L2.is_empty() and L2["triggers"].size() == 2 and L2["targets"].size() == 1, "link 2: wall and ceiling plates, one effect")
	var lone := find_trigger("power_lever_floor_medieval")
	check(lone != null and lone.link < 0, "an unlinked lever still has a link of its own (%s)" % [lone.link if lone else "none"])
	var lever := find_trigger("power_lever_wall_modern")
	var plate := find_trigger("power_plate_modern")
	var lever2 := find_trigger("power_lever_wall_medieval")
	var prop_i := -1
	for t: Dictionary in L1.get("targets", []):
		if t.has("prop"):
			prop_i = t["prop"]
	check(prop_i >= 0 and is_instance_valid(main.props[prop_i]) and main.props[prop_i].get_meta("no_possess", false), "the linked band prop is found and can't be possessed")
	var fx: Node3D = link_nodes(1, "effect")[0] if not link_nodes(1, "effect").is_empty() else null
	var ride: Node = link_nodes(1, "building")[0] if not link_nodes(1, "building").is_empty() else null
	var lamp_nodes := link_nodes(1, "light")
	var doors := []
	for nd in link_nodes(1, "model"):
		for d in [nd] + nd.find_children("*", "", true, false):
			if d.is_in_group("door"):
				doors.append(d)
	check(fx != null and ride != null and not lamp_nodes.is_empty() and not doors.is_empty(), "each target's nodes are known (effect, ride, light, %d door)" % doors.size())
	await frames(3)
	var lamp = lamp_nodes[0] if not lamp_nodes.is_empty() else null
	var lit_before: bool = lamp != null and lamp.light.visible

	# one trigger: everything in its link switches
	PowerLinks.host_fire(lever)
	await frames(3)
	check(int(L1["count"]) == 1 and lever.on and fx != null and not fx.visible and ride != null and stands(ride) and not doors.is_empty() and doors[0].open
			and prop_presses(prop_i) == 1, "the lever: effect hidden, ride still, door opening, the snare playing (press %d), the lever thrown" % prop_presses(prop_i))
	check(lever2 != null and not lever2.on and lever2._t == 0.0, "...and the other lever in its link doesn't move")
	await frames(3)
	check(lamp != null and lit_before and not lamp.light.visible, "...and the always-on light goes off")
	# the second trigger in the same link
	PowerLinks.host_fire(plate)
	await frames(3)
	check(int(L1["count"]) == 2 and lever.on and not lever2.on and fx.visible and not stands(ride) and not doors[0].open and prop_presses(prop_i) == 2,
			"the plate in the same link switches them all back, and the lever stays thrown (a 3-way switch: only the trigger used moves)")
	await frames(100)
	check(lamp.light.visible, "...the light warms up again")
	check(int(L2["count"]) == 0, "the other link is untouched")

	# ---- the alarm bell: rings when it is switched on, a few seconds, and says nothing when it is switched off ----
	var bell: Node = get_first_node_in_group("alarm_bell")
	var button := find_trigger("power_button_modern")
	check(bell != null and button != null and not bell.is_processing(), "the alarm bell hangs there in silence")
	if bell != null and button != null:
		PowerLinks.host_fire(button)
		await frames(3)
		check(bell.is_processing(), "...its button makes it ring")
		PowerLinks.host_fire(button)
		await frames(3)
		check(not bell.is_processing(), "...a second press stops it")
		PowerLinks.host_fire(button)
		var rang := 0
		while rang < 700 and bell.is_processing() or rang < 3:
			await frames(1)
			rang += 1
		check(rang > 300 and rang < 500, "...and left alone it stops by itself after some seconds (%d frames)" % rang)

	# ---- plates by contact along their face ----
	var player = main.player
	var foot := plate.global_position + Vector3(0, 0.05, 0)
	player.global_position = foot
	player.velocity = Vector3.ZERO
	await frames(6)
	check(int(L1["count"]) == 3, "standing on the floor plate sets it off once (%d)" % L1["count"])
	await frames(30)
	check(int(L1["count"]) == 3, "...and standing there doesn't set it off again")
	player.global_position = Vector3(4, 0.05, 6)
	await frames(30)
	player.global_position = foot
	await frames(6)
	check(int(L1["count"]) == 4, "stepping off and back on sets it off again (%d)" % L1["count"])
	player.global_position = Vector3(4, 0.05, 7)
	await frames(20)
	# beside a floor plate: nothing
	player.global_position = plate.global_position + Vector3(0.9, 0.05, 0)
	await frames(10)
	check(int(L1["count"]) == 4, "standing next to the plate does nothing")
	# the wall plate (face +z): pressed against it
	var wall := find_trigger("power_plate_wall_modern")
	var r := 0.4
	var shape = player.shape_node
	if shape != null and shape.shape is CapsuleShape3D:
		r = shape.shape.radius
	player.global_position = wall.global_position + Vector3(0, 0.05, 0.046 + r + 0.02)
	player.velocity = Vector3.ZERO
	await frames(4)
	check(int(L2["count"]) == 1, "pressed against the wall plate's face sets it off (%d, radius %.2f)" % [L2["count"], r])
	player.global_position = wall.global_position + Vector3(0, 0.05, -0.6)   # (behind the wall plate)
	await frames(30)
	check(int(L2["count"]) == 1, "...from behind it, nothing")
	# the ceiling plate: head into it
	var ceil := find_trigger("power_plate_ceiling_modern")
	var aabb_top := 0.0
	if shape != null:
		aabb_top = shape.position.y + (shape.shape.height * 0.5 if shape.shape is CapsuleShape3D else 0.5)
	player.global_position = ceil.global_position + Vector3(0, -0.046 - aabb_top - 0.01, 0)
	player.velocity = Vector3.ZERO
	await frames(3)
	check(int(L2["count"]) == 2, "a head against the ceiling plate sets it off (%d, top %.2f)" % [L2["count"], aabb_top])
	player.global_position = Vector3(30, 0.05, 30)
	await frames(10)

	# ---- the host's reach check ----
	check(PowerLinks.reach_ok(lever, lever.global_position + Vector3(0, -1.0, 1.0)) and not PowerLinks.reach_ok(lever, lever.global_position + Vector3(0, 0, 9.0)),
			"the host lets a player beside the lever work it, and not one 9 m away")
	check(PowerLinks.find(lever.key()) == lever and PowerLinks.find(lever.key() + Vector3(0.5, 0, 0)) == null, "a trigger is found by where it stands")

	# ---- X picks the switch in reach and in front ----
	player.global_position = lever.global_position + Vector3(0, -1.0, 1.4)
	player.rotation.y = 0.0
	await frames(3)
	var picked = PowerLinks.pick(player)
	check(picked == lever, "X: the lever in front of you, in reach, is the one (%s)" % [picked.kind if picked else "none"])
	player.global_position = lever.global_position + Vector3(0, -1.0, 6.0)
	await frames(3)
	check(PowerLinks.pick(player) == null, "...and from 6 m away, nothing")

	# ---- a service bell comes in any size (Sara, Dec 29), and the largest and a tiny one ring like any other ----
	var bells: Array = PowerLinks.all_triggers().filter(func(tr) -> bool: return tr.kind == "power_button_bell")
	var modern: Array = PowerLinks.all_triggers().filter(func(tr) -> bool: return tr.kind == "power_button_modern" and tr.global_position.x < -10.0)
	check(bells.size() == 2 and modern.size() == 1 and modern[0].scale.is_equal_approx(Vector3.ONE), "the map has its two bells; the other switches keep their one size")
	for b in bells:
		var k: float = b.scale.x
		check(is_equal_approx(k, 10.0) or is_equal_approx(k, 0.4), "a bell %.1f times as large" % k)
		player.global_position = Vector3(b.global_position.x, 0.02, b.global_position.z + 0.115 * k + 0.75)
		player.rotation.y = 0.0
		await frames(4)
		check(PowerLinks.pick(player) == b, "...in front of you it is the one (%.2f m from its button)" % player.global_position.distance_to(b.reach_point()))
		check(PowerLinks.reach_ok(b, player.global_position), "...the host lets you ring it")
		var y0: float = b.reach_point().y
		b.used()
		var least := y0
		for i in 14:
			await physics_frame
			least = minf(least, b.reach_point().y)
		check(absf(y0 - least - 0.011 * k) < 0.003 * k, "...its button goes down %.1f cm" % ((y0 - least) * 100.0))

	# ---- a 3-way switch (Ted, Dec 14): only the trigger worked moves, everything it powers switches ----
	var c0 := int(L1["count"])
	check(c0 % 2 == 0 and lever.on and not lever2.on and fx.visible, "(link 1 off, the first lever still thrown from before: %d)" % c0)
	PowerLinks.host_fire(lever2)
	await frames(3)
	check(int(L1["count"]) == c0 + 1 and lever2.on and lever.on and not fx.visible and stands(ride),
			"the second lever switches everything on and moves; the first, already thrown, stays where it is")
	var st: Array = PowerLinks.states()
	var e1: Array = []
	for e: Array in st:
		if e[0] == 1:
			e1 = e
	check(e1.size() == 4 and e1[1] == c0 + 1 and (e1[2] as Array).size() == 2 and e1[3] == ride.time_mark() and (e1[3] as Array).size() == 5, "a joiner is told the link's count, where both thrown levers stand and how the ride's time went (%s)" % [e1])
	# a joiner: its levers start back; s_powers puts them where the host's stand, no sounds, targets as the count says
	lever.set_thrown(false)
	lever2.set_thrown(false)
	PowerLinks.apply_states(st)
	check(lever.on and lever2.on and lever._t == 1.0 and lever2._t == 1.0 and int(L1["count"]) == c0 + 1 and not fx.visible,
			"...and its game puts both levers there")
	PowerLinks.apply_states([[1, c0 + 1], ["junk"], [1, c0 + 1, ["junk", Vector3.INF]]])
	check(int(L1["count"]) == c0 + 1 and not lever.on and not lever2.on, "...an entry with junk for places leaves no lever thrown, and junk entries are skipped")
	PowerLinks.apply_states(st)
	# s_power from the host (someone worked the first lever): only that one moves
	PowerLinks.remote_set(1, c0 + 2, lever.key())
	await frames(3)
	check(int(L1["count"]) == c0 + 2 and not lever.on and lever2.on and fx.visible and not stands(ride) and not plate.on,
			"s_power: the first lever goes back, the second stays thrown, everything switches off")
	var two_up := PowerLinks.states().filter(func(e): return e[0] == 1)
	check(two_up.size() == 1 and (two_up[0][2] as Array).size() == 1, "...a link that is off but has a lever thrown is still told to joiners")

	# ---- every round starts off ----
	PowerLinks.host_fire(lever)
	await frames(2)
	check(int(L1["count"]) % 2 == 1 and stands(ride), "(the link left on)")
	main.start_practice()
	await frames(5)
	check(int(PowerLinks.links[1]["count"]) == 0 and not stands(ride) and fx.visible and not lever.on and not lever2.on, "a new round starts with every link off and every lever back")

	await _starts()
	await _press()
	await _mill()
	await _opera()

	# ---- Creative ----
	main.open_editor()
	await frames(5)
	var ed = main.editor
	if ed != null:
		var a: int = ed.place("building:power_button_modern", Vector3(40, 0, 40))
		var b: int = ed.place("effect", Vector3(42, 0, 40))
		var c: int = ed.place("building:power_plate_medieval", Vector3(44, 0, 40))
		ed.select(a)
		ed.toggle_member(b)
		PowerLinks.link_selected(ed)
		var la := PowerLinks.link_of(ed.piece(a))
		check(la > 0 and PowerLinks.link_of(ed.piece(b)) == la, "Creative: Ctrl + L links a button and an effect (link %d)" % la)
		ed.select(c)
		PowerLinks.link_selected(ed)
		check(PowerLinks.link_of(ed.piece(c)) == 0, "...a lone trigger with nothing selected isn't linked")
		ed.select(b)
		ed.toggle_member(c)
		PowerLinks.link_selected(ed)
		check(PowerLinks.link_of(ed.piece(c)) == la, "...the plate joins the effect's link")
		var lab = ed._inspector.get_node_or_null("PowerInfo")
		check(lab != null and "link %d" % la in lab.text and "2 triggers" in lab.text, "...and the panel says so (%s)" % [lab.text if lab else ""])
		var copy := {"pieces": [ed.piece(a).duplicate(), ed.piece(b).duplicate(), ed.piece(c).duplicate()]}
		copy["pieces"].append(copy["pieces"][0].duplicate())
		copy["pieces"].append(copy["pieces"][1].duplicate())
		copy["pieces"].append(copy["pieces"][2].duplicate())
		PowerLinks.after_copy(copy, [3, 4, 5])
		check(PowerLinks.link_of(copy["pieces"][3]) != la and PowerLinks.link_of(copy["pieces"][3]) == PowerLinks.link_of(copy["pieces"][5]),
				"a linked set copied whole becomes a link of its own")
		var one := {"pieces": [ed.piece(a).duplicate(), ed.piece(a).duplicate()]}
		PowerLinks.after_copy(one, [1])
		check(PowerLinks.link_of(one["pieces"][1]) == la, "...one trigger copied alone stays in its link")
		ed.select(a)
		ed.toggle_member(b)
		PowerLinks.unlink_selected(ed)
		check(PowerLinks.link_of(ed.piece(a)) == 0 and PowerLinks.link_of(ed.piece(b)) == 0 and PowerLinks.link_of(ed.piece(c)) == la, "Ctrl + Shift + L takes the selected pieces out")
		var keys: Array = PowerLinks.editor_keys(ed)
		check(keys.size() >= 1 and keys[0][0] == "Ctrl-L", "the shortcut bar offers Ctrl-L on a trigger")
		await _starts_in_creative(ed)
	else:
		check(false, "the editor opened for the Creative checks")

	print("test_power: %d failures" % failures)
	quit(1 if failures > 0 else 0)


# The Great Press has no on and off, only a stroke each time its lever is worked: none as a round starts, none for a joiner (Dec 27).
func _press() -> void:
	main.load_map(MapData.clean({"pieces": [{"type": "building", "kind": "hw_press", "pos": [0, 0, 14], "power": 1}, trig("power_lever_floor_modern", [8, 0, 14], 1)]}))
	main.start_practice()
	await frames(5)
	var press: Node = get_first_node_in_group("great_press")
	var lever := find_trigger("power_lever_floor_modern")
	check(press != null and press.strokes == 0, "(a press and its lever)")
	PowerLinks.host_fire(lever)
	await frames(2)
	check(press.strokes == 1 and press.stamping, "its lever worked, the Great Press stamps")
	press.stamping = false
	main.start_practice()
	await frames(5)
	press = get_first_node_in_group("great_press")
	var n: int = press.strokes
	check(not press.stamping and int(PowerLinks.links[1]["count"]) == 0, "...not once more as the next round starts")
	PowerLinks.apply_states([[1, 1, [find_trigger("power_lever_floor_modern").key()], []]])
	check(press.strokes == n and int(PowerLinks.links[1]["count"]) == 1, "...nor for a joiner who is told that its lever is thrown")
	PowerLinks.remote_set(1, 2, find_trigger("power_lever_floor_modern").key())
	check(press.strokes == n + 1, "...but it does as somebody pulls the lever back")



# The Horn Mill: one stroke a pull, and which horns are in front follows from the strokes it took and the host's clock (Dec 30).
func _mill() -> void:
	main.load_map(MapData.clean({"pieces": [{"type": "building", "kind": "hw_mill", "pos": [0, 0, 14], "power": 1}, trig("power_lever_floor_modern", [8, 0, 14], 1)]}))
	main.start_practice()
	await frames(5)
	var mill: Node = get_first_node_in_group("horn_mill")
	var lever := find_trigger("power_lever_floor_modern")
	check(mill != null and mill.strokes == 0 and not mill.working() and _in_front(mill) == 0, "(a horn mill and its lever, its first pair in front)")
	if mill == null:
		return
	PowerLinks.host_fire(lever)
	await frames(2)
	check(mill.strokes == 1 and mill.working(), "its lever worked, the Horn Mill begins a stroke")
	PowerLinks.host_fire(lever)
	check(mill.strokes == 1 and int(PowerLinks.links[1]["count"]) == 2, "...and a pull while it is at it does nothing")
	# by the host's clock, whenever the word comes: 14 strokes, each a second after the last was over, and a pull too soon after each
	mill.reset()
	var t: float = mill.Rides.host_now() - 1000.0
	var good := true
	for i in 14:
		PowerLinks.remote_set(1, 3 + i * 2, lever.key(), t)
		PowerLinks.remote_set(1, 4 + i * 2, lever.key(), t + mill.LONG - 0.1)
		t += mill.LONG + 1.0
		good = good and mill.strokes == i + 1 and _in_front(mill) == (i + 1) % mill.Horns.KINDS.size() and not mill.working()
	check(good, "...after each stroke the next pair is in front, round and round, and a pull judged too soon by the host's clock never counts")
	# somebody who joins in the middle of a stroke
	PowerLinks.remote_set(1, 40, lever.key(), mill.Rides.host_now() - 2.0)
	var told: Array = PowerLinks.states()
	check(told.size() == 1 and told[0].size() == 5 and told[0][4] == [15, mill.begun], "a joiner is told the strokes and when the last one began")
	mill.reset()
	PowerLinks.links[1]["count"] = 0
	PowerLinks.apply_states(told)
	check(mill.strokes == 15 and absf(mill.since - 2.0) < 0.3 and mill.working(), "...and is in the same place of the same stroke")
	for bad: Array in [["a", "b"], [1], [3, NAN], [2, INF], [null, 0.0]]:
		PowerLinks.apply_states([[1, 40, [], [], bad]])
	check(mill.strokes == 15, "...nonsense told instead changes nothing")
	main.start_practice()
	await frames(5)
	mill = get_first_node_in_group("horn_mill")
	check(mill.strokes == 0 and not mill.working() and _in_front(mill) == 0 and int(PowerLinks.links[1]["count"]) == 0, "a new round starts with the first pair again")


# Which pair stands nearest to the bell.
func _in_front(mill: Node) -> int:
	var best := -1
	var near := INF
	for h: Node3D in mill._holders:
		var d: float = ((h.get_parent() as Node3D).transform * h.position).distance_to(Vector3(0, mill.CROWN, mill.STAND))
		if h.visible and d < near:
			near = d
			best = h.get_meta(&"pair")
	return best if near < 0.05 else -1


# How each thing a trigger switches starts a round (Dec 24: power_links.gd START, starts()).
const DOOR := {"type": "model", "model": "dungeon/wall_door", "pos": [-10, 0, 24], "power": 1}


func _doors_of(nodes: Array) -> Array:
	var out := []
	for nd in nodes:
		for d in [nd] + nd.find_children("*", "", true, false):
			if d.is_in_group("door"):
				out.append(d)
	return out


# [door 1 open, door 2 open, effect shown, lamp 1 lit, lamp 2 lit, ride turning, disco turning, floor lit]
func _shown() -> Array:
	var L: Dictionary = PowerLinks.links[1]
	var by := {}
	for t: Dictionary in L["targets"]:
		if t.has("nodes"):
			by[t["p"]["type"] + str(float(t["p"]["pos"][0]))] = t["nodes"]
	return [_doors_of(by["model-10.0"])[0].open, _doors_of(by["model-16.0"])[0].open, by["effect-2.0"][0].visible,
			by["light2.0"][0].light.visible, by["light6.0"][0].light.visible, not stands(by["building12.0"][0]), by["building20.0"][0].is_processing(),
			(by["building28.0"][0].get_node("FloorGlow") as Light3D).visible]


func _starts() -> void:
	var kept: Dictionary = MapData.clean({"pieces": [DOOR.merged({"power_start": "on"}), DOOR.merged({"power_start": "off"}), DOOR.merged({"power_start": "sideways"}),
			DOOR.merged({"power_start": 1}), {"type": "effect", "kind": "sparkles", "pos": [0, 1, 0], "power_start": "off"}]})
	check(kept["pieces"].slice(0, 5).map(func(p): return p.get("power_start", "")) == ["on", "off", "", "", ""],
			"a map keeps how a linked thing starts, drops junk, and drops it from what isn't linked (%s)" % [kept["pieces"].slice(0, 5).map(func(p): return p.get("power_start", ""))])
	check(MapData.clean(MapData.from_text(MapData.to_text(kept)))["pieces"].slice(0, 5) == kept["pieces"].slice(0, 5), "...and it saves and loads unchanged")
	check(MapData.clean_piece(kept["pieces"][0].merged({"id": "a1"})).get("power_start") == "on", "...and goes to the others building along")
	# each of them the other way from how it comes, and one of each kind left alone
	var pieces := [
		trig("power_lever_wall_modern", [0, 1.0, 10], 1),
		trig("power_button_modern", [3, 1.0, 10], 1),
		DOOR.merged({"power_start": "on"}),
		DOOR.merged({"pos": [-16, 0, 24]}, true),
		{"type": "effect", "kind": "sparkles", "pos": [-2, 1, 14], "power": 1, "power_start": "off"},
		{"type": "light", "pos": [2, 2, 14], "always": true, "power": 1, "power_start": "off"},
		{"type": "light", "pos": [6, 2, 14], "power": 1, "power_start": "on"},
		{"type": "building", "kind": "merry_go_round", "pos": [12, 0, 24], "power": 1, "still": true},
		{"type": "building", "kind": "disco_ball", "pos": [20, 4, 24], "power": 1, "power_start": "off"},
		{"type": "building", "kind": "dance_floor", "pos": [28, 0, 24], "power": 1, "power_start": "off"},
		{"type": "prop", "prop": "band_snare", "pos": [0, 0, 14], "power": 1, "state": 1},
	]
	var map: Dictionary = MapData.clean({"pieces": pieces, "time": "day"})
	main.load_map(map)
	main.role = "demon"
	main.start_practice()
	await frames(6)
	var first := [true, false, false, false, true, false, false, false]
	var other := first.map(func(v): return not v)
	check(_shown() == first, "a round starts with each thing as its own start says: %s" % [_shown()])
	var snare := -1
	for t: Dictionary in PowerLinks.links[1]["targets"]:
		if t.has("prop"):
			snare = t["prop"]
	check(snare >= 0 and prop_presses(snare) == 1, "...and the snare playing (%d)" % prop_presses(snare))
	var lever := find_trigger("power_lever_wall_modern")
	var button := find_trigger("power_button_modern")
	PowerLinks.host_fire(lever)
	await frames(3)
	check(_shown() == other and prop_presses(snare) == 2, "the lever turns every one of them over: %s" % [_shown()])
	PowerLinks.host_fire(button)
	await frames(3)
	check(_shown() == first and prop_presses(snare) == 3, "...and the button turns them back: %s" % [_shown()])
	# somebody who joins now, and somebody who joins while it is switched: the map, a round start, then the host's counts
	PowerLinks.host_fire(lever)
	await frames(2)
	for times in 2:
		var told: Array = PowerLinks.states()
		var doors: Array = load("res://scripts/door_leaf.gd").open_list(self)
		var host_has := _shown()
		main.load_map(map)
		main.start_practice()
		await frames(4)
		check(_shown() == first, "(a joiner's own game first starts the round as the map says)")
		load("res://scripts/door_leaf.gd").apply_list(self, doors)
		PowerLinks.apply_states(told)
		await frames(3)
		check(_shown() == host_has, "a joiner sees what the host does, with the link at %s: %s" % [told.map(func(e): return e[1]), _shown()])
		PowerLinks.host_fire(find_trigger("power_lever_wall_modern"))
		await frames(2)
	# every new round starts there again, wherever the last one left things, a door worked by hand included
	PowerLinks.host_fire(find_trigger("power_lever_wall_modern"))
	for t: Dictionary in PowerLinks.links[1]["targets"]:
		if t["p"].get("power_start") == "on" and t["p"]["type"] == "model":
			_doors_of(t["nodes"])[0].set_open(false, true)
	main.start_practice()
	await frames(4)
	check(_shown() == first, "a new round starts as the first did: %s" % [_shown()])
	await _joins_in()
	await _cutout_joins_in()
	# a dusk light told to be off stays off after dark; one told nothing follows the daylight as it always has
	var Lamp = load("res://scripts/lamp.gd")
	main.load_map(MapData.clean({"pieces": [trig("power_lever_wall_modern", [0, 1.0, 10], 1), {"type": "light", "pos": [2, 2, 14], "power": 1, "power_start": "off"},
			{"type": "light", "pos": [6, 2, 14], "power": 1}], "time": "night"}))
	main.start_practice()
	await frames(6)
	var lamps: Array = PowerLinks.links[1]["targets"].map(func(t): return t["nodes"][0].light.visible)
	check(Lamp.darkness >= Lamp.DUSK and lamps == [false, true], "at night a lamp that starts off is off, its neighbor on (%s)" % [lamps])
	PowerLinks.host_fire(find_trigger("power_lever_wall_modern"))
	await frames(6)
	lamps = PowerLinks.links[1]["targets"].map(func(t): return t["nodes"][0].light.visible)
	check(lamps == [true, false], "...and the lever swaps the two (%s)" % [lamps])


func _start_button(ed, i: int) -> Button:
	var list = ed._inspector.get_node_or_null("PowerStarts/Scroll/List")
	return list.find_child("Start%d" % i, true, false) if list != null else null


# The opera house (choir_works.gd): its curtain runs shut and open, its organ plays the next chord each time. A round's start and somebody
# who joins find the curtain where it belongs, at once and in silence.
func _opera() -> void:
	var map: Dictionary = MapData.clean({"pieces": [trig("power_lever_wall_modern", [0, 1.0, 10], 1), trig("choir_curtain", [0, 0, 20], 1),
			trig("choir_curtain", [0, 0, -20], 1).merged({"power_start": "off"}), trig("power_button_modern", [3, 1.0, 10], 2), trig("choir_keys", [24, 0, 20], 2)]})
	var works := func() -> Array:   # [the curtain, the one that starts shut, the keys]
		return (PowerLinks.links[1]["targets"] + PowerLinks.links[2]["targets"]).map(func(t): return t["nodes"][0].get_node("Works"))
	var wide := func(c: Node) -> Array: return ["Left", "Right"].map(func(n): return snappedf(c.get_node(n).scale.x, 0.001))
	main.load_map(map)
	main.start_practice()
	await frames(4)
	var w: Array = works.call()
	check(wide.call(w[0]) == [0.14, 0.14] and wide.call(w[1]) == [1.0, 1.0] and w.all(func(n): return n.sounds.is_empty()), "a round starts with the curtain open, or shut if the map says so, and the organ silent (%s)" % [w.map(func(n): return n.sounds)])
	check(w[0].find_children("*", "CollisionObject3D", true, false).is_empty() and w[0].get_node("Left").get_child_count() > 0, "the curtain's halves have no collision at all")
	var lever := find_trigger("power_lever_wall_modern")
	var button := find_trigger("power_button_modern")
	PowerLinks.host_fire(lever)
	await frames(90)
	var half_way: float = w[0]._at
	check(half_way > 0.2 and half_way < 0.8 and absf(w[1]._at - 1.0 + half_way) < 0.01 and w[0].sounds == ["curtain_run"], "the lever: it runs shut, the other open, with its sound (%.2f of the way after 1.5 s)" % half_way)
	PowerLinks.host_fire(lever)
	await process_frame
	await process_frame
	var turned: float = w[0]._at
	await frames(200)
	check(absf(turned - half_way) < 0.1 and wide.call(w[0]) == [0.14, 0.14] and wide.call(w[1]) == [1.0, 1.0] and not w[0].is_processing(), "pulled again on its way it turns round from there (%.2f), and is open again" % turned)
	PowerLinks.host_fire(lever)
	await frames(200)
	var past := ["Left", "Right"].map(func(n):   # (how far each half reaches past the middle: no slit)
		var most := INF
		for mi: MeshInstance3D in w[0].get_node(n).get_children():
			var box: AABB = w[0].global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			most = minf(most, box.position.x if n == "Right" else -box.end.x)
		return -most)
	check(wide.call(w[0]) == [1.0, 1.0] and past.all(func(v): return v > 0.01), "a third pull leaves it shut, its halves %s m past the middle" % [past.map(func(v): return "%.3f" % v)])
	var chords := []
	for i in 6:
		PowerLinks.host_fire(button)
		chords.append(w[2].sounds[-1])
		if i == 2:
			await frames(2)
	check(chords == ["a", "b", "c", "d", "e", "a"].map(func(c): return "organ_chord_" + c), "the organ: another chord at every press, on or off, and round again (%s)" % [chords])
	PowerLinks.host_fire(button)
	var told: Array = PowerLinks.states()
	main.load_map(map)
	main.start_practice()
	await frames(4)
	PowerLinks.apply_states(told)
	w = works.call()
	check(told.map(func(e): return e[1]) == [3, 7] and wide.call(w[0]) == [1.0, 1.0] and wide.call(w[1]) == [0.14, 0.14] and not w[0].is_processing() and w.all(func(n): return n.sounds.is_empty()),
			"somebody who joins finds the curtain shut at once, and hears nothing of it or the organ")
	PowerLinks.remote_set(2, 8, find_trigger("power_button_modern").key())
	check(w[2].sounds == ["organ_chord_c"], "...and the next chord is everybody's (%s)" % [w[2].sounds])
	main.start_practice()
	await frames(2)
	check(wide.call(w[0]) == [0.14, 0.14] and wide.call(w[1]) == [1.0, 1.0] and w[0].sounds.is_empty() and w[2].sounds.size() == 1, "a new round starts with it open again, at once and without a sound")


func _starts_in_creative(ed) -> void:
	var lever: int = ed.place("building:power_lever_floor_modern", Vector3(-40, 0, 40))
	var door: int = ed.place("model:dungeon/wall_door", Vector3(-44, 0, 40))
	var fx: int = ed.place("effect", Vector3(-46, 0, 40))
	var fx2: int = ed.place("effect", Vector3(-48, 0, 40))
	var ride: int = ed.place("building:merry_go_round", Vector3(-54, 0, 40))
	var wall: int = ed.place("model:medieval/wall_straight", Vector3(-58, 0, 44)) if load("res://scripts/models.gd").has("medieval/wall_straight") else -1
	ed.select(lever)
	for k in [door, fx, fx2, ride] + ([wall] if wall >= 0 else []):
		ed.toggle_member(k)
	PowerLinks.link_selected(ed)
	ed.select(lever)
	check(_start_button(ed, door) != null and _start_button(ed, door).text == "Shut" and _start_button(ed, fx).text == "Shown" and _start_button(ed, ride).text == "Turning"
			and (wall < 0 or _start_button(ed, wall) == null), "the lever's panel lists each thing it switches with how it starts (Shut, Shown, Turning), and nothing it can't")
	_start_button(ed, door).pressed.emit()
	check(ed.piece(door).get("power_start") == "on" and _start_button(ed, door).text == "Open" and _doors_of([ed.nodes[door]])[0].open, "a click on the door's: it starts open, and Creative shows it open")
	check(ed.piece(fx).get("power_start", "") == "", "...the others are left alone")
	_start_button(ed, fx).pressed.emit()
	var hidden: Node3D = ed.nodes[fx].find_child("Sprites", true, false)
	check(ed.piece(fx).get("power_start") == "off" and not hidden.visible and (ed.nodes[fx].find_child("Marker", true, false) as Node3D).visible
			and "starts hidden" in (ed.nodes[fx].find_child("Tag", true, false) as Label3D).text, "the effect starts hidden: Creative shows its star and says so")
	_start_button(ed, ride).pressed.emit()
	check(ed.piece(ride).get("still") == true and not ed.piece(ride).has("power_start"), "a ride's start is its own Turning box")
	await frames(2)
	ed.undo()
	ed.select(lever)
	check(not ed.piece(ride).has("still") and _start_button(ed, ride).text == "Turning" and _start_button(ed, door).text == "Open", "undo takes back one at a time")
	(ed._inspector.get_node("PowerStarts/All") as Button).pressed.emit()
	check(ed.piece(door).get("power_start", "") == "" and ed.piece(fx).get("power_start", "") == "" and ed.piece(fx2).get("power_start") == "off" and ed.piece(ride).get("still") == true,
			"\"Change them all\" turns each over")
	await frames(2)
	ed.select(door)
	check(_start_button(ed, door) != null and _start_button(ed, fx) == null, "the door's own panel has its own start only")
	_start_button(ed, door).pressed.emit()
	check(ed.piece(door).get("power_start") == "on", "...set there too")
	# somebody else building changes it
	if ed.piece_id(door) == "":
		ed.piece(door)["id"] = "door1"
	ed._synced = ed._shared_view(ed.map)
	ed.apply_remote([{"o": "put", "id": ed.piece_id(door), "p": ed.piece(door).merged({"power_start": ""}, true)}])
	check(not ed.piece(door).has("power_start") and not _doors_of([ed.nodes[door]])[0].open and _start_button(ed, door).text == "Shut", "another builder's change shows at once")
	ed.select(fx2)
	PowerLinks.unlink_selected(ed)
	check(not ed.piece(fx2).has("power_start") and (ed.nodes[fx2].find_child("Sprites", true, false) as Node3D).visible, "taken out of the link, a thing is as it came")
