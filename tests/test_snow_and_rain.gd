# Falling weather on the maps Snowed In and Last Call (Dec 23): a map that arrives snowed in and its evening light (snowed_look.gd), the snow
# on the walk-in roofs (snow_caps.gd), the lights on the trees (tree_lights.gd), the mirrors on a wet street (wet_street.gd, neon_signs.gd) and the drops that stop at a roof (graphics.gd).
#   godot --headless --fixed-fps 60 -s res://tests/test_snow_and_rain.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Graphics = preload("res://scripts/graphics.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Looks = preload("res://scripts/building_looks.gd")
const Models = preload("res://scripts/models.gd")
const SnowCaps = preload("res://scripts/snow_caps.gd")
const SnowedLook = preload("res://scripts/snowed_look.gd")
const WetStreet = preload("res://scripts/wet_street.gd")
const Neon = preload("res://scripts/neon_signs.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const TreeLights = preload("res://scripts/tree_lights.gd")

var fails := 0
var passes := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
		print("FAIL: ", what)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await _snowed()
	_tree_line()
	_roofs()
	_tree_lights()
	await _street()
	await _drops()
	_oval_ice()
	_locks()
	_rules()
	load("res://scripts/bg_tasks.gd").finish_all()
	print("%d passed, %d failed" % [passes, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)


func _snowed() -> void:
	var raw := {"name": "x", "size": 20.0, "weather": "snow", "snowed": true, "pieces": []}
	check(MapData.clean(raw).get("snowed") == true, "a snowy map can say its snow has already settled")
	raw["weather"] = "rain"
	check(not MapData.clean(raw).has("snowed"), "...only a snowy one")
	raw.erase("snowed")
	raw["weather"] = "snow"
	check(not MapData.clean(raw).has("snowed"), "...and a map that says nothing is left as it was")
	raw["weather"] = "snow"
	raw["snowed"] = "yes"
	check(not MapData.clean(raw).has("snowed"), "...and a word where yes or no belongs is no")
	raw.erase("snowed")
	for k in 300:
		raw["pieces"].append({"type": "building", "kind": "wet_street", "pos": [0.0, 0.0, 0.0]})
	check(MapData.clean(raw)["pieces"].filter(func(q): return q.get("kind") == "wet_street").size() == 120, "a map holds only so many wet streets")
	var g: Node = Graphics.new()
	root.add_child(g)
	await process_frame
	g.set_time_of_day("dusk")
	var plain := DirectionalLight3D.new()
	check(g.fill.light_specular == plain.light_specular, "(the fill light shines as the engine makes it)")
	plain.free()
	g.set_weather("snow")
	var usual := [g.env.fog_light_color, g.env.fog_density, g.sky_mat.get_shader_parameter("top_color")]
	check(is_equal_approx(g.snow_cover, 0.25), "on any other snowy map the snow still builds up")
	g.snowed = true
	g.set_weather("snow")
	check(g.snow_cover == 1.0, "on a snowed-in map all of it lies there at once")
	check(g.env.fog_density < usual[1] and g.env.fog_light_color.b > g.env.fog_light_color.r, "...its haze is thin and blue")
	g.set_weather("rain")
	check(g.snow_cover == 0.0, "...the rules can still make it rain there")
	g.set_weather("snow")
	check(g.snow_cover == 1.0, "...and the snow is back after")
	g.snowed = false
	g.set_weather("snow")
	check([g.env.fog_light_color, g.env.fog_density, g.sky_mat.get_shader_parameter("top_color")] == usual and g.fill.light_specular == 1.0, "the next snowy map has its own light again")
	g.queue_free()


# Snow lies on the tree line of a snowed-in map, and on nothing somebody could hide as.
func _tree_line() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var edge: Node3D = GroundBlock.make("border_trees", Vector3(12, 9, 5))
	world.add_child(edge)
	var bush: Node3D = PropLib.make_visual("bush") if PropLib.TYPES.has("bush") else Node3D.new()
	world.add_child(bush)
	var looks := func(n: Node) -> Array: return n.find_children("*", "GeometryInstance3D", true, false).map(func(m): return m.material_override)
	var bush_was: Array = looks.call(bush)
	var before: Array = looks.call(edge)
	SnowedLook.cover(world)
	var after: Array = looks.call(edge)
	var changed := 0
	for i in before.size():
		changed += int(before[i] != after[i])
	check(changed >= 3, "the leaves of the tree line get their snow (%d of %d parts)" % [changed, before.size()])
	check(looks.call(bush) == bush_was, "...a prop stays as it is on every map")
	SnowedLook.cover(world)
	check(looks.call(edge) == after, "...once is enough")
	world.free()


func _roofs() -> void:
	check(SnowCaps.KINDS.size() >= 3, "(there are roofs to look at)")
	for kind: String in SnowCaps.KINDS:
		check(HollowBuildings.KINDS.has(kind) and SnowCaps.has(kind), "%s has its snow made" % kind)
		for look in (Looks.NAMES[kind] as Array).size():
			var cap: Node3D = SnowCaps.make(kind, look)
			var tris := 0
			for m: Node in cap.find_children("*", "MeshInstance3D", true, false):
				if m.mesh:
					tris += m.mesh.get_faces().size() / 3
			check(tris > 500 and tris <= 12000, "...look %d: %d triangles of it" % [look, tris])
			check(cap.find_children("*", "CollisionObject3D", true, false).is_empty(), "...nothing in it is solid")
			cap.free()
	Models.festive = false
	var bare: Node3D = HollowBuildings.make("cottage", 0)
	check(bare.find_child("FestiveSnow", true, false) == null, "without snow in the air a cottage's roof is bare")
	bare.free()
	Models.festive = true
	var snowy: Node3D = HollowBuildings.make("cottage", 0)
	check(snowy.find_child("FestiveSnow", true, false) != null, "...and with it, white")
	snowy.free()
	Models.festive = false


# A string of lights on every tree over a metre tall and every town building: wire, sockets and bulbs, on the tree and not in the air round it.
func _tree_lights() -> void:
	var kinds := Models.ids().filter(func(id: String) -> bool: return TreeLights.is_tree(id, Vector3.ONE) or id.begins_with("city/building"))
	check(kinds.size() >= 39 and "halloween/tree_pine_green_large" in kinds and "medieval/hills_A_trees" in kinds, "(there are trees to hang lights on: %d)" % kinds.size())
	check(not TreeLights.is_tree("city/streetlight", Vector3.ONE) and not TreeLights.is_tree("halloween/tree_pine_green_small", Vector3.ONE * 0.3), "a streetlight is no tree, and a tree under a metre gets none")
	for id: String in kinds:
		Models.festive = false
		var tree: Node3D = Models.instance(id)
		check(tree.find_child("*Lights", true, false) == null, "%s: no lights without snow in the air" % id)
		var all := _faces_of(tree)
		var skin := TriangleMesh.new()
		skin.create_from_faces(all[0])
		tree.free()
		Models.festive = true
		tree = Models.instance(id)
		var string: MeshInstance3D = tree.find_child("Lights", true, false)
		var glow: MultiMeshInstance3D = tree.find_child("GlowLights", true, false)
		check(string != null and glow != null, "...with it, a string of them and their glow")
		if string == null or glow == null:
			tree.free()
			continue
		var arr := string.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var parts := {0: 0, 1: 0, 2: 0}
		var tips := {}
		for i in v.size():
			parts[int(uv[i].x)] += 1
			if uv[i].x > 1.5 and uv[i].y > 0.99 and absf(col[i].r - TreeLights.GOLD.r) + absf(col[i].g - TreeLights.GOLD.g) + absf(col[i].b - TreeLights.GOLD.b) > 0.03:   # (a star is gold)
				tips[Vector3i((v[i] * 1000.0).round())] = v[i]
		check(parts[0] > 100 and parts[1] > 100 and parts[2] > 100 and tips.size() >= 20, "...wire, sockets and %d bulbs" % tips.size())
		check(glow.multimesh.instance_count - tips.size() in [0, 1], "...a glow for each (%d) and one for the star" % glow.multimesh.instance_count)
		# (a leafy crown's leaves can't be read in a headless run, only the shade inside them, and its string goes from crown to crown)
		var leafy := id.contains("_B") and id.begins_with("medieval/tree") and not id.ends_with("_cut")
		var near := 0
		for at: Vector3 in tips.values():
			near += int(_touches(skin, at, 0.8 if leafy else 0.35))
		check(near >= tips.size() * (0.9 if leafy else 0.98), "...%d of %d bulbs lie on it, not out in the air" % [near, tips.size()])
		var tris: int = all[1] + string.mesh.get_faces().size() / 3 + glow.multimesh.instance_count * 2
		check(tris < 40000, "...%d triangles with the tree" % tris)
		check(string.has_meta("no_collide") and glow.has_meta("no_collide") and tree.find_children("*", "CollisionObject3D", true, false).is_empty(), "...nothing to bump into")
		tree.free()
	Models.festive = false


# Is there anything of it within `far` of a place, whichever way you feel?
func _touches(skin: TriangleMesh, at: Vector3, far: float) -> bool:
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if (x != 0 or y != 0 or z != 0) and not skin.intersect_segment(at, at + Vector3(x, y, z).normalized() * far).is_empty():
					return true
	return false


# Every triangle of a model that can be read in a headless run, and how many it draws.
func _faces_of(tree: Node3D) -> Array:
	var out := PackedVector3Array()
	var tris := 0
	for n: Node in tree.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D else n.mesh if n is MeshInstance3D else null
		if mesh == null or not n.visible or n.name == "Bounds":
			continue
		var many: int = n.multimesh.instance_count if n is MultiMeshInstance3D else 1
		tris += many * mesh.get_faces().size() / 3
		if many == 1:
			out.append_array(Models._to_holder(n, tree) * mesh.get_faces())
	return [out, tris]


func _street() -> void:
	for kind: String in Neon.KINDS:
		var s: Vector3 = Neon.size(kind)
		var from := 0.0 if kind == "neon_blade" else -s.x * 0.5   # (a blade is measured out from its wall)
		var to := s.z if kind == "neon_blade" else s.x * 0.5
		for look in Neon.looks(kind).size():
			for g: Array in Neon.glow(kind, look):
				var r: Rect2 = g[0]
				check(r.position.x >= from - 0.02 and r.end.x <= to + 0.02 and r.position.y >= -0.02 and r.end.y <= s.y + 0.02 and g[2] > 0.0 and g[2] <= 1.0,
						"what %s %d sheds is inside it (%s of %s)" % [kind, look, r, s])
	var m := MapData.load_file("res://maps/last_call.json")
	var all := WetStreet.glowing(m["pieces"])
	check(all.size() > 40, "Last Call has plenty to mirror (%d)" % all.size())
	var world := Node3D.new()
	root.add_child(world)
	for p: Dictionary in m["pieces"]:
		if p.get("kind") == "wet_street":
			var f: Node3D = HollowBuildings.make("wet_street", int(p.get("look", 0)))
			f.position = MapData.vec(p["pos"])
			f.rotation = MapData.rot_rad(p)
			f.scale = MapData.vec(p["size"])
			world.add_child(f)
	await process_frame
	for low in [false, true]:
		WetStreet.light_up(world, m["pieces"], low)
		var films := get_nodes_in_group("wet_street")
		var most: int = WetStreet.MOST / 2 if low else WetStreet.MOST
		var counts := films.map(func(n): return int(n.material_override.get_shader_parameter("glows")))
		check(films.size() >= 5 and counts.min() >= 4 and counts.max() <= most, "%s: every stretch of it mirrors something, never more than %d (%s)" % ["Low" if low else "High", most, counts])
	var mats := {}
	for f: Node in get_nodes_in_group("wet_street"):
		mats[f.material_override] = true
	check(mats.size() == get_nodes_in_group("wet_street").size(), "each stretch has a material of its own")
	world.free()


# The drops know where the roofs are, whatever the player does to the graphics setting.
func _drops() -> void:
	var g: Node = Graphics.new()
	root.add_child(g)
	await process_frame
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RF))
	g.set_weather("rain")
	g.set_roofs(tex, 36.0)
	for q in [0, 1, 2]:
		g.apply(q)
		g.set_weather("rain")
		check(g._fall_mat.get_shader_parameter("roofs") == tex and g._fall_mat.get_shader_parameter("roofs_half") == 36.0, "setting %d: the rain stops at the roofs" % q)
	g.set_roofs(null, 0.0)
	check(g._fall_mat.get_shader_parameter("roofs_half") == 0.0, "the next map starts without them")
	g.queue_free()


