# A disguise as one of these is the very same as the real prop, on every screen (Dec 26): the bicycle's bell, the tricycle's horn, the
# hanging hive, every clock, and giants made small. Three of each side by side, made the ways the game makes them: the real one
# (main.gd), one's own disguise (player.gd) and what the others see of it (remote_player.gd), all by PropLib.make_visual; then E on all
# three at once, compared all the way through: every part where the others have it, and the same sounds at the same moments. The devil
# ducky, which laughs another way at every other press, over several presses (Dec 29); and every prop with a real recording is heard the
# same from all three, each sound at the same moment and as loud (Dec 29). Headless:
#   godot --headless -s res://tests/test_twin_props.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Clocks = preload("res://scripts/clock_props.gd")
const Hands = preload("res://scripts/clock_hands.gd")
const Sports = preload("res://scripts/sports_props.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Animator = preload("res://scripts/prop_animator.gd")
const Pool = preload("res://scripts/pool_props.gd")
const Lists = preload("res://tests/prop_lists.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Hands.hold = 40000.25
	var all := ["sport_bicycle", "sport_tricycle", "beehive_hanging", "clock_grandfather@0.5", "clock_cuckoo_mounted@2", "cutlery_fork@0.25", "med_tankard@0.3", "cupcake_giant@0.25"]
	all.append_array(Clocks.SPECS.keys())
	all.append_array(["toy_chest_blue", "toy_chest_pink", "toy_train", "toy_chest_blue@0.5", "toy_train@2", "propane_tank"])   # (Dec 27: toy_props.gd)
	all.append_array(["house_closet", "house_closet@0.5", "house_clothes_stack@2", "house_vacuum", "house_fan", "laundry_washer", "laundry_table", "laundry_change", "laundry_sock_jar@2"])   # (Dec 27: household_props.gd)
	all.append_array(load("res://scripts/coffee_props_kit.gd").ids() + ["coffee_espresso@0.5", "coffee_latte@2"])   # (Dec 27: coffee_props_kit.gd)
	for t: String in all:
		await _three(t)
	all = ["pool_ducky_yellow", "pool_ball_sunset", "pool_ring_candy", "pool_mattress_blue", "snack_machine", "snack_machine_empty", "office_chair", "yard_chair_red", "house_laundry_basket", "laundry_vending", "rocking_chair"]   # (Dec 29: acts made for their recordings)
	for t: String in all.filter(func(t: String) -> bool: return PropLib.TYPES.has(t)):
		await _three(t)
	await _presses("pool_ducky_devil", 5)
	await _heard()
	check(Sounds.get_sound("s_bell") == Sfx.file("bicycle_bell") and Sounds.get_sound("s_honk") == Sfx.file("bulb_horn"), "the bell and the horn are their files, whoever rings them")
	for f: String in ["main", "player", "remote_player"]:
		check("PropLib.make_visual(" in FileAccess.get_file_as_string("res://scripts/%s.gd" % f), "%s.gd makes them the same way" % f)
	for f: String in ["power_links", "player", "remote_player"]:
		check("PropAnims.press(" in FileAccess.get_file_as_string("res://scripts/%s.gd" % f), "%s.gd presses E on them the same way" % f)
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _look(v: Node3D) -> String:
	var out := []
	for n: Node3D in v.find_children("*", "Node3D", true, false):
		var x := n.transform
		var m := (n as MeshInstance3D).mesh.get_faces().size() if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and out.size() < 60 else 0
		out.append([n.get_class(), n.visible, x.origin.snapped(Vector3.ONE * 0.0001), x.basis.x.snapped(Vector3.ONE * 0.0001), x.basis.y.snapped(Vector3.ONE * 0.0001), m])
	return str(out)


# Pressed `most` times, all three at once, the third time in the middle of the second: which of them it is can't be told from what it does,
# nor from what it says.
func _presses(t: String, most: int) -> void:
	var v := []
	for i in 3:
		v.append(PropLib.make_visual(t))
		(v[i] as Node3D).position.x = 3.0 * i
		root.add_child(v[i])
		PropAnims._animator(v[i], t)
	await process_frame
	var said := [[], [], []]
	var sound_at := [0.0]
	Animator.ear = func(a: Node, what: String, db: float) -> void:
		for i in 3:
			if (v[i] as Node).is_ancestor_of(a):
				said[i].append([what, db, sound_at[0]])
	var still := _look(v[0])
	var apart := 0
	var looks := 0
	var shown := {}      # press -> how it is held half a second in
	for n in range(1, most + 1):
		for x: Node3D in v:
			PropAnims.press(x, t, n)
		var an: Node3D = v[0].get_node("PropAnim")
		var T: float = Pool.TIME[PropAnims.kind(t)] * (0.4 if n == 2 else 1.0)
		var begun := Time.get_ticks_msec()
		while (an._tw["tool"] as Tween).is_valid() and (an._tw["tool"] as Tween).is_running() and float(an._p["act_last"]) < T and Time.get_ticks_msec() - begun < 20000:
			await process_frame
			sound_at[0] = n
			var now := v.map(_look)
			looks += 1
			apart += int(now[0] != now[1] or now[1] != now[2])
		for x: Node3D in v:   # (the same moment of each press, whatever the frames were)
			if n != 2 and _look(x) != still:
				apart += 1
		var held := []
		for x: Node3D in v:
			x.get_node("PropAnim")._tool_kit().pose(t, x.get_node("PropAnim")._p["acts"], 0.72)
			held.append(_look(x))
		apart += int(held[0] != held[1] or held[1] != held[2])
		shown[n] = held[0]
	Animator.ear = Callable()
	check(looks > 100 and apart == 0, "%s, pressed %d times: all three alike in all of %d looks, and as they were after each" % [t, most, looks])
	check(shown[1] == shown[3] and shown[2] == shown[4] and shown[1] != shown[2] and shown[1] != still, "...one way at the odd ones, another at the even ones")
	var names: Array = said[0].map(func(s: Array) -> String: return s[0])
	check(said[0] == said[1] and said[1] == said[2] and names == range(1, most + 1).map(func(n: int) -> String: return Pool.laugh(n)[0]), "...and say the same, as loud: %s" % [names])
	for x: Node3D in v:
		x.free()


# One of every kind that plays a real recording (prop_anim_sounds.gd FILES), three times over, all of them pressed together, and pressed again:
# the real one, one's own disguise and what the others see of it say the same things, as loud, in the same frame.
func _heard() -> void:
	var one := {}        # kit and act -> a prop with it
	for id: String in PropAnims.TABLE:
		if Lists.of(id).any(func(s: Array) -> bool: return s[1] in Sounds.FILES):
			one.get_or_add(Lists.kit_of(id).resource_path + PropAnims.kind(id), id)
	var ids: Array = one.values() + ["dungeon/table_small_decorated_B", "dungeon/chest"]   # (its coins spill: prop_animator.gd; the chests creak as the toy chest does)
	var v := []
	var said := []
	for t: String in ids:
		var three := []
		for i in 3:
			var n := PropLib.make_visual(t)
			n.position = Vector3(6.0 * i, 0.0, 5.0 * v.size())
			root.add_child(n)
			PropAnims._animator(n, t)
			three.append(n)
		v.append(three)
		said.append([[], [], []])
	await process_frame
	var frame := [0]
	Animator.ear = func(a: Node, what: String, db: float) -> void:
		for k in v.size():
			for i in 3:
				if (v[k][i] as Node).is_ancestor_of(a):
					said[k][i].append([what, db, frame[0]])
					return
	for n in 2:
		for k in ids.size():
			for x: Node3D in v[k]:
				PropAnims.press(x, ids[k], n + 1)
		var begun := Time.get_ticks_msec()
		var t := 0.0         # (the game's own time: with --fixed-fps it runs ahead of the clock on the wall)
		while t < 6.5 and Time.get_ticks_msec() - begun < 40000:
			await process_frame
			t += root.get_process_delta_time()
			frame[0] += 1
	Animator.ear = Callable()
	var unlike := []
	var mute := []
	var heard := {}
	for k in ids.size():
		if said[k][0] != said[k][1] or said[k][1] != said[k][2]:
			unlike.append([ids[k], said[k]])
		if said[k][0].size() < 2:
			mute.append(ids[k])
		for s: Array in said[k][0]:
			heard[s[0]] = true
	check(ids.size() > 25 and unlike.is_empty(), "the %d kinds of props with real recordings: a real one and a disguise say the same, as loud, in the same frame, pressed twice %s" % [ids.size(), unlike])
	check(mute.is_empty() and Sounds.FILES.all(func(n: String) -> bool: return heard.has(n)), "...every one of them is heard, and between them all the %d recordings (silent: %s; never heard: %s)" % [Sounds.FILES.size(), mute, Sounds.FILES.filter(func(n: String) -> bool: return not heard.has(n))])
	for three: Array in v:
		for x: Node3D in three:
			x.free()


func _three(t: String) -> void:
	var v := []
	for i in 3:
		var holder := Node3D.new()
		holder.position = Vector3(6 * i, 0, 0)
		root.add_child(holder)
		v.append(PropLib.make_visual(t))
		holder.add_child(v[i])
	await process_frame
	var still := v.map(_look)
	check(still[0] == still[1] and still[1] == still[2], "%s: all three look the same" % t)
	if PropAnims.can_animate(t) and PropAnims.kind(t) != "swarm":   # (each bee flies its own way, a real hive's and a disguise's alike)
		for n: Node3D in v:
			PropAnims.press(n, t, 1)
		var same := true
		var moved := false
		for i in (350 if t.begins_with("med_tankard") else 40):   # (its foam comes over the rim after 0.7 s and is gone after 5.4)
			await process_frame
			var now := v.map(_look)
			same = same and now[0] == now[1] and now[1] == now[2]
			moved = moved or now[0] != still[0]
		check(same and moved, "...and all three move alike at E")
	for n: Node3D in v:
		n.get_parent().free()
