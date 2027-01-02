# For the tests: our demon in the very place of a prop of the map's, and that prop gone. Nobody gets there like that in a game (a click makes a
# copy beside it, and the skill that took the real one over is out since Jan 1 2027): it is so that the two can be held against each other.
extends RefCounted


static func put(main: Node, index: int) -> void:
	var prop: Node3D = main.props[index]
	var at := prop.global_position
	var yaw := prop.rotation.y
	main._set_prop_taken(index)
	main.player.become_possessed(str(prop.get_meta("prop_type")), at, yaw)


# ...and the prop back where it was, for a test that goes past them all: what stands on it would fall, one after the other.
static func back(main: Node, index: int) -> void:
	var prop: Node3D = main.props[index]
	prop.visible = true
	prop.add_to_group("prop")
	for c in prop.get_children():
		if c is CollisionShape3D:
			c.disabled = false


# The same online, for the probes (every game calls it each step; `t`: the round's clock there, `from`: when): the host sends the demon called `who`
# there and takes the prop away, their own game makes them it where that prop is on their own screen, and the others' games take it away.
static func online(main: Node, index: int, t: float, from: float, who := "Ben") -> void:
	var prop = main.props[index] if index < main.props.size() else null
	if t < from or not is_instance_valid(prop) or not prop.is_in_group("prop"):
		return
	if main.net.is_host:
		for id: int in main.net.peers:
			if main.net.peers[id]["name"] == who:
				var at: Vector3 = prop.global_position
				main._set_prop_taken(index)
				main.net.teleport_player(id, at)
				return
	elif main.my_name != who:
		if t > from + 0.5:
			main._set_prop_taken(index)
	elif main.player.global_position.distance_to(prop.global_position) < 1.5:
		put(main, index)
