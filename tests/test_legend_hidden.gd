# The Legendary pieces that act out something by themselves (Dec 28: snakes, a candle draft, lava drops, smoke rings, spots of light) never
# give a disguised or invisible player away: worn with each of them, a prop is node for node the prop it is on a plain body, ours and
# another player's alike, from the first picture on; and out of the disguise the piece is back.
#   godot --headless --fixed-fps 60 -s res://tests/test_legend_hidden.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Player = preload("res://scripts/player.gd")
const Remote = preload("res://scripts/remote_player.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PIECES := [["demon", "crown", "horns_serpent"], ["demon", "crown", "horns_magma"], ["demon", "crown", "horns_king"], ["demon", "crown", "horns_theo"],
	["demon", "crown", "horns_gloat"], ["demon", "crown", "horns_dragon"], ["demon", "head", "FerretWitch"],
	["angel", "crown", "halo_chandelier"], ["angel", "crown", "mirror_ball_halo"], ["angel", "crown", "rose_window"],
	["angel", "upper", "RoadCaptain"]]   # (Dec 30: his tailpipes' flames, hot halo and aura)
const PROPS := ["dungeon/barrel_large", "dungeon/candle"]

var failures := 0
var world: Node3D


func _initialize() -> void:
	world = Node3D.new()
	root.add_child(world)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


# The set this piece comes with, or else it on a head without a crown of its own.
func dressed(e: Array) -> Dictionary:
	var first := {}
	for s: Array in Characters.matching_sets(e[0]):
		if first.is_empty():
			first = s[1]
		if str(s[1].get(e[1], "")) == e[2] or (e[1] == "head" and Characters.body_piece(str(s[1]["head"])) == e[2]):
			return (s[1] as Dictionary).duplicate()
	var o := first.duplicate()
	o[e[1]] = e[2]
	return o


# Everything there is to see under `n`, wherever it hangs: what it is, where, and what it is drawn with.
func seen(n: Node, out := []) -> Array:
	if n is VisualInstance3D and n.is_visible_in_tree() and not (n is Label3D and n.text == ""):
		var of := ""
		if n is GeometryInstance3D and n.material_override is ShaderMaterial:
			of = str(n.material_override.shader.get_rid())
		out.append("%s %s %s" % [n.get_class(), (n.global_position as Vector3).snapped(Vector3.ONE * 0.01), of])
	for c in n.get_children(true):
		seen(c, out)
	return out


# The meshes that move by themselves (their shader asks for the time): how often each shader is there.
func alive(n: Node) -> Dictionary:
	var out := {}
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var mats := [m.material_override]
		for i in m.mesh.get_surface_count() if m.mesh != null else 0:
			mats.append(m.get_active_material(i))
		for x in mats if m.is_visible_in_tree() else []:
			if x is ShaderMaterial and x.shader != null and x.shader.code.contains("TIME"):
				var k: int = hash(x.shader.code + "%s" % m.mesh.get_faces().size())
				out[k] = int(out.get(k, 0)) + 1
	return out


func other(role: String, outfit: Dictionary) -> Node3D:
	var r: Node3D = Remote.new()
	r.role = role
	r.outfit = outfit
	world.add_child(r)
	r.apply_state(Vector3.ZERO, 0.0, "", role)
	return r


func _run() -> void:
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(80, 1, 80)
	floor_body.add_child(cs)
	floor_body.position.y = -0.5
	world.add_child(floor_body)
	# what each prop looks like on somebody with nothing on that moves
	var plain := {}
	for role in ["demon", "angel"]:
		var o: Dictionary = dressed([role, "crown", "horns_goat" if role == "demon" else "halo"])
		var r := other(role, o)
		for prop: String in PROPS:
			r.apply_state(Vector3.ZERO, 0.0, prop, r.role)
			await frames(2)
			plain[role + prop] = seen(r)
		r.free()
	check(plain.size() == 4 and plain.values().all(func(l): return not l.is_empty()), "(a prop has something to see: %s)" % [plain.values().map(func(l): return l.size())])
	for e: Array in PIECES:
		await _others(e, plain)
	for e: Array in PIECES:
		if e[0] == "demon":
			await _ours(e)
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)


func _others(e: Array, plain: Dictionary) -> void:
	var o := dressed(e)
	var r := other(e[0], o)
	await frames(3)
	var bare := seen(root).size()
	var moves := alive(r)
	var without := {}
	if e[1] == "crown":   # (what moves is the crown, not only its wearer's eyes)
		var o2 := o.duplicate()
		o2["crown"] = "horns_goat" if e[0] == "demon" else "halo"
		var r2 := other(e[0], o2)
		await frames(3)
		without = alive(r2)
		r2.free()
		await frames(1)
	var own := moves.keys().filter(func(k): return not without.has(k))
	check(str(o[e[1]]).contains(e[2]) and not own.is_empty(), "%s, worn: %d of its meshes move by themselves" % [e[2], own.size()])
	var off := []
	for prop: String in PROPS:
		r.apply_state(Vector3.ZERO, 0.0, prop, r.role)
		await frames(1)   # (the first picture of it)
		for wait: int in [0, 1, 30]:
			await frames(wait)
			var now := seen(r)
			if now != plain[e[0] + prop] or seen(root) != now:
				off.append([prop, wait, now.size(), (plain[e[0] + prop] as Array).size(), seen(root).size()])
	check(off.is_empty(), "%s: another player's disguise is the prop and nothing more, at once and later %s" % [e[2], off])
	r.apply_state(Vector3.ZERO, 0.0, "", r.role)
	await frames(3)
	check(alive(r) == moves and seen(root).size() == bare, "%s: back out of it, as before" % e[2])
	r.vanish(4.0)
	await frames(1)
	var left := seen(root)
	check(left.is_empty(), "%s: invisible, nothing of it stays %s" % [e[2], left.slice(0, 4)])
	r.free()
	await frames(1)


func _ours(e: Array) -> void:
	var p = Player.new()
	p.role = "demon"
	p.outfits = {"angel": {}, "demon": dressed(e)}
	world.add_child(p)
	for i in 5:
		await physics_frame
	var moves := alive(p.visual_root)
	var off := []
	for prop: String in PROPS:
		p.force_possess(prop)
		await frames(2)
		var look: Node3D = p._prop_visual()
		var strays: Array = p.visual_root.get_children().filter(func(c): return c != look)
		var bare: Node3D = PropLib.make_visual(prop)
		world.add_child(bare)
		if not strays.is_empty() or seen(look).size() != seen(bare).size() or alive(look) != alive(bare):
			off.append([prop, strays, seen(look).size(), seen(bare).size()])
		bare.free()
	check(not moves.is_empty() and off.is_empty(), "%s: our own disguise too (%d moving meshes on the body, none on the prop) %s" % [e[2], moves.size(), off])
	p.free()
	await frames(1)
