# Refined models (Ted's wife, Nov 27: "refine the cars and street light, bush, oak and birch trees, wheelbarrow,
# bench, grass, dirt, fence separate, dumpster, fire hydrants, all graveyard props and structures, landscaping, all
# trees"; Ted: "refine all of them... they all matter the most"). Each of these KayKit models is rebuilt here in
# code with real detail, the same size and footprint as the original (its catalog size), standing with its
# bottom-centre on (0, 0, 0) and facing the same way, so maps, rows, disguises and collision all carry on.
# Models._raw() uses build() instead of loading the model; the collision follows the new shape, except parts
# marked "no_collide" (leaves, little bits). Meshes are made once and shared by every copy.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const Grain = preload("res://scripts/board_grain.gd")
const Potting = preload("res://scripts/potting.gd")
const Flora = preload("res://scripts/flora.gd")
const P = preload("res://scripts/kitchen_parts.gd")

static var _cache := {}

# Models rebuilt bigger than the KayKit original (Models.size uses these, so a prop's box fits too)
const SIZES := {"city/bench": Vector3(1.8, 0.9, 0.72), "dungeon/shelves": Vector3(1.5, 1.401, 0.375)}   # (the shelves: Dec 29, their box stood 6 cm over their top)


static var _grave: GDScript


static func _graveyard() -> GDScript:
	if _grave == null:
		_grave = load("res://scripts/refined_graveyard.gd")
	return _grave


static var _trees: GDScript


static func _tree_script() -> GDScript:
	if _trees == null:
		_trees = load("res://scripts/refined_trees.gd")
	return _trees


static var _furn: GDScript


static func _furniture() -> GDScript:
	if _furn == null:
		_furn = load("res://scripts/refined_furniture.gd")
	return _furn


static var _vehicles: GDScript
static var _kitchen_script: GDScript
static var _dungeon_script: GDScript


static func dungeon() -> GDScript:
	if _dungeon_script == null:
		_dungeon_script = load("res://scripts/refined_dungeon.gd")
	return _dungeon_script


static var _armoury_script: GDScript


static var _masonry: GDScript
static var _doors: GDScript
static var _ladders: GDScript
static var _town: GDScript
static var _city: GDScript
static var _village_a: GDScript
static var _village_b: GDScript
static var _village_c: GDScript
static var _land: GDScript


static func village_c() -> GDScript:
	if _village_c == null:
		_village_c = load("res://scripts/refined_village_c.gd")
	return _village_c


static func town() -> GDScript:
	if _town == null:
		_town = load("res://scripts/refined_town.gd")
	return _town
static var _stonework: GDScript


static func armoury() -> GDScript:
	if _armoury_script == null:
		_armoury_script = load("res://scripts/armoury.gd")
	return _armoury_script


static func kitchen() -> GDScript:
	if _kitchen_script == null:
		_kitchen_script = load("res://scripts/refined_kitchen.gd")
	return _kitchen_script


static func _script_for(id: String) -> GDScript:
	if _doors == null:
		_doors = load("res://scripts/door_sets.gd")
		_ladders = load("res://scripts/ladders.gd")
	if _doors.BUILDERS.has(id):   # (opening doors and ladders: before the masonry ids they share a prefix with)
		return _doors
	if _ladders.BUILDERS.has(id):
		return _ladders
	if id.begins_with("city/car_"):
		if _vehicles == null:
			_vehicles = load("res://scripts/vehicles.gd")
		return _vehicles if _vehicles.BUILDERS.has(id) else null
	if BUILDERS.has(id):
		return load("res://scripts/refined_models.gd")
	if _land == null:   # (rocks, hills and pines at the crowns' finish: Dec 23)
		_land = load("res://scripts/finish_land.gd")
	if _land.BUILDERS.has(id):
		return _land
	if id == "medieval/tent":   # (a pavilion with colors and a condition to choose: Dec 23)
		return _late("finish_tent")
	if id.begins_with("yard/"):   # (the privacy fence's gates: Dec 23)
		return _late("privacy_gate") if _late("privacy_gate").BUILDERS.has(id) else null
	if id.begins_with("village/"):   # (a medieval street's signs and wagons: Dec 29)
		return _late("village_street") if _late("village_street").BUILDERS.has(id) else null
	if id.begins_with("medieval/"):   # (the village's buildings: castle, church, tavern, market, homes... Dec 6)
		if _village_a == null:
			_village_a = load("res://scripts/refined_village_a.gd")
		if _village_a.BUILDERS.has(id):
			return _village_a
		if _village_b == null:   # (towers, mills, mine, bridges, stages, scaffolding, grain, ruin)
			_village_b = load("res://scripts/refined_village_b.gd")
		if _village_b.BUILDERS.has(id):
			return _village_b
	if id.begins_with("medieval/") and village_c().BUILDERS.has(id):   # (land, town walls, fences, water plants, flags, stone pile, old ladder: Dec 6)
		return village_c()
	if id.begins_with("medieval/") and armoury().BUILDERS.has(id):
		return armoury()   # (the weapon rack, the target, the catapult's shot: Nov 29)
	if id.begins_with("dungeon/wall"):   # (the dungeon's walls: Dec 1, with a switch of their own)
		if _masonry == null:
			_masonry = load("res://scripts/refined_masonry.gd")
		if _masonry.live and _masonry.BUILDERS.has(id):
			return _masonry
	if id.begins_with("dungeon/"):   # (its floors, stairs, pillars...: refined_stonework.gd)
		if _stonework == null:
			_stonework = load("res://scripts/refined_stonework.gd")
		if _stonework.live and _stonework.BUILDERS.has(id):
			return _stonework
		# (the dungeon's props and furnishings, rebuilt Nov 28: refined_dungeon.gd, with its own switch too)
		return dungeon() if dungeon().live and dungeon().BUILDERS.has(id) else null
	if id.begins_with("restaurant/"):
		# (the kitchen set, rebuilt Nov 28: refined_kitchen.gd, with its own switch, `live`)
		return kitchen() if kitchen().live and kitchen().BUILDERS.has(id) else null
	if id.begins_with("furniture/") and _furniture().BUILDERS.has(id):
		return _furniture()
	if id.begins_with("city/building_"):   # (the town buildings A-H, hand-built: town_buildings.gd, Dec 9 night)
		var tb := _late("town_buildings")
		if tb.live and tb.BUILDERS.has(id):
			return tb
	if id.begins_with("city/"):   # (boxes, trash bags, roads, traffic lights: refined_city.gd, Dec 6)
		if _city == null:
			_city = load("res://scripts/refined_city.gd")
		if _city.BUILDERS.has(id):
			return _city
	if id.begins_with("city/") and town().BUILDERS.has(id):   # (the town's odds and ends: water tower, Dec 6)
		return town()
	if (id.begins_with("halloween/") or id.begins_with("medieval/")) and _tree_script().BUILDERS.has(id):
		return _tree_script()
	if id.begins_with("halloween/"):   # (gravestones and markers rebuilt, Dec 6: its `live` is the switch)
		var fg = load("res://scripts/flora_graves.gd")
		if fg.live and fg.BUILDERS.has(id):
			return fg
	if id.begins_with("halloween/"):   # (the graveyard's last KayKit pieces, rebuilt: Dec 9 night, each file a switch)
		for f in ["graveyard_stone", "graveyard_props", "graveyard_bones", "graveyard_small"]:
			var g := _late(f)
			if g.live and g.BUILDERS.has(id):
				return g
	if id.begins_with("halloween/") and _graveyard().BUILDERS.has(id):
		return _graveyard()
	return null


static var _late_scripts := {}


static func _late(f: String) -> GDScript:
	if not _late_scripts.has(f):
		_late_scripts[f] = load("res://scripts/%s.gd" % f)
	return _late_scripts[f]


# (for looking at the KayKit model a hand-built one replaced: tools/contact_sheet.gd --kaykit)
static var disabled := false


static func has(id: String) -> bool:
	if disabled:
		return false
	return _script_for(id) != null


const BUILDERS := {
	"city/firehydrant": "_hydrant",
	"city/streetlight": "_streetlight",
	"city/streetlight_flicker": "_streetlight",
	"city/dumpster": "_dumpster",
	"medieval/resource_lumber": "_lumber",
	"city/bench": "_park_bench",
	"city/bush": "_potted_bush",
	"medieval/wheelbarrow": "_wheelbarrow",
	# ("halloween/bench": "_grave_bench" is shelved with the rest of the graveyard set: refined_graveyard.gd)
}


