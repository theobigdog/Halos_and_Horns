# Loose things dealt anew each round (map_deal.gd): the same on every screen for a seed, another way with another, and a map that doesn't ask for
# it stays as it was.
#   godot --headless -s res://tests/test_map_deal.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapDeal = preload("res://scripts/map_deal.gd")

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


# Twelve crates, barrels and chairs in group 3, two stools in group 5, one crate wired to a switch in group 3, one crate in none.
func _map(dealt: bool) -> Dictionary:
	var out := {"name": "deal", "size": 20, "random_props": 4, "pieces": [{"type": "angel_spawn", "pos": [0, 0.1, 14]}, {"type": "demon_spawn", "pos": [0, 0.1, -14]}]}
	var ids := ["crate", "barrel", "yard_chair_red"]
	for i in 12:
		var p := {"type": "prop", "prop": ids[i % 3], "pos": [-9.0 + 1.6 * i, 0.0, 3.0], "rot": [0, 10.0 * i, 0]}
		if i == 0:
			p["no_copy"] = true
		if dealt:
			p.merge({"deal": 3, "stray": 0.3})
		out["pieces"].append(p)
	for i in 2:
		out["pieces"].append({"type": "prop", "prop": ["dungeon/stool", "crate"][i], "pos": [-3.0 + 6.0 * i, 0.0, -4.0], "rot": [0, 0, 0]}.merged({"deal": 5} if dealt else {}))
	out["pieces"].append({"type": "prop", "prop": "crate", "pos": [6, 0, -8], "rot": [0, 45, 0], "power": 2}.merged({"deal": 3} if dealt else {}))
	out["pieces"].append({"type": "prop", "prop": "crate", "pos": [-6, 0, -8], "rot": [0, 45, 0]})
	return out


func _names(list: Array, a := 0, b := 99) -> Array:
	var n := list.slice(a, b).map(func(e: Array) -> String: return str(e[0]))
	n.sort()
	return n


func _run() -> void:
	while main.graphics == null or main.world_root == null:
		await process_frame
	var c := MapData.clean(_map(true))
	check(c["pieces"][2].get("deal") == 3 and is_equal_approx(c["pieces"][2].get("stray"), 0.3) and MapData.clean(c) == c, "a map keeps deal and stray")
	var odd: Array = MapData.clean({"pieces": [{"type": "prop", "prop": "crate", "pos": [0, 0, 0], "deal": "x", "stray": 0.3}, {"type": "prop", "prop": "crate", "pos": [3, 0, 0], "deal": 4000, "stray": 9}]})["pieces"]
	check(not odd[0].has("deal") and not odd[0].has("stray") and odd[1]["deal"] == 99 and is_equal_approx(odd[1]["stray"], MapDeal.STRAY), "...and nonsense is cleaned up")

	await main.load_map(c)
	var at: Array = main.PLACED_PROPS
	var a := MapDeal.of(at, 11)
	check(a == MapDeal.of(at, 11) and a != MapDeal.of(at, 12), "the same seed deals the same, another one another way")
	check(_names(a, 0, 12) == _names(at, 0, 12) and _names(a, 12, 14) == _names(at, 12, 14), "nothing is lost and nothing leaves its group")
	var kinds := {}
	var far := 0.0
	for s in 40:
		var r := MapDeal.of(at, s)
		kinds[r[5][0]] = true
		for i in 12:
			far = maxf(far, Vector2(r[i][1].x - at[i][1].x, r[i][1].z - at[i][1].z).length())
	check(kinds.size() == 3, "every kind of a group gets to a spot in time (%s)" % [kinds.keys()])
	check(far > 0.2 and far <= 0.3001, "none lies further off than its stray (%.2f m)" % far)
	check(a[12][1] == at[12][1] and a[12][2] == at[12][2], "without stray a spot is kept to the millimetre")
	check(a[14] == at[14] and a[14].size() == MapDeal.AT and a[15] == at[15], "a prop wired to a switch, and one in no group, stay where they are")
	check(a.slice(0, 12).filter(func(e: Array) -> bool: return e[5]).size() == 1, "'can't be copied' goes along with its prop")

	# the round itself: made from it, and nothing after it in the round's draws moves
	main._reset_round_props(77)
	var here: Array = main.props.slice(0, 16).map(func(p: Node3D) -> Array: return [p.get_meta("prop_type"), p.position])
	var want: Array = MapDeal.of(main.PLACED_PROPS, 77).map(func(e: Array) -> Array: return [e[0], e[1]])
	check(here == want, "a round lays its props out as dealt")
	var after: Array = [main.rng.state] + main.props.slice(16).map(func(p: Node3D) -> Vector3: return p.position)
	check(after.size() == 5, "(and four random ones)")
	main._reset_round_props(77)
	check(here == main.props.slice(0, 16).map(func(p: Node3D) -> Array: return [p.get_meta("prop_type"), p.position]), "a second game with this seed (someone who joins late) has the same")
	await main.load_map(MapData.clean(_map(false)))
	main._reset_round_props(77)
	check(is_same(main._laid_out, main.PLACED_PROPS), "a map that deals nothing gets the very list it had")
	check([main.rng.state] + main.props.slice(16).map(func(p: Node3D) -> Vector3: return p.position) == after, "dealing draws nothing from the round's own generator")
	print("%s: %d failures" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)
