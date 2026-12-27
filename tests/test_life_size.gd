# The giant things go down to life size (life_size.gd), Dec 26: every piece named giant is in its lists; a saved map keeps the small
# size, and every old size as it was; everything else keeps the limits it had; a prop smaller than a quarter can't be a disguise; the
# editor's own sizes and its "Life size" button. Headless:
#   godot --headless -s res://tests/test_life_size.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const LifeSize = preload("res://scripts/life_size.gd")
const MapData = preload("res://scripts/map_data.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_lists()
	_maps()
	_props()
	await _editor()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _lists() -> void:
	var word := RegEx.create_from_string("(?i)giant|oversized")
	var missed := []
	for id: String in PropLib.TYPES:
		if word.search(id + " " + str(PropLib.TYPES[id].get("label", ""))) and not LifeSize.PROPS.has(id) and not PropLib.is_scenery(id):
			missed.append("prop:" + id)
	var names: Dictionary = HollowBuildings.KINDS
	for kind: String in names:
		if word.search(kind + " " + str(names[kind])) and not LifeSize.KINDS.has(kind):
			missed.append("building:" + kind)
	check(missed.is_empty(), "every piece named giant has a life size %s" % [missed])
	check(LifeSize.PROPS.keys().all(func(id): return PropLib.TYPES.has(id)) and LifeSize.KINDS.keys().all(func(k): return names.has(k)), "...and every name in the lists is a piece")
	check((LifeSize.PROPS.values() + LifeSize.KINDS.values()).all(func(k): return k > 0.0 and k < 1.0), "...smaller than it is now")


func _through(p: Dictionary) -> Dictionary:
	return MapData.clean(JSON.parse_string(JSON.stringify({"pieces": [p]})))["pieces"][0]


func _maps() -> void:
	for id: String in LifeSize.PROPS:
		var k := PropLib.snap_scale(LifeSize.PROPS[id], id)
		var got := float(_through({"type": "prop", "prop": id, "pos": [0, 0, 0], "scale": k}).get("scale", 1.0))
		var least := float(_through({"type": "prop", "prop": id, "pos": [0, 0, 0], "scale": 0.0001}).get("scale", 1.0))
		check(is_equal_approx(got, k) and least <= k and least > 0.0, "%s: a map keeps it at life size (%.3f; no smaller than %.3f)" % [id, got, least])
	for kind: String in LifeSize.KINDS:
		var k: float = LifeSize.KINDS[kind]
		var got = _through({"type": "building", "kind": kind, "pos": [0, 0, 0], "size": [k, k, k]}).get("size", [1, 1, 1])
		check(MapData.vec(got).is_equal_approx(Vector3.ONE * k), "%s: a map keeps it at life size (%s, %s m)" % [kind, got, (HollowBuildings.size(kind) * k).snapped(Vector3.ONE * 0.01)])
	var same := true
	for id: String in ["cutlery_fork", "med_tankard", "barrel", "beehive"]:
		for i in range(5, 81):
			var k := i * 0.05
			same = same and is_equal_approx(PropLib.snap_scale(k, id), snappedf(clampf(k, PropLib.SCALE_MIN, PropLib.SCALE_MAX), 0.05))
	check(same, "a prop's sizes from a quarter up are what they were")
	check(is_equal_approx(PropLib.snap_scale(0.01, "beehive"), PropLib.SCALE_MIN) and is_equal_approx(PropLib.snap_scale(0.01), PropLib.SCALE_MIN), "everything else still stops at a quarter")
	check(is_equal_approx(LifeSize.least_kind("house"), 0.1), "...and a structure at a tenth")


func _props() -> void:
	var made := []
	for t: String in [PropLib.scaled("cutlery_fork", 0.17), PropLib.scaled("cutlery_fork", 0.25), "cutlery_fork", PropLib.scaled("cupcake_giant", 0.1)]:
		var n := Node3D.new()
		n.set_meta("prop_type", t)
		made.append(n)
	PropLib.guard_small(made)
	check(made.map(func(n): return n.has_meta("no_possess") and n.has_meta("no_copy")) == [true, false, false, true], "one smaller than a quarter can't be possessed or copied; the rest as before")
	for n: Node3D in made:
		n.free()
	for id: String in LifeSize.PROPS:
		var k := PropLib.snap_scale(LifeSize.PROPS[id], id)
		var big: Node3D = PropLib.make_visual(id)
		var small: Node3D = PropLib.make_visual("%s@%s" % [id, k])
		var d := PropLib.dims(id) * k
		check(big != null and small != null, "%s@%s is drawn, %.0f x %.0f x %.0f cm" % [id, k, d.x * 100.0, d.y * 100.0, d.z * 100.0])
		big.free()
		small.free()


func _editor() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	for f in 5:
		await physics_frame
	main.open_editor()
	for f in 5:
		await physics_frame
	var ed: Node = main.editor
	ed.enter(MapData.clean({"name": "Life size", "pieces": []}))
	for what: String in ["building:dc_toy_chest", "building:dc_train", "prop:cutlery_fork", "prop:barrel"]:
		var i: int = ed.place(what, Vector3.ZERO)
		ed.placing = ""
		ed.select(i)
		await process_frame
		var before := JSON.stringify(ed.map["pieces"][i])
		check(ed._life_buttons.any(func(b): return b.visible) == (what != "prop:barrel"), "%s: %s" % [what, "no such button" if what == "prop:barrel" else "a \"Life size\" button"])
		check(JSON.stringify(ed.map["pieces"][i]) == before, "...selecting it changes nothing")
		ed.life_size()
		var p: Dictionary = ed.map["pieces"][i]
		var got: float = float(p.get("scale", 1.0)) if p["type"] == "prop" else MapData.vec(p.get("size", [1, 1, 1])).x
		var want: float = LifeSize.of(p) if LifeSize.of(p) > 0.0 else 1.0
		check(is_equal_approx(got, want), "...%s (%.3f)" % ["stays as it is" if want == 1.0 else "down to life size at a press", got])
		if want < 1.0:
			ed.undo()
			check(JSON.stringify(ed.map["pieces"][i]) == before, "...and undo gives back the giant")
			ed.life_size()
		ed.select(-1)
		await process_frame
		ed.select(i)
		await process_frame
		p = ed.map["pieces"][i]
		var again: float = float(p.get("scale", 1.0)) if p["type"] == "prop" else MapData.vec(p.get("size", [1, 1, 1])).x
		check(is_equal_approx(again, want), "...still so when it is picked again (%.3f)" % again)
		ed.delete_selected()
	main.queue_free()
	await process_frame