# Preset styles (Sara, Nov 28: tinting a rug or a car coloured every part of it the same). A rug has a list of
# patterns, a vehicle a list of paints and a hanging lantern or lantern post a frame and colourway (Ted, Dec 3); Creative's Style picks one ("style" on the map piece, 0 = as it
# comes), and a rug's fringe can be left off ("fringe": false). Whoever builds the piece sets these two first
# (Models.set_style) and clears them after; the builders read them and keep a mesh per style.
static var style := 0
static var fringe := true
# (lanterns.gd STYLED: kept here too, so this file needn't load the lanterns, which load the Den's kit, at start)
const LANTERN_STYLED := ["halloween/lantern_hanging", "halloween/post_lantern", "halloween/post_lantern_base"]


static func styles(id: String) -> Array:
	if id == "city/car_wreck_burnt":
		return []   # (burnt down to the metal: no paint left to choose)
	if id.begins_with("city/car_") and has(id):
		return _script_for(id).paint_names()
	if id.begins_with("furniture/rug_") and has(id):
		return _furniture().rug_style_names()
	if id.begins_with("city/") and has(id) and _script_for(id) == town():
		return town().style_names(id)   # (the water tower's tanks, Dec 6)
	if id.begins_with("halloween/post_lantern") and has(id):
		return load("res://scripts/refined_graveyard.gd").post_style_names()   # (the post's wood or iron too: Sara, Dec 7)
	if id in LANTERN_STYLED and has(id):
		return load("res://scripts/lanterns.gd").style_names()   # (a lantern's frame and colours, Dec 3)
	if id.begins_with("city/road_") and has(id):
		return _script_for(id).styles(id)   # (a crosswalk on plain asphalt: with curbs or without, Dec 24)
	if id == "city/dumpster":
		return DUMPSTER_PAINTS
	if id == "medieval/tent" and has(id):
		return _late("finish_tent").styles()   # (its colors by its condition, Dec 23)
	if id.begins_with("yard/") and has(id):
		return _late("privacy_gate").styles()   # (the fence's: its style by its wood)
	return []


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = id.get_slice("/", 1)
	var s := _script_for(id)
	s.call(s.BUILDERS[id], root, id)
	_stand(root)
	return root


# Stand it on the ground, centred over the origin, the way the catalog's offset stands the KayKit models (their
# rows, extending and footprints all count on it). Moves the parts, and any flame spots with them.
static func _stand(root: Node3D) -> void:
	if root.has_meta("stood"):
		return   # (stands where it was built: a gate, whatever sticks out of it)
	var box := AABB()
	var first := true
	var inv := root.transform.affine_inverse()
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != null and at != root:
			if at is Node3D:
				xf = (at as Node3D).transform * xf
			at = at.get_parent()
		var b: AABB = xf * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var shift := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	if shift.length() < 0.001:
		return
	for c in root.get_children():
		if c is Node3D:
			(c as Node3D).position -= shift
	if root.has_meta("flame_spots"):
		var moved := []
		for sp in root.get_meta("flame_spots"):
			moved.append((sp as Vector3) - shift)
		root.set_meta("flame_spots", moved)


static func _cached(key: String, make: Callable) -> Array:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func _put(root: Node3D, mesh: Mesh, mat: Material, collide := true, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = at
	if not collide:
		mi.set_meta("no_collide", true)
	root.add_child(mi)
	return mi


static func _glass() -> StandardMaterial3D:
	if not _cache.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.1, 0.13, 0.16)
		m.metallic = 0.6
		m.roughness = 0.04
		m.clearcoat_enabled = true
		_cache["glass"] = m
	return _cache["glass"]


static func _glow(c: Color, energy := 2.0) -> StandardMaterial3D:
	var key := "glow_%s_%s" % [c.to_html(), energy]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
		_cache[key] = m
	return _cache[key]


