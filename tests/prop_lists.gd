# For the tests: what a prop says on E, there and back, straight from the list the game itself plays (prop_animator.gd _tool_kit and the
# kits' own tables; tools/sound_lab/who_sounds.gd writes the same down for people).
extends RefCounted

const PropAnims = preload("res://scripts/prop_anims.gd")
const Animator = preload("res://scripts/prop_animator.gd")
const Bookshelves = preload("res://scripts/bookshelves.gd")


# [[when, sound, dB], ...], or nothing if it has no list of its own.
static func of(id: String) -> Array:
	var kind: String = PropAnims.kind(id)
	if Animator.SAYS.has(kind):   # (the chests, the fridges, the sofa bed, the recliner)
		var says: Array = Animator.SAYS[kind]
		return says[0] + says[1] if says[0][0] is Array else says
	if Bookshelves.ACT_TIME.has(kind):
		return Bookshelves.sounds(kind)
	var kit := kit_of(id)
	var consts := kit.get_script_constant_map()
	var time: Dictionary = kit.TIME if "TIME" in kit else consts.get("TIME", {})
	if consts.get("TWO_WAY", {}).has(kind):   # (the closet, which shuts another way than it opens)
		return kit.way_sounds(kind, true) + kit.way_sounds(kind, false)
	if not time.has(kind):
		return []
	if kit.has_method("toggle_sounds") and (consts.get("TOGGLES", {}).has(kind) or id.begins_with("coffee_")):
		return kit.toggle_sounds(kind, true) + kit.toggle_sounds(kind, false)
	return kit.sounds(kind) if kit.has_method("sounds") else []


static func kit_of(id: String) -> GDScript:
	var a: Node = Animator.new()
	a.set("id", id)
	var kit: GDScript = a.call("_tool_kit")
	a.free()
	return kit