# Nothing that stands on a map uses instance uniforms, the engine's particles or the global dice (they shift or mix up the maps).
func _rules() -> void:
	var dice := RegEx.create_from_string("(?<![.\\w])(randf|randi|randf_range|randi_range|randomize|seed)\\(")
	for file: String in ["neon_signs", "neon_shapes", "neon_shaders", "winter_pieces", "winter_props", "winter_shapes", "winter_shaders", "wet_street", "snow_caps", "tree_lights", "snowed_look", "log_lodge", "log_lodge_inside"]:
		var code := ""
		for line: String in FileAccess.get_file_as_string("res://scripts/%s.gd" % file).split("\n"):
			code += line.get_slice("# ", 0) + "\n"
		check(code.length() > 500 and not "instance uniform" in code and not "Particles3D" in code and dice.search(code) == null, "%s.gd keeps to the rules for things on a map" % file)


# A pond's ice: round, solid where it is drawn and nowhere else, slippery as ever; a square sheet is what it was.
func _oval_ice() -> void:
	var ask := {"name": "x", "size": 20.0, "pieces": [{"type": "ice", "pos": [0, 0, 0], "size": [20, 0.06, 12], "oval": true}, {"type": "ice", "pos": [0, 0, 0], "size": [4, 0.06, 4]},
			{"type": "ice", "pos": [0, 0, 0], "size": [4, 0.06, 4], "oval": "yes"}, {"type": "water", "pos": [0, 0, 0], "size": [4, 0.06, 4], "oval": true}]}
	var got: Array = MapData.clean(ask)["pieces"]
	check(got[0].get("oval", false) == true and not got[1].has("oval") and not got[2].has("oval") and not got[3].has("oval"), "only ice keeps a true oval key")
	var main_script: GDScript = load("res://scripts/main.gd")
	var body: StaticBody3D = main_script.make_ice(got[0])
	check(body.is_in_group("ice"), "oval ice is slippery")
	# (in slices, none with too many corners for things to stand on: Dec 26)
	var slices := body.find_children("*", "CollisionShape3D", false, false)
	var most := 0
	for cs: CollisionShape3D in slices:
		most = maxi(most, (cs.shape as ConvexPolygonShape3D).points.size() if cs.shape is ConvexPolygonShape3D else 999)
	check(slices.size() > 1 and most <= 2 * preload("res://scripts/ground_outline.gd").MOST_SIDES, "oval ice has a solid of its own, in %d slices of at most %d corners" % [slices.size(), most])
	if not slices.is_empty() and most < 999:
		var box := AABB((slices[0].shape as ConvexPolygonShape3D).points[0], Vector3.ZERO)
		var out := 0.0
		for cs: CollisionShape3D in slices:
			for v in (cs.shape as ConvexPolygonShape3D).points:
				box = box.expand(v)
				out = maxf(out, Vector2(v.x / 10.0, v.z / 6.0).length() - 1.0)
		check(box.size.is_equal_approx(Vector3(20, 0.06, 12)) and out < 0.001, "its solid is the oval asked for (%s)" % box.size)
		var mi: MeshInstance3D = body.find_children("*", "MeshInstance3D", false, false)[0]
		var drawn := mi.transform * mi.mesh.get_aabb()
		check((drawn.size - box.size).length() < 0.02, "it is drawn as big as it is solid (%s)" % drawn.size)
	body.free()
	var square: StaticBody3D = main_script.make_ice(got[1])
	check((square.get_child(0) as CollisionShape3D).shape is BoxShape3D, "a square sheet still has a box")
	square.free()


# Ted, Dec 23: finished maps have every structure and effect locked, so nobody drags one along by accident in Creative. The props stay loose.
func _locks() -> void:
	for file: String in ["snowed_in", "last_call"]:
		var loose := 0
		var held := 0
		for p: Dictionary in MapData.load_file("res://maps/%s.json" % file).get("pieces", []):
			if p["type"] == "prop":
				held += 1 if p.get("locked", false) else 0
			else:
				loose += 0 if p.get("locked", false) else 1
		check(loose == 0 and held == 0, "%s: all locked but the props (%d loose, %d props held)" % [file, loose, held])