# The police light bar (Sara, Nov 27: "flash blue and red like it's pulling someone over"): red and blue take turns,
# each a quick double blink, bright when on and a dim coloured lens when off. Time-driven: no script per car.
const FLASH_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec4 col : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float half_cycle = 0.0;   // 0: red's turn first, 1: blue's
varying vec3 lp;
void vertex() {
	lp = VERTEX;   // (the vehicle's own space: the LED rows and lens ribs are measured in metres from it)
}
// A row of LED reflector cups behind a clear ribbed lens (Ted, Dec 3: "a little more texture and detail").
// Each cup is a silvered dish with an LED in its middle; the two blinks of each flash light alternate cups
// (a wig-wag), the LED core goes white-hot and its colour blooms out over the cup.
void fragment() {
	float t = fract(TIME * 1.6 + half_cycle * 0.5);          // one cycle: red's half, then blue's
	float mine = step(t, 0.5);
	float k = fract(t * 2.0);                                // where we are in our half
	float b1 = step(k, 0.22);
	float b2 = step(0.32, k) * step(k, 0.54);
	// cups along the bar (x) and up the lens (y); round beacons wrap them round by angle
	vec2 cell = vec2(lp.x / 0.058, lp.y / 0.05 + 0.5 * mod(floor(lp.x / 0.058), 2.0));
	vec2 f = fract(cell) - 0.5;
	float odd = mod(floor(cell.x), 2.0);
	float r = length(f * vec2(1.0, 1.15));
	float cup = smoothstep(0.47, 0.36, r);                   // the silvered dish
	float led = smoothstep(0.16, 0.05, r);                   // its LED
	float lit = mine * clamp(mix(b1, b2, odd) + 0.35 * max(b1, b2), 0.0, 1.0);
	// the lens: fine horizontal ribs and a glossy edge
	float rib = 0.86 + 0.14 * sin(lp.y * 520.0);
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec3 off_col = col.rgb * (0.16 + 0.1 * cup) + vec3(0.06) * cup * (1.0 - r * 1.6) + vec3(0.02) * led;
	vec3 on_col = col.rgb * (1.2 + 2.6 * cup) + mix(col.rgb, vec3(1.0), 0.75) * led * 5.0;
	vec3 c = mix(off_col, on_col, lit) * rib;
	c += vec3(0.35) * edge * (1.0 - lit * 0.6);
	ALBEDO = c;
}
"""


static func _flasher(c: Color, phase: float) -> ShaderMaterial:
	var key := "flash_%s_%s" % [c.to_html(), phase]
	if not _cache.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(FLASH_SHADER)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("half_cycle", phase)
		_cache[key] = m
	return _cache[key]


static func _paint(c: Color, rough := 0.3, metal := 0.15) -> StandardMaterial3D:
	var key := "paint_%s_%s_%s" % [c.to_html(), rough, metal]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = Color.WHITE
		m.roughness = rough
		m.metallic = metal
		m.clearcoat_enabled = rough < 0.35
		m.clearcoat_roughness = 0.1
		_cache[key] = m
	return _cache[key]


# A round-cornered slab (centre, size, corner radius): eight-sided corners, for smooth-looking boxes.
static func _rbox(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis()) -> void:
	r = minf(r, minf(s.x, s.z) * 0.5 - 0.001)
	var hx := s.x * 0.5 - r
	var hz := s.z * 0.5 - r
	var ring := []
	for q in 4:
		var cx := hx if q == 0 or q == 3 else -hx
		var cz := hz if q < 2 else -hz
		for k in 3:
			var a := PI * 0.5 * q + PI * 0.25 * k
			ring.append(Vector2(cx + cos(a) * r, cz + sin(a) * r))
	var n := ring.size()
	var y0 := -s.y * 0.5
	var y1 := s.y * 0.5
	for i in n:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % n]
		var p00 := c + bas * Vector3(a.x, y0, a.y)
		var p01 := c + bas * Vector3(b.x, y0, b.y)
		var p10 := c + bas * Vector3(a.x, y1, a.y)
		var p11 := c + bas * Vector3(b.x, y1, b.y)
		var mid := (a + b) * 0.5
		CP._quad(st, p00, p01, p11, p10, col, bas * Vector3(mid.x, 0, mid.y))
		CP._tri(st, c + bas * Vector3(0, y1, 0), p10, p11, col, bas * Vector3.UP)
		CP._tri(st, c + bas * Vector3(0, y0, 0), p00, p01, col, bas * Vector3.DOWN)


# ================================================================ town

# A fire hydrant: a cast flange on the kerb with bolts, a fluted barrel, the bonnet dome with its pentagon
# operating nut, two hose outlets with chained caps on the sides and the big pumper outlet on the front, all in
# glossy red paint chipped at the edges, the caps silver.
static func _hydrant(root: Node3D, _id: String) -> void:
	var parts := _cached("hydrant", func() -> Array:
		var body := P.begin()
		var red := Color(0.78, 0.1, 0.08)
		var dark := red.darkened(0.25)
		# (Ted, Dec 1: "a little blurry, and lower refinement than most other items". It was one lathe of thirteen
		# points smoothed right across its edges, open six-sided rings for caps and four loose links under each.
		# Crisp castings now: every edge its own, two bolted flanges, a ribbed bonnet, real caps with pentagon
		# nuts on threaded outlets, chains that hang from an eye to the cap, and the maker's plate.)
		var crisp := func(st: SurfaceTool, pr: Array, n: int, col: Color, at: Vector3, flute := Callable()) -> void:
			for i in pr.size() - 1:   # (each section on its own: no smoothing round a corner)
				P.grp(st)
				CP._lathe(st, [pr[i], pr[i + 1]], n, func(_i, _a): return col.darkened(float(pr[i][2]) if pr[i].size() > 2 else 0.0), at, flute if flute.is_valid() else Callable())
		var dome := func(st: SurfaceTool, r0: float, y0: float, h: float, n: int, col: Color) -> void:
			var pr := []
			for i in 9:
				var t := PI * 0.5 * i / 8.0
				pr.append([r0 * cos(t), y0 + h * sin(t)])
			P.grp(st)
			CP._lathe(st, pr, n, func(_i, _a): return col)
		# the shoe and its lower flange, the barrel with its flutes, the break flange, the neck, the bonnet
		crisp.call(body, [[0.0, 0.0], [0.295, 0.0], [0.3, 0.008], [0.3, 0.05], [0.29, 0.06], [0.235, 0.06, 0.1], [0.215, 0.085], [0.205, 0.1]], 48, red, Vector3.ZERO)
		P.grp(body)
		CP._lathe(body, [[0.205, 0.1], [0.192, 0.12], [0.188, 0.16]], 48, func(_i, _a): return red)
		P.grp(body)
		CP._lathe(body, [[0.188, 0.16], [0.186, 0.3], [0.185, 0.44]], 48, func(_i, a: float): return red.darkened(0.1 * pow(maxf(cos(a * 12.0), 0.0), 4.0)), Vector3.ZERO,
				func(_i, a: float): return 1.0 - 0.03 * pow(maxf(cos(a * 12.0), 0.0), 4.0))
		P.grp(body)
		CP._lathe(body, [[0.185, 0.44], [0.198, 0.47], [0.2, 0.5], [0.2, 0.6], [0.205, 0.64]], 48, func(_i, _a): return red)
		crisp.call(body, [[0.205, 0.64], [0.245, 0.648, 0.1], [0.25, 0.654], [0.25, 0.69], [0.245, 0.696], [0.238, 0.696, 0.45], [0.238, 0.704, 0.45], [0.245, 0.704], [0.25, 0.71], [0.25, 0.742], [0.243, 0.75], [0.2, 0.752]], 48, red, Vector3.ZERO)
		dome.call(body, 0.2, 0.752, 0.155, 48, red)
		for k in 8:   # the bonnet's ribs
			var a := TAU * k / 8.0 + PI / 8.0
			var pts := []
			var radii := []
			for j in 7:
				var t := lerpf(0.06, 1.2, j / 6.0)
				pts.append(Vector3(cos(a) * 0.2 * cos(t), 0.752 + 0.155 * sin(t), sin(a) * 0.2 * cos(t)))
				radii.append(lerpf(0.013, 0.008, j / 6.0))
			CP._tube(body, pts, radii, red, 8)
		# bolts round both flanges: a washer, a six-sided head, the stud's end standing out of it
		for row: Array in [[0.06, 0.262, 8], [0.75, 0.224, 8]]:
			for k in int(row[2]):
				var a := TAU * k / int(row[2]) + PI / 8.0
				var at := Vector3(cos(a) * float(row[1]), row[0], sin(a) * float(row[1]))
				crisp.call(body, [[0.0, 0.0], [0.022, 0.0], [0.022, 0.004], [0.0, 0.004]], 12, dark, at)
				crisp.call(body, [[0.017, 0.004], [0.017, 0.017], [0.015, 0.019], [0.0, 0.019]], 6, red.darkened(0.12), at)
				crisp.call(body, [[0.007, 0.019], [0.007, 0.026], [0.0, 0.027]], 8, dark, at)
		var steel := P.begin()
		var silver := Color(0.72, 0.73, 0.72)
		# the operating nut on its collar, OPEN's arrow cast in the bonnet beside it
		crisp.call(body, [[0.07, 0.885], [0.07, 0.912], [0.06, 0.918], [0.0, 0.918]], 24, red, Vector3.ZERO)
		crisp.call(steel, [[0.044, 0.918], [0.042, 0.968], [0.036, 0.975], [0.0, 0.975]], 5, silver, Vector3.ZERO)
		# outlets: two hose nozzles at the sides, the big pumper nozzle in front (+z)
		for o in [[Vector3(1, 0, 0), 0.068, 0.555], [Vector3(-1, 0, 0), 0.068, 0.555], [Vector3(0, 0, 1), 0.098, 0.54]]:
			var dir: Vector3 = o[0]
			var r: float = o[1]
			var y: float = o[2]
			var lay := Transform3D(Basis(dir.cross(Vector3.UP).normalized(), dir, Vector3.UP), Vector3(0, y, 0))
			if lay.basis.determinant() < 0.0:
				lay.basis.x = -lay.basis.x
			P.into(body, lay, func(t: SurfaceTool):
				crisp.call(t, [[r * 1.35, 0.16], [r * 1.35, 0.212], [r * 1.28, 0.22], [r * 1.08, 0.222, 0.1], [r * 1.05, 0.245]], 32, red, Vector3.ZERO)
				for k in 4:   # (the nozzle's own bolts)
					var a := TAU * k / 4.0 + PI / 4.0
					crisp.call(t, [[r * 0.11, 0.222], [r * 0.11, 0.232], [0.0, 0.233]], 6, dark, Vector3(cos(a) * r * 1.22, 0, sin(a) * r * 1.22)))
			P.into(steel, lay, func(t: SurfaceTool):
				for k in 3:   # (threads showing behind the cap)
					crisp.call(t, [[r * 1.0, 0.243 + k * 0.006], [r * 1.05, 0.246 + k * 0.006], [r * 1.0, 0.249 + k * 0.006]], 28, Color(0.6, 0.47, 0.22), Vector3.ZERO)
				crisp.call(t, [[r * 1.0, 0.258], [r * 1.16, 0.26], [r * 1.18, 0.264], [r * 1.18, 0.292], [r * 1.14, 0.298]], 32, silver, Vector3.ZERO, func(_i, a: float): return 1.0 + 0.012 * cos(a * 16.0))
				crisp.call(t, [[r * 1.14, 0.298], [r * 0.95, 0.308], [r * 0.5, 0.314], [0.0, 0.314]], 32, silver, Vector3.ZERO)
				crisp.call(t, [[r * 0.38, 0.312], [r * 0.36, 0.342], [r * 0.3, 0.347], [0.0, 0.347]], 5, silver.darkened(0.06), Vector3.ZERO))
			# the chain, from an eye on the barrel to a ring round the cap: links, each turned from the last, sagging
			var side := dir.cross(Vector3.UP).normalized()
			var p0 := Vector3(0, y - r * 1.5, 0) + dir * 0.188 + side * 0.03
			var p1 := Vector3(0, y - r * 1.15, 0) + dir * 0.28
			CP._ring(steel, p0, 0.012, 0.004, silver.darkened(0.25), 10, 5)
			var links := 9
			for k in links:
				var t := (k + 0.5) / links
				var p := p0.lerp(p1, t) + Vector3.DOWN * 0.075 * sin(PI * t)
				var tan := (p1 - p0) / links + Vector3.DOWN * 0.075 * PI * cos(PI * t) / links
				var y_ax := tan.normalized()
				var x_ax := y_ax.cross(side if k % 2 == 0 else y_ax.cross(side)).normalized()
				P.into(steel, Transform3D(Basis(x_ax, x_ax.cross(y_ax) * -1.0, y_ax), p), func(tt: SurfaceTool):
					CP._ring(tt, Vector3.ZERO, 0.0095, 0.0028, silver.darkened(0.22), 10, 5))
		# the maker's plate on the back of the barrel
		P.sb(body, Vector3(0, 0.55, -0.2), Vector3(0.12, 0.05, 0.012), 0.0, red.darkened(0.15), Basis(), 1)
		P.sb(steel, Vector3(0, 0.55, -0.2065), Vector3(0.1, 0.012, 0.004), 0.001, silver, Basis(), 1)
		return [CP._end(body, true), CP._end(steel, true)])
	_put(root, parts[0], _paint(Color.WHITE, 0.3, 0.15))
	_put(root, parts[1], _paint(Color.WHITE, 0.3, 0.7), false)


# A street light: a fluted cast base with bolts on a little plinth, a tapering steel pole, and a swan-neck arm
# curving out to a cobra-head lamp with a glowing lens underneath. (The KayKit one's footprint: the pole off to
# one side, the head 1.2 m out.)
static func _streetlight(root: Node3D, _id: String) -> void:
	var Street: GDScript = load("res://scripts/finish_street.gd")
	Street.streetlight(root)
	_put(root, Street.streetlight_lens(), _glow(Color(1.0, 0.92, 0.75), 2.5), false).name = "Lens"


# The town dumpster, shut. (Dec 27: the twin of the open one one climbs into, hollow_buildings.gd "dumpster_open": finish2_b12.gd draws both, the
# same dented bin and the same four paints, this one with both its lids down.) What is SOLID is still the plain bin it was until then, to the
# millimetre, so a map that has one keeps fitting. (2.55 x 1.43 x 1.59)
const DUMPSTER_PAINTS := ["Green", "Blue", "Rust red", "Gray"]   # (hollow_buildings.gd DUMPSTER_PAINT)


static func _dumpster(root: Node3D, _id: String) -> void:
	var s := clampi(style, 0, DUMPSTER_PAINTS.size() - 1)
	var B12 := _late("finish2_b12")
	var solid: Array = _cached("dumpster_solid", _dumpster_solid)
	var mi := _put(root, B12.shut_dumpster(s, Color(_late("hollow_buildings").DUMPSTER_PAINT[s])), B12.dump_material(), false)
	mi.name = "Bin"
	mi.position = -(solid[1] as Vector3)
	mi.set_meta("clean", true)   # (its wear is in its own shader)
	mi.set_meta("surf", 2)       # (paint: look_layer.gd)
	root.set_meta("solid", solid[0])
	root.set_meta("stood", true)


# [its solid shape, how far that was moved to stand in the middle]: a bin with six ribs a side, a lip, fork pockets, two lids.
static func _dumpster_solid() -> Array:
	var st := CP._begin()
	var w := 2.4
	var d := 1.45
	var y0 := 0.2
	var top := 1.25
	var c := Color.WHITE
	var lo := Vector3(w * 0.5, y0, d * 0.5 - 0.1)
	var hi := Vector3(w * 0.5, top, d * 0.5)
	var corners := [Vector3(-lo.x, lo.y, -lo.z), Vector3(lo.x, lo.y, -lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(-lo.x, lo.y, lo.z),
			Vector3(-hi.x, hi.y, -hi.z), Vector3(hi.x, hi.y, -hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(-hi.x, hi.y, hi.z)]
	for f in [[0, 1, 5, 4, Vector3(0, 0, -1)], [1, 2, 6, 5, Vector3(1, 0, 0)], [2, 3, 7, 6, Vector3(0, 0, 1)], [3, 0, 4, 7, Vector3(-1, 0, 0)], [0, 3, 2, 1, Vector3.DOWN]]:
		CP._quad(st, corners[f[0]], corners[f[1]], corners[f[2]], corners[f[3]], c, f[4])
	for k in 6:
		var x := -w * 0.5 + w * (k + 0.5) / 6.0
		for sz: float in [-1.0, 1.0]:
			CP._box(st, Vector3(x, (y0 + top) * 0.5, sz * (d * 0.5 - 0.03)), Vector3(0.07, top - y0 - 0.1, 0.1), c, Basis(Vector3.RIGHT, -sz * 0.09))
	CP._box(st, Vector3(0, top + 0.02, 0), Vector3(w + 0.08, 0.06, d + 0.08), c)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-0.4, 0.4]:
			CP._box(st, Vector3(sx * (w * 0.5 + 0.04), 0.62, z), Vector3(0.08, 0.14, 0.3), c)
	var lids := CP._begin()
	for sx: float in [-1.0, 1.0]:
		_rbox(lids, Vector3(sx * w * 0.25, top + 0.1, 0.02), Vector3(w * 0.5 - 0.03, 0.08, d + 0.04), 0.04, c, Basis(Vector3.RIGHT, -0.08))
		for z: float in [-0.35, 0.35]:
			CP._box(lids, Vector3(sx * w * 0.25, top + 0.15, z), Vector3(w * 0.5 - 0.2, 0.03, 0.08), c, Basis(Vector3.RIGHT, -0.08))
	var wheel := CP._begin()   # (never solid; it reaches the ground, so it counts for how the bin stands)
	CP._tube(wheel, [Vector3(0.97, 0.07, 0.475), Vector3(1.03, 0.07, 0.475)], [0.07, 0.07], c, 10)
	var body: Mesh = CP._end(st, false)
	var over: Mesh = CP._end(lids, false)
	var box := body.get_aabb().merge(over.get_aabb()).merge((CP._end(wheel, false) as Mesh).get_aabb())
	var shift := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var out := PackedVector3Array()
	for m: Mesh in [body, over]:
		for v in m.get_faces():
			out.append(v - shift)
	return [out, shift]


# A park bench: five slatted boards (three on the seat, two on the back) on two cast-iron ends with scrolls,
# armrests, and bolt heads. (1.8 x 0.45 x 0.68: the KayKit bench is a low seat; ours keeps its size)
static func _park_bench(root: Node3D, _id: String) -> void:
	# (Sara, Nov 27: "refine the bench... make a higher backrest": a proper sit-down height and a back to lean on)
	var parts := _cached("park_bench2", func() -> Array:
		var wood := CP._begin()
		var iron := CP._begin()
		var w := 1.8
		var seat := 0.44
		var ic := Color(0.09, 0.1, 0.09)
		var slat := Color(0.56, 0.37, 0.2)
		for k in 4:   # the seat: four rounded slats with gaps
			var z := 0.2 - k * 0.125
			_rbox(wood, Vector3(0, seat, z), Vector3(w - 0.04, 0.04, 0.105), 0.018, slat.darkened(0.04 * float(k % 2)))
		var lean := Basis(Vector3.RIGHT, -0.24)
		for k in 3:   # the back: three slats, leaning back a little
			var y := 0.56 + k * 0.13
			var z := -0.27 - (y - 0.5) * 0.24
			_rbox(wood, Vector3(0, y, z), Vector3(w - 0.04, 0.1, 0.035), 0.016, slat.darkened(0.03 * float(k)), lean)
		# bolt heads along the slats
		for k in 4:
			for x: float in [-0.62, 0.62]:
				_rbox(iron, Vector3(x, seat + 0.022, 0.2 - k * 0.125), Vector3(0.022, 0.008, 0.022), 0.008, Color(0.35, 0.35, 0.34))
		# cast-iron ends: front leg, back leg rising into the back support, an armrest with a scroll
		for sx: float in [-1.0, 1.0]:
			var x := sx * (w * 0.5 - 0.12)
			CP._tube(iron, [Vector3(x, 0.0, 0.26), Vector3(x, 0.2, 0.25), Vector3(x, seat - 0.03, 0.22)], [0.026, 0.024, 0.022], ic, 8)
			CP._tube(iron, [Vector3(x, 0.0, -0.22), Vector3(x, 0.25, -0.24), Vector3(x, seat, -0.27), Vector3(x, 0.66, -0.31), Vector3(x, 0.86, -0.37)],
					[0.026, 0.024, 0.022, 0.022, 0.02], ic, 8)
			CP._tube(iron, [Vector3(x, seat - 0.03, 0.26), Vector3(x, seat - 0.03, -0.28)], [0.022, 0.022], ic, 8)
			CP._tube(iron, [Vector3(x, seat - 0.02, 0.24), Vector3(x, 0.6, 0.27), Vector3(x, 0.66, 0.18), Vector3(x, 0.65, -0.2), Vector3(x, 0.62, -0.31)],
					[0.02, 0.02, 0.022, 0.022, 0.02], ic, 6)
			for k in 4:   # the scroll under the arm
				CP._ring(iron, Vector3(x, 0.56 - 0.01 * k, 0.2), 0.045 - 0.009 * k, 0.008, ic, 10, 4)
			CP._tube(iron, [Vector3(x - 0.05, 0.02, 0.26), Vector3(x + 0.05, 0.02, 0.26)], [0.02, 0.02], ic, 5)   # feet
			CP._tube(iron, [Vector3(x - 0.05, 0.02, -0.22), Vector3(x + 0.05, 0.02, -0.22)], [0.02, 0.02], ic, 5)
		return [Grain.lay(CP._end(wood, false)), CP._end(iron, true)])
	_put(root, parts[0], Grain.material(0.8))
	_put(root, parts[1], _paint(Color.WHITE, 0.5, 0.6))


# The town's potted bush (Ted, Dec 3: a new pot, soil, and leaves that are attached; the same size): a thrown
# terracotta pot (foot ring, a raised band, a rolled collar) on its saucer, drawn by POT_SHADER (clay grain,
# throwing rings, a little lime bloom, darker where it stands damp); soil with bark chips and a few pebbles; and a
# clipped bush that GROWS: a short trunk forks into limbs, the limbs into twigs reaching the crown's surface,
# and every leaf and leafy shoot sits on a twig (flora.gd's kit), with a dark mass of shade inside so you never
# see through it. (0.85 x 1.71 x 0.9)
const POT_SHADER := """
shader_type spatial;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 col = COLOR.rgb;                                  // (as seen)
	float r = max(length(lp.xz), 0.05);
	vec2 s = vec2(atan(lp.z, lp.x) * 0.38, lp.y);          // round the pot and up it, in about metres
	float grain = vn(s * 190.0) * 0.5 + vn(s * 430.0 + 7.0) * 0.5;
	float mott = vn(s * 9.0) * 0.6 + vn(s * 23.0 + 3.0) * 0.4;
	col *= 0.86 + 0.18 * mott + 0.1 * (grain - 0.5);
	col *= 0.985 + 0.015 * sin(lp.y * 150.0 + vn(s * 5.0) * 5.0);          // throwing rings
	float bloom = smoothstep(0.55, 0.95, vn(s * 4.0 + 11.0) * 0.75 + vn(s * 13.0) * 0.25) * COLOR.a;   // lime bloom (where alpha allows)
	col = mix(col, vec3(0.78, 0.68, 0.58), bloom * 0.3);
	float damp = smoothstep(0.2, 0.03, lp.y) * (0.7 + 0.3 * vn(s * 8.0));
	col *= 1.0 - 0.3 * damp;
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.86;
	SPECULAR = 0.25;
	float h = grain * 0.0006 + mott * 0.0008;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
