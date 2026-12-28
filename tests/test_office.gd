# Take a Number: the figures on the board and the ticket machine (office_numbers.gd) and the loudspeaker (office_speaker.gd). The last ticket goes up
# with every press and is right for a late joiner; "now serving" and the voice go by the host's clock and by nothing any player does.
#   godot --headless -s res://tests/test_office.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const Numbers = preload("res://scripts/office_numbers.gd")
const Speaker = preload("res://scripts/office_speaker.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _at(kind: String, x: float, link: int, y := 0.0) -> Dictionary:
	return {"type": "building", "kind": kind, "look": 0, "pos": [x, y, 0], "rot": [0, 0, 0], "power": link}


func _map() -> Dictionary:
	var own := "res://maps/take_a_number.json"
	if FileAccess.file_exists(own):   # (the map itself, once it is there)
		return JSON.parse_string(FileAccess.get_file_as_string(own))
	return {"name": "office", "size": 20, "random_props": 0, "pieces": [{"type": "angel_spawn", "pos": [0, 0.1, 14]}, {"type": "demon_spawn", "pos": [0, 0.1, -14]},
			_at("tn_board", -6, 1, 2.0), _at("tn_board", 2, 1, 2.0), _at("tn_ticket", 8, 1), _at("power_button_modern", 10, 1, 1.1), _at("tn_speaker", 12, 2, 2.0), _at("power_button_modern", 14, 2, 1.1)]}


func _press(link: int, times := 1) -> void:
	for i in times:
		PowerLinks.host_fire(PowerLinks.links[link]["triggers"][0])


func _run() -> void:
	while main.graphics == null or main.world_root == null:
		await process_frame
	check(Numbers.commas(4881206) == "4,881,206" and Numbers.commas(12) == "12" and Numbers.commas(1000) == "1,000", "commas where they belong")
	# the clock
	var sevens := 0
	for t in 1000:
		sevens += int(Numbers.serving_at(float(t)) == 7)
	check(Numbers.serving_at(63.9) == 7 and Numbers.serving_at(64.1) == 6 and Numbers.serving_at(100.1) == 7 and sevens == 640, "now serving 7, and 6 for a while of every round of the clock (%d of 1000 s)" % sevens)
	var said := []
	var t := 0.0
	while t < 400.0:
		var w := Speaker.due(t, t + 0.05)
		if w != "":
			said.append(w)
		t += 0.05
	check(said.size() == 8 and said.count("office_now_serving_six") == 4 and Speaker.REST.all(func(w: String) -> bool: return said.has(w)), "the voice: once after each drop, and each of its other lines in turn (%s)" % [said])
	check(Speaker.due(10.0, 90.0) == "" and Speaker.due(30.0, 20.0) == "", "...and nothing is made up for when the clock jumps")

	await main.load_map(MapData.clean(_map()))
	for i in 3:
		await process_frame
	var all: Array = get_nodes_in_group("office_numbers")
	var voices: Array = get_nodes_in_group("office_speaker")
	check(all.size() >= 3 and voices.size() >= 1 and PowerLinks.links.has(1) and PowerLinks.links.has(2), "%d boards and machines and %d loudspeakers stand, both links with a button" % [all.size(), voices.size()])
	check(all.all(func(n): return n.count == 0 and n.get_node_or_null("Last") != null and n.get_node("Last").mesh != null), "nobody took a ticket yet: 4,881,206 on all of them")
	var first: Mesh = all[0].get_node("Last").mesh
	_press(1, 3)
	check(all.all(func(n): return n.count == 3) and all[0].get_node("Last").mesh != first, "three presses, three more on every one of them")
	check(voices.all(func(v): return v.said == 0), "...and the loudspeakers have nothing to say to that")
	_press(2)
	check(voices.all(func(v): return v.said == 1 and v.saying == Speaker.PRESSED) and all.all(func(n): return n.count == 3), "the intercom: \"please remain seated\", and the numbers stay")
	# a late joiner: a fresh round, then what the host tells it
	var told: Array = PowerLinks.states()
	var before: Array = voices.map(func(v): return v.said)
	PowerLinks.round_start(main)
	check(all.all(func(n): return n.count == 0), "a new round starts at 4,881,206 again")
	PowerLinks.apply_states(told)
	check(all.all(func(n): return n.count == 3) and voices.map(func(v): return v.said) == before, "a late joiner sees the same number, and hears nothing about it")
	# nothing a player does moves the other figure
	var here: Array = all.filter(func(n): return n.what == "board").map(func(n): return n.serving)
	check(here.all(func(s): return s == here[0]), "every board serves the same number")
	print("ALL PASSED" if failures == 0 else "FAILED: %d" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)
