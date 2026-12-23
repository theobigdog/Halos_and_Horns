# Where rain and snow stop (Dec 23: it fell inside the shops). The falling drops (graphics.gd FALL_SHADER) are a box of streaks round the
# camera that knows nothing of the map. Once a map with falling weather stands, this feels how high the topmost solid thing is over every
# spot of it, on a grid, a few ms a frame, and hands the drops that height map: a drop below it isn't drawn. So it is dry in any
# building, under a porch, a bridge or a street arch, and rain still comes in where a roof has a hole. Looks only: nothing solid, no network.
# Only what never moves counts (static bodies): a prop or a player overhead changes nothing.
extends RefCounted

const N := 256          # spots along a side (a 72 m map: every 0.29 m)
const SLICE_MS := 3     # at most this long in one frame (the picture tool takes it all at once)


# main: the game; half: the map's; still() says whether that map is still the one standing.
static func feel(main: Node, half: float, top: float, still: Callable, slice_ms := SLICE_MS) -> void:
	if DisplayServer.get_name() == "headless":
		return   # (nobody sees the rain)
	var tree := main.get_tree()
	for i in 2:   # (its solids are in the space from the next step on)
		await tree.physics_frame
	var out := PackedFloat32Array()
	out.resize(N * N)
	var cell := half * 2.0 / N
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	q.hit_back_faces = false
	var i := 0
	while i < N * N:
		await tree.physics_frame
		if not is_instance_valid(main) or not still.call():
			return
		var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
		var until := Time.get_ticks_usec() + slice_ms * 1000
		while i < N * N and Time.get_ticks_usec() < until:
			var x := -half + (i % N + 0.5) * cell
			var z := -half + (i / N + 0.5) * cell
			var y := top
			out[i] = -100.0
			for again in 4:   # (past anything that can move)
				q.from = Vector3(x, y, z)
				q.to = Vector3(x, -8.0, z)
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					break
				# (nor a round's props, static till they're touched: rain stopped by a real crate and not by a disguise would tell)
				if hit["collider"] is StaticBody3D and not hit["collider"] is AnimatableBody3D and not (hit["collider"] as Node).is_in_group("prop"):
					out[i] = hit["position"].y
					break
				y = hit["position"].y - 0.3
			i += 1
	var tex := ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, out.to_byte_array()))
	main.graphics.set_roofs(tex, half)