"""
static var _pot_mat: ShaderMaterial

const BUSH_MID := Vector3(0, 1.16, 0)
const BUSH_R := Vector3(0.36, 0.52, 0.36)   # (the crown's surface; leaves reach a few cm past it)


static func _potted_bush(root: Node3D, _id: String) -> void:
	var parts := _cached("potted_bush2", func() -> Array:
		var terra := Color(0.7, 0.36, 0.21)
		var pot := CP._begin()
		# (r, y) from the middle of the base, out, up the outside, over the collar and down the inside to the soil
		var prof := [[0.0, 0.015], [0.285, 0.015], [0.3, 0.025], [0.305, 0.06], [0.296, 0.072], [0.3, 0.09],
				[0.355, 0.41], [0.362, 0.418], [0.37, 0.432], [0.37, 0.452], [0.362, 0.466], [0.368, 0.48],
				[0.395, 0.488], [0.412, 0.505], [0.418, 0.545], [0.416, 0.582], [0.405, 0.598], [0.385, 0.604],
				[0.366, 0.598], [0.356, 0.575], [0.35, 0.545], [0.0, 0.545]]
		CP._lathe(pot, prof, 36, func(i: int, _a: float) -> Color:
			var c := terra
			if i >= 7 and i <= 10:
				c = terra.darkened(0.06)      # the band
			elif i >= 12 and i <= 17:
				c = terra.lightened(0.04)     # the collar, sun-faded
			elif i >= 18:
				c = terra.darkened(0.25)      # inside
			return Color(c.r, c.g, c.b, 1.0 if i >= 6 and i <= 17 else 0.3))
		var saucer := CP._begin()
		CP._lathe(saucer, [[0.0, 0.0], [0.385, 0.0], [0.405, 0.006], [0.412, 0.04], [0.404, 0.047], [0.396, 0.042],
				[0.39, 0.014], [0.0, 0.014]], 36, func(_i: int, _a: float) -> Color: return Color(terra.r * 0.92, terra.g * 0.92, terra.b * 0.92, 0.6))
		return [CP._end(pot, false), CP._end(saucer, false)])
	if _pot_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(POT_SHADER)
		_pot_mat = ShaderMaterial.new()
		_pot_mat.shader = sh
	_put(root, parts[0], _pot_mat)
	_put(root, parts[1], _pot_mat)
	# the shade inside the crown: what you see between the leaves (and what you bump into)
	var cl := _cached("potted_bush2_shade", func() -> Array:
		return [CP._clumps([[BUSH_MID + Vector3(0, -0.18, 0), 0.28], [BUSH_MID + Vector3(0, 0.14, 0), 0.27],
				[BUSH_MID + Vector3(0.1, -0.02, 0.08), 0.24], [BUSH_MID + Vector3(-0.1, 0.0, -0.08), 0.24]], Color(0.07, 0.17, 0.05), 5, 10, 6)])
	_put(root, cl[0], CP.clump_mat(0.3, true), false)
	var earth := _cached("potted_bush2_soil", func() -> Array:   # (Dec 20: it was a smooth brown disc)
		var st := CP._begin()
		Potting.soil(st, Vector3(0, 0.562, 0), 0.351, 0.016, Potting.SOIL.darkened(0.1), 31, 36, [[Vector2.ZERO, 0.03]])
		return [CP._end(st, true)])
	_put(root, earth[0], Potting.material("soil"))
	var plant := Flora.add(root, "potted_bush2", func(fb) -> void: _bush_growth(fb), "Bush")
	plant.set_meta("no_collide", true)


static func _bush_growth(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1203
	var bark := Color(0.33, 0.24, 0.16)
	# bark chips and a few pebbles on the soil (the soil itself is potting.gd's: `_potted_bush`)
	for i in 70:   # bark chips lying every which way
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * 0.31
		var at := Vector3(cos(a) * rr, 0.58 - 0.01 * (rr / 0.31), sin(a) * rr)
		var dir := Vector3(cos(rng.randf() * TAU), rng.randf_range(-0.05, 0.12), sin(rng.randf() * TAU)).normalized()
		var t := rng.randf_range(0.75, 1.2)
		b.leaf(at - dir * 0.015, dir, Vector3.UP, rng.randf_range(0.025, 0.045), rng.randf_range(0.012, 0.02), 6, Color(0.3 * t, 0.19 * t, 0.11 * t))
	for i in 9:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.12, 0.3)
		var g := rng.randf_range(0.26, 0.36)
		b.ball(Vector3(cos(a) * rr, 0.578, sin(a) * rr), Vector3(0.014, 0.008, 0.011) * rng.randf_range(0.8, 1.3), Color(g, g * 0.97, g * 0.92), 6, 3)
	# the trunk and its limbs
	b.tube([Vector3(0, 0.55, 0), Vector3(0.008, 0.66, 0.004), Vector3(0.0, 0.76, -0.004)], [0.028, 0.024, 0.02], bark, 7)
	var fork := Vector3(0.0, 0.76, -0.004)
	var limbs := []
	for k in 7:
		var a := k * 2.39996 + 0.4
		var up := 0.15 + 1.05 * float(k) / 6.0
		var d := Vector3(cos(a) * cos(up - 0.6), sin(up - 0.6) + 0.55, sin(a) * cos(up - 0.6)).normalized()
		var end := BUSH_MID + Vector3(d.x * BUSH_R.x, d.y * BUSH_R.y, d.z * BUSH_R.z) * 0.55
		var mid := fork.lerp(end, 0.5) + Vector3(rng.randf_range(-0.03, 0.03), 0.02, rng.randf_range(-0.03, 0.03))
		b.tube([fork, mid, end], [0.017, 0.012, 0.008], bark, 5)
		limbs.append([fork, mid, end])
	# twigs out to the crown's surface, leaves on their outer half and leafy shoots at their tips
	b.sway = 0.5   # (clipped and dense: it stirs, no more)
	var n := 230
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		if y < -0.82:
			continue   # (the very bottom sits in the pot's mouth)
		var rr := sqrt(1.0 - y * y)
		var a := i * 2.39996
		var dir := Vector3(cos(a) * rr, y, sin(a) * rr)
		var tip := BUSH_MID + Vector3(dir.x * BUSH_R.x, dir.y * BUSH_R.y, dir.z * BUSH_R.z) * rng.randf_range(0.93, 0.99)
		var out := Vector3(dir.x / BUSH_R.x, dir.y / BUSH_R.y, dir.z / BUSH_R.z).normalized()
		# from the nearest point along a limb
		var from := fork
		var best := 1e9
		for l in limbs:
			for p in [l[1], l[2], (l[1] as Vector3).lerp(l[2], 0.5)]:
				var dd := (p as Vector3).distance_squared_to(tip)
				if dd < best:
					best = dd
					from = p
		var bend := (from.lerp(tip, 0.5) + out * 0.03 + Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.01, 0.03), rng.randf_range(-0.02, 0.02)))
		b.tube([from, bend, tip], [0.0055, 0.004, 0.0025], bark.lightened(0.1), 3, 6, Color(-1, 0, 0), false, false)
		var high := clampf((tip.y - 0.66) / 1.0, 0.0, 1.0)
		var base := Color(0.11, 0.27, 0.08).lerp(Color(0.21, 0.45, 0.14), high)
		var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
		for k in 8:   # leaves on the twig's outer half, alternate sides
			var t := 0.45 + 0.55 * float(k) / 7.0
			var at: Vector3 = (bend.lerp(tip, (t - 0.5) * 2.0) if t > 0.5 else from.lerp(bend, t * 2.0))
			var tw := (tip - bend).normalized()
			var sd := side.rotated(tw, k * 2.4 + rng.randf() * 0.6)
			var along := (sd * 0.8 + out * 0.6 + tw * 0.3).normalized()
			var v := rng.randf_range(0.82, 1.15)
			var c := Color(base.r * v, base.g * v, base.b * v)
			b.leaf(at, along, out, rng.randf_range(0.055, 0.075), rng.randf_range(0.03, 0.038), 0, c, c.lightened(0.12), 1, 0.25, 0.3)
		for k in 2:   # leafy shoots fanned from the tip, lying along the surface
			var sd := side.rotated(out, rng.randf() * TAU)
			var v := rng.randf_range(0.85, 1.15)
			b.leaf(tip - out * 0.01, (sd * 0.85 + out * 0.35).normalized(), out, rng.randf_range(0.13, 0.17), rng.randf_range(0.13, 0.17), 4,
					Color(base.r * v * 1.1, base.g * v * 1.1, base.b * v), Color(base.r * v * 1.35, base.g * v * 1.3, base.b * v * 1.1))


# A wheelbarrow: a tapering wooden tray of planks with iron corner straps, two long handles running under it to
# the front, a spoked wooden wheel with an iron tyre, and two legs at the back. (1.43 x 1.13 x 3.03; it points +z)
static func _wheelbarrow(root: Node3D, _id: String) -> void:
	var parts := _cached("wheelbarrow", func() -> Array:
		var wood := CP._begin()
		var iron := CP._begin()
		var plank := Color(0.55, 0.38, 0.22)
		var ic := Color(0.2, 0.2, 0.22)
		var base_y := 0.55
		# the tray: floor and four flaring sides, plank by plank
		for k in 5:
			CP._box(wood, Vector3(-0.4 + k * 0.2, base_y, 0.2), Vector3(0.19, 0.04, 1.2), plank.darkened(0.06 * (k % 2)))
		for s: float in [-1.0, 1.0]:
			for k in 3:
				CP._box(wood, Vector3(s * (0.55 + k * 0.05), base_y + 0.12 + k * 0.14, 0.2), Vector3(0.04, 0.13, 1.25 + k * 0.08), plank.darkened(0.05 * k), Basis(Vector3.BACK, s * 0.35))
		for e in [[0.85, 0.0], [-0.5, PI]]:
			for k in 3:
				CP._box(wood, Vector3(0, base_y + 0.12 + k * 0.14, e[0] + (0.06 * k if e[0] > 0.0 else -0.05 * k)), Vector3(1.05 + k * 0.16, 0.13, 0.04), plank.darkened(0.04 * k), Basis(Vector3.RIGHT, 0.45 if e[0] > 0.0 else -0.3))
		for s: float in [-1.0, 1.0]:   # iron corner straps
			for z: float in [-0.48, 0.86]:
				CP._box(iron, Vector3(s * 0.6, base_y + 0.25, z), Vector3(0.05, 0.42, 0.05), ic)
		# handles: from the axle forks back under the tray, out past the back as grips
		# (a tube is open at its ends: the last 4 mm at each close it)
		for s: float in [-1.0, 1.0]:
			var nose := Vector3(s * 0.16, 0.42, 1.35)
			var grip := Vector3(s * 0.55, 0.72, -1.45)
			var bend_f := Vector3(s * 0.3, 0.5, 0.6)
			var bend_b := Vector3(s * 0.45, 0.62, -0.6)
			CP._tube(wood, [nose, nose.move_toward(bend_f, 0.004), bend_f, bend_b, grip.move_toward(bend_b, 0.004), grip],
					[0.001, 0.045, 0.045, 0.042, 0.035, 0.001], plank.darkened(0.15), 8)
			CP._tube(wood, [Vector3(s * 0.4375, 0.61, -0.5), Vector3(s * 0.42, 0.0, -0.45)], [0.035, 0.032], plank.darkened(0.2), 6)   # legs, up into the handles
		# the wheel: hub, eight spokes, felloe, iron tyre
		var wc := Vector3(0, 0.38, 1.35)
		CP._tube(wood, [wc + Vector3(-0.1, 0, 0), wc + Vector3(0.1, 0, 0)], [0.07, 0.07], plank.darkened(0.2), 12)
		for k in 8:
			var a := TAU * k / 8.0
			CP._tube(wood, [wc, wc + Vector3(0, sin(a), cos(a)) * 0.32], [0.022, 0.018], plank, 6)
		for k in 24:
			var a0 := TAU * k / 24.0
			var a1 := TAU * (k + 1) / 24.0
			CP._tube(wood, [wc + Vector3(0, sin(a0), cos(a0)) * 0.33, wc + Vector3(0, sin(a1), cos(a1)) * 0.33], [0.035, 0.035], plank.darkened(0.1), 6)
			CP._tube(iron, [wc + Vector3(0, sin(a0), cos(a0)) * 0.37, wc + Vector3(0, sin(a1), cos(a1)) * 0.37], [0.018, 0.018], ic, 5)
		CP._tube(iron, [wc + Vector3(-0.2, 0, 0), wc + Vector3(0.2, 0, 0)], [0.02, 0.02], ic, 6)   # axle
		return [Grain.lay(CP._end(wood, false)), CP._end(iron, false)])
	var holder := Node3D.new()
	holder.position.z = -0.12   # (centred on the KayKit one's footprint)
	root.add_child(holder)
	_put(holder, parts[0], Grain.material(0.85))
	_put(holder, parts[1], _paint(Color.WHITE, 0.6, 0.6))


# A graveyard bench: one thick slab of weathered stone on two carved legs with skull-and-scroll ends, moss in the
# cracks. (1.5 x 0.38 x 0.56)
static func _grave_bench(root: Node3D, _id: String) -> void:
	var parts := _cached("grave_bench", func() -> Array:
		var st := CP._begin()
		var stone := Color(0.55, 0.55, 0.53)
		_rbox(st, Vector3(0, 0.33, 0), Vector3(1.5, 0.09, 0.56), 0.04, stone)
		_rbox(st, Vector3(0, 0.282, 0), Vector3(1.42, 0.02, 0.5), 0.03, stone.darkened(0.15))
		for sx: float in [-1.0, 1.0]:
			var x := sx * 0.55
			_rbox(st, Vector3(x, 0.14, 0), Vector3(0.18, 0.28, 0.42), 0.03, stone.darkened(0.05))
			_rbox(st, Vector3(x, 0.02, 0), Vector3(0.24, 0.04, 0.5), 0.02, stone.darkened(0.1))
			# a little skull carved on each end
			CP._lathe(st, [[0.0, -0.05], [0.04, -0.04], [0.055, 0.0], [0.045, 0.035], [0.0, 0.05]], 10, func(_i, _a): return stone.lightened(0.08),
					Vector3(x + sx * 0.09, 0.16, 0))
		# moss in the corners
		for k in 10:
			var p := Vector3(-0.72 + 1.44 * CP._h(k * 5.1), 0.376, (0.26 if k % 2 == 0 else -0.26) + 0.02 * CP._h(k * 2.7))
			CP._box(st, p, Vector3(0.05 + 0.06 * CP._h(k * 9.3), 0.006, 0.03), Color(0.25, 0.38, 0.15), Basis(Vector3.UP, CP._h(k) * 3.0))   # moss along the edges
		return [CP._end(st, false)])
	_put(root, parts[0], CP._vmat("stone", 0.95))


# ---------------------------------------------------------------- lumber (Sara, Nov 28)
# "Resource lumber needs a lot of refining", with a picture of one planed pine board: pale, the grain running its
# length in fine darker lines that swing out round a knot or two, the corners eased, growth rings on the sawn
# ends. So the pile is boards like that: nine across and ten deep on two bearers, a sticker between every layer
# (the way timber is stacked to dry), every board its own length, shade and place in the grain, a few slid out
# of line, and three loose ones on top. The same footprint as the KayKit pile it replaces (4.1 x 1.26 x 2.0).
const LUMBER_SHADER := """
shader_type spatial;
render_mode cull_back;
// Condition (note #25, Dec 18; as refined_village_a.gd's): 0 as it is; -1 pristine (waxed and polished, no
// stains); +1 decrepit (rot greying and dark stains, open checks along the grain, charred in patches)
uniform float cond = 0.0;
WOOD_GRAIN_GLSL
varying float seed;
varying float face;   // 1: a planed face (UV = metres along, metres round the board); 0: a sawn end (UV = across, up)
void vertex() { seed = UV2.x; face = COLOR.a; }
void fragment() {
	vec3 pale = COLOR.rgb;
	vec3 col;
	float bump = 0.0;
	float pr = max(-cond, 0.0);
	if (face > 0.5) {
		vec2 g = UV + vec2(seed * 3.7, seed * 1.3);
		// a knot here and there, the grain swinging out round it
		vec2 kc = vec2(g.x * 0.8, g.y * 4.0);
		vec2 cell = floor(kc);
		vec2 kat = 0.5 + (vec2(wg_h(cell + 3.1), wg_h(cell + 8.7)) - 0.5) * 0.5;
		vec2 dm = (fract(kc) - kat) / vec2(0.8, 4.0);          // metres from the knot
		float kr = 0.011 + 0.012 * wg_h(cell + 5.5);
		float kd = length(dm / vec2(1.7, 1.0)) / kr;
		float has = step(0.72, wg_h(cell + 1.9));
		float y = g.y + has * sign(dm.y) * kr * 1.6 * exp(-kd * 0.45);
		// the board is sawn out of a trunk: its years lie round a heart that runs a little way under the face and not quite along it,
		// so they come to the surface as long arches in the middle of the board and as lines toward its edges, near together in lean
		// years and wide apart in fat ones (Dec 24; they were lines ruled 16 mm apart, and every timber looked like corduroy)
		float wander = (wg_n(vec2(g.x * 0.45, g.y * 2.0)) - 0.5) * 0.045 + (wg_n(vec2(g.x * 1.7, g.y * 7.0)) - 0.5) * 0.009;
		float under = 0.012 + 0.15 * wg_n(vec2(g.x * 0.42, seed * 5.0)) + 0.012 * wg_n(vec2(g.x * 2.3, seed * 3.0));
		float off = y - g.y + UV.y - 0.03 - 0.24 * wg_h(vec2(seed, 9.0)) + wander;
		float years = length(vec2(off, under)) / 0.0125;
		years += 3.4 * wg_n(vec2(years * 0.21, seed)) + 1.3 * wg_n(vec2(years * 0.6, seed + 4.0));
		float yr = fract(years);
		float px = max(fwidth(UV.y), fwidth(UV.x) * 0.1);
		float near = 1.0 - smoothstep(0.0035, 0.0095, px);
		float line = smoothstep(0.35, 0.86, yr) * (1.0 - smoothstep(0.9, 1.0, yr));
		line *= 0.35 + 0.65 * wg_h(vec2(floor(years), seed));
		line = mix(0.2, line, near);                          // (years closer than a pixel melt into their own shade)
		float broad = wg_n(vec2(g.x * 0.25, y * 11.0));         // wide bands of early and late wood
		col = pale * (0.9 + 0.17 * broad);
		col = mix(col, pale * vec3(0.66, 0.52, 0.39), line * (0.5 + 0.35 * broad));
		float fibre = wg_n(vec2(g.x * 5.0, g.y * 330.0)) * 0.6 + wg_n(vec2(g.x * 11.0 + 3.0, g.y * 800.0)) * 0.4;
		col *= 1.0 + 0.16 * (fibre - 0.5) * (1.0 - smoothstep(0.001, 0.003, px));   // the fibres
		col *= 0.93 + 0.13 * wg_n(vec2(g.x * 0.9 + 11.0, g.y * 3.0));               // light and dark along the board
		float in_knot = has * (1.0 - smoothstep(0.75, 1.0, kd));
		vec3 knot = pale * mix(vec3(0.36, 0.24, 0.19), vec3(0.64, 0.48, 0.38), 0.5 + 0.5 * sin(kd * 10.0));   // (of the wood's own color: they glowed orange in gray boards)
		col = mix(col, pale * vec3(0.78, 0.6, 0.42), has * exp(-max(kd - 1.0, 0.0) * 1.4) * 0.6);
		col = mix(col, knot, in_knot);
		bump = (line * 0.0004 + (fibre - 0.5) * 0.00018 * (1.0 - smoothstep(0.001, 0.003, px))) * near - in_knot * 0.0006;
	} else {
		// the sawn end: growth rings round a heart somewhere below or beside the board, and the saw's marks
		vec2 heart = vec2((wg_h(vec2(seed, 2.0)) - 0.5) * 0.3, -0.03 - wg_h(vec2(seed, 5.0)) * 0.12);
		float rr = length(UV - heart) + (wg_n(UV * 30.0 + seed) - 0.5) * 0.004;
		float ring = smoothstep(0.35, 0.95, 0.5 + 0.5 * sin(rr * 6.2832 / 0.007));
		col = pale * vec3(0.9, 0.8, 0.68);
		col = mix(col, pale * vec3(0.62, 0.45, 0.3), ring * 0.6);
		col *= 0.92 + 0.1 * wg_n(vec2(UV.x * 300.0, UV.y * 20.0));
		bump = ring * 0.0003;
	}
	if (cond < -0.01) {
		col *= mix(vec3(1.0), vec3(1.04, 0.98, 0.9), pr);   // (waxed: a touch richer)
	}
	if (cond > 0.0) {
		// hell: rot greying the boards, dark wet stains, checks opened along the grain, char in patches crazed
		// into blocks (refined_village_a.gd's charred())
		vec2 g2 = UV + vec2(seed * 3.7, seed * 1.3);
		float lum = dot(col, vec3(0.33));
		col = mix(col, vec3(0.42, 0.4, 0.37) * (0.55 + 0.9 * lum), 0.5 * cond);
		col *= 1.0 - 0.35 * smoothstep(0.55, 0.8, wg_n(g2 * vec2(1.5, 6.0) + 20.0)) * cond;
		float ck = (1.0 - smoothstep(0.01, 0.03, abs(wg_n(vec2(g2.x * 0.7, g2.y * 9.0) + 3.0) - 0.5))) * step(0.5, wg_n(vec2(g2.x * 0.9 + 5.0, g2.y * 2.0)));
		col *= 1.0 - 0.7 * ck * cond;
		bump -= ck * 0.002 * cond;
		float chp = smoothstep(0.6, 0.7, wg_n(g2 * vec2(0.55, 2.0) + 40.0) * 0.75 + wg_n(g2 * 3.0 + 41.0) * 0.25);
		vec2 cg = g2 * vec2(11.0, 7.0) * vec2(0.5, 1.6);
		vec2 cf = fract(cg + vec2(0.5 * floor(cg.y), 0.0));
		float seam = 1.0 - smoothstep(0.0, 0.1, min(min(cf.x, 1.0 - cf.x), min(cf.y, 1.0 - cf.y)));
		vec3 chr = vec3(0.06, 0.055, 0.05) * (0.8 + 0.4 * wg_h(floor(cg) + 2.0)) * (1.0 - 0.6 * seam);
		col = mix(col, chr, chp * 0.9 * cond);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));   // (the colours above are as seen)
	ROUGHNESS = mix(0.7, 0.35, pr);
	SPECULAR = mix(0.25, 0.45, pr);
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(bump) * r1 + dFdy(bump) * r2));
}
"""


# One board: `len` long (its own x), `wide` (z) and `thick` (y), the long corners eased, lying where `xf` puts
# its middle. UVs in metres so the grain is the same size on every board; UV2.x is its place in the grain.
# shear_a / shear_b (note #25, Dec 18: diagonal braces "clip badly"): the -x / +x end is cut on a slant instead of
# square, x moved by z * shear there (a brace's end cut along the post or the sill it is let into; cut_shear() below).
static func _board(st: SurfaceTool, xf: Transform3D, len: float, wide: float, thick: float, tint: Color, seed: float, shear_a := 0.0, shear_b := 0.0) -> void:
	var r := minf(0.008, thick * 0.3)
	var prof := []    # [z, y, normal z, normal y], round the section
	for corner in 4:
		var cz: float = (wide * 0.5 - r) * ([1.0, -1.0, -1.0, 1.0][corner] as float)
		var cy: float = (thick * 0.5 - r) * ([1.0, 1.0, -1.0, -1.0][corner] as float)
		for k in 4:
			var a := PI * 0.5 * corner + PI * 0.5 * k / 3.0
			prof.append([cz + cos(a) * r, cy + sin(a) * r, cos(a), sin(a)])
	var planed := Color(tint.r, tint.g, tint.b, 1.0)
	var sawn := Color(tint.r, tint.g, tint.b, 0.0)
	var run := 0.0
	for i in prof.size():
		var a: Array = prof[i]
		var b: Array = prof[(i + 1) % prof.size()]
		var step := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).length()
		var quad := [[-0.5, a, run], [0.5, a, run], [0.5, b, run + step], [0.5, b, run + step], [-0.5, b, run + step], [-0.5, a, run]]
		# (wound to face outward: the section runs anticlockwise seen from +x)
		for v in [quad[0], quad[2], quad[1], quad[3], quad[5], quad[4]]:
			var pp: Array = v[1]
			st.set_normal(xf.basis * Vector3(0, pp[3], pp[2]))
			st.set_color(planed)
			st.set_uv(Vector2((float(v[0]) + 0.5) * len, float(v[2])))
			st.set_uv2(Vector2(seed, 0.0))
			st.add_vertex(xf * Vector3(float(v[0]) * len + float(pp[0]) * (shear_b if float(v[0]) > 0.0 else shear_a), pp[1], pp[0]))
		run += step
	for e: float in [-1.0, 1.0]:
		for i in range(1, prof.size() - 1):
			var tri := [prof[0], prof[i], prof[i + 1]]
			if e < 0.0:
				tri = [prof[0], prof[i + 1], prof[i]]
			# (Ted, Dec 6: the sawn ends were wound inside out, so no board showed its end grain)
			for v in tri:
				var pp: Array = v
				var sh := shear_b if e > 0.0 else shear_a
				st.set_normal((xf.basis * Vector3(e, 0, -e * sh)).normalized())
				st.set_color(sawn)
				st.set_uv(Vector2(pp[0], pp[1]))
				st.set_uv2(Vector2(seed + e * 0.37, 0.0))
				st.add_vertex(xf * Vector3(e * len * 0.5 + float(pp[0]) * sh, pp[1], pp[0]))


# The shear for _board's end so that end is cut along `cut` (a direction in the board's x-z plane: bx its length,
# bz its width).
static func cut_shear(bx: Vector3, bz: Vector3, cut: Vector3) -> float:
	var ez := cut.dot(bz)
	return cut.dot(bx) / ez if absf(ez) > 0.001 else 0.0


# A diagonal brace in a wall's plane, let into what it braces (note #25): its centre line runs from p to q (wall
# coordinates: o + u * x + v * y, `out` the wall's face), the p end cut along cut_p and the q end along cut_q (wall
# directions, e.g. v for a post's face, u for a sill's), and each end runs `into` metres on into that member so
# nothing shows a square corner past it. w its width on the face, d its depth, centre `z` out of the plane.
static func brace(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, out: Vector3, p: Vector2, q: Vector2, cut_p: Vector2, cut_q: Vector2, w: float, d: float, z: float, tint: Color, seed: float, into := 0.006) -> void:
	var b := brace_xf(o, u, v, out, p, q, cut_p, cut_q, z, into)
	_board(st, b[0], b[1], w, d, tint, seed, b[2], b[3])


# brace()'s timber without drawing it: [its transform, length, shear at the p end, shear at the q end] (for a
# builder that draws its own kind of timber: refined_village_b's square bars).
static func brace_xf(o: Vector3, u: Vector3, v: Vector3, out: Vector3, p: Vector2, q: Vector2, cut_p: Vector2, cut_q: Vector2, z: float, into := 0.006) -> Array:
	var dir := (q - p).normalized()
	# push each end along its own cut line's normal, into the member (away from the brace's middle)
	var np := Vector2(-cut_p.y, cut_p.x)
	if np.dot(dir) > 0.0:
		np = -np
	var nq := Vector2(-cut_q.y, cut_q.x)
	if nq.dot(dir) < 0.0:
		nq = -nq
	# move along the centre line to reach the pushed cut lines
	var pa := p
	if absf(np.dot(dir)) > 0.01:
		pa = p + dir * (into / np.dot(dir))
	var qa := q
	if absf(nq.dot(dir)) > 0.01:
		qa = q + dir * (into / nq.dot(dir))
	var w3 := func(c: Vector2) -> Vector3: return o + u * c.x + v * c.y
	var a3: Vector3 = w3.call(pa) + out * z
	var b3: Vector3 = w3.call(qa) + out * z
	var bx := (b3 - a3).normalized()
	var by := out.normalized()
	var bz := bx.cross(by)
	var ca: Vector3 = (u * cut_p.x + v * cut_p.y).normalized()
	var cb: Vector3 = (u * cut_q.x + v * cut_q.y).normalized()
	return [Transform3D(Basis(bx, by, bz), (a3 + b3) * 0.5), a3.distance_to(b3), cut_shear(bx, bz, ca), cut_shear(bx, bz, cb)]


static func _lumber(root: Node3D, _id: String) -> void:
	var parts := _cached("lumber", func() -> Array:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4711
		var pine := Color(0.87, 0.71, 0.47)
		var shade := func() -> Color:
			var v := rng.randf_range(0.9, 1.06)
			return Color(clampf(pine.r * v, 0.0, 1.0), clampf(pine.g * v * rng.randf_range(0.96, 1.03), 0.0, 1.0), clampf(pine.b * v * rng.randf_range(0.9, 1.05), 0.0, 1.0))
		var wide := 0.2
		var thick := 0.05
		var gap := 0.012
		var across := 9
		var y := 0.0
		# two bearers on the ground, across the pile
		for bx: float in [-1.25, 1.25]:
			_board(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(bx, 0.05, 0.0)), 1.9, 0.1, 0.1, shade.call().darkened(0.12), rng.randf() * 50.0)
		y = 0.1
		for layer in 10:
			if layer > 0:   # stickers between the layers
				for sx: float in [-1.4, 0.0, 1.4]:
					_board(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx + rng.randf_range(-0.05, 0.05), y + 0.0125, 0.0)), 1.86, 0.04, 0.025,
							shade.call().darkened(0.06), rng.randf() * 50.0)
				y += 0.025
			for k in across:
				var z := (k - (across - 1) * 0.5) * (wide + gap)
				var len := rng.randf_range(3.7, 3.95)
				var slid := rng.randf_range(-0.06, 0.06) + (rng.randf_range(-0.18, 0.18) if rng.randf() < 0.12 else 0.0)
				var turn := Basis(Vector3.UP, rng.randf_range(-0.004, 0.004))
				_board(st, Transform3D(turn, Vector3(clampf(slid, -(4.1 - len) * 0.5, (4.1 - len) * 0.5), y + thick * 0.5, z)), len, wide, thick, shade.call(), rng.randf() * 50.0)
			y += thick
		# three loose boards on top, not quite straight
		for k in 3:
			var turn := Basis(Vector3.UP, [0.07, -0.05, 0.16][k])
			_board(st, Transform3D(turn, Vector3([-0.1, 0.12, 0.0][k], y + thick * 0.5 + (thick if k == 2 else 0.0), [-0.5, 0.25, -0.1][k])),
					[3.6, 3.8, 3.3][k], wide, thick, shade.call(), rng.randf() * 50.0)
		return [st.commit()])
	_put(root, parts[0], lumber_mat())


# (the boards' grain: also the wood in refined_rubble.gd's heaps)
static func lumber_mat() -> ShaderMaterial:
	if not _cache.has("lumber_mat"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(LUMBER_SHADER.replace("WOOD_GRAIN_GLSL", load("res://scripts/wood_grain.gd").GLSL))
		var m := ShaderMaterial.new()
		m.shader = sh
		_cache["lumber_mat"] = m
	return _cache["lumber_mat"]
