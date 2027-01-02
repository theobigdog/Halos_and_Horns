# The model catalog (KayKit props and structures), structures in a map, and the three bouncy pads.
#   godot --headless -s res://tests/test_models.gd
extends SceneTree

const Models = preload("res://scripts/models.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const Ladders = preload("res://scripts/ladders.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const MapData = preload("res://scripts/map_data.gd")
const Bouncy = preload("res://scripts/bouncy.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Blessings = preload("res://scripts/blessings.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261119)
	# (the stock wardrobe's counts below: on the Sara set's owner's machine it would list one more of everything;
	# tests/test_sara.gd checks the set itself)
	load("res://scripts/sara/sara_set.gd").force_owned = false
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# fine_kit.gd cuts fine_shaders.gd's one long shader down to the substance asked for. A material that borrows another one's draws nothing but its
# vertex colors, and nothing says so: every rectangle rug was plain white from v0.20.1 to v0.20.2, and beds, books and bananas had lost their grain.
func _draws_itself(m: Material) -> bool:
	if not m is ShaderMaterial or m.shader == null or not "uniform vec4 dye" in m.shader.code:
		return true   # (another kit's)
	var mode := int(m.get_shader_parameter("mode"))
	return ("mode == %d)" % mode) in m.shader.code or ("mode == %d " % mode) in m.shader.code


func frames(n: int) -> void:
	for i in n:
		await physics_frame


const PROP_TRIANGLES := 14000
# Structures, walk-in buildings, trees and ground blocks (Nov 27 audit: a tree grove was 74,000). The biggest now
# is the oak, about 35,000, nearly all of it leaves.
const STRUCTURE_TRIANGLES := 40000
# (Ted, Nov 30: "Raise it to 50,000", for the chapel and the Den; Dec 8, with the door detail: "If you think it could
# go higher, to make things easier, that's fine. Many places still need tweaks". Every walk-in building: a map has a
# few of them, where it has hundreds of trees, gates and ordinary structures, which keep the 40,000.)
const SHOWPIECE_TRIANGLES := 60000
const SHOWPIECES := ["building tavern", "building log_lodge", "building computer_shop", "building pawn_shop", "building forge", "building laundromat", "building crooked_crypt", "building cloister", "building lighthouse", "building darkhouse", "building halo_cafe", "building butcher_shop", "building cottage", "building townhouse", "building shop", "building music", "building bakery",
		"building classroom", "building demon_school", "building demon_store", "building barn", "building chapel",
		"building den", "building ruin",
		"building carousel",   # (Ted, Dec 15: 60k for the carousel)
		"building lf_barn",   # (a whole map from the inside: 56 x 48 m, its trusses, forty windows)
		"building beach_bar", "building resort_hotel",   # (its lobby, its terrace and the stairs up to it are walked)
		"building picker_shack"]
# The bakery is two whole rooms, a shop and a working kitchen fitted out as its owner asked (Dec 7): its own allowance.
# (Dec 23: 72,000 to 77,000 for the two sewn aprons on its peg rail, the same as the apron props; it stood at 71,979)
const BAKERY_TRIANGLES := 77000
const ModelSmooth = preload("res://scripts/model_smooth.gd")


# Triangles drawn for this node and everything under it (MultiMeshes count every copy). Spheres and rings
# still at Godot's default detail are noted in `defaults`.
func triangles(n: Node, defaults: Array, label: String) -> int:
	var total := 0
	# (perf.gd split_inside: a mesh that is all inside is drawn as "<name>Inside", its own node stays, hidden: not counted twice)
	var twin: bool = n is MeshInstance3D and not (n as MeshInstance3D).visible and n.get_parent() != null and n.get_parent().has_node(str(n.name) + "Inside")
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and not twin:
		var m: Mesh = (n as MeshInstance3D).mesh
		total += m.get_faces().size() / 3
		if (m is SphereMesh and (m as SphereMesh).radial_segments >= 64) or (m is TorusMesh and (m as TorusMesh).rings >= 64):
			defaults.append(label)
		# (cylinders and capsules too: 64 sides and 4 or 8 rings unless told otherwise; fine for something a metre
		# across, hundreds of wasted triangles each on a lamp, a spike or a button)
		if (m is CapsuleMesh and (m as CapsuleMesh).radial_segments >= 64) 				or (m is CylinderMesh and (m as CylinderMesh).radial_segments >= 64 and maxf((m as CylinderMesh).top_radius, (m as CylinderMesh).bottom_radius) < 0.6):
			defaults.append(label)
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		if mm.mesh != null:
			total += mm.mesh.get_faces().size() / 3 * mm.instance_count
	for c in n.get_children():
		total += triangles(c, defaults, label)
	return total


# What is wrong with one built lantern (empty = nothing): over `budget` triangles, no flame spot, no frame or
# glass, or glass reaching outside its frame.
func _lantern_faults(n: Node3D, label: String, budget: int, defaults: Array) -> Array:
	var out := []
	var tris := triangles(n, defaults, label)
	if tris > budget:
		out.append("%s: %d triangles" % [label, tris])
	var spots := 0
	for c in [n] + n.find_children("*", "Node3D", true, false):
		if c.has_meta("flame_spots"):
			spots += (c.get_meta("flame_spots") as Array).size()
	if spots == 0:
		out.append("%s: no flame spot" % label)
	var frame: MeshInstance3D = n.find_child("LanternFrame", true, false)
	var glass: MeshInstance3D = n.find_child("LanternGlass", true, false)
	if frame == null or glass == null or frame.mesh == null or glass.mesh == null:
		out.append("%s: no frame or glass" % label)
	elif not frame.mesh.get_aabb().grow(0.001).encloses(glass.mesh.get_aabb()):
		out.append("%s: glass outside its frame" % label)
	return out


# [length of open edges, bounding box, surface area] of a mesh, its corners welded: a seam torn open shows up as
# more open edge, a puffed-up or collapsed face as a different box or area.
func mesh_shape(mesh: ArrayMesh) -> Array:
	var open_len := 0.0
	var box := AABB()
	var first := true
	var area := 0.0
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		var n: int = idx.size() if idx != null else v.size()
		var weld := {}
		var gid := PackedInt32Array()
		gid.resize(v.size())
		for i in v.size():
			var key := Vector3i((v[i] * 20000.0).round())
			if not weld.has(key):
				weld[key] = weld.size()
			gid[i] = weld[key]
			box = AABB(v[i], Vector3.ZERO) if first else box.expand(v[i])
			first = false
		var edges := {}
		for t in n / 3:
			var c := [idx[t * 3] if idx != null else t * 3, idx[t * 3 + 1] if idx != null else t * 3 + 1, idx[t * 3 + 2] if idx != null else t * 3 + 2]
			area += (v[c[1]] - v[c[0]]).cross(v[c[2]] - v[c[0]]).length() * 0.5
			for k in 3:
				var a: int = gid[c[k]]
				var b: int = gid[c[(k + 1) % 3]]
				if a == b:
					continue
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not edges.has(key):
					edges[key] = [0, v[c[k]].distance_to(v[c[(k + 1) % 3]])]
				edges[key][0] += 1
		for key in edges:
			if edges[key][0] == 1:
				open_len += edges[key][1]
	return [open_len, box, area]


func mesh_box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if mi.get_parent().has_meta("extra") or (mi.get_parent().get_parent() != null and mi.get_parent().get_parent().has_meta("extra")):
			continue   # (add-ons like a traffic light's street signs)
		var b: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func space_ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	return main.get_world_3d().direct_space_state.intersect_ray(q)


func ray_hits(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	return not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func bounce_peak(pad: Vector3) -> float:
	var player = main.player
	player.global_position = pad + Vector3(0, 0.1, -2.0)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.pivot.rotation = Vector3.ZERO
	await frames(10)
	player.test_input = {"dir": Vector2(0, 1)}
	var peak := 0.0
	for k in 150:
		await frames(1)
		peak = maxf(peak, player.global_position.y - pad.y)
		if peak > 1.0:
			player.test_input = {}
	player.test_input = {}
	return peak


func _run() -> void:
	await frames(5)

	# ---- The catalog ----
	var props := Models.ids("prop")
	var structures := Models.ids("structure")
	check(props.size() > 200 and structures.size() > 200, "the catalog has lots of props (%d) and structures (%d)" % [props.size(), structures.size()])
	var broken := []
	var off_centre := []
	var undrawn := []
	for id in Models.ids():
		var n := Models.instance(id)
		root.add_child(n)
		if n.find_children("*", "MeshInstance3D", true, false).any(func(m: MeshInstance3D) -> bool: return not _draws_itself(m.material_override)):
			undrawn.append(id)
		var b := mesh_box(n)
		if n.find_children("*", "MeshInstance3D", true, false).is_empty():
			broken.append(id)
		elif absf(b.position.y) > 0.05 or absf(b.get_center().x) > 0.05 or absf(b.get_center().z) > 0.05 and id != "yard/privacy_gate_open":   # (its posts are; the leaf stands out behind)
			off_centre.append(id)
		n.free()
	check(broken.is_empty(), "every model loads and has something to see %s" % [broken.slice(0, 5)])
	var made_of := 0   # (the same for every substance of the files built on fine_kit.gd: buildings and props use them too)
	for f: String in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd") or not "res://scripts/fine_kit.gd" in FileAccess.get_file_as_string("res://scripts/" + f):
			continue
		var s: GDScript = load("res://scripts/" + f)
		var own = s.get_script_constant_map().get("MODES")
		if own is Dictionary and s.get_script_method_list().any(func(d: Dictionary) -> bool: return d["name"] == "material"):
			for b in own:
				made_of += 1
				if not _draws_itself(s.material(b)):
					undrawn.append("%s %s" % [f, b])
	for b in load("res://scripts/fine_kit.gd").MODES:
		if not _draws_itself(load("res://scripts/fine_kit.gd").material(b)):
			undrawn.append(b)
	for e in load("res://scripts/finish2_b16.gd").EDGES:
		if not _draws_itself(load("res://scripts/finish2_b16.gd").edge_material(e)):
			undrawn.append("edging " + e)
	if not _draws_itself(load("res://scripts/tool_props.gd").material("x_label")):
		undrawn.append("a tool's label")
	check(undrawn.is_empty() and made_of > 50, "every surface is drawn by a shader that has its substance in it (%d of the finished pieces' own) %s" % [made_of, undrawn.slice(0, 8)])
	# the medieval flags: every cloth of them swings in the wind, all of one flag together (they stood still from Dec 24 to 26, and nothing said so)
	var still_on := []   # (what is laid over a cloth has to swing with it: snow and the line round it once hung where the cloth wasn't)
	for colour: String in ["blue", "green", "red", "yellow"]:
		var fl := PropLib.make_visual("medieval/flag_" + colour)
		var cloths := fl.find_children("Cloth*", "MeshInstance3D", true, false)
		var times := {}
		var swings := 0
		for c: MeshInstance3D in cloths:
			var m := c.material_override as ShaderMaterial
			var body := m.shader.code.get_slice("void vertex() {", 1).get_slice("\n}", 0)
			if m.shader.code.count("void vertex()") == 1 and "fly(" in body and "TIME" in m.shader.code and "VERTEX.x += o;" in body:
				swings += 1
			times[m.get_shader_parameter("ph")] = true
			var line := c.get_meta("outline", null) as ShaderMaterial
			if c.material_overlay != null or line == null or not "o = fly(p);" in line.shader.code or line.get_shader_parameter("ph") != m.get_shader_parameter("ph") \
					or line.get_shader_parameter("color") != load("res://scripts/player.gd").OUTLINE_COLOR:
				still_on.append("%s %s" % [colour, c.name])
		check(cloths.size() == 4 and swings == 4 and times.size() == 1 and not times.has(null), "the %s flag's cloth, lace, stitching and cord all swing in the wind, together (%d of %d)" % [colour, swings, cloths.size()])
		fl.free()
	check(still_on.is_empty(), "nothing hangs still over a flag's swinging cloth, and the line round it swings along %s" % [still_on])
	check(off_centre.is_empty(), "every model stands on the ground, centred %s" % [off_centre.slice(0, 5)])
	check(PropLib.TYPES.has("halloween/coffin") and PropLib.TYPES.has("barrel"), "model props join the classic ones in the prop list")
	var gs: Dictionary = PropLib.TYPES["halloween/gravestone"]
	var coin: Dictionary = PropLib.TYPES["dungeon/coin"]
	check(coin["hp"] < gs["hp"] and coin["speed"] > gs["speed"] and coin["mass"] < gs["mass"],
		"small model props are fragile and quick, bigger ones tanky (coin %d hp, gravestone %d hp)" % [coin["hp"], gs["hp"]])
	# the town buildings' front doors (Ted, Dec 3): the old door and knob cut out, a hand-built door in every style,
	# at true size on a stretched building too (Sara's F), and the shops' door cards and window lettering
	var TF = Models.TownFronts
	var doors := []
	for b in ["A", "B", "C", "D", "E", "F", "G", "H"]:
		var bid := "city/building_%s_withoutBase" % b
		var styles: Array = Models.styles(bid)
		for si in styles.size():
			for stretch in ([Vector3.ONE, Vector3(2.08, 1.28, 1.93)] if si == 0 else [Vector3.ONE]):
				Models.set_style({"style": si})
				var town: Node3D = Models.make_structure(bid, stretch)
				Models.set_style({})
				var fr := town.find_children("Fronts", "Node3D", true, false)
				var parts := 0
				var tall := 0.0
				for f: Node3D in fr:
					for m in f.find_children("Door_*", "MeshInstance3D", true, false):
						parts += 1
						var mi: MeshInstance3D = m
						tall = maxf(tall, (mi.global_transform * mi.get_aabb()).size.y)
				if fr.size() != 1 or parts < 2 or tall < 1.7 * stretch.y or tall > 2.6 * stretch.y:   # (a stretched doorway is taller)
					doors.append("%s %s x%s: %d fronts, %d parts, %.2f m" % [b, styles[si], stretch, fr.size(), parts, tall])
				town.free()
	check(doors.is_empty(), "every town building has one hand-built front door in every style, true size when stretched (%s)" % ", ".join(doors))
	check(TF.styles("city/building_A_withoutBase")[0] == "Glass shop door" and TF.styles("city/building_B_withoutBase")[0] == "Panelled door"
		and TF.styles("city/building_A").is_empty(), "shops default to glass doors, houses to panelled; only the town set has door styles")
	# Sara, Dec 8: wider front doors, a boarded-up style (the old plank door keeps its place), some windows broken,
	# some lit at night (town_windows.gd)
	var tw_bad := []
	for b in ["A", "B", "C", "D", "E", "F", "G", "H"]:
		var bid := "city/building_%s_withoutBase" % b
		Models.set_style({"broken": true, "lit": true, "pos": [1.0, 0.0, 2.0]})
		var town: Node3D = Models.make_structure(bid)
		Models.set_style({})
		var keys: Array = Models._knobs.keys().filter(func(k): return str(k).begins_with(bid))
		if keys.is_empty():
			tw_bad.append("%s: no knob record" % b)
		else:
			var d: Dictionary = Models._knobs[keys[0]][0]
			var wide := (d["door"] as AABB).size.x * 4.5
			if wide < 0.94 or wide > 1.06 or (d["windows"] as Array).size() < 3:
				tw_bad.append("%s: door %.2f m, %d windows" % [b, wide, (d["windows"] as Array).size()])
		if town.find_children("Broken", "MeshInstance3D", true, false).size() != 1 or town.find_children("Lit", "MeshInstance3D", true, false).size() != 1:
			tw_bad.append("%s: no broken or lit windows" % b)
		town.free()
	check(tw_bad.is_empty() and TF.HOUSE_STYLES[3] == "Plank door" and TF.HOUSE_STYLES[4] == "Boarded-up door"
		and TF.SHOP_STYLES[3] == "Plank door" and TF.SHOP_STYLES[4] == "Boarded-up door",
		"town doors are wider, Boarded-up door is a new style, and buildings can have broken and lit windows %s" % str(tw_bad))
	var tw_clean: Dictionary = MapData.clean({"pieces": [{"type": "model", "model": "city/building_B_withoutBase", "pos": [0, 0, 0], "broken": true, "lit": true}]})
	check(tw_clean["pieces"][0].get("broken", false) == true and tw_clean["pieces"][0].get("lit", false) == true,
		"a saved map keeps a town building's broken and lit windows")
	var signs := []
	for b in TF.SHOPS:
		var bid := "city/building_%s_withoutBase" % b
		var town: Node3D = Models.make_structure(bid)
		var got := town.find_children("Lettering*", "MeshInstance3D", true, false).size()
		town.free()
		Models.set_style({"sign": "", "hours": 0})
		var bare: Node3D = Models.make_structure(bid)
		Models.set_style({})
		var none := bare.find_children("Lettering*", "MeshInstance3D", true, false).size()
		var card := bare.find_children("Door_card", "MeshInstance3D", true, false).size()
		bare.free()
		if got != TF.SIGN_SPOTS[b].size() or none != 0 or card != 0:
			signs.append("%s: %d lettering, %d with no words, %d cards with no card" % [b, got, none, card])
	check(signs.is_empty(), "the shops letter their windows by default and leave them bare when asked (%s)" % ", ".join(signs))
	var cleaned: Array = MapData.clean({"pieces": [{"type": "model", "model": "city/building_E_withoutBase", "pos": [0, 0, 0],
		"hours": 99, "sign": "Big Bargain Barn Outlet Store {x}", "letters": 2}, {"type": "model", "model": "city/building_B_withoutBase",
		"pos": [0, 0, 0], "sign": "nope"}]})["pieces"]
	check(cleaned[0].get("hours") == TF.HOURS.size() - 1 and str(cleaned[0].get("sign")).length() <= TF.SIGN_MAX
		and not "{" in str(cleaned[0].get("sign")) and cleaned[0].get("letters") == 2 and not cleaned[1].has("sign"),
		"a map's shop card, words and lettering are cleaned (and a house can't have them)")
	var sn: Array = PropLib.scatter_names()
	var groups: Array = PropLib.scatter_groups().map(func(g): return g[0])
	check(sn.size() > 200 and sn.has("barrel") and sn.has("halloween/coffin") and sn.has("weapon_lance") and groups.size() >= 8,
		"random scatter draws from every prop (%d props, %d groups: %s)" % [sn.size(), groups.size(), ", ".join(groups)])
	check(sn.all(func(t): return not ("@" in t or "!" in t or "#" in t) and PropLib.in_palette(t)), "only plain palette props scatter")
	var r1 := RandomNumberGenerator.new()
	r1.seed = 77
	var picks := {}
	for i in 400:
		picks[PropLib.category(PropLib.scatter_pick(r1))] = true
	PropLib.scaled("barrel", 1.5)
	PropLib.with_fixed("barrel", true)
	PropLib._scatter = []   # (as if a map had registered its copies first)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 77
	var r3 := RandomNumberGenerator.new()
	r3.seed = 77
	var same := true
	for i in 50:
		same = same and PropLib.scatter_pick(r2) == PropLib.scatter_pick(r3)
	check(picks.size() == groups.size() and PropLib.scatter_names() == sn and same,
		"400 picks reach all %d groups; the list is the same after a map's copies are registered" % groups.size())

	# ---- Maps: structures go in, junk doesn't ----
	var raw := {"name": "Model test", "size": 28, "ceiling": 60, "pieces": [
		{"type": "model", "model": "restaurant/wall_doorway", "pos": [0, 0, -10]},
		{"type": "model", "model": "dungeon/wall", "pos": [8, 0, -10]},
		{"type": "model", "model": "dungeon/stairs", "pos": [-12, 0, -10], "size": [1, 1, 1]},
		{"type": "model", "model": "halloween/crypt", "pos": [-14, 0, 12], "size": [50, 0, 1]},
		{"type": "model", "model": "nope/not_real", "pos": [0, 0, 0]},
		{"type": "prop", "prop": "halloween/coffin", "pos": [4, 0, 4]},
		{"type": "bouncy", "pos": [-6, 0, 18]},
		{"type": "bouncy_super", "pos": [6, 0, 18]},
		{"type": "angel_spawn", "pos": [0, 0.1, -20]}, {"type": "demon_spawn", "pos": [0, 0.1, 0]},
	]}
	var map: Dictionary = MapData.clean(raw)
	var models: Array = map["pieces"].filter(func(p): return p["type"] == "model")
	check(models.size() == 4, "a map keeps real structures and drops unknown ones (%d kept)" % models.size())
	var crypt = models.filter(func(p): return p["model"] == "halloween/crypt")[0]
	check(crypt["size"] == [10.0, 0.1, 1.0], "...and a structure's scale is kept sensible (%s)" % [crypt["size"]])
	check(map["pieces"].any(func(p): return p["type"] == "bouncy_super"), "super-bouncy pads are a map piece")
	check(MapData.clean(MapData.from_text(MapData.to_text(map))) == map, "a map with structures saves and loads unchanged")

	# Time of day, lights, grime, round music
	var night := MapData.clean({"time": "night", "pieces": [{"type": "light", "pos": [0, 3, 0], "range": 999, "color": "#00ff00"}]})
	var lamp_p: Dictionary = night["pieces"].filter(func(q): return q["type"] == "light")[0]
	check(night["time"] == "night" and MapData.clean({"time": "noon"})["time"] == "day", "maps can be day, dusk or night (anything else is day)")
	check(lamp_p["range"] == 40.0 and lamp_p["color"] == "#00ff00", "a placed light keeps its colour, with its reach capped (%s)" % lamp_p["range"])
	main.load_map(night)
	await frames(2)
	check(main.graphics.time_of_day == "night" and main.graphics.sun.light_energy < 0.5, "a night map darkens the sky and sun")
	check(main.world_root.find_children("*", "OmniLight3D", true, false).size() >= 1, "...and its placed lights shine")
	check(main.world_root.find_children("*", "MeshInstance3D", true, false).filter(func(mi): return mi.get_parent() != null and mi.get_parent().get_child(0) is OmniLight3D).is_empty(),
		"...with no bulb showing outside Creative")
	var spot: Dictionary = MapData.clean({"pieces": [{"type": "light", "pos": [0, 3, 0], "spot": true, "angle": 200}]})["pieces"].filter(func(q): return q["type"] == "light")[0]
	check(spot.get("spot", false) and spot["angle"] == 85.0 and main.make_lamp(spot, Vector3.ZERO, false).get_child(0) is SpotLight3D, "lights can be spotlights (cone capped at %s degrees)" % spot["angle"])
	# Weather and the day cycle
	var wet := MapData.clean({"weather": "rain", "cycle": 10})
	check(wet["weather"] == "rain" and wet["cycle"] == 10 and MapData.clean({"weather": "hail", "cycle": 7})["weather"] == "sunny_cloudy", "maps have weather and a day cycle (junk falls back to the default)")
	main.load_map(MapData.clean({"weather": "snow", "pieces": []}))
	await frames(2)
	check(main.graphics.weather == "snow" and main.graphics._fall != null, "a snowy map has snow falling")
	main.load_map(MapData.clean({"weather": "clear", "cycle": 5, "pieces": []}))
	await frames(2)
	check(main.graphics._fall == null and main.graphics.day_cycle == 5.0, "...a clear one doesn't, and the day cycle runs")
	# a palm's coconuts are real loose props in a game (Sara, Nov 28: they fall when something hits them)
	main.load_map(MapData.clean({"pieces": [{"type": "building", "kind": "palm", "pos": [10, 0, 10], "rot": [0, 90, 0]}]}))
	await frames(2)
	var n42_nuts: Array = main.PLACED_PROPS.filter(func(pp): return pp[0] == "fruit_coconut_green")
	var n42_world_palm: Array = main.world_root.find_children("Tree", "Node3D", true, false)
	check(n42_nuts.size() == 4 and n42_nuts.all(func(pp): return pp[1].y > 4.0 and Vector2(pp[1].x - 10.0, pp[1].z - 10.0).length() < 1.8)
			and n42_world_palm.size() == 1 and not (n42_world_palm[0] as Node).has_node("Coconuts"),
			"in a game a palm's coconuts are four loose props hung under its crown (%d)" % n42_nuts.size())
	main.load_map(MapData.clean({"weather": "clear", "cycle": 5, "pieces": []}))
	await frames(2)
	# Looks, the end crosswalk, cars and traffic lights
	var mossy := Models.instance("dungeon/wall", Vector3.ONE, 2)
	var mm: MeshInstance3D = mossy.find_children("*", "MeshInstance3D", true, false)[0]
	check(int((mm.material_overlay as ShaderMaterial).get_shader_parameter("look")) == 2 and MapData.clean({"pieces": [{"type": "model", "model": "dungeon/wall", "pos": [0, 0, 0], "look": 99}]})["pieces"][0]["look"] == MapData.LOOKS - 1,
		"structures can have a look (mossy, charred...), kept in range")
	# (Dec 24: Clean kept a piece's own moss and cracks, Icy showed no ice, blood on green was black: look_layer.gd)
	var ll: GDScript = load("res://scripts/look_layer.gd")
	var as_is := Models.instance("dungeon/wall")
	var scrubbed := Models.instance("dungeon/wall", Vector3.ONE, 1)
	var own_plain: ShaderMaterial = (as_is.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override
	var own_clean: ShaderMaterial = (scrubbed.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override
	var own_mossy: ShaderMaterial = mm.material_override
	check(own_clean != own_plain and own_clean.shader == own_plain.shader and float(own_clean.get_shader_parameter("cond")) == ll.CLEAN_COND
			and ll.lays(own_mossy) and not ll.lays(own_plain) and own_plain.get_shader_parameter("cond") in [null, 0.0],
			"Clean turns off the dirt a wall's own shader draws, Mossy grows in its joints, and a plain wall keeps the shared material")
	Models.tint(mossy, Color(0.8, 0.2, 0.2), 2)
	check((mm.material_override as ShaderMaterial).get_shader_parameter("lk_tint") == Color(0.8, 0.2, 0.2) and int((mm.material_overlay as ShaderMaterial).get_shader_parameter("look")) == 2,
			"a mossy wall that is given a color keeps its moss, and the color goes under it")
	as_is.free()
	scrubbed.free()
	var bins := []
	for lk in [0, 1, 6]:
		bins.append(Models.instance("city/dumpster", Vector3.ONE, lk).find_children("*", "MeshInstance3D", true, false)[0])
	var cond_of := func(i: int) -> float: return float(ll._num((bins[i] as MeshInstance3D).material_override, "cond"))
	check(cond_of.call(0) == 0.0 and cond_of.call(1) == ll.CLEAN_COND and "cond < -0.3" in ((bins[1] as MeshInstance3D).material_override as ShaderMaterial).shader.code
			and (bins[2].material_overlay as ShaderMaterial).shader == ll.layer_shader() and "blend_mix" in ll.LAYER_SHADER,
			"a clean dumpster has no rust, and an icy one has frost laid over its paint, not a tint")
	for b: Node in bins:
		var top := b
		while top.get_parent() != null:
			top = top.get_parent()
		top.free()
	_dumpster()
	check(not "instance uniform" in ll.LAYER_SHADER and not "TIME" in ll.LAYER_SHADER, "what a look lays on is the same for everybody, every time")
	mossy.free()
	var cross := Models.instance("city/road_crossing_end")
	check(Models.has("city/road_crossing_end") and (cross.get_child_count() > 6 or load("res://scripts/refined_models.gd").has("city/road_crossing_end")), "there's a road with the crosswalk at one end (rebuilt roads paint their own: Dec 6)")
	cross.free()
	# ...and one in plain asphalt with no other lines, the same size as all the other street pieces (Dec 23)
	const PLAIN_X := "city/road_crossing_plain"
	var streets: Array = load("res://scripts/refined_city.gd").PIECES.keys()
	check(PLAIN_X in streets and streets.all(func(s): return Models.entry(s)["size"] == Models.entry(PLAIN_X)["size"] and Models.entry(s)["offset"] == Models.entry(PLAIN_X)["offset"]),
			"there's a crosswalk on plain asphalt, the size of the %d other street pieces" % (streets.size() - 1))
	# ...as flat as the straight road's asphalt, out to all four edges: no curbs, drawn or solid (Dec 24)
	var x_solid := Models.faces(PLAIN_X)
	var st_solid := Models.faces("city/road_straight")
	var asphalt_y := Models._height_at(st_solid, Vector2(0.0, 0.7))
	var edge_spots: Array = [Vector2(4.12, 0.7), Vector2(4.3, 0.7), Vector2(4.49, 0.7), Vector2(-4.12, 0.7), Vector2(-4.3, 0.7), Vector2(-4.49, 0.7)]
	check(edge_spots.all(func(at): return Models._height_at(st_solid, at) > asphalt_y + 0.05)
			and edge_spots.all(func(at): return is_equal_approx(Models._height_at(x_solid, at), asphalt_y))
			and Array(x_solid).all(func(v): return v.y < asphalt_y + 0.001),
			"...as flat as a straight road's asphalt where that one has its curbs: nothing to trip over")
	var x_drawn: AABB = load("res://scripts/refined_city.gd")._road_mesh(7, false).get_aabb()
	check(x_drawn.position.is_equal_approx(Vector3(-4.5, 0.0, -4.5)) and x_drawn.size.is_equal_approx(Vector3(9.0, 0.315, 9.0)),
			"...and it's drawn without them, the whole tile wide (%s)" % x_drawn.size)
	var plain_map := MapData.clean({"pieces": [{"type": "model", "model": PLAIN_X, "pos": [9, 0, 18], "rot": [0, 90, 0]}]})
	check(plain_map["pieces"].any(func(q): return q.get("model", "") == PLAIN_X and is_equal_approx(q.get("rot", [0, 0, 0])[1], 90.0)), "...and a map keeps it")
	check(plain_map["pieces"].all(func(q): return not q.has("style")), "...with no word about curbs: a map made before there was a choice stays flat")
	# ...and with curbs for whoever wants them: a style of the piece, the straight road's own curbs, drawn and solid. The
	# one with its stripes at the end comes both ways too, and lines up with every street piece it can meet (Dec 24)
	const PLAIN_END := "city/road_crossing_plain_end"
	var ref_models = load("res://scripts/refined_models.gd")
	var straight_drawn: AABB = load("res://scripts/refined_city.gd")._road_mesh(0).get_aabb()
	for xid: String in [PLAIN_X, PLAIN_END]:
		check(Models.styles(xid) == ["No curbs", "Curbs on both sides"], "%s comes without curbs or with them" % xid)
		var kept := MapData.clean({"pieces": [{"type": "model", "model": xid, "pos": [9, 0, 18], "style": 1}, {"type": "model", "model": xid, "pos": [18, 0, 18]}]})
		check(kept["pieces"].filter(func(q): return int(q.get("style", 0)) == 1).size() == 1, "...and a map keeps which")
		var flat := Models.faces(xid)
		var flat_shape := Models._shape(xid, Vector3.ONE)
		check(Array(flat).all(func(v): return v.y < asphalt_y + 0.001) and is_equal_approx(Models._height_at(flat, Vector2(4.49, 4.4)), asphalt_y), "...flat as it comes")
		Models.set_style({"style": 1})
		var curbed := Models.faces(xid)
		var curbed_shape := Models._shape(xid, Vector3.ONE)
		var node := Models.instance(xid)
		Models.set_style({})
		check(ref_models.style == 0 and curbed == st_solid and curbed != flat and Models.faces(xid) == flat, "...with curbs its solid is the straight road's, and the flat one is still flat")
		check(curbed_shape != flat_shape and Models._shape(xid, Vector3.ONE) == flat_shape, "...each keeping its own shape")
		var drawn := AABB()
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			drawn = mi.get_aabb() if drawn.size == Vector3.ZERO else drawn.merge(mi.get_aabb())
		check(drawn.position.is_equal_approx(straight_drawn.position) and drawn.size.is_equal_approx(straight_drawn.size), "...drawn that way, the straight road's size (%s)" % drawn.size)
		node.free()
	check(Models.styles("city/road_straight").is_empty() and Models.styles("city/road_crossing_end").is_empty(), "the other street pieces have no such choice: they always had curbs")
	# side by side, the ends of every two pieces meet at one height all the way across: no step, no gap, no curb cut off
	for ends: Array in [["city/road_straight", 1], ["city/road_crossing_end", 1], [PLAIN_X, 1], [PLAIN_X, 0]]:
		Models.set_style({"style": ends[1]})
		var other := Models.faces(ends[0])
		var mine := Models.faces(PLAIN_END)
		Models.set_style({})
		var worst := 0.0
		for side: float in [-1.0, 1.0]:
			for i in 45:
				var x := -4.4 + 0.2 * float(i)
				worst = maxf(worst, absf(Models._height_at(mine, Vector2(x, 4.499 * side)) - Models._height_at(other, Vector2(x, -4.499 * side))))
		check(worst < 0.001, "the one with its stripes at the end meets %s%s without a step at either end (%.4f)" % [ends[0], " with curbs" if ends[1] == 1 else "", worst])
	var car := Models.car_lights("city/car_sedan")
	check(car.find_children("*", "SpotLight3D", true, false).size() == 2, "cars can have their lights on (a beam from each headlamp)")
	car.free()
	# Ice: slippery, and you can fall
	var iced: Node3D = main.make_ice({"size": [4, 0.06, 4]})
	check(iced.is_in_group("ice"), "ice is a slippery sheet")
	iced.free()
	var pond: Node3D = main.make_water({"size": [4, 0.06, 4]})
	check(not pond.is_in_group("ice") and pond.find_children("*", "CollisionShape3D", true, false).size() == 1, "water is a sheet to walk on, not slippery")
	pond.free()
	var wet_map: Dictionary = main.MapData.clean({"pieces": [{"type": "water", "pos": [0, 0, 0], "size": [9, 5, 2.5]}]})
	var kept: Array = wet_map.get("pieces", []).filter(func(q): return q["type"] == "water")
	check(kept.size() == 1 and is_equal_approx(kept[0]["size"][1], 0.06) and is_equal_approx(kept[0]["size"][0], 9.0), "a saved water sheet loads, always thin")
	var lantern := Models.instance("halloween/lantern_standing")
	check(lantern.find_children("*", "OmniLight3D", true, false).size() == 1, "lit things (lanterns, torches, jack-o'-lanterns) give off light")
	var grimy: MeshInstance3D = lantern.find_children("*", "MeshInstance3D", true, false)[0]
	check(grimy.material_overlay != null, "models get a layer of grime on Medium graphics")
	lantern.free()
	# Lanterns (Ted, Dec 3: "yellow rectangles... an air gap"): lanterns.gd. Four frames x four colourways as the
	# hanging lantern's and the posts' Style; the standing ones are a prop per frame. Each builds, stays in its
	# budget, keeps its flame spot, has its glass inside its frame, and a Colour paints the frame, not the glass.
	var D3L = load("res://scripts/lanterns.gd")
	var d3_bad := []
	var d3_defaults := []
	var D3G = load("res://scripts/refined_graveyard.gd")
	for d3_id: String in D3L.STYLED:
		# (a lantern post's Style is its post's wood or iron times the lantern: Sara, Dec 8)
		var d3_want: int = D3G.post_style_count() if d3_id.begins_with("halloween/post_lantern") else D3L.count()
		if Models.styles(d3_id).size() != d3_want:
			d3_bad.append("%s: %d styles" % [d3_id, Models.styles(d3_id).size()])
		for d3_s in d3_want:
			Models.set_style({"style": d3_s})
			var d3_n: Node3D = Models.instance(d3_id)
			Models.set_style({})
			d3_bad.append_array(_lantern_faults(d3_n, "%s style %d" % [d3_id, d3_s], STRUCTURE_TRIANGLES, d3_defaults))
			d3_n.free()
	for d3_id: String in D3L.PROPS:
		var d3_v := PropLib.make_visual(d3_id)
		d3_bad.append_array(_lantern_faults(d3_v, d3_id, PROP_TRIANGLES, d3_defaults))
		d3_v.free()
	check(d3_bad.is_empty() and d3_defaults.is_empty(), "every lantern frame and colourway builds, in budget, with its flame and its glass inside the frame (%d styles, %d standing) %s"
			% [D3L.count(), D3L.PROPS.size(), str(d3_bad + d3_defaults)])
	var d3_red: Node3D = Models.instance("halloween/lantern_hanging")
	Models.tint(d3_red, Color(0.8, 0.1, 0.1))
	var d3_glass: MeshInstance3D = d3_red.find_child("LanternGlass", true, false)
	var d3_frame: MeshInstance3D = d3_red.find_child("LanternFrame", true, false)
	check(d3_glass != null and d3_frame != null and d3_glass.material_overlay == null and d3_frame.material_overlay != null,
			"a coloured lantern paints its frame and leaves the glowing glass alone")
	d3_red.free()
	var spotless := Node3D.new()
	var spotless_mesh := MeshInstance3D.new()
	spotless_mesh.set_meta("clean", true)
	spotless.add_child(spotless_mesh)
	var grime_was: bool = Models.grime_on
	Models.grime_on = true
	Models._add_grime(spotless)
	var spotless_look = spotless_mesh.material_overlay.get_shader_parameter("look")
	Models.tint(spotless, Color(0.8, 0.1, 0.1))
	check(spotless_look == 1 and spotless_mesh.material_overlay.get_shader_parameter("look") == 1, "a clean mesh stays clean when it is coloured")
	spotless.free()
	Models.grime_on = grime_was
	main._reset_round_props(7)
	check(main.round_theme in main.ROUND_THEMES and main.round_theme == main.ROUND_THEMES[7 % main.ROUND_THEMES.size()], "each round picks its hunt music from the round seed (%s)" % main.round_theme)

	main.role = "demon"
	main.load_map(raw)
	main.start_practice()
	await frames(20)

	# ---- Structures are solid in their real shape ----
	check(not ray_hits(Vector3(0, 1.0, -12), Vector3(0, 1.0, -8)), "you can walk through an open doorway")
	check(ray_hits(Vector3(8, 1.0, -12), Vector3(8, 1.0, -8)), "...but not through a plain wall")
	var stairs_top: Vector3 = main.ground_below(Vector3(-12, 10, -10))
	check(stairs_top.y > 0.5, "stairs are something to stand on (%.1f m up)" % stairs_top.y)

	# ---- A demon can be a model prop ----
	var player = main.player
	player.force_possess("halloween/gravestone")
	await frames(3)
	var shape = player.shape_node.shape
	check(shape is BoxShape3D and (shape.size as Vector3).is_equal_approx(PropLib.TYPES["halloween/gravestone"]["size"]),
		"possessing a gravestone gives you its shape")
	check(player.visual_root.find_children("*", "MeshInstance3D", true, false).size() > 0, "...and its look")
	player.unpossess()
	await frames(3)

	# ---- Characters: mix and match parts, skins, the wardrobe ----
	const Characters = preload("res://scripts/characters.gd")
	# (Dec 7: the short KayKit classics left the Wardrobe, so the mix is of tall pieces: a head, another upper, another lower)
	var mix_o := Characters.with_body(Characters.with_body(Characters.with_body(Characters.default_outfit("angel"), "head", "TallRogueHooded", "angel"),
			"upper", "TallMage", "angel"), "lower", "Treetopper", "angel")
	mix_o["crown"] = "halo_star"
	mix_o["skin"] = "ocean"
	mix_o["trail"] = "feather"
	var mixed := Characters.build("angel", mix_o, 1.7)
	root.add_child(mixed)
	var mixed_mis: Array = mixed.find_children("*", "MeshInstance3D", true, false)
	check(Characters.clean_outfit(mix_o, "angel") == mix_o and mix_o["head"] == "TallRogueHooded" and mix_o["upper"] == "TallMage" and mix_o["lower"] == "Treetopper"
			and mixed_mis.size() >= 3,
		"a character mixes parts from different characters (%s/%s/%s, %d meshes)" % [mix_o["head"], mix_o["upper"], mix_o["lower"], mixed_mis.size()])
	check(mixed_mis.any(func(m): return m.material_override is ShaderMaterial), "...with its skin recoloured")
	await frames(3)
	check(mixed.anim != null and mixed.anim.is_playing() and mixed.anim.current_animation == "Idle", "...and it's animated (standing about: %s)" % mixed.anim.current_animation)
	mixed.queue_free()
	# Coloured structures get their own tinted copy of the grime overlay; the shared one has no per-instance tint
	# (Ted, Nov 27: in v0.7.0 pieces turned solid red after a test round, reading their neighbours' values)
	var plain_row: Node3D = Models.make_row("city/streetlight")
	var tinted_row: Node3D = Models.make_row("city/streetlight")
	Models.tint(tinted_row, Color(0.2, 0.4, 1.0))
	var plain_mi: MeshInstance3D = plain_row.find_children("*", "MeshInstance3D", true, false)[0]
	var tinted_mi: MeshInstance3D = tinted_row.find_children("*", "MeshInstance3D", true, false)[0]
	check(not "instance uniform" in Models.GRIME_SHADER and not "instance uniform" in load("res://scripts/structure_look.gd").SHADER and plain_mi.material_overlay == Models.grime_material()
			and tinted_mi.material_overlay != Models.grime_material()
			and (tinted_mi.material_overlay as ShaderMaterial).get_shader_parameter("tint") == Color(0.2, 0.4, 1.0),
			"a colored structure gets its own tinted overlay; nothing a map places reads per-instance shader values (a black traffic light, Dec 2)")
	plain_row.free()
	tinted_row.free()

	# Horns root on the head (or the dome of its hat), never on a hat's spikes, stubs or brim (Ted, Nov 27: on the
	# Skeleton Warrior's helmet they stood on its horn stubs, way above it)
	var far_hats := []
	for hc in ["Skeleton_Warrior", "Skeleton_Mage", "Skeleton_Rogue", "Skeleton_Minion"]:
		var bare_pts: PackedVector3Array = Characters.head_hull(hc, false)
		var hat_pts: PackedVector3Array = Characters.head_hull(hc, true)
		var hb := AABB(bare_pts[0], Vector3.ZERO)
		for v in bare_pts:
			hb = hb.expand(v)
		var skull := 0.0
		var furthest := 0.0
		for v in bare_pts:
			skull = maxf(skull, v.distance_to(hb.get_center()))
		for v in hat_pts:
			furthest = maxf(furthest, v.distance_to(hb.get_center()))
		if furthest > skull * 1.21:
			far_hats.append(hc)
	check(far_hats.is_empty(), "horns root on the head or its hat's dome, not on spikes or brims %s" % [far_hats])
	var junk := Characters.clean_outfit({"head": "Shrek", "skin": 7, "crown": "horns"}, "angel")
	var def_a := Characters.default_outfit("angel")
	var def_d := Characters.default_outfit("demon")
	check(junk["head"] == def_a["head"] and junk["skin"] == "natural" and junk["crown"] == "halo", "outfits from files or other players are checked (no Shrek heads, no horns on angels)")
	var cross_a := Characters.clean_outfit({"head": "Skeleton_Mage", "upper": "Knight", "skin": "zombie"}, "angel")
	var cross_d := Characters.clean_outfit({"head": "Knight", "upper": "Skeleton_Rogue", "skin": "gold"}, "demon")
	check(cross_a["head"] == def_a["head"] and cross_a["upper"] == def_a["upper"] and cross_a["skin"] == "natural" and cross_d["head"] == def_d["head"] and cross_d["upper"] == def_d["upper"] and cross_d["skin"] == "natural",
		"angels and demons each have their own wardrobe (no skeleton heads or zombie skin on angels, no knights on demons)")
	# (Ted, Dec 7: the short KayKit classics are out of the Wardrobe; a saved outfit wearing them comes back as the default)
	var classic_mix := Characters.clean_outfit({"head": "Mage", "upper": "Skeleton_Rogue", "lower": "Rogue"}, "angel")
	var classic_listed := false   # (a loop: a lambda can't see the local const Characters)
	for o in Characters.options("head", "angel"):
		if Characters.body_kind(o[0]) == "classic" and not Characters.SaraSet.accepts("head", o[0], "angel"):
			classic_listed = true
	check(classic_mix["head"] == def_a["head"] and classic_mix["upper"] == def_a["upper"] and classic_mix["lower"] == def_a["lower"]
			and not classic_listed,
		"the old short classics are gone from the Wardrobe; an outfit wearing them comes back as the team's default (%s/%s/%s)" % [classic_mix["head"], classic_mix["upper"], classic_mix["lower"]])
	var demon_heads: Array = Characters.options("head", "demon").map(func(o): return o[0])
	# (stock sets, plus one per tall character: scripts/tall/)
	var tall_demons: Array = Characters.tall_names("demon")
	check(demon_heads.all(func(h): return h.begins_with("Skeleton") or h in tall_demons) and Characters.matching_sets("demon").size() == Characters.listed_pieces("demon").size() + Characters.SaraSet.matching_sets("demon").size()
			and Characters.matching_sets("angel").size() == Characters.listed_pieces("angel").size() + Characters.SaraSet.matching_sets("angel").size(),
		"...with matching sets for each (%d angel, %d demon)" % [Characters.matching_sets("angel").size(), Characters.matching_sets("demon").size()])
	var tk := Characters.default_outfit("angel")
	var up1 := Characters.with_body(tk, "upper", "TallBarbarian", "angel")
	check(up1["head"] == tk["head"] and up1["lower"] == tk["lower"], "picking an upper piece keeps the head and lower")
	var fem := Characters.with_body(up1, "head", "TallRogueHooded", "angel")
	check(fem["upper"] == "TallRogueHooded" and fem["lower"] == "TallRogueHooded", "a head on another body brings its own pieces")
	var mixw := Characters.with_body(Characters.with_body(fem, "upper", "TallMage", "angel"), "lower", "Treetopper", "angel")
	check(Characters.clean_outfit(mixw, "angel") == mixw, "a mixed outfit survives clean_outfit")
	# (Ted, Dec 8: the Wardrobe trimmed to his keepers; an upper or lower for another body is a full outfit swap)
	var swap := Characters.with_body(def_a, "upper", "TallMage", "angel")
	check(swap["head"] == "TallMageLiora" and Characters.body_piece(swap["upper"]) == "TallMage" and Characters.body_piece(swap["lower"]) == "TallMage",
		"an upper piece for another body brings its outfit's head and lower (%s/%s/%s)" % [swap["head"], swap["upper"], swap["lower"]])
	var dropped_a := Characters.clean_outfit({"head": "TallKnight", "upper": "TallBarbarian", "lower": "TallKnight", "crown": "halo"}, "angel")
	var dropped_d := Characters.clean_outfit({"head": "TallSkeletonWarrior", "upper": "TallSkeletonMage", "lower": "TallSkeletonRogue"}, "demon")
	var heads_ok := true
	for role in ["angel", "demon"]:
		for o in Characters.options("head", role):
			heads_ok = heads_ok and (o[0] in Characters.tall_names(role) or Characters.SaraSet.accepts("head", o[0], role))
	check(dropped_a["head"] == def_a["head"] and dropped_a["upper"] == "TallBarbarian" and dropped_d["head"] == def_d["head"] and dropped_d["upper"] == def_d["upper"]
			and not "TallKnight" in Characters.tall_names("angel") and not "TallRogue" in Characters.tall_names("angel") and heads_ok
			and Characters.options("upper", "angel").any(func(o): return o[0] == "TallKnight" and o[1] == "Amari"),
		"dropped pieces come back as the default; a kept variant's pieces are listed under its name (Amari)")
	var skull := Characters.with_body(def_d, "head", "TallSkeletonRogueBare", "demon")
	check(Characters.body_piece(skull["upper"]) == "TallSkeletonMinion" and Characters.clean_outfit(skull, "demon") == skull,
		"a generic skull brings a listed body (%s)" % skull["upper"])
	var own_skins: Array = Characters.outfit_skins("demon")
	var lure_id: String = Characters.OWN_SKIN + "DeepLure"   # (lambdas can't see the local const Characters)
	var lure := Characters.clean_outfit({"head": "TallSkeletonMinion", "upper": "TallSkeletonMinion", "lower": "TallSkeletonMinion", "skin": Characters.OWN_SKIN + "DeepLure"}, "demon")
	var as_angel := Characters.clean_outfit({"head": "Krampus", "upper": "Krampus", "lower": "Krampus", "skin": Characters.OWN_SKIN + "LanternGhost"}, "demon")   # (name kept: angels' outfit tones fold into plain ones since Dec 9; Hellhound folds into "dark" since Dec 15)
	check(own_skins.any(func(s): return s[0] == lure_id) and lure["skin"] == Characters.OWN_SKIN + "DeepLure"
			and Characters.skin_hex_of(lure["skin"]) == Characters.natural_skin_of("DeepLure") and as_angel["skin"] == Characters.OWN_SKIN + "LanternGhost"
			and not Characters.options("skin", "angel").any(func(o): return o[0] == lure_id),
		"an outfit's own skin colour is a choice for anyone on any body (%d demon outfit colours)" % own_skins.size())
	var twin := Characters.clean_outfit({"skin": Characters.OWN_SKIN + "TallMage"}, "angel")
	var skin_ids := []
	for o in Characters.options("skin", "angel") + Characters.options("skin", "demon"):   # (both teams: demon outfit colours fold into demon cards, Dec 15)
		skin_ids.append(o[0])
	var twins_ok := true
	for k in Characters.SKIN_TWINS:
		twins_ok = twins_ok and not k in skin_ids and Characters.SKIN_TWINS[k] in skin_ids
	var amari := Characters.clean_outfit({"skin": Characters.OWN_SKIN + "TallKnightAmari"}, "angel")
	check(twins_ok and twin["skin"] == "pale" and amari["skin"] == "bronze" and Characters.outfit_skins("angel").is_empty(),
		"near-duplicate outfit colours are hidden and become their twin card; angels' outfit tones fold into six plain tones (%s, %s)" % [twin["skin"], amari["skin"]])
	var saint_set: Dictionary = Characters.matching_sets("angel").filter(func(m): return m[1]["head"] == "GlassSaint")[0][1]
	var to_magma := Characters.with_body(Characters.default_outfit("demon"), "head", "MagmaGolem", "demon")
	check(saint_set["trail"] == "stained_glass" and to_magma["trail"] == "magma",
		"an outfit with its own blessing or flame brings it: matching set and whole-outfit swap (%s, %s)" % [saint_set["trail"], to_magma["trail"]])
	check(player.visual_root.get_child(0).has_method("play_action"), "your own body is a character now, not a capsule")
	player.test_input = {"sneak": true}
	await frames(30)
	var crouch_amount: float = player.visual_root.get_child(0)._crouch.amount
	player.test_input = {}
	await frames(30)
	check(crouch_amount > 0.9 and player.visual_root.get_child(0)._crouch.amount < 0.1, "sneaking crouches you down, and you stand back up (%.2f)" % crouch_amount)
	main.menus.open("main")
	main.menus.go("wardrobe")
	var ward = main.menu_pages["wardrobe"].shown
	await frames(2)
	ward._set_team("demon")
	ward._tabs.current_tab = 0
	await frames(1)
	var crown_cards: int = ward._grids["crown"].get_child_count()
	ward._pick("crown", "horns_goat")
	ward._save_preset()
	var goaty := func(p): return p["team"] == "demon" and p["outfit"]["crown"] == "horns_goat"
	ward._tabs.current_tab = ward.LOOKS_TAB
	await frames(1)
	var look_cards: int = ward._grids["looks"].get_children().filter(func(c): return c is Button).size()
	ward._tabs.current_tab = ward.SETS_TAB
	await frames(1)
	var set_cards: int = ward._grids["sets"].get_children().filter(func(c): return c is Button).size()
	check(main.outfits["demon"]["crown"] == "horns_goat" and main.wardrobe_presets.any(goaty) and crown_cards == Characters.options("crown", "demon").size()
			and look_cards == main.wardrobe_presets.filter(func(p): return p["team"] == "demon").size() and set_cards == Characters.matching_sets("demon").size(),
			"the wardrobe changes your outfit (a card for each choice: %d) and saves looks, shown as pictures (%d cards)" % [crown_cards, look_cards])
	# the blessings: each card the real throw flying across it (Ted, Dec 2: "just showing up as colored spheres")
	ward._set_team("angel")
	ward._tabs.current_tab = 5
	for i in 5:
		await process_frame   # (drawn frames: the previews move in _process)
	var bgrid: GridContainer = ward._grids["trail"]
	var flying := 0
	for c in bgrid.get_children():
		for v in c.get_children():
			if v is SubViewport and v._shot != null and v._shot.get("showcase") == true:
				flying += 1
	check(bgrid.get_child_count() == Blessings.names().size() and flying == bgrid.get_child_count(),
		"every blessing card shows its real throw flying (%d of %d)" % [flying, bgrid.get_child_count()])
	# clicking a card refills the tab, the clicked card with it: it used to be freed while still sending its
	# click (Ted's wardrobe crash, Dec 2). Click each in turn, the way a mouse does.
	var clicked := true
	for i in Blessings.names().size():
		var card: Button = bgrid.get_child(i)
		var want = card.get_meta("value")   # (cards in tier order: Dec 17; read before the click frees the card)
		card.pressed.emit()
		await frames(2)
		clicked = clicked and main.outfits["angel"]["trail"] == want and bgrid.get_child_count() == Blessings.names().size()
	check(clicked, "clicking each blessing card wears it, and the tab refills without trouble")
	ward._tabs.current_tab = 0
	for i in 5:
		await process_frame
	var idle := true
	var stages := 0
	for c in bgrid.get_children():
		for v in c.get_children():
			if v is SubViewport:
				stages += 1
				idle = idle and v._shot == null
	check(idle and stages > 0, "on another tab, nothing is thrown unseen (%d cards' own little stages)" % stages)
	main.menus.close()
	main._load_settings()
	check(main.outfits["demon"]["crown"] == "horns_goat" and main.wardrobe_presets.any(goaty), "...and remembers them")
	main.wardrobe_presets = []
	main.set_outfits({})
	main._save_settings()

	# Ted, Dec 2: what grows in the ground is scenery, never a disguise; potted plants stay props; a coloured traffic
	# light keeps its lamps lit; a prop's health can be set by hand
	var dec2 := MapData.clean({"pieces": [{"type": "prop", "prop": "evil_rose", "pos": [1, 0, 1], "scale": 1.5}, {"type": "prop", "prop": "fern", "pos": [2, 0, 2]},
			{"type": "prop", "prop": "crate", "pos": [3, 0, 3], "scale": 3.0, "hp": 333}]})
	var dec2_p: Array = dec2["pieces"]
	check(dec2_p[0]["type"] == "building" and dec2_p[0]["kind"] == "evil_rose" and dec2_p[1]["type"] == "building" and not PropLib.TYPES.has("evil_rose")
			and not PropLib.TYPES.has("fern") and PropLib.TYPES.has("evil_pot_watchers") and PropLib.TYPES.has("evil_pot_gnasher")
			and not Models.entry("city/bush").get("kind", "") == "prop" and Models.entry("halloween/pumpkin_orange").get("kind", "") == "prop",
			"plants in the ground are scenery (old maps' plant props load as it); potted ones and pumpkins stay props")
	check(dec2_p[2]["scale"] == 3.0 and dec2_p[2]["hp"] == 333 and int(PropLib.TYPES[PropLib.scaled("crate", 3.0, 333)]["hp"]) == 333
			and int(PropLib.TYPES[PropLib.scaled("crate", 3.0)]["hp"]) > int(PropLib.TYPES["crate"]["hp"]),
			"props size from a quarter to four times, and keep a health set by hand")
	var dec2_tl: Node3D = Models.make_structure("city/trafficlight_C")
	main.world_root.add_child(dec2_tl)
	await frames(1)
	Models.tint(dec2_tl, Color(0.22, 0.1, 0.1))
	var dec2_lamps := 0
	for mi in dec2_tl.find_children("*", "MeshInstance3D", true, false):
		if (mi as Node).get_parent().get_script() == preload("res://scripts/traffic_signal.gd") and (mi as GeometryInstance3D).material_overlay == null:
			dec2_lamps += 1
	check(dec2_lamps >= 3, "a coloured traffic light's lamps aren't painted over (%d clear)" % dec2_lamps)
	dec2_tl.free()

	# ---- Stepping up: low ledges and stairs, yes; props, no ----
	var walk_into := func(start: Vector3, frames_n: int) -> float:
		player.global_position = start
		player.velocity = Vector3.ZERO
		player.rotation = Vector3.ZERO
		player.pivot.rotation = Vector3.ZERO
		await frames(8)
		var y0: float = player.global_position.y
		player.test_input = {"dir": Vector2(0, -1)}
		var top := y0
		for k in frames_n:
			await frames(1)
			top = maxf(top, player.global_position.y)
		player.test_input = {}
		return top - y0
	var ledge: StaticBody3D = main._add_block(Vector3(22, 0.2, -6), Vector3(4, 0.4, 3), Color.GRAY)
	var rose: float = await walk_into.call(Vector3(22, 0.1, -2), 50)
	check(rose > 0.3, "walking into a 40 cm ledge steps up onto it (%.2f m)" % rose)
	ledge.queue_free()
	main._spawn_prop("crate", Vector3(22, 0, -5), Vector3.ZERO)
	var crate_rise: float = await walk_into.call(Vector3(22, 0.1, -2), 50)
	check(crate_rise < 0.2, "...but a crate still blocks you (%.2f m)" % crate_rise)
	main.props[main.props.size() - 1].queue_free()
	var stair := Models.make_structure("dungeon/stairs")
	main.world_root.add_child(stair)
	stair.position = Vector3(25.5, 0, -8)
	await frames(2)
	var climbed: float = await walk_into.call(Vector3(25.5, 0.1, -4), 130)
	check(climbed > 2.0, "...and you walk straight up stairs (%.1f m up)" % climbed)
	stair.queue_free()
	await frames(5)

	# ---- Ice: slide about, and running then turning hard makes you fall ----
	var ice_sheet: Node3D = main.make_ice({"size": [14, 0.06, 14]})
	ice_sheet.position = Vector3(14, 0.03, -2)
	main.world_root.add_child(ice_sheet)
	player.global_position = Vector3(14, 0.3, 3)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.pivot.rotation = Vector3.ZERO
	await frames(10)
	player.test_input = {"dir": Vector2(0, -1), "run": true}
	await frames(70)
	var on_ice: bool = player._on_ice
	player.test_input = {"dir": Vector2(0, 1), "run": true}
	var fell := false
	for k in 40:
		await frames(1)
		fell = fell or player.stunned > 0.0
	player.test_input = {}
	check(on_ice and fell, "running on ice then turning hard makes you slip and fall (on ice %s, fell %s)" % [on_ice, fell])
	ice_sheet.queue_free()
	player.stunned = 0.0
	await frames(30)

	# ---- Lights: a daylight sensor (on at dusk), always-on, flicker ----
	var Lamp = load("res://scripts/lamp.gd")
	var keep_dark: float = Lamp.darkness
	var lamp_s: Node3D = main.make_lamp({"type": "light", "range": 8.0, "energy": 1.5}, Vector3(0, 50, 0), false)
	var lamp_a: Node3D = main.make_lamp({"type": "light", "range": 8.0, "energy": 1.5, "always": true}, Vector3(2, 50, 0), false)
	var lamp_f: Node3D = main.make_lamp({"type": "light", "range": 8.0, "energy": 1.5, "always": true, "flicker": 8.0}, Vector3(4, 50, 0), false)
	# (Ted, Nov 29: placed lights "still look like orbs": no mirror glint of the lamp, no ball of lit haze round it)
	check(lamp_s.light.light_specular == 0.0 and lamp_s.light.light_volumetric_fog_energy == 0.0
			and (main.make_lamp({"type": "light", "spot": true}, Vector3.ZERO, false).get_child(0) as Light3D).light_volumetric_fog_energy < 0.3,
			"a placed light only lights what it falls on: no glint of itself on glass and floors, no glowing ball of haze")
	for l in [lamp_s, lamp_a, lamp_f]:
		root.add_child(l)
	Lamp.darkness = 0.0
	await process_frame
	await process_frame
	check(not lamp_s.light.visible and lamp_a.light.visible, "in daylight a sensor lamp is off, an always-on one lit")
	Lamp.darkness = 1.0
	var seen := []
	for k in 100:
		await process_frame
		seen.append(snappedf(lamp_f.light.light_energy, 0.01))
	await create_timer(1.6).timeout   # (past the sputter as it comes on)
	await process_frame
	check(lamp_s.light.visible and is_equal_approx(lamp_s.light.light_energy, 1.5), "...and at night the sensor lamp comes on")
	var lo_e: float = seen.min()
	var hi_e: float = seen.max()
	check(hi_e - lo_e > 0.2, "a flickering lamp flickers (energy %.2f..%.2f)" % [lo_e, hi_e])
	Lamp.darkness = keep_dark
	for l in [lamp_s, lamp_a, lamp_f]:
		l.queue_free()

	# ---- Snow tracks: people leave prints, a demon disguised as a prop never does ----
	var Tracks = load("res://scripts/snow_tracks.gd")
	var tracks: Node3D = Tracks.new()
	root.add_child(tracks)
	tracks.setup(20.0)
	var walker := Node3D.new()
	walker.set_script(load("res://tests/track_walker.gd"))
	walker.add_to_group("snow_walker")
	root.add_child(walker)
	walker.global_position = Vector3(5, 0, 5)
	walker.set("possessed_type", "barrel")
	await process_frame
	await create_timer(0.15).timeout
	var c: Vector2i = Vector2i(int((5.0 + 20.0) / 40.0 * tracks._res), int((5.0 + 20.0) / 40.0 * tracks._res))
	var hidden_print: float = tracks._img.get_pixelv(c).r
	walker.set("possessed_type", "")
	walker.global_position = Vector3(5.3, 0, 5)
	await create_timer(0.15).timeout
	var c2: Vector2i = Vector2i(int((5.3 + 20.0) / 40.0 * tracks._res), int((5.0 + 20.0) / 40.0 * tracks._res))
	var seen_print: float = tracks._img.get_pixelv(c2).r
	check(hidden_print < -1000.0 and seen_print > -1000.0, "snow: someone walking leaves prints, a disguised demon never does (%.0f, %.0f)" % [hidden_print, seen_print])
	tracks.queue_free()
	walker.queue_free()

	# ---- Bouncy pads: wooden one-use, metal, and the magic super one ----
	var kinds := {}
	for kind in ["wood", "metal", "super"]:
		var b := Bouncy.new()
		b.one_use = kind == "wood"
		b.super_bouncy = kind == "super"
		root.add_child(b)
		kinds[kind] = b
	await frames(2)
	var wood_mat: StandardMaterial3D = kinds["wood"]._top.material_override
	var metal_mat: StandardMaterial3D = kinds["metal"]._top.material_override
	check(wood_mat.albedo_texture != null and wood_mat.metallic < 0.2, "the one-use pad is textured wood")
	check(metal_mat.albedo_texture != null and metal_mat.metallic >= 0.4, "the permanent pad is textured metal")
	check(kinds["super"]._top.material_override is ShaderMaterial, "the super pad shows heaven and hell (its first look: Ted, Nov 27)")
	for b in kinds.values():
		b.queue_free()
	var normal := await bounce_peak(Vector3(-6, 0, 18))
	await frames(90)
	var high := await bounce_peak(Vector3(6, 0, 18))
	check(normal > 6.0, "a normal pad flings you up (%.1f m)" % normal)
	check(high > normal * 1.6, "a super-bouncy pad flings you much higher (%.1f m)" % high)
	# Thrown things: a one-use pad is used up by a blessing hitting it; a lasting pad flings it back up
	var used_ids := []
	var once := Bouncy.new()
	once.one_use = true
	once.bouncy_id = 77
	once.on_used = func(id): used_ids.append(id)
	main.world_root.add_child(once)
	once.position = Vector3(-14, 0, 22)
	var stays := Bouncy.new()
	main.world_root.add_child(stays)
	stays.position = Vector3(-18, 0, 22)
	await frames(3)
	var Proj = load("res://scripts/projectile.gd")
	var shots := []
	for at in [once.position, stays.position]:
		var pr: Node3D = Proj.new()
		main.world_root.add_child(pr)
		pr.global_position = at + Vector3(0, 2.0, 0)
		pr.velocity = Vector3(0, -8, 0)
		shots.append(pr)
	var flung_up := false
	for k in 40:
		await frames(1)
		if is_instance_valid(shots[1]) and shots[1].velocity.y > 5.0:
			flung_up = true
	check(used_ids == [77], "a blessing hitting a one-use pad uses it up (%s)" % [used_ids])
	check(flung_up, "...and one hitting a lasting pad is flung back up into the air")
	for n in [once, stays] + shots:
		if is_instance_valid(n):
			n.queue_free()

	# ---- Creative mode: place a structure, scale it, find things with the search box ----
	main.open_editor()
	await frames(5)
	var ed = main.editor
	var wi: int = ed.place("model:dungeon/wall_window_open", Vector3(3, 0, 3))
	check(ed.map["pieces"][wi]["type"] == "model" and ed.map["pieces"][wi]["model"] == "dungeon/wall_window_open", "Creative places a structure")
	# Grouping: Ctrl + click several, they move and change together; Ctrl + G makes it stick
	var ga: int = ed.place("block", Vector3(-30, 0, -30))
	var gb: int = ed.place("block", Vector3(-27, 0, -30))
	var gc: int = ed.place("block", Vector3(-24, 0, -30))
	ed.select(ga)
	ed.toggle_member(gb)
	ed.toggle_member(gc)
	var gx: Array = [ga, gb, gc].map(func(k): return float(ed.map["pieces"][k]["pos"][1]))
	ed.nudge(KEY_PAGEUP, false)
	var moved_all: bool = [ga, gb, gc].all(func(k): return float(ed.map["pieces"][k]["pos"][1]) > gx[0] + 0.001)
	ed.set_value(ga, "color", "#ff0000")
	var red_all: bool = [ga, gb, gc].all(func(k): return ed.map["pieces"][k]["color"] == "#ff0000")
	check(moved_all and red_all, "Ctrl + click selects several pieces: they move and get recoloured together")
	ed.group_selected()
	ed.select(-1)
	ed.select(gc)
	check(ed.members.size() == 2 and ed.map["pieces"][ga].has("group"), "...Ctrl + G groups them: clicking one selects the whole group")
	ed.ungroup_selected()
	ed.select(gb)
	check(ed.members.is_empty() and not ed.map["pieces"][gb].has("group"), "...and Ctrl + Shift + G ungroups them")
	ed.select(ga)
	ed.toggle_member(gb)
	ed.toggle_member(gc)
	var count_before: int = ed.map["pieces"].size()
	ed.delete_selected()
	check(ed.map["pieces"].size() == count_before - 3, "...deleting removes the whole selection")
	# Locked pieces (Ted, Dec 15): a faint padlock over the selected locked piece's box (only while it is selected), one
	# over a selected group locked whole; K locks and unlocks the selection; undo brings a lock back; the Locked row sits
	# at the top of the panel
	var lk_marks = ed._lock_marks
	ed.select(-1)
	lk_marks.rebuild()
	var lk_base: int = 0
	var lk_none: bool = lk_marks.marks.is_empty()
	var lk_a: int = ed.place("prop:barrel", Vector3(-30, 0, -24))
	var lk_b: int = ed.place("block", Vector3(-27, 0, -24))
	var lk_c: int = ed.place("block", Vector3(-24, 0, -24))
	var lk_key := InputEventKey.new()
	lk_key.physical_keycode = KEY_K
	lk_key.pressed = true
	ed.select(lk_a)
	ed._key(lk_key)
	lk_marks.rebuild()
	var lk_mid: Vector3 = ed._world_box(lk_a).get_center()
	var lk_one: bool = ed.is_locked(lk_a) and lk_marks.marks.size() == lk_base + 1 \
			and lk_marks.marks.any(func(m): return (m[0] as Vector3).distance_to(lk_mid) < 0.01 and m[2])
	var lk_pos: Array = ed.map["pieces"][lk_a]["pos"].duplicate()
	ed.nudge(KEY_PAGEUP, false)
	var lk_still: bool = ed.map["pieces"][lk_a]["pos"] == lk_pos
	ed.select(-1)
	lk_marks.rebuild()
	var lk_hidden: bool = lk_marks.marks.is_empty() and ed.is_locked(lk_a)
	ed.select(lk_b)
	ed.toggle_member(lk_c)
	ed.group_selected()
	ed.set_locked(true)
	lk_marks.rebuild()
	var lk_group: bool = lk_marks.marks.size() == lk_base + 1 and ed._locked_check.button_pressed and ed._inspector.get_child(1) == ed._lock_row
	ed._key(lk_key)
	lk_marks.rebuild()
	var lk_off: bool = not ed.is_locked(lk_b) and not ed.is_locked(lk_c) and lk_marks.marks.size() == lk_base
	ed.undo()
	lk_marks.rebuild()
	var lk_undo: bool = ed.is_locked(lk_b) and ed.is_locked(lk_c) and lk_marks.marks.size() == lk_base + 1
	check(lk_none and lk_one and lk_still, "K locks a piece: a padlock over the middle of its box, and it won't move")
	check(lk_hidden, "...the padlock only shows while the piece is selected")
	check(lk_group, "...a group locked whole has one padlock, and the Locked row is at the top of the panel")
	check(lk_off and lk_undo, "...K again unlocks it (the padlock goes) and Ctrl + Z brings the lock and its padlock back")
	ed.select(lk_b)
	ed.set_locked(false)
	ed.delete_selected()
	ed.select(lk_a)
	ed.set_locked(false)
	ed.delete_selected()
	# A shared maps folder: saving there, it shows up in the lists, and someone else's newer save is never wiped
	var shared := ProjectSettings.globalize_path("user://test_shared_maps")
	DirAccess.make_dir_recursive_absolute(shared)
	for f in DirAccess.get_files_at(shared):   # (a run that was stopped part way leaves its files and lock here)
		DirAccess.remove_absolute(shared.path_join(f))
	var keep_shared: String = MapData.shared_dir
	var keep_name: String = ed.map["name"]
	var keep_p: String = ed.path
	MapData.shared_dir = shared
	ed.map["name"] = "Shared test map"
	ed.shared_save = true
	ed.path = ""
	ed.save()
	var shared_file: String = ed.path
	var listed: bool = MapData.list_maps().any(func(e): return e.get("shared", false) and e["path"] == shared_file)
	check(MapData.is_shared(shared_file) and FileAccess.file_exists(shared_file) and listed, "Creative saves into the shared maps folder, and it's listed (%s)" % shared_file.get_file())
	ed._disk_sig = "someone else's save"   # (as if someone else saved it on their PC after we opened it)
	ed.dirty = true
	ed.save()
	check(ed.path != shared_file and ed.path.contains("copy") and FileAccess.file_exists(shared_file), "...and if someone else saved it meanwhile, ours goes in a copy (%s)" % ed.path.get_file())
	for f in DirAccess.get_files_at(shared):
		DirAccess.remove_absolute(shared.path_join(f))
	DirAccess.remove_absolute(shared)
	MapData.shared_dir = keep_shared
	ed.shared_save = false
	ed.map["name"] = keep_name
	ed.path = keep_p
	ed._remember_disk()
	ed.dirty = true
	# Autosave every 10 minutes (only if something changed; never over another map)
	var keep_path: String = ed.path
	var before := DirAccess.get_files_at(MapData.USER_DIR) if DirAccess.dir_exists_absolute(MapData.USER_DIR) else PackedStringArray()
	ed._autosave_tick(ed.AUTOSAVE_EVERY + 1.0)
	var saved_to: String = ed.path
	check(not ed.dirty and saved_to != "" and FileAccess.file_exists(saved_to), "Creative autosaves after 10 minutes (%s)" % saved_to)
	if not before.has(saved_to.get_file()):
		DirAccess.remove_absolute(saved_to)   # (only our own test file)
	ed.path = keep_path
	ed.dirty = true
	ed.select(wi)
	ed.begin("scale")
	ed.set_axis("x")
	ed.drag_update(Vector3.ZERO, Vector3.DOWN, ed._drag_mouse + Vector2(167, 0))
	ed._end_drag(true)
	var ws: Array = ed.map["pieces"][wi].get("size", [1, 1, 1])
	check(is_equal_approx(ws[0], 2.0) and is_equal_approx(ws[1], 1.0), "...and stretches it on one axis (%s)" % [ws])
	ed.place("bouncy_super", Vector3(-3, 0, 3))
	check(ed.map["pieces"].any(func(q): return q["type"] == "bouncy_super"), "...and super-bouncy pads")
	ed._filter_palette("coffin")
	var shown: Array = ed._palette_buttons.filter(func(e): return e[0].visible).map(func(e): return e[0].text.strip_edges())
	check(shown.size() >= 2 and shown.all(func(t): return "coffin" in t.to_lower()), "the palette search finds coffins %s" % [shown])
	ed._filter_palette("")
	check(ed._palette_buttons.all(func(e): return e[0].visible or e[5] == "variant"), "...and clearing it shows everything again (variants fold back under their family row)")
	# Categories (Ted's wife, Nov 27): her list, things in more than one where they fit, "Other" for the rest
	var titles: Array = ed._palette_sections.map(func(s): return s[2])
	var PC = load("res://scripts/palette_cats.gd")
	check(PC.ORDER.all(func(c): return c in titles), "the palette has every category on her list %s" % [PC.ORDER.filter(func(c): return not c in titles)])
	# (a category that isn't on the list has no section, so what is only in such a one can't be found: the museum's dinosaur, Dec 26)
	var in_palette: Array = ed._palette_buttons.map(func(e): return e[4])
	var nowhere: Array = HollowBuildings.KINDS.keys().filter(func(k): return not ("building:" + k) in in_palette)
	check(nowhere.is_empty(), "every building and built-in piece is in a section of the palette %s" % [nowhere])
	var unlisted := []
	for own: GDScript in [HollowBuildings.MuseumPieces, HollowBuildings.FunfairPieces, HollowBuildings.OfficePieces, HollowBuildings.HaloWorksPieces, HollowBuildings.ChoirPieces, HollowBuildings.LostPieces, HollowBuildings.SkyPieces]:
		unlisted += own.KINDS.keys().filter(func(k): return own.cats(k).any(func(c): return not c in PC.ORDER))
	check(unlisted.is_empty(), "...and the museum's, the funfair's, the office's, the factory's, the opera house's and the warehouse's pieces only name categories there are %s" % [unlisted])
	check(PC.cats("halloween/candle").has("Lighting") and PC.cats("halloween/candle").has("Graveyard")
			and PC.cats("city/streetlight") == ["Lighting", "Street/Road"], "...and things go in every category they fit")
	ed._only_switchable = true
	ed._filter_palette("")
	var sw: Array = ed._palette_buttons.filter(func(e): return e[0].visible)
	check(not sw.is_empty() and sw.all(func(e): return e[3]) and sw.any(func(e): return "beehive" in e[1]), "the switchable-props tick shows only props that do something with E")
	ed._only_switchable = false
	ed._filter_palette("")
	# Pull tabs: dragging a fence's end tab adds whole copies end to end (posts and all), either end.
	var fi: int = ed.place("model:halloween/fence", Vector3(0, 0, 10))
	ed.select(fi)
	var step: float = Models.row_step("halloween/fence").length()
	var f0 := Vector3(0, 0, 10)
	check(ed._tabs().size() == 2, "a selected fence has a pull tab at each end (%d)" % ed._tabs().size())
	ed.pull_tab(0, 1)
	ed.drag_update(f0 + Vector3(step * 3.7, 30, 0), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var fp: Dictionary = ed.map["pieces"][fi]
	check(int(fp.get("repeat", 1)) == 4 and fp["pos"] == [0.0, 0.0, 10.0], "pulling its far tab repeats it end to end (%s in a row)" % fp.get("repeat", 1))
	var posts: int = ed.nodes[fi].find_children("*", "StaticBody3D", true, false).size()
	check(posts == 4, "...each copy whole and solid (%d)" % posts)
	ed.pull_tab(0, -1)
	ed.drag_update(f0 + Vector3(-step * 2.4, 30, 0), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	fp = ed.map["pieces"][fi]
	check(int(fp.get("repeat", 1)) == 6 and is_equal_approx(fp["pos"][0], -step * 2.0), "...and pulling the near tab grows it the other way, the far end staying put (%s, from x %.2f)" % [fp.get("repeat", 1), fp["pos"][0]])
	# Lining (Ted, Nov 26): swinging the mouse out to the side while pulling turns a corner, starting a new run
	# of the same piece aimed at the mouse; swinging back in takes the corner away again
	var n_before: int = ed.map["pieces"].size()
	ed.select(fi)
	ed.pull_tab(0, 1)
	ed.drag_update(f0 + Vector3(step * 3.5, 30, step * 3.0), Vector3.DOWN, Vector2.ZERO)
	ed.drag_update(f0 + Vector3(step * 3.5, 30, step * 3.1), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var cp: Dictionary = ed.map["pieces"][ed.map["pieces"].size() - 1]
	check(ed.map["pieces"].size() == n_before + 1 and cp.get("model", "") == "halloween/fence" and int(cp.get("repeat", 1)) == 3
			and is_equal_approx(float(cp["rot"][1]), -90.0) and ed.selected == ed.map["pieces"].size() - 1,
			"lining: swinging out sideways turns a corner (a new run of %s, turned %s, selected)" % [cp.get("repeat", 1), cp.get("rot", [])])
	check(int(ed.map["pieces"][fi].get("repeat", 1)) == 6, "...and the row itself stays as it was (%s)" % ed.map["pieces"][fi].get("repeat", 1))
	ed.select(fi)
	ed.pull_tab(0, 1)
	ed.drag_update(f0 + Vector3(step * 3.5, 30, step * 3.0), Vector3.DOWN, Vector2.ZERO)
	ed.drag_update(f0 + Vector3(step * 4.6, 30, 0.0), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	check(ed.map["pieces"].size() == n_before + 1 and int(ed.map["pieces"][fi].get("repeat", 1)) == 7,
			"...and swinging back in takes that corner away again (%d pieces, %s in the row)" % [ed.map["pieces"].size() - n_before, ed.map["pieces"][fi].get("repeat", 1)])
	ed.undo()
	ed.undo()
	check(ed.map["pieces"].size() == n_before and int(ed.map["pieces"][fi].get("repeat", 1)) == 6, "...and undo takes the corner away")
	# (Ted, Dec 15: "Can the Lava moat (straight, resizable) be extendable also?") A straight moat pulls out in whole
	# sections, either end, and swung out to the side turns a corner: a corner piece on the end, a new run out of it.
	var mi_: int = ed.place("building:lava_moat", Vector3(40, 0, -40))
	ed.select(mi_)
	var sec: float = HollowBuildings.BoneBridge.SEC
	var m0 := Vector3(40, 0, -40)
	check(ed._tabs().size() == 2, "a selected lava moat has a pull tab at each end (%d)" % ed._tabs().size())
	ed.pull_tab(0, 1)
	ed.drag_update(m0 + Vector3(sec * 2.6, 30, 0), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var mp: Dictionary = ed.map["pieces"][mi_]
	var lavas: int = ed.nodes[mi_].find_children("Lava", "MeshInstance3D", true, false).size()
	check(int(mp.get("repeat", 1)) == 3 and mp["pos"] == [40.0, 0.0, -40.0] and lavas == 3, "pulling a moat's far tab runs it on in whole sections (%s, %d drawn)" % [mp.get("repeat", 1), lavas])
	check(int(MapData.clean({"pieces": [mp]})["pieces"][0].get("repeat", 1)) == 3, "...and the map keeps them")
	ed.pull_tab(0, -1)
	ed.drag_update(m0 + Vector3(-sec * 2.4, 30, 0), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	mp = ed.map["pieces"][mi_]
	check(int(mp.get("repeat", 1)) == 5 and is_equal_approx(mp["pos"][0], 40.0 - sec * 2.0), "...and its near tab grows it the other way (%s, from x %.2f)" % [mp.get("repeat", 1), mp["pos"][0]])
	var far_end := Vector3(mp["pos"][0], 0, mp["pos"][2]) + Vector3(sec * 4.5, 0, 0)
	for turn_z: float in [1.0, -1.0]:
		var nb: int = ed.map["pieces"].size()
		ed.select(mi_)
		ed.pull_tab(0, 1)
		ed.drag_update(far_end + Vector3(sec * 0.3, 30, turn_z * sec * 2.3), Vector3.DOWN, Vector2.ZERO)
		ed._end_drag(true)
		var bend_p: Dictionary = ed.map["pieces"][nb] if ed.map["pieces"].size() > nb else {}
		var run_p: Dictionary = ed.map["pieces"][nb + 1] if ed.map["pieces"].size() > nb + 1 else {}
		var ok: bool = bend_p.get("kind", "") == "lava_moat_corner" and run_p.get("kind", "") == "lava_moat" and ed.selected == nb + 1
		if ok:
			# the corner's two openings: one on the row's end, the other on the new run's start
			var cb := Basis.from_euler(MapData.rot_rad(bend_p))
			var cc := MapData.vec(bend_p["pos"])
			var ends := [cc + cb * Vector3(-sec * 0.5, 0, 0), cc + cb * Vector3(0, 0, -sec * 0.5)]
			var rb := Basis.from_euler(MapData.rot_rad(run_p))
			var run_start := MapData.vec(run_p["pos"]) - rb * Vector3(sec * 0.5, 0, 0)
			var near_row: bool = ends.any(func(e): return e.distance_to(far_end) < 0.01)
			var near_run: bool = ends.any(func(e): return e.distance_to(run_start) < 0.01)
			var run_dir := rb * Vector3.RIGHT
			ok = near_row and near_run and absf(run_dir.z - turn_z) < 0.01 and int(run_p.get("repeat", 1)) == 2
		check(ok, "a moat swung out to %s turns a corner: a corner piece on its end, a new run out of it, selected (%s / %s)" % ["+z" if turn_z > 0 else "-z", bend_p, run_p])
		ed.undo()
		check(ed.map["pieces"].size() == nb, "...and undo takes the corner and its run away")
	ed.select(mi_)
	ed.pull_tab(0, 1)
	ed.drag_update(far_end + Vector3(sec * 0.3, 30, sec * 2.3), Vector3.DOWN, Vector2.ZERO)
	var nmid: int = ed.map["pieces"].size()
	ed.drag_update(far_end + Vector3(sec * 1.6, 30, 0), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	check(ed.map["pieces"].size() == nmid - 2 and int(ed.map["pieces"][mi_].get("repeat", 1)) == 7, "...and swinging back in line takes both away again (%s)" % ed.map["pieces"][mi_].get("repeat", 1))
	var n_moat: int = ed.map["pieces"].size()
	for u in 4:   # (that pull, both tabs pulled and the moat placed: the undo steps the tests after this count on stay as they were)
		ed.undo()
	check(ed.map["pieces"].size() == n_moat - 1, "...and undo takes the moat away again")
	# (Ted, Dec 6: "Can we make it so that we can land on top of the bushy part of the tree?")
	for tid in ["building:oak", "building:birch", "model:medieval/tree_single_B"]:   # (every other tree, and what is under you there: test_tree_tops.gd)
		var tree: Node3D = HollowBuildings.make(tid.get_slice(":", 1), 0) if tid.begins_with("building") else Models.make_structure(tid.get_slice(":", 1))
		main.world_root.add_child(tree)
		tree.position = Vector3(-30, 0, 30)
		await frames(2)
		var crowns := tree.find_children("Crown", "CollisionShape3D", true, false)
		var hit := space_ray(Vector3(-30, 15, 30), Vector3(-30, -1, 30))
		var low_clear := not ray_hits(Vector3(-33.5, 1.0, 30), Vector3(-31.5, 1.0, 30))
		check(crowns.size() == 1 and not hit.is_empty() and (hit["position"] as Vector3).y > 3.0,
			"%s: you land on top of its leaves (%s m up)" % [tid, str((hit["position"] as Vector3).y) if not hit.is_empty() else "nothing"])
		check(low_clear, "...and still walk in under its crown")
		tree.queue_free()
		await frames(2)
	# (Ted, Dec 6: nobody could walk up stairs_wall_right: its side wall's top was taken for the climb)
	for wid in ["dungeon/stairs_wall_left", "dungeon/stairs_wall_right"]:
		var sws: Vector3 = Models.stair_step(wid)
		check(absf(sws.x) > 2.5 and absf(sws.z) < 0.01 and sws.y > 2.5, "%s climbs along its steps, not toward its wall (%s)" % [wid, sws])
	# (Ted, Dec 6: doors that open with E, and ladders you can climb: door_leaf.gd, door_sets.gd, ladders.gd)
	check(Models.row_step("medieval/ladder_wall").is_equal_approx(Vector3(0, 3, 0)), "a wall ladder pulled out goes straight up (%s)" % Models.row_step("medieval/ladder_wall"))
	var lad: Node3D = Models.make_structure("medieval/ladder_wall")
	main.world_root.add_child(lad)
	lad.position = Vector3(30, 0, -30)
	await frames(2)
	check(Ladders.near(get_root().get_tree(), Vector3(30, 1.0, -30)) and not Ladders.near(get_root().get_tree(), Vector3(34, 1.0, -30)),
			"a ladder is found by someone standing on it, and not 4 m away")
	lad.queue_free()
	var dw: Node3D = Models.make_structure("dungeon/wall_door")
	main.world_root.add_child(dw)
	dw.position = Vector3(30, 0, -40)
	await frames(3)
	var dls: Array = DoorLeaf.all(get_root().get_tree())
	check(dls.size() == 1, "a castle wall with an oak door has one Door (%d)" % dls.size())
	if dls.size() == 1:
		var dr = dls[0]
		var mid: Vector3 = dr.middle()
		var shut_hit := ray_hits(mid + Vector3(0, 0, 2.0), mid - Vector3(0, 0, 2.0))   # (the wall is thin along z)
		check(shut_hit, "...shut, it blocks the doorway")
		dr.toggle()
		for i in 90:
			await get_root().get_tree().physics_frame
		check(dr.open and not dr.is_moving(), "...E swings it open and it comes to rest")
		check(not ray_hits(mid + Vector3(0, 0, 2.0), mid - Vector3(0, 0, 2.0)), "...and you can walk through")
		check(DoorLeaf.open_list(get_root().get_tree()).size() == 1, "...a joiner is told it is open")
		DoorLeaf.apply_list(get_root().get_tree(), [])
		check(not dr.open, "...and a round's list shuts every door at once")
	dw.queue_free()
	await frames(2)
	# Stairs extend upward: each flight starts at the top of the last
	var st_step: Vector3 = Models.row_step("dungeon/stairs")
	check(st_step.y > 2.5 and Vector2(st_step.x, st_step.z).length() > 2.5, "pulling out stairs continues the climb (each flight %s further on and up)" % st_step)
	var si: int = ed.place("model:dungeon/stairs", Vector3(-24, 0, 20))
	ed.select(si)
	ed.pull_tab(0, 1)
	var st_dir := Vector3(st_step.x, 0, st_step.z).normalized()
	ed.drag_update(Vector3(-24, 30, 20) + st_dir * Vector2(st_step.x, st_step.z).length() * 2.6, Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	check(int(ed.map["pieces"][si].get("repeat", 1)) == 3, "...three flights (%s)" % ed.map["pieces"][si].get("repeat", 1))
	ed.undo()
	ed.undo()
	# Floors pull out both ways, into a grid
	var fl: int = ed.place("model:dungeon/floor_wood_large", Vector3(-20, 0, -12))
	ed.select(fl)
	var fw: float = Models.row_step2("dungeon/floor_wood_large").length()
	check(ed._tabs().size() == 4, "a selected floor has tabs on all four sides (%d)" % ed._tabs().size())
	ed.pull_tab(1, 1)
	ed.drag_update(Vector3(-20, 30, -12) + Models.row_step2("dungeon/floor_wood_large").normalized() * fw * 2.7, Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	ed.pull_tab(0, 1)
	ed.drag_update(Vector3(-20, 30, -12) + Models.row_step("dungeon/floor_wood_large").normalized() * fw * 1.6, Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var flp: Dictionary = ed.map["pieces"][fl]
	var tiles: int = ed.nodes[fl].find_children("*", "StaticBody3D", true, false).size()
	check(int(flp.get("repeat2", 1)) == 3 and int(flp.get("repeat", 1)) == 2 and tiles == 6, "...pulling two sides makes a 2 x 3 floor (%s x %s, %d tiles)" % [flp.get("repeat", 1), flp.get("repeat2", 1), tiles])
	check(MapData.clean({"pieces": [{"type": "model", "model": "dungeon/wall", "pos": [0, 0, 0], "repeat2": 5}]})["pieces"][0].get("repeat2", 1) == 1,
		"...but walls only ever repeat in a row")
	for u in 5:
		ed.undo()
	check(not ed.map["pieces"][fi].has("repeat"), "...undo takes it back")
	# ---- Paving, sidewalks and edgings (Ted, Nov 28) ----
	var PvGround = load("res://scripts/ground_block.gd")
	var pv_keys: Array = PvGround.KINDS.keys()
	check(pv_keys.slice(0, 11) == ["grass", "dirt", "gravel", "landscaping", "flowerbed", "sand", "parking", "parking_spot",
			"parking_accessible", "asphalt", "concrete"], "the ground kinds maps already use keep their numbers (new ones go at the end)")
	check(PvGround.PAVINGS.all(func(k): return PvGround._KIND_ID.has(k)) and PvGround._KIND_ID.has("sidewalk") and PvGround.EDGINGS.all(func(k): return PvGround.KINDS.has(k) and PvGround.EDGE_COLORS.has(k) and PvGround.DEFAULT_SIZES.has(k)),
			"every paving, the sidewalk and every edging is a ground kind with a look of its own")
	var pv_undo_mark: int = ed._undo.size()
	var pv_pieces_mark: int = ed.map["pieces"].size()
	# a sidewalk: one slab, a tab on every side; pulling one moves that side and leaves the opposite one put
	var pv_walk: int = ed.place("ground:sidewalk", Vector3(20, 0, 20))
	ed.select(pv_walk)
	check(ed._tabs().size() == 4 and ed.map["pieces"][pv_walk]["size"] == [1.5, 0.15, 1.5], "a new sidewalk is one slab with a tab on every side (%d tabs, %s)" % [ed._tabs().size(), ed.map["pieces"][pv_walk]["size"]])
	ed.pull_tab(3, -1)
	ed.drag_update(Vector3(20, 30, 13.2), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var pv_wp: Dictionary = ed.map["pieces"][pv_walk]
	check(pv_wp["size"] == [1.5, 0.15, 7.5] and pv_wp["pos"] == [20.0, 0.0, 17.0], "pulling a tab runs it out that way, the other end staying put (%s at %s)" % [pv_wp["size"], pv_wp["pos"]])
	# pulling the end and swinging out sideways turns a corner: a new piece, not one big rectangle
	ed.pull_tab(3, -1)
	ed.drag_update(Vector3(14.9, 30, 13.2), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var pv_wc: Dictionary = ed.map["pieces"][ed.map["pieces"].size() - 1]
	check(ed.map["pieces"].size() == pv_pieces_mark + 2 and pv_wc["type"] == "ground" and int(pv_wc["look"]) == pv_keys.find("sidewalk")
			and pv_wc["size"] == [4.5, 0.15, 1.5] and pv_wc["pos"] == [17.0, 0.0, 14.0] and ed.selected == ed.map["pieces"].size() - 1,
			"swinging out to the side turns a corner: a new run the same width, flush with the end, selected (%s at %s)" % [pv_wc["size"], pv_wc["pos"]])
	check(ed.map["pieces"][pv_walk]["size"] == [1.5, 0.15, 7.5], "...and the first run stays a run (%s)" % [ed.map["pieces"][pv_walk]["size"]])
	check(ed._slab_end(pv_wc, 2) and not ed._slab_end(pv_wc, 3), "...the new run's ends are its short sides")
	ed.select(pv_walk)
	ed.pull_tab(3, -1)
	ed.drag_update(Vector3(25.6, 30, 13.2), Vector3.DOWN, Vector2.ZERO)
	check(ed.map["pieces"].size() == pv_pieces_mark + 3, "...a corner the other way while the tab is held")
	ed.drag_update(Vector3(20.2, 30, 11.1), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	check(ed.map["pieces"].size() == pv_pieces_mark + 2 and ed.map["pieces"][pv_walk]["size"] == [1.5, 0.15, 9.5], "...which goes again when the mouse swings back in line (%d pieces, %s)" % [ed.map["pieces"].size() - pv_pieces_mark, ed.map["pieces"][pv_walk]["size"]])
	# a long side's tab just makes it wider
	ed.select(pv_walk)
	ed.pull_tab(2, 1)
	ed.drag_update(Vector3(23.2, 30, 5.0), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	check(ed.map["pieces"].size() == pv_pieces_mark + 2 and ed.map["pieces"][pv_walk]["size"] == [4.0, 0.15, 9.5], "pulling a long side's tab only widens it (%s)" % [ed.map["pieces"][pv_walk]["size"]])
	# an edging turns corners the same way, however thin
	var pv_edge: int = ed.place("ground:edge_rocks", Vector3(30, 0, 30))
	ed.select(pv_edge)
	ed.pull_tab(2, 1)
	ed.drag_update(Vector3(34.1, 30, 32.6), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var pv_ec: Dictionary = ed.map["pieces"][ed.map["pieces"].size() - 1]
	check(ed.map["pieces"][pv_edge]["size"] == [5.0, 0.14, 0.2] and pv_ec["size"] == [0.2, 0.14, 2.5] and is_equal_approx(pv_ec["pos"][0], 33.9) and is_equal_approx(pv_ec["pos"][2], 31.35),
			"a rock edging pulled out and round a corner meets itself at the corner (%s, then %s at %s)" % [ed.map["pieces"][pv_edge]["size"], pv_ec["size"], pv_ec["pos"]])
	var pv_rocks: MultiMeshInstance3D = ed.nodes[pv_edge].find_children("*", "MultiMeshInstance3D", true, false)[0]
	check(pv_rocks.multimesh.instance_count >= 20 and ed.nodes[pv_edge].find_children("*", "CollisionShape3D", true, false).size() == 1, "...made of pv_rocks nose to tail, with one box to bump into (%d pv_rocks)" % pv_rocks.multimesh.instance_count)
	# a floor's end tab turns a corner too (it used to only pull out a rectangle)
	var pv_tw: float = Models.row_step("dungeon/floor_tile_small").length()
	var pv_tile: int = ed.place("model:dungeon/floor_tile_small", Vector3(-30, 0, 30))
	ed.select(pv_tile)
	ed.pull_tab(0, 1)
	ed.drag_update(Vector3(-30 + pv_tw * 2.6, 30, 30 + pv_tw * 3.2), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var pv_tc: Dictionary = ed.map["pieces"][ed.map["pieces"].size() - 1]
	check(int(ed.map["pieces"][pv_tile].get("repeat", 1)) == 3 and not ed.map["pieces"][pv_tile].has("repeat2") and pv_tc.get("model", "") == "dungeon/floor_tile_small"
			and int(pv_tc.get("repeat", 1)) == 3 and is_equal_approx(absf(float(pv_tc["rot"][1])), 90.0)
			and is_equal_approx(pv_tc["pos"][0], -30 + pv_tw * 2.0) and is_equal_approx(pv_tc["pos"][2], 30 + pv_tw),
			"a floor pulled out and swung sideways turns a square corner beside its last tile (%s tiles, then %s more at %s turned %s)" % [ed.map["pieces"][pv_tile].get("repeat", 1), pv_tc.get("repeat", 1), pv_tc["pos"], pv_tc.get("rot", [])])
	# a grid of stone floor tiles becomes one paving block over the same ground
	ed.select(pv_tile)
	ed.map["pieces"][pv_tile]["repeat"] = 4
	ed.map["pieces"][pv_tile]["repeat2"] = 3
	ed.map["pieces"][pv_tile]["color"] = "#8080c0"
	ed._refresh_piece(pv_tile)
	var pv_tiles_tris := triangles(ed.nodes[pv_tile], [], "tiles")
	check(ed._is_stone_floor("dungeon/floor_tile_small") and not ed._is_stone_floor("dungeon/floor_wood_large") and not ed._is_stone_floor("dungeon/wall"), "stone floors can be turned into paving (wooden ones and walls can't)")
	ed.to_paving(false)
	var pv_block: Dictionary = ed.map["pieces"][pv_tile]
	var pv_th: float = Models.size("dungeon/floor_tile_small").y
	check(pv_block["type"] == "ground" and int(pv_block["look"]) == pv_keys.find("paving") and is_equal_approx(pv_block["size"][0], pv_tw * 4.0) and is_equal_approx(pv_block["size"][2], pv_tw * 3.0)
			and is_equal_approx(pv_block["size"][1], pv_th) and is_equal_approx(pv_block["pos"][0], -30 + pv_tw * 1.5) and is_equal_approx(pv_block["pos"][2], 30 + pv_tw) and pv_block.get("color", "") == "#8080c0",
			"a 4 x 3 floor becomes one paving block over the same ground, as tall, in the same colour (%s at %s)" % [pv_block["size"], pv_block["pos"]])
	var pv_paving_tris := triangles(ed.nodes[pv_tile], [], "paving")
	check(pv_paving_tris * 3 < pv_tiles_tris, "...for a fraction of the triangles (%d, from %d)" % [pv_paving_tris, pv_tiles_tris])
	ed.select(ed.map["pieces"].size() - 1)
	ed.to_paving(true)
	check(ed.map["pieces"].all(func(q): return q.get("model", "") != "dungeon/floor_tile_small"), "...and 'every floor like it' swaps the rest of them")
	# the dirt and path models become their own paintable ground kind (Ted, Dec 3)
	check(ed._ground_for("dungeon/floor_dirt_large") == "earth" and ed._ground_for("dungeon/floor_dirt_large_rocky") == "earth_rocky"
			and ed._ground_for("halloween/path_B") == "stepping_stones" and ed._ground_for("dungeon/floor_dirt_small_corner") == ""
			and PvGround.FROM_MODEL.values().all(func(k): return PvGround.KINDS.has(k)) and PvGround.FROM_MODEL.keys().all(func(m): return Models.size(m) != Vector3.ZERO),
			"dirt and path floors know which ground they become")
	var pv_dirt := {"type": "model", "model": "dungeon/floor_dirt_large", "pos": [40, 0, 40], "repeat": 2}
	ed.map["pieces"].append(pv_dirt)
	ed.nodes.append(ed._make_node(pv_dirt, ed.map["pieces"].size() - 1))
	ed.select(ed.map["pieces"].size() - 1)
	ed.to_paving(false)
	var pv_earth: Dictionary = ed.map["pieces"][ed.selected]
	var pv_da: float = Models.row_step("dungeon/floor_dirt_large", Vector3.ONE).length() * Models.row_step2("dungeon/floor_dirt_large", Vector3.ONE).length() * 2.0
	check(pv_earth["type"] == "ground" and int(pv_earth["look"]) == pv_keys.find("earth") and absf(pv_earth["size"][0] * pv_earth["size"][2] - pv_da) < 0.01,
			"a row of earth floor tiles becomes one earth ground block over the same ground (%s)" % [pv_earth["size"]])
	# an older map's "sidewalk" piece is the same sidewalk
	var pv_old_walk: Dictionary = MapData.clean({"pieces": [{"type": "sidewalk", "pos": [0, 0, 0], "size": [2, 0.18, 6]}]})["pieces"][0]
	ed.map["pieces"].append(pv_old_walk)
	ed.nodes.append(ed._make_node(pv_old_walk, ed.map["pieces"].size() - 1))
	ed.select(ed.map["pieces"].size() - 1)
	check(pv_old_walk["type"] == "sidewalk" and ed._tabs().size() == 4 and ed.nodes[ed.selected].find_child("Block", true, false) != null, "an older map's sidewalk piece still loads, drawn as the new sidewalk, with tabs")
	ed.map["pieces"].remove_at(ed.map["pieces"].size() - 1)
	ed.nodes.pop_back().free()
	ed.select(-1)
	while ed._undo.size() > pv_undo_mark:
		ed.undo()
	check(ed.map["pieces"].size() == pv_pieces_mark, "...and undo takes all of that back (%d pieces left over)" % (ed.map["pieces"].size() - pv_pieces_mark))
	# ---- Sara's list, Nov 28 ----
	# plain asphalt and concrete came up solid red in Creative: a block could read another instance's per-instance
	# shader values. Ground blocks have none now; a coloured block gets its own copy of the material.
	check(not "instance uniform" in PvGround.SHADER, "ground blocks keep no per-instance shader values (asphalt and concrete came up red)")
	var s28_a: Node3D = PvGround.make("asphalt", Vector3(6, 0.1, 6))
	var s28_b: Node3D = PvGround.make("asphalt", Vector3(3, 0.1, 3))
	var s28_red: Node3D = PvGround.make("asphalt", Vector3(6, 0.1, 6), Color(1, 0, 0))
	var s28_mat := func(n: Node3D) -> Material: return (n.find_child("Block", true, false) as MeshInstance3D).material_override
	check(s28_mat.call(s28_a) == s28_mat.call(s28_b) and s28_mat.call(s28_red) != s28_mat.call(s28_a),
			"...uncoloured blocks of a kind share one material and a coloured one has its own")
	for s28_n in [s28_a, s28_b, s28_red]:
		s28_n.free()
	check(pv_keys.slice(11, 24) == ["paving", "crazy", "cobbles", "pavers", "sidewalk", "edge_rocks", "edge_fence", "edge_logs", "edge_ceramic",
			"edge_brick", "edge_stone", "edge_hedge", "parking_double"] and PvGround._KIND_ID.has("parking_double"),
			"the two-row parking lot is a ground kind, added after the ones maps already use %s" % [pv_keys.slice(11, 24)])
	# town building F's solid core filled its recessed doorway
	var s28_core: Array = Models._building_core("city/building_F_withoutBase", Vector3.ONE)
	var s28_door := Vector3(0.0, 1.0, 2.3)
	var s28_wall := Vector3(-3.0, 1.0, 2.3)
	var s28_in := func(pt: Vector3) -> bool:
		for cs in s28_core:
			var bx: BoxShape3D = (cs as CollisionShape3D).shape
			var rel: Vector3 = pt - (cs as CollisionShape3D).position
			if absf(rel.x) < bx.size.x * 0.5 and absf(rel.y) < bx.size.y * 0.5 and absf(rel.z) < bx.size.z * 0.5:
				return true
		return false
	check(s28_core.size() > 1 and not s28_in.call(s28_door) and s28_in.call(s28_wall),
			"town building F's solid core leaves its set-back doorway open (%d boxes)" % s28_core.size())
	for cs in s28_core:
		cs.free()
	# preset styles: a rug's patterns, a vehicle's paints
	check(Models.styles("city/car_sedan").size() == 13 and Models.styles("furniture/rug_rectangle_stripes_A").size() == 11
			and Models.styles("dungeon/wall").is_empty(), "rugs and vehicles have preset styles, nothing else does (%d paints, %d rug patterns)"
			% [Models.styles("city/car_sedan").size() - 1, Models.styles("furniture/rug_rectangle_stripes_A").size() - 1])
	var s28_rug: Dictionary = MapData.clean({"pieces": [{"type": "model", "model": "furniture/rug_rectangle_stripes_A", "pos": [0, 0, 0], "style": 3, "fringe": false}]})["pieces"][0]
	var s28_plain: Dictionary = MapData.clean({"pieces": [{"type": "model", "model": "dungeon/wall", "pos": [0, 0, 0], "style": 3, "fringe": false},
			{"type": "model", "model": "city/car_sedan", "pos": [0, 0, 0], "style": 99, "fringe": false}]})
	check(int(s28_rug.get("style", 0)) == 3 and s28_rug.get("fringe", true) == false and not s28_plain["pieces"][0].has("style")
			and not s28_plain["pieces"][0].has("fringe") and int(s28_plain["pieces"][1]["style"]) == 12 and not s28_plain["pieces"][1].has("fringe"),
			"a map keeps a rug's style and its missing fringe, a vehicle's paint (within the list), and no style on anything else")
	# the woven rugs (finish_home.gd): every style its own design, the fringe comes off, and a chosen color dyes that one rug only
	var fin_sheets := {}
	for s in 11:
		Models.set_style({"style": s, "fringe": s % 2 == 0})
		var rg: Node3D = Models.instance("furniture/rug_rectangle_A")
		fin_sheets[(rg.find_child("m_h_pile", true, false) as MeshInstance3D).material_override.get_shader_parameter("sheet")] = rg.find_child("m_x_bristle", true, false) != null
		rg.free()
	Models.set_style({})
	var fin_rug: Node3D = Models.instance("furniture/rug_rectangle_A")
	var fin_other: Node3D = Models.instance("furniture/rug_rectangle_A")
	Models.recolor(fin_rug, Color.RED)
	Models.recolor(fin_rug, Color(0.2, 0.6, 0.3))
	var fin_dyes := func(n: Node3D) -> Array: return n.find_children("*", "MeshInstance3D", true, false).map(func(m): return m.material_override.get_shader_parameter("dye"))
	check(fin_sheets.size() == 11 and fin_sheets.values().count(true) == 6 and fin_dyes.call(fin_rug).all(func(d): return d != null and Color(d).is_equal_approx(Color(0.2, 0.6, 0.3)))
			and fin_dyes.call(fin_other).all(func(d): return d == null), "a rug has 11 designs, loses its fringe when asked, and takes a chosen color without coloring the next one (%d designs)" % fin_sheets.size())
	fin_rug.free()
	fin_other.free()
	Models.set_style({"style": 2})
	var s28_blue: Node3D = Models.instance("city/car_sedan")
	Models.set_style({})
	var s28_own: Node3D = Models.instance("city/car_sedan")
	var s28_body := func(n: Node3D) -> Mesh: return (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var s28_glass := func(n: Node3D) -> Material: return (n.find_children("*", "MeshInstance3D", true, false)[1] as MeshInstance3D).material_override
	check(s28_body.call(s28_blue) != s28_body.call(s28_own) and s28_glass.call(s28_blue) == s28_glass.call(s28_own),
			"a painted car has its own bodywork and the same glass")
	s28_blue.free()
	s28_own.free()
	# new pieces, and the graveyard back to the KayKit stones
	var S28Refined = load("res://scripts/refined_models.gd")
	var S28Props = load("res://scripts/prop_library.gd")
	check(S28Props.TYPES.has("snowball_bare") and S28Props.TYPES.has("snowball_small") and Models.has("halloween/post_lantern_base")
			and HollowBuildings.KINDS.has("den") and S28Refined.has("medieval/resource_lumber"),
			"the plain snowballs, the lantern post on a stone base, the demon den and the rebuilt lumber pile are there")
	var s28_den: Node3D = HollowBuildings.make("den", 0)
	check(s28_den.find_children("*", "CollisionShape3D", true, false).size() > 20 and s28_den.find_child("Glow", true, false) is OmniLight3D,
			"the demon den is solid, with a doorway, and its ember pit glows")
	# (Nov 29, v0.9.0: the iron maiden in its corner, lit; the chapel's tower, with the bell in it and a finial on top: a halo round a star)
	var n29_shapes := 0
	for cs in s28_den.find_children("*", "CollisionShape3D", true, false):
		if ((cs as CollisionShape3D).position - (load("res://scripts/demon_den.gd").MAIDEN + Vector3(0, 1.15, 0))).length() < 0.01:
			n29_shapes += 1
	check(n29_shapes == 1 and s28_den.find_child("MaidenGlow", true, false) is OmniLight3D, "the den has its iron maiden: solid, and lit")
	# (Ted's second look, Nov 29: no smoke of its own from the chimney, so a map can put any colour there; the
	# four pillars are drawn by the dressing now, in their own stone, and are still there to hide behind)
	var n29_pillars := 0
	for cs in s28_den.find_children("*", "CollisionShape3D", true, false):
		var n29_cp: Vector3 = (cs as CollisionShape3D).position
		if is_equal_approx(absf(n29_cp.x), 2.4) and (is_equal_approx(n29_cp.z, -1.6) or is_equal_approx(n29_cp.z, 2.8)) and (cs as CollisionShape3D).shape is BoxShape3D:
			n29_pillars += 1
	var n29_modes := []
	for n29_part in ["Dressing", "DressingInside"]:   # (perf.gd: what is inside the walls is its own mesh)
		var n29_dn := s28_den.get_node_or_null(n29_part) as MeshInstance3D
		if n29_dn == null:
			continue
		for n29_i in n29_dn.mesh.get_surface_count():
			var n29_md = (n29_dn.mesh.surface_get_material(n29_i) as ShaderMaterial).get_shader_parameter("mode")
			if (n29_dn.mesh.surface_get_material(n29_i) as ShaderMaterial).shader == load("res://scripts/flame_fx.gd").shader():
				n29_md = "flame"   # (the candles: the shared flame since Dec 14, flame_fx.gd, not PARTS mode 14)
			if not (n29_md in n29_modes):
				n29_modes.append(n29_md)
	# (fourth look: one pillar is broken off half way up: a stump, no hanging top, no rubble)
	check(s28_den.get_node_or_null("Chimney") != null and s28_den.get_node_or_null("FireL") != null and n29_pillars == 4
			and 11 in n29_modes and 12 in n29_modes and not (13 in n29_modes),
			"the den's chimney smokes (black, Ted, Dec 1); its four pillars stand (%d), one a broken stump, in their own stone; gums are flesh; no drips of blood anywhere" % n29_pillars)
	var d1_paint := false
	for d1_i in (s28_den.get_node("Decals") as MeshInstance3D).mesh.get_surface_count():
		if (s28_den.get_node("Decals") as MeshInstance3D).mesh.surface_get_material(d1_i) == load("res://scripts/den_graffiti.gd").material():
			d1_paint = true
	check(d1_paint and "flame" in n29_modes, "...graffiti on its outer walls, and the altar's candles burn (flames that move)")
	s28_den.free()
	# (Ted, Dec 4: "maybe make only 2, 1 per structure, that are big enough for both angels & demons, and
	# otherwise, they just fit the demons"; and no two broken windows alike). A capsule the size of each, crouched
	# for the angel, tried all across each broken window just over its sill and through the wall's depth.
	var w4_fits := func(wc: float, wu: float, sill: float, half_w: float, rad: float, tall: float) -> bool:
		var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
		var cap := CapsuleShape3D.new()
		cap.radius = rad
		cap.height = tall
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		for lift in [0.03, 0.1, 0.2, 0.35, 0.5]:
			var sx := -half_w
			while sx <= half_w + 0.001:
				var clear := true
				for dx in [-0.14, 0.0, 0.14]:
					q.transform = Transform3D(Basis(), Vector3(wc + dx, sill + lift + tall * 0.5, wu + sx))
					if not space.intersect_shape(q, 1).is_empty():
						clear = false
						break
				if clear:
					return true
				sx += 0.02
		return false
	var w4_out := []
	for w4 in [["chapel", 3.375, [[-1.0, 0.0, true], [1.0, 3.5, false]]], ["den", 3.875, [[1.0, -2.5, true], [-1.0, 2.5, false]]]]:
		var w4_b: Node3D = HollowBuildings.make(w4[0], 0)
		main.add_child(w4_b)
		await frames(3)
		for win: Array in w4[2]:
			var w4_c: float = win[0] * w4[1]
			var angel: bool = w4_fits.call(w4_c, win[1], 0.75, 0.45, 0.35, 1.7 * 0.62)
			var demon: bool = w4_fits.call(w4_c, win[1], 0.75, 0.45, 0.35 * preload("res://scripts/bodies.gd").scale_for("demon"), 1.7 * preload("res://scripts/bodies.gd").scale_for("demon"))   # (the standard demon: x1.1 since Dec 16)
			if not demon or angel != win[2]:
				w4_out.append("%s %s: angel %s, demon %s" % [w4[0], "left" if w4_c < 0.0 else "right", angel, demon])
		w4_b.free()
	check(w4_out.is_empty(), "a demon climbs in through every broken window of the chapel and the Den, an angel only through one of each %s" % str(w4_out))
	var n29_chapel: Node3D = HollowBuildings.make("chapel", 0)
	var n29_bell: Node3D = n29_chapel.get_node("Bell")
	check(HollowBuildings.size("chapel").y > 13.0 and n29_bell.position.y > 10.5 and n29_bell.position.z > 5.5,
			"the chapel has a bell tower up its front, the bell in it (%.1f m up; the chapel is %.1f m to the top of its finial)" % [n29_bell.position.y, HollowBuildings.size("chapel").y])
	# (Ted's second look: doors that open outward, a font of running water, hangings, relics hung from the roof)
	var n29_leaves := 0
	var n29_font := false
	var n29_statue := false   # (Dec 1: a gilded angel on a plinth across from the font)
	for cs in n29_chapel.find_children("*", "CollisionShape3D", true, false):
		var n29_cq: Vector3 = (cs as CollisionShape3D).position
		if n29_cq.z > 6.3 and n29_cq.y > 1.2 and n29_cq.y < 1.35:
			n29_leaves += 1
		if n29_cq.distance_to(Vector3(-2.85, 0.62, 4.85)) < 0.01:
			n29_font = true
		if n29_cq.distance_to(Vector3(2.8, 1.15, 4.85)) < 0.01:
			n29_statue = true
	var n29_cm := []
	var n29_cmesh: Mesh = (n29_chapel.get_node("Mesh") as MeshInstance3D).mesh
	for n29_j in n29_cmesh.get_surface_count():
		n29_cm.append((n29_cmesh.surface_get_material(n29_j) as ShaderMaterial).get_shader_parameter("mode"))
	# (the font's water, still and falling, is a mesh of its own since Dec 24: finish2_b14.gd)
	var n29_wet := []
	var n29_water := n29_chapel.get_node_or_null("Finish/FinishWater") as MeshInstance3D
	if n29_water != null:
		for n29_j in n29_water.mesh.get_surface_count():
			n29_wet.append(n29_water.mesh.surface_get_material(n29_j))
	var n29_b14 := load("res://scripts/finish2_b14.gd")
	var n29_flows: bool = n29_b14.material("i_marble") in n29_wet and n29_b14.material("x_glass") in n29_wet and n29_water.get_aabb().get_center().distance_to(Vector3(-2.85, 1.25, 4.85)) < 0.3
	# (third look: the leaves, their ironwork, the chandelier, the relics, the finial and the rose's ring are fine
	# work in nodes of their own, as the Den's dressing is: chapel_dress.gd)
	var n29_fine := []
	var n29_fmats := []
	for n29_part in ["Dressing", "DressingInside"]:   # (perf.gd: what is inside the walls is its own mesh)
		var n29_dm := n29_chapel.get_node_or_null(n29_part) as MeshInstance3D
		if n29_dm == null:
			continue
		for n29_j in n29_dm.mesh.get_surface_count():
			var n29_fmat := n29_dm.mesh.surface_get_material(n29_j) as ShaderMaterial
			if not (n29_fmat in n29_fmats):
				n29_fmats.append(n29_fmat)
				n29_fine.append(n29_fmat.get_shader_parameter("mode"))
	var n29_doors := n29_chapel.get_node_or_null("Doors") as MeshInstance3D
	check(n29_leaves == 2 and n29_font and n29_flows and HollowBuildings.SANCT in n29_cm and HollowBuildings.TAPESTRY in n29_cm and HollowBuildings.STAINED in n29_cm
			and n29_doors != null and n29_doors.mesh.surface_get_material(0) != null and n29_fine.size() == 8 and n29_chapel.get_node_or_null("Candles") is OmniLight3D
			and n29_chapel.get_node_or_null("StarLight") is OmniLight3D and n29_statue
			and is_equal_approx((n29_chapel.get_node("Candles") as OmniLight3D).light_specular, 0.0),
			"the chapel's two door leaves stand open outside it, solid; it has a font of water by the door and a statue across from it, stars that give light, an inlaid sanctuary floor, hangings, and its fine work (gold, the relic's own gold, iron, wax, flames, a star, gems, carved stone: %d)" % n29_fine.size())
	var n29_fr: Node3D = Models.instance("furniture/pictureframe_small_B")
	var n29_pic := n29_fr.find_child("Picture", true, false) as MeshInstance3D
	check(n29_pic != null and n29_pic.material_override is ShaderMaterial and (n29_pic.material_override as ShaderMaterial).get_shader_parameter("scene") == 1,
			"a picture frame's own painting moves (the sea: its own shader)")
	n29_fr.free()
	n29_chapel.free()
	var N29Vehicles = load("res://scripts/vehicles.gd")
	var n29_plates := {}
	for n29_id: String in N29Vehicles.BUILDERS:
		n29_plates[N29Vehicles.PLATES.get(n29_id, "")] = true
	check(n29_plates.size() == N29Vehicles.BUILDERS.size() and not n29_plates.has(""), "every vehicle has a number plate of its own (%d)" % n29_plates.size())
	var n29_across := []
	for n29_id: String in N29Vehicles.BUILDERS:
		n29_across.append_array(N29Vehicles.across_wheels(n29_id).map(func(s: String) -> String: return n29_id + ": " + s))
	check(n29_across.is_empty(), "nothing is drawn across any vehicle's wheel openings (Ted, Dec 14: the grey bars down through the buses' front wheel wells) %s" % str(n29_across))
	check(S28Refined.has("halloween/bench") and S28Refined.has("halloween/crypt") and S28Refined.has("halloween/pumpkin_orange")
			and S28Refined.has("halloween/bone_A") and S28Refined.has("halloween/bone_B") and S28Refined.has("halloween/bone_C") and not S28Refined.has("halloween/path_A")
			and S28Refined.has("halloween/post_lantern") and S28Refined.has("halloween/lantern_standing"),
			"the graveyard is hand-built again (Dec 9 night: graveyard_stone/props/small.gd; the loose bones Dec 20, graveyard_bones.gd; Paths A-D stay KayKit)")
	check(HollowBuildings.size("curb").is_equal_approx(Vector3(2.0, 0.45, 0.45)), "a curb is the road pieces' own kerb: 0.45 m wide and tall (%s)" % HollowBuildings.size("curb"))
	check(MapData.MAX_GRID >= 1600 and MapData.MAX_REPEAT >= 200, "floors pull out further (%d in a row, %d in a floor)" % [MapData.MAX_REPEAT, MapData.MAX_GRID])
	# Esc in Creative asks before leaving (Ted, Nov 28)
	ed.placing = ""
	var esc_key := InputEventKey.new()
	esc_key.physical_keycode = KEY_ESCAPE
	esc_key.keycode = KEY_ESCAPE
	esc_key.pressed = true
	# (Ted, Nov 29: with something selected, the first Esc only lets go of it)
	ed.select(0)
	var esc_had: bool = ed.selected == 0
	ed._key(esc_key)
	check(esc_had and ed.selected == -1 and not ed.leave_asked(), "Esc with a piece selected lets go of it, and asks nothing")
	ed._key(esc_key)
	# ---- Dec 1: Animate in Creative, sizes you can type, what Back to Creative leaves playing
	var d1_map: Dictionary = ed.map.duplicate(true)
	var d1_i: int = ed.place("prop:medieval/target", Vector3(3, 0, 3))
	ed.select(d1_i)
	ed.animate_selected()
	var d1_n: Node3D = ed.nodes[d1_i]
	check(d1_n.find_child("FaceMark", true, false) != null and d1_n.find_children("PropAnim", "", true, false).size() == 1
			and (d1_n.find_child("PropAnim", true, false)._p["stuck"] as Array).size() == 3, "Animate has arrows strike the target, right there in Creative")
	ed._prop_size.value = 150
	check(is_equal_approx(float(ed.piece(d1_i).get("scale", 1.0)), 1.5) and ed._prop_dims.text.contains("m (wide"), "a prop's size can be typed (%s)" % ed._prop_dims.text)
	ed.reset_size()
	check(is_equal_approx(float(ed.piece(d1_i).get("scale", 1.0)), 1.0), "...and put back to its original with one button")
	var d1_t: int = ed.place("prop:band_trumpet", Vector3(5, 0, 3))
	var d1_g: int = ed.place("prop:band_guitar", Vector3(6, 0, 3))
	ed.animate(d1_t)
	ed.animate(d1_g)
	var d1_bp = PropLib.PropAnims.BandPlayer
	check(ed.nodes[d1_t].find_child("Band", true, false).on and ed.nodes[d1_g].find_child("Band", true, false).on, "several instruments can play at once in Creative")
	ed.stop_animating()
	check(ed.nodes[d1_t].find_child("Band", true, false) == null and not d1_bp.any_playing(), "...and one button stops them all")
	var d1_x: int = ed.place("prop:powder_keg", Vector3(8, 0, 3))
	var d1_before := JSON.stringify(ed.map)
	ed.animate(d1_x)
	for d1_f in 400:
		await process_frame
		if not (ed.nodes[d1_x] as Node).has_meta("going_off"):
			break
		if d1_f > 60:
			OS.delay_msec(12)
	check(not (ed.nodes[d1_x] as Node).has_meta("going_off") and JSON.stringify(ed.map) == d1_before, "a powder keg goes off in Creative and is back where it stood, the map unchanged")
	ed.map = d1_map
	ed._rebuild_all()
	ed.select(-1)
	for d1_w: String in ["city/car_wreck_old", "city/car_wreck_front", "city/car_wreck_side", "city/car_wreck_burnt"]:
		check(Models.has(d1_w) and Models.make_row(d1_w, Vector3.ONE, 1, 1, 0, false, 0.0).find_child("Body", true, false) != null, "there is a %s" % Models.label(d1_w))
	check(HollowBuildings.make("music", 0).find_child("Dressing", true, false) != null and HollowBuildings.size("ruin").y > 8.0, "there is a music store, and the ruin has its gable and chimney")
	check(ed.leave_asked() and ed._leave_buttons.get_child_count() >= 3, "Esc in Creative asks whether to leave (save and leave, leave, keep building)")
	var del_key := InputEventKey.new()
	del_key.physical_keycode = KEY_DELETE
	del_key.pressed = true
	var pieces_then: int = ed.map["pieces"].size()
	ed._key(del_key)
	ed._key(esc_key)
	check(not ed.leave_asked() and ed.map["pieces"].size() == pieces_then and ed.ui.visible, "...Esc again keeps building, and no other key gets through while it asks")
	# ---- Sara's notes "Claude #42953" and her tree pictures (Nov 28) ----
	# selecting several pieces and resizing them together
	var n42_a: int = ed.place("model:dungeon/wall", Vector3(40, 0, 40))
	var n42_b: int = ed.place("model:dungeon/wall", Vector3(44, 0, 40))
	ed.select(n42_a)
	ed.toggle_member(n42_b)
	ed.begin("scale")
	ed.drag_update(Vector3.ZERO, Vector3.DOWN, ed._drag_mouse + Vector2(167, 0))
	ed._end_drag(true)
	var n42_sa: Vector3 = MapData.vec(ed.map["pieces"][n42_a].get("size", [1, 1, 1]))
	var n42_sb: Vector3 = MapData.vec(ed.map["pieces"][n42_b].get("size", [1, 1, 1]))
	var n42_pb: Vector3 = MapData.vec(ed.map["pieces"][n42_b]["pos"])
	check(n42_sa.is_equal_approx(Vector3.ONE * 2.0) and n42_sb.is_equal_approx(n42_sa) and is_equal_approx(n42_pb.x, 48.0),
			"pieces selected together resize together, keeping their places in the whole (%s %s, x %.2f)" % [n42_sa, n42_sb, n42_pb.x])
	ed.delete_selected()
	ed.select(-1)
	# the fresh grave: the last ground kind (a map stores a kind as its place in the list), heaped, facing up
	check(PvGround.KINDS.keys().find("parking_double") + 1 == PvGround.KINDS.keys().find("grave_mound") and PvGround.KINDS.keys().find("grave_mound") + 1 == PvGround.KINDS.keys().find("hell_cinders") and PvGround.KINDS.keys().find("hell_bed") + 1 == PvGround.KINDS.keys().find("earth")
			and PvGround.KINDS.keys().find("red_earth") + 1 == PvGround.KINDS.keys().find("grass_messy") and PvGround.KINDS.keys().find("grass_meadow") + 1 == PvGround.KINDS.keys().find("hedge_tall")
			and PvGround.KINDS.keys().find("border_cliff") + 1 == PvGround.KINDS.keys().find("hedge_tall_blossom")
			and PvGround.KINDS.keys().find("border_bones") + 1 == PvGround.KINDS.keys().find("edge_quartz")
			and PvGround.KINDS.keys().slice(PvGround.KINDS.keys().find("edge_hellfire") + 1) == PvGround.SOFT + ["border_cottages", "edge_books", "marble", "granite", "lava_flags", "lava_pool", "bark_chips", "edge_curb", "edge_privacy", "holy_pool"]
			and PvGround.KINDS.keys().all(func(k: String) -> bool: return k.begins_with("edge_") or k in PvGround.SOFT or k in PvGround.BORDERS or PvGround._KIND_ID.has(k)),
			"new ground kinds are added at the end of the list (the fresh grave, hell's, the natural floors, the world border's, its heavenly and hellish ones, the quartz and hellfire edgings, foam and clouds, then the cottage backs, the row of books, marble and granite, hell's lava, the curb, the privacy fence, holy water)")
	var n42_grave: Node3D = PvGround.make("grave_mound", Vector3(1.0, 0.3, 2.1))
	var n42_gm: ArrayMesh = (n42_grave.find_child("Block", true, false) as MeshInstance3D).mesh
	var n42_ga: Array = n42_gm.surface_get_arrays(0)
	var n42_gv: PackedVector3Array = n42_ga[Mesh.ARRAY_VERTEX]
	var n42_gi: PackedInt32Array = n42_ga[Mesh.ARRAY_INDEX]
	var n42_up := 0
	var n42_peak := 0.0
	for n42_t in range(0, n42_gi.size(), 3):
		# (Godot's front is clockwise: seen from above, such a triangle's right-handed cross points down)
		if (n42_gv[n42_gi[n42_t + 1]] - n42_gv[n42_gi[n42_t]]).cross(n42_gv[n42_gi[n42_t + 2]] - n42_gv[n42_gi[n42_t]]).y < 0.0:
			n42_up += 1
		n42_peak = maxf(n42_peak, n42_gv[n42_gi[n42_t]].y)
	check(n42_up > n42_gi.size() / 3 * 0.95 and n42_peak > 0.2 and n42_peak < 0.36, "a fresh grave is a heap of dirt you see from above (%d of %d faces up, %.2f m high)" % [n42_up, n42_gi.size() / 3, n42_peak])
	n42_grave.free()
	# asphalt's edges are square: laid side by side there is no groove between two blocks
	var n42_road: Node3D = PvGround.make("asphalt", Vector3(4, 0.1, 4))
	var n42_rb := mesh_box(n42_road)
	var n42_corner := false
	for n42_v: Vector3 in ((n42_road.find_child("Block", true, false) as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if n42_v.y > 0.1 - 0.002 and absf(n42_v.x) > 2.0 - 0.002:
			n42_corner = true
	check(n42_corner and is_equal_approx(n42_rb.size.x, 4.0), "asphalt blocks have square edges (no seam between two)")
	n42_road.free()
	# a hedge edging is covered in leaves
	var n42_hedge: Node3D = PvGround.make("edge_hedge", Vector3(2, 0.38, 0.32))
	var n42_leaves := 0
	for n42_m in n42_hedge.find_children("*", "MultiMeshInstance3D", true, false):
		n42_leaves += (n42_m as MultiMeshInstance3D).multimesh.instance_count
	check(n42_leaves > 600, "the hedge edging is covered in leaves (%d)" % n42_leaves)
	n42_hedge.free()
	# curbs take a condition and a colour; paths A to D are the originals again
	var n42_curb: Dictionary = MapData.clean({"pieces": [{"type": "building", "kind": "curb_corner", "pos": [0, 0, 0], "look": 5, "color": "#aa3322"}]})["pieces"].filter(func(q): return q["type"] == "building")[0]
	check(n42_curb["look"] == 5 and n42_curb.get("color", "") == "#aa3322", "a curb keeps its condition and colour in a map (%s)" % [n42_curb])
	var n42_cn: Node3D = HollowBuildings.make("curb_corner", 5)
	check(n42_cn.find_children("*", "MeshInstance3D", true, false).size() == 1, "a curved curb is one piece")
	n42_cn.free()
	check(not S28Refined.has("halloween/path_A") and not S28Refined.has("halloween/path_D") and Models.has("halloween/path_A"), "paths A to D are the original models again")
	# vehicle lights: a round lens and its own beam for each headlamp, no glare off the tail lamps
	var n42_lights: Node3D = Models.car_lights("city/car_sedan")
	var n42_spots: Array = n42_lights.find_children("*", "SpotLight3D", true, false)
	var n42_tails: Array = n42_lights.find_children("*", "OmniLight3D", true, false)
	var n42_lens: Array = n42_lights.find_children("*", "MeshInstance3D", true, false)
	check(n42_spots.size() == 2 and (n42_spots[0] as SpotLight3D).spot_angle < 15.0 and not is_equal_approx((n42_spots[0] as Node3D).rotation.y, (n42_spots[1] as Node3D).rotation.y)
			and absf((n42_spots[0] as Node3D).position.x - (n42_spots[1] as Node3D).position.x) > 0.8,
			"a car has two headlight beams, one from each lamp, narrow and turned apart")
	check(n42_tails.size() == 2 and n42_tails.all(func(l): return (l as OmniLight3D).light_specular == 0.0) and n42_lens.size() == 4
			and n42_lens.all(func(l): return (l as MeshInstance3D).mesh is CylinderMesh), "...round lenses, and tail lamps that throw no glare on the boot")
	n42_lights.free()
	var n42_bike: Node3D = Models.car_lights("city/car_motorcycle")
	check(n42_bike.find_children("*", "SpotLight3D", true, false).size() == 1, "a motorcycle has one headlight")
	n42_bike.free()
	# (Dec 29: the pickup's lamps go round its corners, so the lens itself glows, not a round disc laid on it)
	var n42_truck: Node3D = Models.car_lights("city/car_pickup")
	var n42_shown: Array = n42_truck.find_children("*", "MeshInstance3D", true, false).filter(func(l): return (l as MeshInstance3D).visible)
	check(n42_truck.find_children("*", "SpotLight3D", true, false).size() == 2 and n42_truck.find_children("*", "OmniLight3D", true, false).size() == 2 and n42_shown.size() == 2
			and n42_shown.all(func(l): return (l as MeshInstance3D).mesh is ArrayMesh), "the pickup's lamps light up in their own shape, two beams in front and two red lamps behind")
	n42_truck.free()
	var n42_room := AABB()
	for n42_p: Vector3 in Models.faces("city/car_pickup"):
		n42_room = n42_room.expand(n42_p)
	check(n42_room.size.x <= 2.3 and n42_room.size.y <= 2.1 and n42_room.size.z <= 6.5, "...and it stands on no more ground than a parking space on the old maps has (%s)" % n42_room.size)
	# the waterfall (Ted, Dec 2 / Dec 8): four looks, a cliff to bump into, open water, room behind the curtain, a loop of sound
	var wf_ok := 0
	var wf_W = HollowBuildings.Waterfall
	for wf_look in 4:
		var wf: Node3D = HollowBuildings.make("waterfall", wf_look)
		var wf_boxes := wf.find_children("*", "CollisionShape3D", true, false)
		var wf_tris := 0
		for wf_mi in wf.find_children("*", "MeshInstance3D", true, false):
			var wf_m: Mesh = (wf_mi as MeshInstance3D).mesh
			for wf_s in wf_m.get_surface_count():
				var wf_a := wf_m.surface_get_arrays(wf_s)
				wf_tris += (wf_a[Mesh.ARRAY_INDEX].size() if wf_a[Mesh.ARRAY_INDEX] != null else wf_a[Mesh.ARRAY_VERTEX].size()) / 3
		# a standing player fits between the cliff and the falling water, and the pool has nothing to bump into
		var wf_free := func(p: Vector3) -> bool:
			for wf_c in wf_boxes:
				var wf_sz: Vector3 = (wf_c.shape as BoxShape3D).size + Vector3(0.6, 0.0, 0.6)
				if AABB(wf_c.position - wf_sz * 0.5, wf_sz).has_point(p):
					return false
			return true
		var wf_snd: AudioStreamPlayer3D = wf.get_node("Rush")
		if wf_boxes.size() == 4 and wf_tris < STRUCTURE_TRIANGLES and wf_free.call(Vector3(0, 1.0, -0.2)) and wf_free.call(Vector3(0, 0.5, wf_W.POOL_Z)) 				and wf_W.fall_z(1.8) > 0.7 and wf_W.fall_z(0.0) < wf_W.POOL_Z + wf_W.POOL_R and (wf_snd.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD:
			wf_ok += 1
		wf.free()
	check(wf_ok == 4 and HollowBuildings.scalable("waterfall") and HollowBuildings.KINDS.has("waterfall"),
			"the waterfall: four looks, a cliff, room to stand behind the water, a wadeable pool and a looping rush (%d of 4)" % wf_ok)
	# the Rainbow valley scenery: the lake and the waterfall under the bow, and every scenery a map can pick is one the game draws
	var rv_B = load("res://scripts/backdrop.gd")
	var rv: Node3D = rv_B.make("rainbow", 30.0, "Valley test")
	check(rv.get_node_or_null("ValleyLake") != null and rv.get_node_or_null("ValleyFall") != null and rv_B.KINDS == MapData.BACKDROPS
			and rv_B.NAMES.size() == rv_B.KINDS.size(), "Rainbow valley: a lake and a waterfall, and the scenery lists agree")
	rv.free()
	# the floating island (Heaven's Gate): looks only, its rim always past the walls, the farmland far below
	var fi_ok := 0
	for fi_half in [10.0, 28.0, 70.0]:
		var isle: Node3D = rv_B.make("island", fi_half, "Island test %d" % fi_half)
		var fi_rim: PackedFloat32Array = rv_B.island_outline(fi_half, 77, 240)
		var fi_clear := true
		for i in 240:
			var d := Vector2(cos(TAU * i / 240.0), sin(TAU * i / 240.0))
			fi_clear = fi_clear and fi_rim[i] >= (fi_half + 1.5) / maxf(absf(d.x), absf(d.y)) + rv_B.ISLAND_MIN_RIM - 0.01
		if fi_clear and isle.find_children("*", "CollisionObject3D", true, false).is_empty() and isle.get_node_or_null("IslandTop") != null \
				and isle.get_node_or_null("CloudBank") != null and (isle.get_node("Farmland") as Node3D).position.y < -100.0:
			fi_ok += 1
		isle.free()
	check(fi_ok == 3, "the floating island: nothing to stand on, its edge past the walls all round, the farmland far below (%d of 3)" % fi_ok)
	# the hellscape (Dec 20): looks only, the lava a few metres down, the platform's edge past the walls, bubbles but not on Low
	var hs_G = load("res://scripts/graphics.gd")
	var hs_q: int = hs_G.quality
	var hs_ok := 0
	for hs_case in [[0, 10.0], [1, 28.0], [2, 70.0]]:
		hs_G.quality = hs_case[0]
		var hs: Node3D = rv_B.make("hellscape", hs_case[1], "Hell test %d" % hs_case[0])
		var hs_lava := hs.get_node_or_null("Lava") as Node3D
		var hs_top := hs.get_node_or_null("PlatformTop") as MeshInstance3D
		var hs_edge_ok := hs_top != null and hs_top.mesh.get_aabb().position.x <= -(float(hs_case[1]) + 1.5 + 0.8)
		var hs_bub := hs.get_node_or_null("LavaBubbles") != null
		# (Dec 21 RL note: a jagged rim like the floating island's, always past the walls; no posts and chains, no castle;
		# the mesas are small volcanoes, in the volcanoes' mesh with their lava)
		var hs_S = load("res://scripts/hellscape.gd")
		var hs_rim: PackedFloat32Array = hs_S.outline(float(hs_case[1]), 77, 240, rv_B)
		var hs_lo := INF
		var hs_hi := 0.0
		var hs_clear := true
		for i in 240:
			var d := Vector2(cos(TAU * i / 240.0), sin(TAU * i / 240.0))
			var past: float = hs_rim[i] - (float(hs_case[1]) + 1.5) / maxf(absf(d.x), absf(d.y))
			hs_clear = hs_clear and past >= hs_S.RIM_MIN - 0.01
			hs_lo = minf(hs_lo, past)
			hs_hi = maxf(hs_hi, past)
		var hs_new: bool = hs_clear and hs_hi - hs_lo > 2.0 and hs_hi < hs_S.EDGE + hs_S.MOAT * 0.45 and hs.get_node_or_null("Chains") == null \
				and hs.get_node_or_null("EdgePosts") == null and hs.get_node_or_null("CastleFires") == null and not hs.has_meta("castle_at") \
				and hs.get_node_or_null("LavaFalls") == null and hs.get_node_or_null("Volcanoes") != null and (hs.get_meta("small_volcano_at") as Array).size() == 3
		if hs.find_children("*", "CollisionObject3D", true, false).is_empty() and hs_lava != null and hs_lava.position.y < -2.0 \
				and hs_lava.position.y > -8.0 and hs_edge_ok and hs_bub == (hs_case[0] > 0) and hs.get_node_or_null("FarRock") != null \
				and hs.get_node_or_null("Braziers") != null and hs.get_node_or_null("BrazierFires") != null and hs_new:
			hs_ok += 1
		hs.free()
	hs_G.quality = hs_q
	check(hs_ok == 3 and "hellscape" in rv_B.KINDS, "the hellscape: nothing to stand on, lava a few metres down, a jagged rim past the walls, no posts or castle, small volcanoes, bubbles above Low (%d of 3)" % hs_ok)
	# trees: the new kinds, eight seasons, fallen leaves, a bare winter, a pine green to its tip
	var n42_Trees = HollowBuildings.Trees
	var n42_built := 0
	for n42_k in HollowBuildings.TREES:
		for n42_look in 8:
			var n42_t: Node3D = HollowBuildings.make(n42_k, n42_look)
			var n42_shapes := n42_t.find_children("*", "CollisionShape3D", true, false).filter(func(c): return c.name != "Crown").size()   # (one; hell's trees one per stretch of trunk and limb: Ted, Dec 2)
			if n42_t.find_children("*", "MeshInstance3D", true, false).size() > 0 and (n42_shapes == 1 or ((n42_k.begins_with("evil_tree") or n42_k.begins_with("swing_oak") or n42_k.begins_with("palm")) and n42_shapes >= 5)):
				n42_built += 1
			n42_t.free()
	check(HollowBuildings.TREES.size() == 18 and n42_built == 18 * 8 and n42_Trees.LOOKS.size() == 8 and n42_Trees.LOOKS[0] == "Summer" and n42_Trees.LOOKS[3] == "Late autumn",
			"seven kinds of tree in eight seasons (six more palms, and three of hell's in its fires), the first four where old maps have them (%d built)" % n42_built)
	var n42_red: Node3D = HollowBuildings.make("maple", 6)
	var n42_bare: Node3D = HollowBuildings.make("oak", 7)
	var n42_green: Node3D = HollowBuildings.make("oak", 0)
	var n42_hell: Node3D = HollowBuildings.make("evil_tree_large", 0)
	var n42_hit := 0
	for n42_c in n42_hell.find_children("*", "CollisionShape3D", true, false):
		var n42_cs: CollisionShape3D = n42_c
		if n42_cs.shape is CapsuleShape3D and n42_cs.position.y > 3.5:
			n42_hit += 1
	check(n42_hit >= 5, "the hellwood is solid up its trunk and along its big limbs, not only a short post (%d capsules above 3.5 m)" % n42_hit)
	n42_hell.free()
	check(n42_red.has_node("Fallen") and not n42_green.has_node("Fallen") and n42_bare.find_children("*", "MultiMeshInstance3D", true, false).is_empty(),
			"an autumn tree has fallen leaves round its foot, a summer one hasn't, and a winter one has no leaves at all")
	n42_red.free()
	n42_bare.free()
	n42_green.free()
	var n42_season: Dictionary = MapData.clean({"pieces": [{"type": "building", "kind": "maple", "pos": [0, 0, 0], "look": 6}]})["pieces"].filter(func(q): return q["type"] == "building")[0]
	check(n42_season["look"] == 6 and MapData.clean({"pieces": [{"type": "building", "kind": "cottage", "pos": [0, 0, 0], "look": 6}]})["pieces"].filter(func(q): return q["type"] == "building")[0]["look"] == 3,
			"a map keeps a tree's season (buildings still have four looks)")
	var n42_birch: Node3D = HollowBuildings.make("birch", 0)
	check((n42_birch.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override is ShaderMaterial, "birch bark has its own speckled shader")
	n42_birch.free()
	var n42_pine: Node3D = Models.instance("halloween/tree_pine_green_large")
	var n42_top := 0.0
	var n42_green_top := 0.0
	for n42_mi: MeshInstance3D in n42_pine.find_children("*", "MeshInstance3D", true, false):
		var n42_box: AABB = n42_mi.transform * n42_mi.mesh.get_aabb()
		n42_top = maxf(n42_top, n42_box.end.y)
		var n42_cols = (n42_mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if n42_cols != null and n42_cols.size() > 0 and n42_cols[0].g > n42_cols[0].r * 1.2:
			n42_green_top = maxf(n42_green_top, n42_box.end.y)
	check(n42_green_top > n42_top * 0.97, "a pine is green to its very tip (boughs to %.2f of %.2f m)" % [n42_green_top, n42_top])
	n42_pine.free()
	# a palm's coconuts: painted on in Creative, real loose props in a game
	var n42_palm: Node3D = HollowBuildings.make("palm", 0)
	check(n42_palm.has_node("Coconuts") and n42_Trees.coconut_spots().size() == 4, "a palm has coconuts under its crown")
	var n42_nut := Node3D.new()
	n42_nut.add_child(load("res://scripts/tropical_fruit.gd").make("fruit_coconut_green"))
	var n42_one: MeshInstance3D = n42_nut.find_children("*", "MeshInstance3D", true, false)[0]
	var n42_four: MeshInstance3D = n42_palm.get_node("Coconuts")
	check(n42_four.mesh.get_faces().size() == n42_one.mesh.get_faces().size() * 4 and n42_four.material_override == n42_one.material_override,
			"and they are the coconut prop's own")
	n42_nut.free()
	n42_palm.free()
	# Shift + wheel turns what you're about to place; arrow keys nudge the selected piece
	ed.placing = "model:dungeon/wall"
	ed.wheel_turn(15.0)
	ed.wheel_turn(15.0)
	ed.wheel_turn(15.0)
	var ti: int = ed.place("model:dungeon/wall", Vector3(-8, 0, 12))
	check(is_equal_approx(float(ed.map["pieces"][ti].get("rot", [0, 0, 0])[1]), 45.0), "Shift + wheel turns a piece before it's placed (%s)" % [ed.map["pieces"][ti].get("rot")])
	ed.placing = ""
	ed.place_yaw = 0.0
	ed.select(ti)
	ed.wheel_turn(-15.0)
	check(is_equal_approx(float(ed.map["pieces"][ti]["rot"][1]), 30.0), "...and turns a selected one too (%s)" % [ed.map["pieces"][ti]["rot"]])
	var before_n: Vector3 = MapData.vec(ed.map["pieces"][ti]["pos"])
	ed.nudge(KEY_UP, false)
	ed.nudge(KEY_PAGEUP, true)
	var moved_n: Vector3 = MapData.vec(ed.map["pieces"][ti]["pos"]) - before_n
	check(is_equal_approx(moved_n.length_squared(), ed.grid * ed.grid + 0.0001) and is_equal_approx(moved_n.y, 0.01),
		"arrow keys nudge it one snap step, Alt + Page Up a centimetre up (%s)" % moved_n)
	# The see-through preview of what you're about to place
	ed.placing = "model:halloween/crypt"
	ed._update_preview()
	check(is_instance_valid(ed._preview) and ed._preview.find_children("*", "CollisionObject3D", true, false).all(func(c): return c.collision_layer == 0),
		"picking a piece shows a see-through preview that nothing bumps into")
	ed.placing = ""
	ed._update_preview()
	check(ed._preview == null, "...gone once nothing's picked")
	var with_pics: int = ed._palette_buttons.filter(func(e): return e[0].icon != null).size()
	check(with_pics == ed._palette_buttons.size(), "every piece in the palette has a picture (%d of %d)" % [with_pics, ed._palette_buttons.size()])
	# Settings from Creative: the panel shows (it lives on the HUD layer Creative hides), and Esc closes it
	main.open_settings_from_editor()
	await frames(2)
	check(main.menus.at("settings") and main.menus.is_visible_in_tree(), "Settings opens over Creative and can be seen")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	for d1_f in 40:   # (a slow machine takes its input a few frames late)
		await frames(1)
		if not main.menus.at("settings"):
			break
	check(main.menus.base == "" and ed.ui.visible and not main.hud_layer.visible, "...and Esc goes back to building, everything still there")
	ed.dirty = false
	ed._try_exit()
	await frames(3)

	# ---- Triangle budget (Ted, Nov 26: keep an eye on polygon counts without anyone having to ask) ----
	# Every prop stays under PROP_TRIANGLES, and no sphere or ring anywhere is left at Godot's default detail
	# (64 x 32: about 4,000 triangles each; 324 of them were most of the Town map's 1.65 million).
	var heavy := []
	var defaults := []
	var biggest := ["", 0]
	for t in PropLib.type_names():
		var v := PropLib.make_visual(t)
		var tris := triangles(v, defaults, t)
		if tris > biggest[1]:
			biggest = [t, tris]
		if tris > PROP_TRIANGLES:
			heavy.append("%s (%d)" % [t, tris])
		v.free()
	# Structures, walk-in buildings (trees, gates, signs) and ground blocks: under STRUCTURE_TRIANGLES. Built into
	# the scene, so the ones that make their own parts when they arrive (traffic lights) count in full.
	# Land templates (Ted, Dec 2): every kind makes playable ground, gentle in the middle, level by the walls
	var Terrain = load("res://scripts/terrain.gd")
	for biome in Terrain.BIOMES:
		for half in [28.0, 120.0]:
			var t: Dictionary = Terrain.generate(biome, half, 5)
			var hh: PackedFloat32Array = Terrain.unpack(t)
			var tn := int(t["n"])
			var tstep := float(t["step"])
			var steep := 0.0
			for j in tn - 1:
				for i in tn - 1:
					steep = maxf(steep, maxf(absf(hh[j * tn + i + 1] - hh[j * tn + i]), absf(hh[(j + 1) * tn + i] - hh[j * tn + i])) / tstep)
			var mid := absf(Terrain.height_at(t, hh, 0.0, 0.0))
			var wall := absf(Terrain.height_at(t, hh, half - 0.5, 0.0))
			check(Terrain.valid(t) and steep <= (0.77 if biome == "highlands" else 0.62) and mid < 0.15 and wall < 0.2 and tn <= Terrain.MAX_N,
					"land %s (%d m map): steepest %.2f, middle %.2f m, by the wall %.2f m, %d x %d heights" % [biome, int(half * 2), steep, mid, wall, tn, tn])
	var heavy_s := []
	var biggest_s := ["", 0]
	var pieces := []
	for id in Models.ids("structure"):
		pieces.append([id, Models.instance(id)])
	for kind in HollowBuildings.KINDS:
		pieces.append(["building " + kind, HollowBuildings.make(kind, 0)])
	var GroundBlock = load("res://scripts/ground_block.gd")
	for kind in GroundBlock.KINDS:
		pieces.append(["ground " + kind, GroundBlock.make(kind, Vector3(12, 0.3, 12))])
	# (shaped and ragged-edged blocks, Dec 2: the edge is a fine grid of squares, so it costs more)
	pieces.append(["ragged 40 m of grass", GroundBlock.from_piece({"look": 0, "size": [40, 0.3, 40], "edge": 3.0})])
	pieces.append(["holey brimstone", GroundBlock.from_piece({"look": GroundBlock.KINDS.keys().find("hell_brimstone"), "size": [12, 0.3, 12],
			"cells": "101010101010/010101010101/".repeat(6).trim_suffix("/"), "cell": 1.0, "edge": 0.5})])
	# (smoothed outlines, Dec 4: the clean line draws every square along it one at a time)
	pieces.append(["smoothed 40 m of grass, holes of 0.25 m", GroundBlock.from_piece({"look": 0, "size": [40, 0.3, 40], "smooth": 4.0,
			"cells": "1110111101/".repeat(160).trim_suffix("/").replace("1110111101", "1110111101".repeat(16)), "cell": 0.25})])
	pieces.append(["smoothed, ragged brimstone", GroundBlock.from_piece({"look": GroundBlock.KINDS.keys().find("hell_brimstone"), "size": [12, 0.3, 12],
			"cells": "101010101010/010101010101/".repeat(6).trim_suffix("/"), "cell": 1.0, "edge": 0.5, "smooth": 1.0})])
	for kind in GroundBlock.EDGINGS:   # (an edging is long and thin: 40 m of each; a tall border piece's budget is per 12 m: Dec 14)
		var es: Vector3 = GroundBlock.DEFAULT_SIZES[kind]
		var run := 12.0 if kind in GroundBlock.BORDERS else 40.0
		pieces.append(["%d m of %s" % [int(run), kind], GroundBlock.make(kind, Vector3(run, es.y, es.z))])
	for g in [0, 3, 9, 11, 13, 16, 18, 20, 21]:   # (grass along its slider, moss to wildflowers: Dec 21, grass_growth.gd)
		pieces.append(["12 m of grass at %d of 20" % g, GroundBlock.from_piece({"look": 0, "size": [12, 0.3, 12], "grow": g})])
	for e in [["grass", {"round": 100}], ["bark_chips", {"round": 40}], ["parking", {"crop": [0, 3, 0, 0]}], ["grass", {"round": 100, "edge": 1.0}],
			["flowerbed", {"round": 100}], ["landscaping", {"round": 100}], ["dirt", {"round": 100, "smooth": 2.0}]]:   # (round corners, a side cropped: Dec 22)
		var es: float = 12.0 if e[0] in ["flowerbed", "landscaping"] else 40.0
		pieces.append(["%d m of %s, %s" % [int(es), e[0], e[1].keys()], GroundBlock.from_piece({"type": "ground", "look": GroundBlock.KINDS.keys().find(e[0]), "size": [es, 0.3, es]}.merged(e[1]))])
	pieces.append(["60 m of meadow full of wildflowers", GroundBlock.from_piece({"look": 0, "size": [60, 0.3, 60], "grow": 18})])
	for fk in ["marble", "granite"]:   # (every stone of a tile floor, Dec 21)
		for st in GroundBlock.styles(fk).size():
			pieces.append(["40 m of %s, %s" % [fk, GroundBlock.styles(fk)[st]], GroundBlock.from_piece({"look": GroundBlock.KINDS.keys().find(fk), "size": [40, 0.1, 40], "style": st})])
	for kind in GroundBlock.ROUGHS:   # (a row in a rough neighborhood: Dec 21)
		pieces.append(["12 m of %s, rough" % kind, GroundBlock.make(kind, Vector3(12, GroundBlock.DEFAULT_SIZES[kind].y, GroundBlock.DEFAULT_SIZES[kind].z), Color.WHITE, 0, true)])
	# (bent over hills, Dec 2: cut along the land's lines, so it costs more again)
	var Drape = load("res://scripts/drape.gd")
	var hills: Dictionary = Terrain.generate("highlands", 28.0, 5)
	var bent: Node3D = GroundBlock.from_piece({"look": 0, "size": [40, 0.3, 40], "edge": 3.0})
	var bt0 := Time.get_ticks_msec()
	Drape.ground(bent, Transform3D(Basis(), Vector3(0, 0.2, 0)), hills)
	print("  bending a ragged 40 m block over hills: %d ms" % (Time.get_ticks_msec() - bt0))
	pieces.append(["ragged 40 m of grass over hills", bent])
	var bent2: Node3D = GroundBlock.from_piece({"look": GroundBlock.KINDS.keys().find("cobbles"), "size": [40, 0.3, 40]})
	Drape.ground(bent2, Transform3D(Basis.from_euler(Vector3(0, 0.6, 0)), Vector3(3, 0.2, -2)), hills)
	pieces.append(["40 m of cobbles over hills, turned", bent2])
	for pc in pieces:
		var s: Node3D = pc[1]
		root.add_child(s)
		var tris := triangles(s, defaults, pc[0])
		if tris > biggest_s[1]:
			biggest_s = [pc[0], tris]
		if tris > (BAKERY_TRIANGLES if pc[0] == "building bakery" else (SHOWPIECE_TRIANGLES if pc[0] in SHOWPIECES else STRUCTURE_TRIANGLES)):
			heavy_s.append("%s (%d)" % [pc[0], tris])
		s.free()
	print("  biggest prop: %s, %d triangles" % biggest)
	print("  biggest structure: %s, %d triangles" % biggest_s)
	check(heavy.is_empty(), "every prop is under %d triangles %s" % [PROP_TRIANGLES, str(heavy)])
	check(heavy_s.is_empty(), "every structure, tree and ground block is under %d triangles (walk-in buildings under %d, the bakery %d) %s" % [STRUCTURE_TRIANGLES, SHOWPIECE_TRIANGLES, BAKERY_TRIANGLES, str(heavy_s)])
	check(defaults.is_empty(), "no sphere, ring, capsule or small cylinder is left at Godot's default detail %s" % str(defaults))

	# ---- Rounder models (model_smooth.gd): the low-poly KayKit models get the triangles to be properly round ----
	var count := func(n: Node3D) -> int:
		var total := 0
		for part in n.find_children("*", "MeshInstance3D", true, false):
			if (part as MeshInstance3D).mesh != null:
				total += (part as MeshInstance3D).mesh.get_faces().size() / 3
		return total
	# (the examples are KayKit models nobody has rebuilt: the kitchen's bowl and crate were, on Nov 28; Dec 9 night only
	# a few were left, and since Dec 20 only Paths A-D, which are flat: so KayKit's own bone, the rebuilt one switched off)
	S28Refined.disabled = true
	var bowl_raw := Models._raw("halloween/bone_B")
	var bowl := Models.instance("halloween/bone_B")
	check(count.call(bowl) >= count.call(bowl_raw) * 2, "a bone is rounded out (%d triangles, from %d)" % [count.call(bowl), count.call(bowl_raw)])
	bowl_raw.free()
	bowl.free()
	S28Refined.disabled = false
	var crate_raw := Models._raw("city/box_A")
	var crate_new := Models.instance("city/box_A")
	check(count.call(crate_new) == count.call(crate_raw), "...a flat-sided box is left exactly as it was (%d triangles)" % count.call(crate_new))
	crate_raw.free()
	crate_new.free()
	var tile_raw := Models._raw("dungeon/floor_tile_small")
	var tile_new := Models.instance("dungeon/floor_tile_small")
	check(Models.is_building_block("dungeon/floor_tile_small") and Models.is_building_block("dungeon/wall") and not Models.is_building_block("dungeon/pillar")
			and count.call(tile_new) == count.call(tile_raw), "...floors and walls, laid by the thousand, aren't rounded (a floor tile: %d triangles)" % count.call(tile_new))
	tile_raw.free()
	tile_new.free()
	S28Refined.disabled = true
	var barrel_raw := Models._raw("halloween/bone_B")
	check(Models.faces("halloween/bone_B").size() / 3 == count.call(barrel_raw), "...and what's solid is still the model's own shape (a bone: %d triangles)" % count.call(barrel_raw))
	barrel_raw.free()
	Models.smooth_on = false
	var bowl_low := Models.instance("halloween/bone_B")
	check(count.call(bowl_low) == 220, "...Low graphics keeps the models as they come")
	bowl_low.free()
	Models.smooth_on = true
	S28Refined.disabled = false
	# no model is torn open, puffed up or sunk into the floor by it
	var torn := []
	var rounded := 0
	for id in Models.ids():
		if Models.Refined.has(id):
			continue
		var holder := Models._raw(id)
		for part in holder.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = part
			var src := mi.mesh as ArrayMesh
			if src == null:
				continue
			ModelSmooth.apply(holder)
			var round_mesh := mi.mesh as ArrayMesh
			if round_mesh == src:
				continue
			rounded += 1
			var was := mesh_shape(src)
			var got := mesh_shape(round_mesh)
			var b0: AABB = was[1]
			var b1: AABB = got[1]
			var why := ""
			if got[0] > was[0] * 1.12 + 0.02:
				why = "a seam opened"
			elif (b1.size - b0.size).length() > b0.size.length() * 0.06:
				why = "it grew %.0f%%" % ((b1.size - b0.size).length() / b0.size.length() * 100.0)
			elif got[2] > was[2] * 1.2 or got[2] < was[2] * 0.95:
				why = "its surface changed x%.2f" % (got[2] / maxf(was[2], 0.0001))
			if why != "":
				torn.append("%s: %s" % [id, why])
		holder.free()
	check(rounded >= 4 and torn.is_empty(), "rounding %d model meshes opens no seams and changes no shapes %s" % [rounded, str(torn.slice(0, 5))])

	# Road signs (Ted, Nov 27): every one builds, solid, in a handful of draw calls, and every speed is a look
	var RoadSigns = load("res://scripts/road_signs.gd")
	for kind in HollowBuildings.SIGNS:
		var sgn: Node3D = HollowBuildings.make(kind, 3)
		var meshes := sgn.find_children("*", "GeometryInstance3D", true, false).size()
		var solid := sgn.find_children("*", "CollisionShape3D", true, false).size()
		check(meshes <= 12 and solid >= 1 and HollowBuildings.size(kind).y > 2.5, "road sign %s builds (%d pieces, %d solid)" % [kind, meshes, solid])
		sgn.free()
	check(RoadSigns.looks("sign_speed").size() == 8 and MapData.clean({"pieces": [{"type": "building", "kind": "sign_speed", "pos": [0, 0, 0], "look": 7}]})["pieces"][0]["look"] == 7,
			"speed limit signs keep all 8 speeds")

	# Walk-in buildings: no two faces facing the same way lie in one plane and overlap (they flicker as the
	# camera moves: Ted's Nov 26 notes, three rounds of them)
	for kind in HollowBuildings.KINDS:
		for look in 4:
			var flick: Array = HollowBuildings.coplanar_faces(kind, look)
			check(flick.is_empty(), "walk-in %s (look %d) has no flickering faces %s" % [kind, look,
					str(flick.slice(0, 3).map(func(f): return f[0].snapped(Vector3.ONE * 0.01)))])

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# The town's shut dumpster is the open one's twin since Dec 27: the same bin and paints, both lids down; and as solid as it ever was, or the maps
# that have one would fit no more (the shape's own number, taken from the bin before).
func _dumpster() -> void:
	var said := ""
	for v in Models.faces("city/dumpster"):
		said += "%d %d %d;" % [roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0)]
	check(said.md5_text() == "25e8d25acad62729d3d3c4d79078ece7", "the dumpster is solid as it was before it was redrawn (%s)" % said.md5_text())
	var open: Array = load("res://scripts/building_looks.gd").names("dumpster_open")
	check(Models.styles("city/dumpster") == open and open[0] == "Green", "it comes in the open one's paints, green first (%s)" % [open])
	var seen := []
	for s in open.size():
		Models.set_style({"style": s})
		var n := Models.instance("city/dumpster")
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		var box := mi.transform * mi.mesh.get_aabb()
		var tris := mi.mesh.get_faces().size() / 3
		check(tris < 14000 and absf(box.position.y) < 0.004 and box.size.x < 2.58 and box.size.z < 1.60 and box.size.y < 1.49 and Models.faces("city/dumpster").size() == 358 * 3,
				"dumpster in %s: %d triangles, %.2f x %.2f x %.2f m, as solid as the others" % [open[s], tris, box.size.x, box.size.y, box.size.z])
		seen.append(hash(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]))
		n.free()
	Models.set_style({})
	check(seen.all(func(h: int) -> bool: return seen.count(h) == 1), "...four different ones")
	var kept: Array = MapData.clean({"pieces": [{"type": "model", "model": "city/dumpster", "pos": [0, 0, 0], "style": 3}, {"type": "model", "model": "city/dumpster", "pos": [5, 0, 0]}]})["pieces"]
	check(int(kept[0].get("style", 0)) == 3 and not kept[1].has("style"), "a map keeps its paint, and an old map's stays green")
