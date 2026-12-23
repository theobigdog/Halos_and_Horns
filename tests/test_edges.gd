# Hedges, curbs, fences and the rows of houses at a map's edge (Dec 22).
#   godot --headless --fixed-fps 60 -s res://tests/test_edges.gd
# No hedge has a hole to see in by, at any size, bend or cut.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const HEDGES := ["edge_hedge", "hedge_tall", "hedge_tall_wild", "hedge_tall_autumn", "hedge_tall_snow", "hedge_tall_blossom", "hedge_tall_thorn"]

var failures := 0


func _initialize() -> void:
	seed(20261222)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# A ground piece of this kind as a map keeps it.
func piece(kind: String, size: Vector3, more := {}) -> Dictionary:
	var p := {"type": "ground", "look": GroundBlock.KINDS.keys().find(kind), "pos": [0, 0, 0], "size": [size.x, size.y, size.z]}
	p.merge(more, true)
	return MapData.clean_piece(p)


func _run() -> void:
	await process_frame
	_hedges()
	print("%s: %d failure(s)" % ["ALL PASS" if failures == 0 else "FAILED", failures])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# Edges of a mesh that only one face uses: where it is open.
func open_edges(faces: PackedVector3Array) -> int:
	var at := {}
	for i in range(0, faces.size(), 3):
		for j in 3:
			var a := (faces[i + j] * 2000.0).round()
			var b := (faces[i + (j + 1) % 3] * 2000.0).round()
			if a != b:
				var k := [a, b] if a < b else [b, a]
				at[k] = at.get(k, 0) + (1 if a < b else -1)
	return at.values().filter(func(n: int) -> bool: return n != 0).size()


func _hedges() -> void:
	for kind: String in HEDGES:
		var d: Vector3 = GroundBlock.DEFAULT_SIZES[kind]
		var holed := []
		var looked := 0
		for size: Vector3 in [d, Vector3(0.4, d.y, d.z), Vector3(d.x * 3.3, d.y * 1.7, d.z * 2.0), Vector3(d.z, d.y * 0.4, d.x), Vector3(1, 2, 1)]:
			for more: Dictionary in [{}, {"bend": 90.0}, {"bend": -200.0}, {"cut": [30.0, -45.0]}]:
				var n: Node3D = GroundBlock.from_piece(piece(kind, size, more))
				var body: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]   # (the hedge itself; its snow, peepers and shoots come after)
				looked += 1
				if open_edges(body.mesh.get_faces()) > 0:
					holed.append([size, more])
				n.free()
		check(holed.is_empty(), "%s: no hole to see in by at %d sizes, bends and cuts, ends and underside included %s" % [kind, looked, holed])
