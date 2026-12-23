# Ground pieces (Dec 22): playground bark chips, round corners, and a side cropped off.
#   godot --headless -s res://tests/test_ground_shapes.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const BarkChips = preload("res://scripts/bark_chips.gd")
const Outline = preload("res://scripts/ground_outline.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261222)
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


func look(kind: String) -> int:
	return GroundBlock.KINDS.keys().find(kind)


func _run() -> void:
	await frames(5)
	main.open_editor()
	await frames(5)
	_chips()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---- playground bark chips ----

func _chips() -> void:
	var p: Dictionary = MapData.clean({"pieces": [{"type": "ground", "look": look("bark_chips"), "size": [6, 0.2, 4], "pos": [0, 0, 0]}]})["pieces"][0]
	check(GroundBlock.kind_of(p) == "bark_chips" and GroundBlock.label("bark_chips") == "Playground bark chips", "bark chips are a ground kind a map keeps")
	var ed = main.editor
	check(ed._palette_buttons.any(func(e): return e[4] == "ground:bark_chips" and "chips" in e[1]) and FileAccess.file_exists("res://assets/thumbs/ground_bark_chips.png"),
			"...in the palette, with a picture")
	for q in 3:
		var loose := BarkChips.extras(Vector3(6, 0.2, 4), q)
		var n: int = loose[0][0].instance_count if loose.size() > 0 else 0
		check(n == [0, 192, 576][q], "...%d loose chips on it at quality %d" % [n, q])
	check(BarkChips.extras(Vector3(200, 0.2, 200), 2)[0][0].instance_count <= BarkChips.MOST[2], "...and a huge block stops at %d" % BarkChips.MOST[2])
	var node: Node3D = GroundBlock.from_piece(p)
	var solid: CollisionShape3D = node.find_children("*", "CollisionShape3D", true, false)[0]
	check(solid.shape is BoxShape3D and (solid.shape as BoxShape3D).size.is_equal_approx(Vector3(6, 0.2, 4)), "...solid as any plain block: the loose chips are only for show")
	node.free()
