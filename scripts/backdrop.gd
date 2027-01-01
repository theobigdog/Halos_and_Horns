# Scenery past the map's walls (Ted's wife's notes, Nov 21): a map setting, "backdrop":
#   none, hills, ocean, mountains, city, rainbow, island, hellscape (hellscape.gd), battleground (battleground_scenery.gd), ash_day (ash_day.gd)
#   lava_swamp (lava_swamp.gd) or haven (haven_scenery.gd).
# (Ted, Nov 26: "a nice first attempt, but very basic... not believable as actual scenery. Add a bit more detail
# and graphical refinement so it feels more immersive.") Now it's real terrain: a ring of ground round the map
# with its own shape for each kind, coloured by height and steepness, with patchwork fields and hedgerows on the
# hills, woods in clumps, snowy ridged peaks with pine forests on their lower slopes, a beach shelving into a sea
# with foam, wooded islands, a lighthouse and sailing boats, and a city of towers with lit windows, rooftop
# clutter and a ring of suburban houses along the roads in.
# All of it is just to look at: no collision (nobody can get past the walls). Laid out from the map's name with
# its own random numbers, so every screen sees the same scenery.
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")
const Graphics = preload("res://scripts/graphics.gd")
const MultiFill = preload("res://scripts/multi_fill.gd")

# (Dec 9 night, frame cost: the backdrop was 185k-316k triangles, nearly all distant trees. On Low it's plainer:
# every other tree, each about half the triangles, and a coarser ring of ground. The same layout otherwise.)
static func _low() -> bool:
	return Graphics.quality <= 0

const KINDS := ["none", "hills", "ocean", "mountains", "city", "rainbow", "island", "hellscape", "battleground", "ash_day", "lava_swamp", "haven"]   # (new kinds go last: maps store the name)
const NAMES := ["None", "Rolling hills", "Ocean", "Mountains", "City skyline", "Rainbow valley", "Floating island (Heaven's Gate)", "Hellscape (lava moat)", "Battleground (medieval and hell)", "Ash daylight (ruined towers)", "Lava swamp", "Heavenly countryside (city of gold)"]

const SEA_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 deep = vec3(0.04, 0.18, 0.3);
uniform vec3 shallow = vec3(0.12, 0.45, 0.5);
uniform float shore = 60.0;
uniform float hole = 0.0;
varying vec3 wp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.15 + TIME * 0.8) * 0.12 + sin(wp.z * 0.21 + TIME * 0.6) * 0.1;
}
void fragment() {
	if (hole > 0.0 && max(abs(wp.x), abs(wp.z)) < hole) { discard; }   // (the map has its own land and water)
	float d = length(wp.xz) - shore;
	float near = clamp(1.0 - d / 40.0, 0.0, 1.0);
	vec2 q = wp.xz * 0.35 + vec2(TIME * 0.3, TIME * 0.2);
	float ripple = n2(q) * 0.6 + n2(q * 2.7 - TIME * 0.4) * 0.4;
	vec3 c = mix(deep, shallow, near * near) * (0.9 + 0.2 * ripple);
	// foam where the waves come in on the beach, and flecks of white further out
	float foam = smoothstep(0.55, 0.85, n2(wp.xz * 0.6 + TIME * 0.5)) * smoothstep(8.0, 0.0, abs(d - 2.0 - sin(TIME * 0.7) * 1.5));
	foam += smoothstep(0.86, 0.95, n2(wp.xz * 0.25 - TIME * 0.2)) * 0.25;
	c = mix(c, vec3(0.92, 0.95, 0.95), clamp(foam, 0.0, 1.0));
	ALBEDO = c;
	NORMAL_MAP = normalize(vec3(n2(q * 3.0) - 0.5, n2(q * 3.0 + 7.0) - 0.5, 2.0)) * 0.5 + 0.5;
	ROUGHNESS = 0.06 + foam * 0.6;
	SPECULAR = 0.8;
}
"""

# City towers: a grid of windows on every face, some lit; lit ones glow more as it gets dark (the sky's fog
# softens them by day).
const TOWER_SHADER := """
shader_type spatial;
uniform vec3 wall = vec3(0.55, 0.58, 0.65);
uniform float seed = 0.0;
// (Sara, Nov 28: "give more variety to the skyscrapers") how its windows are set out: 0 punched windows, 1 a glass
// curtain wall with thin mullions, 2 windows in pairs, 3 tall narrow windows between piers
// (Ted, Dec 1: "the longer 'horizontal windows' on the skyscrapers look weird and abnormal". Style 2 was ribbons
// right round each floor, lit in pieces two bays long; curtain-wall panes ran together when neighbours were lit;
// and every window was measured along the world's x or z, so on a tower turned 45 degrees it came out 1.4 times
// too wide. Windows are measured along the tower's own faces now, a whole number of bays to each, every one of
// them a window's size and shape.)
uniform int style = 0;
uniform vec2 pitch = vec2(2.6, 3.4);          // a window bay: width and storey height
uniform vec3 glass = vec3(0.16, 0.2, 0.27);
varying vec3 wp;
varying vec3 wn;
varying vec2 face;   // along this face from its left corner, and how wide it is (m)
varying float fid;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float wx = length(MODEL_MATRIX[0].xyz);
	float wz = length(MODEL_MATRIX[2].xyz);
	face = abs(NORMAL.x) > 0.5 ? vec2((VERTEX.z + 0.5) * wz, wz) : vec2((VERTEX.x + 0.5) * wx, wx);
	fid = dot(NORMAL, vec3(3.0, 0.0, 7.0));
}
void fragment() {
	vec3 c = wall;
	vec3 e = vec3(0.0);
	if (abs(wn.y) < 0.5) {
		float margin = 0.5;   // (plain wall at each corner)
		float bays = max(1.0, round((face.y - 2.0 * margin) / pitch.x));
		float bu = (face.x - margin) / (face.y - 2.0 * margin);
		vec2 cell = vec2(bu * bays, wp.y / pitch.y);
		vec2 id = floor(cell) + vec2(floor(fid + 0.5) * 41.0, 0.0);
		vec2 f = fract(cell);
		float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.25, f.y) * step(f.y, 0.85);
		if (style == 1) { win = step(0.07, f.x) * step(f.x, 0.93) * step(0.26, f.y) * step(f.y, 0.96); }
		else if (style == 2) { win = (step(0.09, f.x) * step(f.x, 0.45) + step(0.55, f.x) * step(f.x, 0.91)) * step(0.28, f.y) * step(f.y, 0.84); }
		else if (style == 3) { win = step(0.3, f.x) * step(f.x, 0.7) * step(0.08, f.y) * step(f.y, 0.94); }
		win *= step(1.0, wp.y) * step(0.0, bu) * step(bu, 1.0);
		float lit = step(0.62, h2(id + seed));
		c = mix(c, glass * (0.85 + 0.3 * h2(id * 0.37 + seed)), win);
		e = vec3(1.0, 0.82, 0.5) * win * lit * (0.6 + 0.6 * h2(id * 1.7 + seed));
		// a band every few floors
		c *= 1.0 - 0.15 * step(0.92, fract(wp.y / 13.6));
	} else {
		c *= 0.75;
	}
	ALBEDO = c;
	ROUGHNESS = style == 1 ? 0.25 : 0.55;
	EMISSION = e * 0.9;
}
"""


# (Dec 2: a map with land under it has its own ground: the flat apron and the sea leave the map's square alone,
# or they showed through wherever the hills dip below them. `hole` = how far from the middle they keep away.)
static var _hole := 0.0
static var _snowed := false   # the land lies under snow (map key "snowed", Dec 23: snowed_look.gd); only the mountains know how


# `ground`: the map's floor colour (the floating island's top carries the floor on out to its edge). `pieces`: what stands on the map (haven).
static func make(kind: String, half: float, seed_text: String, hole := 0.0, ground := Color(0.36, 0.52, 0.26), edge: RefCounted = null, snowed := false, pieces: Array = []) -> Node3D:
	_hole = hole
	_snowed = snowed
	var n := Node3D.new()
	n.name = "Backdrop"
	if not kind in KINDS or kind == "none":
		return n
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text + kind)
	match kind:
		"hills":
			_hills(n, half, rng)
		"ocean":
			_ocean(n, half, rng)
		"mountains":
			_mountains(n, half, rng)
		"city":
			_city(n, half, rng)
		"rainbow":
			_rainbow_valley(n, half, rng)
		"island":
			_island(n, half, rng, ground, edge if takes_edge(kind, _hole) and edge != null and edge.shaped() else null)
		"hellscape":   # (its own file: loaded only when a map uses it)
			load("res://scripts/hellscape.gd").build(n, half, rng, ground, _hole, load("res://scripts/backdrop.gd"))
		"battleground":   # (made for Ted's map Battleground, Dec 22; loaded only when a map uses it)
			load("res://scripts/battleground_scenery.gd").build(n, half, _hole, load("res://scripts/backdrop.gd"))
		"ash_day":
			load("res://scripts/ash_day.gd").build(n, half, rng, ground, _hole, load("res://scripts/backdrop.gd"), edge if takes_edge(kind, _hole) and edge != null and edge.shaped() else null)
		"lava_swamp":   # (Dec 22; its own file too)
			load("res://scripts/lava_swamp.gd").build(n, half, rng, ground, _hole, load("res://scripts/backdrop.gd"))
		"haven":   # (made for one shared map, a heavenly town, Dec 26)
			load("res://scripts/haven_scenery.gd").build(n, half, _hole, load("res://scripts/backdrop.gd"), pieces)   # (its roads go on from the map's own)
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


# Does this scenery follow the edge of a map that isn't square (map_edge.gd)? Then it draws the map's bare floor too, cut to
# that shape, and what lies round it. The rest start at the map's square, with its floor plain up to there. On land
# (`hole`) none does: the land is square, and hides whatever would lie beside the outline.
static func takes_edge(kind: String, hole: float) -> bool:
	return kind in ["ash_day", "island"] and hole <= 0.0


static func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _vmat(kind := "ground") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	Surfaces.apply(m, kind)
	m.roughness = 0.95
	m.metallic = 0.0
	m.uv1_scale *= 0.12   # (big ground: the detail texture spread wider)
	return m


static func _around(half: float, rng: RandomNumberGenerator, near: float, far: float) -> Vector3:
	var a := rng.randf_range(0.0, TAU)
	var d := half * 1.42 + rng.randf_range(near, far)
	return Vector3(cos(a) * d, 0.0, sin(a) * d)


static func _noise(seed: int, freq: float, kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH, octaves := 4) -> FastNoiseLite:
	var f := FastNoiseLite.new()
	f.seed = seed
	f.frequency = freq
	f.noise_type = kind
	f.fractal_octaves = octaves
	return f


# A ring of ground from just past the map's corners out to `outer`: height(x, z) and colour(x, z, height, slope)
# decide its shape and look. Returns the mesh's node.
static func _terrain(n: Node3D, half: float, outer: float, height: Callable, colour: Callable, kind := "ground", to_floor := false) -> MeshInstance3D:
	var inner := half * 1.42 + 2.0
	var around := 120 if _low() else 180
	var radial := 32 if _low() else 46
	var pts := []
	if to_floor:
		pts = _up_to_the_floor(half, inner, around, height)
	for i in radial + 1:
		var t := float(i) / radial
		var r := inner + (outer - inner) * pow(t, 1.7)   # (closer rings near the map, where you look most)
		var row := []
		for j in around:
			var a := TAU * j / around
			var x := cos(a) * r
			var z := sin(a) * r
			row.append(Vector3(x, height.call(x, z), z))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		for j in around:
			var j1 := (j + 1) % around
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j1]
			var d: Vector3 = pts[i][j1]
			for tri in [[a, b, c], [a, c, d]]:
				var p0: Vector3 = tri[0]
				var p1: Vector3 = tri[1]
				var p2: Vector3 = tri[2]
				var nrm := (p1 - p0).cross(p2 - p0).normalized()
				if nrm.y < 0.0:
					nrm = -nrm
					var tmp := p1
					p1 = p2
					p2 = tmp
				# (wound so it faces up)
				for p in [p0, p2, p1]:
					var pv: Vector3 = p
					st.set_color(colour.call(pv.x, pv.z, pv.y, 1.0 - nrm.y))
					st.add_vertex(pv)
	st.generate_normals()
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _vmat(kind)
	n.add_child(mi)
	if to_floor:
		return mi
	# the flat ground between the walls and the ring (round the map's square, not under it, when it has land)
	var big := inner * 2.0 + 4.0
	var amat := _mat(colour.call(inner, 0.0, 0.0, 0.0))
	var strips := [[Vector2(big, big), Vector2.ZERO]]
	if _hole > 0.0:
		var side := (big - _hole * 2.0) * 0.5
		var mid := _hole + side * 0.5
		strips = [[Vector2(big, side), Vector2(0, mid)], [Vector2(big, side), Vector2(0, -mid)],
				[Vector2(side, _hole * 2.0), Vector2(mid, 0)], [Vector2(side, _hole * 2.0), Vector2(-mid, 0)]]
	for s in strips:
		var apron := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = s[0]
		apron.mesh = pm
		apron.material_override = amat
		apron.position = Vector3(s[1].x, -0.05, s[1].y)
		n.add_child(apron)
	return mi


# The rows of points that bring the ring's ground in to the map's floor, just under its edge (Jan 1 2027, Sara: "a flat sheet of sand cutting through the
# mound"). The flat square below is for ground that is level where the ring begins. A beach isn't: the square cut through it and its corners lay on the sea.
static func _up_to_the_floor(half: float, inner: float, around: int, height: Callable) -> Array:
	var side := _hole if _hole > 0.0 else half + 0.5   # (the floor reaches half + 1; land of the map's own ends at _hole)
	var rows := []
	for k: float in ([0.0, 0.25, 0.5, 0.75] if _hole > 0.0 else [-1.0, 0.0, 0.25, 0.5, 0.75]):   # (-1: the middle, under the floor)
		var row := []
		for j in around:
			var way := Vector2.from_angle(TAU * j / around)
			var r := minf(side / maxf(absf(way.x), absf(way.y)), inner - 0.2)
			var p := way * (lerpf(r, inner, k) if k >= 0.0 else 0.5)
			row.append(Vector3(p.x, lerpf(-0.05, height.call(p.x, p.y), smoothstep(0.0, 1.0, maxf(k, 0.0))), p.y))
		rows.append(row)
	return rows


# Rises from nothing at the inner edge of the ring (so the walls and the map's corners stay clear).
static func _ramp(x: float, z: float, half: float, over: float) -> float:
	return smoothstep(half * 1.42 + 2.0, half * 1.42 + 2.0 + over, Vector2(x, z).length())


# ---------------------------------------------------------------- trees

static var _tree_meshes := {}


# A low-poly tree for the distance: a trunk and a few lumpy blobs of leaves (round), or a stack of drooping
# cones (pine). Vertex colours, shaded a little darker underneath; instances tint it.
static func _tree_mesh(pine: bool) -> ArrayMesh:
	var low := _low()
	var key := ("pine" if pine else "round") + ("_low" if low else "")
	if _tree_meshes.has(key):
		return _tree_meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := Color(0.32, 0.22, 0.14)
	_cone(st, Vector3.ZERO, 0.22, 0.12, 1.6 if not pine else 1.2, 4 if low else 6, trunk, trunk)
	if pine:
		for k in 4:
			var y := 0.9 + k * 1.05
			var r := 1.5 - k * 0.32
			_cone(st, Vector3(0, y, 0), r, 0.0, 1.7, 6 if low else 9, Color(0.1, 0.26, 0.14), Color(0.18, 0.38, 0.2))
	else:
		for b in [[Vector3(0, 2.6, 0), 1.5], [Vector3(0.7, 2.2, 0.3), 1.0], [Vector3(-0.6, 2.3, -0.4), 1.05], [Vector3(0.1, 3.3, -0.2), 1.0]]:
			_blob(st, b[0], b[1], Color(0.16, 0.34, 0.12), Color(0.3, 0.5, 0.2), 3 if low else 5, 6 if low else 8)
	st.generate_normals()
	_tree_meshes[key] = st.commit()
	return _tree_meshes[key]


static func _cone(st: SurfaceTool, base: Vector3, r0: float, r1: float, h: float, sides: int, c0: Color, c1: Color) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var b0 := base + Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var b1 := base + Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var t0 := base + Vector3(cos(a0) * r1, h, sin(a0) * r1)
		var t1 := base + Vector3(cos(a1) * r1, h, sin(a1) * r1)
		for tri in [[b0, t0, t1, c0, c1, c1], [b0, t1, b1, c0, c1, c0]]:
			st.set_color(tri[3])
			st.add_vertex(tri[0])
			st.set_color(tri[5])
			st.add_vertex(tri[2])
			st.set_color(tri[4])
			st.add_vertex(tri[1])
		if r0 > 0.3:   # (the underside of a pine's skirt)
			st.set_color(c0.darkened(0.3))
			st.add_vertex(base)
			st.set_color(c0.darkened(0.3))
			st.add_vertex(b0)
			st.set_color(c0.darkened(0.3))
			st.add_vertex(b1)


static func _blob(st: SurfaceTool, c: Vector3, r: float, dark: Color, light: Color, rings := 5, sides := 8) -> void:
	var pts := []
	for i in rings + 1:
		var t := -PI * 0.5 + PI * i / rings
		var row := []
		for j in sides:
			var a := TAU * j / sides + i * 0.4
			var w := 1.0 + 0.15 * sin(a * 3.0 + i)
			row.append(c + Vector3(cos(t) * cos(a) * w, sin(t) * 0.85, cos(t) * sin(a) * w) * r)
		pts.append(row)
	for i in rings:
		for j in sides:
			var j1 := (j + 1) % sides
			var q := [pts[i][j], pts[i + 1][j], pts[i + 1][j1], pts[i][j1]]
			var col0 := dark.lerp(light, float(i) / rings)
			var col1 := dark.lerp(light, float(i + 1) / rings)
			for tri in [[q[0], col0, q[2], col1, q[1], col1], [q[0], col0, q[3], col0, q[2], col1]]:
				st.set_color(tri[1])
				st.add_vertex(tri[0])
				st.set_color(tri[3])
				st.add_vertex(tri[2])
				st.set_color(tri[5])
				st.add_vertex(tri[4])


static func _forest(n: Node3D, spots: Array, pine: bool, tints: Array) -> void:
	if spots.is_empty():
		return
	var step := 2 if _low() else 1   # (Low: every other tree; the tints still go by the tree's own place in the list)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tree_mesh(pine)
	mm.instance_count = (spots.size() + step - 1) / step
	var put_in := MultiFill.of(mm)
	for i in range(0, spots.size(), step):
		var s: Array = spots[i]
		put_in.set_instance_transform(i / step, Transform3D(Basis(Vector3.UP, s[2]).scaled(Vector3.ONE * float(s[1])), s[0]))
		put_in.set_instance_color(i / step, tints[i % tints.size()])
	put_in.done()
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	mmi.material_override = m
	n.add_child(mmi)


# Trees in woods: clumps where the noise says so, on ground the height function says isn't too high or steep.
static func _woods(half: float, rng: RandomNumberGenerator, count: int, near: float, far: float, height: Callable,
		where: FastNoiseLite, max_h := 999.0) -> Array:
	var out := []
	var tries := 0
	while out.size() < count and tries < count * 12:
		tries += 1
		var at := _around(half, rng, near, far)
		if where.get_noise_2d(at.x, at.z) < 0.05:
			continue
		var y: float = height.call(at.x, at.z)
		if y > max_h:
			continue
		out.append([Vector3(at.x, y - 0.2, at.z), rng.randf_range(1.0, 2.2), rng.randf() * TAU])
	return out


# ---------------------------------------------------------------- hills: farmland and woods

static func _hills(n: Node3D, half: float, rng: RandomNumberGenerator) -> void:
	var s := rng.randi()
	var lump := _noise(s, 0.006, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4)
	var fields := _noise(s + 1, 0.022, FastNoiseLite.TYPE_CELLULAR, 1)
	fields.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	var hedges := _noise(s + 1, 0.022, FastNoiseLite.TYPE_CELLULAR, 1)
	hedges.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var detail := _noise(s + 2, 0.08, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var height := func(x: float, z: float) -> float:
		return (lump.get_noise_2d(x, z) * 0.5 + 0.5) * 38.0 * _ramp(x, z, half, 70.0) + detail.get_noise_2d(x, z) * 1.2 * _ramp(x, z, half, 10.0)
	var crops := [Color(0.38, 0.56, 0.24), Color(0.46, 0.62, 0.28), Color(0.72, 0.66, 0.34), Color(0.5, 0.4, 0.26), Color(0.32, 0.5, 0.22), Color(0.6, 0.6, 0.3)]
	var colour := func(x: float, z: float, h: float, slope: float) -> Color:
		var v := fields.get_noise_2d(x, z) * 0.5 + 0.5
		var c: Color = crops[int(v * crops.size()) % crops.size()]
		c = c.lerp(Color(0.36, 0.52, 0.24), smoothstep(0.25, 0.5, slope))   # steep: rough grass
		c = c.darkened(0.08 * detail.get_noise_2d(x * 3.0, z * 3.0))
		var edge := hedges.get_noise_2d(x, z)
		if edge > -0.04 and Vector2(x, z).length() > half * 1.5:
			c = Color(0.16, 0.3, 0.12)   # hedgerows between the fields
		return c
	_terrain(n, half, 520.0, height, colour)
	var where := _noise(s + 3, 0.012)
	_forest(n, _woods(half, rng, 900, 10.0, 260.0, height, where), false,
			[Color(1, 1, 1), Color(0.85, 0.95, 0.8), Color(1.1, 1.05, 0.9), Color(0.9, 1.0, 0.85)])
	# a farmhouse or two and a church spire on the hills
	_houses(n, half, rng, height, 10, 40.0, 200.0)


# Little houses (walls, a pitched roof, a chimney), sat on the ground.
# Returns where they stand: [[centre, radius], ...] (so nothing else is planted on top of them).
# (Sara, Nov 28: houses stood inside one another and trees grew through them; and "add a limited amount windows
# and doors": a door and two windows on the front, two windows at the back, one in each gable end.)
static func _houses(n: Node3D, half: float, rng: RandomNumberGenerator, height: Callable, count: int, near: float, far: float, roads := false) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walls := [Color(0.92, 0.88, 0.78), Color(0.85, 0.75, 0.6), Color(0.78, 0.5, 0.4), Color(0.9, 0.9, 0.88)]
	var roofs := [Color(0.55, 0.22, 0.16), Color(0.3, 0.3, 0.34), Color(0.45, 0.3, 0.2)]
	var doors := [Color(0.45, 0.2, 0.14), Color(0.2, 0.3, 0.45), Color(0.25, 0.4, 0.28), Color(0.3, 0.22, 0.16)]
	var placed := []
	var tries := 0
	while placed.size() < count and tries < count * 8:
		tries += 1
		var at := _around(half, rng, near, far)
		if roads:   # (along the four roads in)
			var axis := rng.randi() % 4
			var d := half * 1.42 + rng.randf_range(near, far)
			var off := rng.randf_range(9.0, 16.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			at = Vector3(cos(axis * PI * 0.5) * d - sin(axis * PI * 0.5) * off, 0, sin(axis * PI * 0.5) * d + cos(axis * PI * 0.5) * off)
		var y: float = height.call(at.x, at.z)
		var w := rng.randf_range(6.0, 9.0)
		var dpt := rng.randf_range(5.0, 7.0)
		var clear := true
		for other in placed:
			if Vector2(at.x - (other[0] as Vector3).x, at.z - (other[0] as Vector3).z).length() < float(other[1]) + w * 0.62 + 4.0:
				clear = false
				break
		if not clear:
			continue
		placed.append([Vector3(at.x, y, at.z), w * 0.62])
		var hh := rng.randf_range(3.0, 5.5)
		var bas := Basis(Vector3.UP, rng.randf() * TAU if not roads else atan2(at.x, at.z))
		var wc: Color = walls[rng.randi() % walls.size()]
		var rc: Color = roofs[rng.randi() % roofs.size()]
		var c := Vector3(at.x, y, at.z)
		var hw := bas.x * w * 0.5
		var hd := bas.z * dpt * 0.5
		var corners := [c - hw - hd, c + hw - hd, c + hw + hd, c - hw + hd]
		for i in 4:
			var a: Vector3 = corners[i]
			var b: Vector3 = corners[(i + 1) % 4]
			_quad_up(st, a - Vector3.UP, b - Vector3.UP, b + Vector3.UP * hh, a + Vector3.UP * hh, wc.darkened(0.08 * (i % 2)))
		var ridge := Vector3.UP * (hh + w * 0.35)
		var r0 := c - hw * 1.08 + ridge
		var r1 := c + hw * 1.08 + ridge
		for sd in [-1.0, 1.0]:
			var e: Vector3 = hd * 1.15 * sd
			_quad_up(st, c - hw * 1.08 + e + Vector3.UP * (hh - 0.3), c + hw * 1.08 + e + Vector3.UP * (hh - 0.3), r1, r0, rc.darkened(0.12 if sd > 0.0 else 0.0))
		for sx in [-1.0, 1.0]:   # the gable ends
			var g: Vector3 = hw * sx
			_tri_up(st, c + g - hd + Vector3.UP * hh, c + g + hd + Vector3.UP * hh, c + g + ridge, wc)
		# a door and windows: panes a hand's breadth proud of the wall, each in a pale frame
		var glass := Color(0.2, 0.27, 0.36)
		var frame := Color(0.95, 0.94, 0.9)
		var put := func(a: Vector3, b: Vector3, x0: float, x1: float, y0: float, y1: float, col: Color, lift: float) -> void:
			var dir := (b - a).normalized()
			var mid := (a + b) * 0.5
			var out := Vector3(mid.x - c.x, 0, mid.z - c.z)
			out = (out - dir * out.dot(dir)).normalized() * lift
			var len := a.distance_to(b)
			var p0 := mid + dir * x0 + out
			var p1 := mid + dir * x1 + out
			_quad_up(st, p0 + Vector3.UP * y0, p1 + Vector3.UP * y0, p1 + Vector3.UP * y1, p0 + Vector3.UP * y1, col)
		var sill := minf(1.1, hh * 0.3)
		var head := minf(sill + 1.3, hh - 0.5)
		var window := func(a: Vector3, b: Vector3, x: float) -> void:
			put.call(a, b, x - 0.75, x + 0.75, sill - 0.12, head + 0.12, frame, 0.05)
			put.call(a, b, x - 0.6, x + 0.6, sill, head, glass, 0.09)
			put.call(a, b, x - 0.04, x + 0.04, sill, head, frame, 0.12)
		window.call(corners[2], corners[3], -w * 0.28)
		window.call(corners[2], corners[3], w * 0.28)
		put.call(corners[2], corners[3], -0.7, 0.7, 0.0, minf(2.3, hh - 0.4), frame, 0.05)
		put.call(corners[2], corners[3], -0.55, 0.55, 0.0, minf(2.15, hh - 0.5), doors[rng.randi() % doors.size()], 0.09)
		window.call(corners[0], corners[1], -w * 0.25)
		window.call(corners[0], corners[1], w * 0.25)
		window.call(corners[1], corners[2], 0.0)
		window.call(corners[3], corners[0], 0.0)
		# a chimney
		var ch := c + hw * 0.5 + Vector3.UP * (hh + w * 0.2)
		_quad_up(st, ch - bas.x * 0.4 - bas.z * 0.4, ch + bas.x * 0.4 - bas.z * 0.4, ch + bas.x * 0.4 - bas.z * 0.4 + Vector3.UP * 2.0, ch - bas.x * 0.4 - bas.z * 0.4 + Vector3.UP * 2.0, Color(0.5, 0.35, 0.3))
		_quad_up(st, ch + bas.x * 0.4 + bas.z * 0.4, ch - bas.x * 0.4 + bas.z * 0.4, ch - bas.x * 0.4 + bas.z * 0.4 + Vector3.UP * 2.0, ch + bas.x * 0.4 + bas.z * 0.4 + Vector3.UP * 2.0, Color(0.5, 0.35, 0.3))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	mi.material_override = m
	n.add_child(mi)
	return placed


static func _quad_up(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for p in [a, c, b, a, d, c]:
		st.set_color(col)
		st.add_vertex(p)


static func _tri_up(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for p in [a, c, b]:
		st.set_color(col)
		st.add_vertex(p)


# ---------------------------------------------------------------- ocean: a beach, the sea, islands

static func _ocean(n: Node3D, half: float, rng: RandomNumberGenerator) -> void:
	var s := rng.randi()
	var shore := half * 1.42 + 22.0
	var bumps := _noise(s, 0.01)
	var isles := []
	for k in 6:
		var at := _around(half, rng, 110.0, 300.0)
		isles.append([Vector2(at.x, at.z), rng.randf_range(18.0, 40.0), rng.randf_range(8.0, 22.0)])
	var height := func(x: float, z: float) -> float:
		var d := Vector2(x, z).length()
		var dune: float = bumps.get_noise_2d(x, z) * 0.6
		if dune < 0.0:   # (shallow where the beach is still dry: deeper than the sea they were holes full of water, which the flat sheet hid)
			dune *= lerpf(0.33, 1.0, smoothstep(shore - 8.0, shore + 10.0, d))
		var h := -smoothstep(shore - 14.0, shore + 30.0, d) * 6.0 + dune   # the beach shelving away
		for il in isles:
			var r: float = il[1]
			var k := 1.0 - (Vector2(x, z) - (il[0] as Vector2)).length() / r
			if k > 0.0:
				h = maxf(h, -3.0 + (float(il[2]) + 3.0) * pow(k, 0.7) + bumps.get_noise_2d(x * 3.0, z * 3.0) * 2.0)
		return h
	var colour := func(x: float, z: float, h: float, slope: float) -> Color:
		var c := Color(0.86, 0.79, 0.6).lerp(Color(0.72, 0.64, 0.46), clampf(-h / 2.0, 0.0, 1.0))   # dry sand, wet sand
		if h > 1.2:
			c = Color(0.34, 0.5, 0.25).lerp(Color(0.45, 0.42, 0.38), smoothstep(0.3, 0.6, slope))     # island grass and rock
		c = c.darkened(0.06 * bumps.get_noise_2d(x * 4.0, z * 4.0))
		return c
	_terrain(n, half, 560.0, height, colour, "ground", true)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	pm.subdivide_width = 80
	pm.subdivide_depth = 80
	sea.mesh = pm
	var m := ShaderMaterial.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(SEA_SHADER)
	m.shader = sh
	m.set_shader_parameter("shore", shore)
	m.set_shader_parameter("hole", _hole)
	sea.material_override = m
	sea.position.y = -0.4
	n.add_child(sea)
	# trees on the islands, a lighthouse on one, and a few sailing boats
	var spots := []
	for il in isles:
		for k in int(float(il[1]) * 0.8):
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.0, float(il[1]) * 0.6)
			var p := (il[0] as Vector2) + Vector2(cos(a), sin(a)) * r
			var y: float = height.call(p.x, p.y)
			if y > 1.0:
				spots.append([Vector3(p.x, y - 0.2, p.y), rng.randf_range(1.2, 2.2), rng.randf() * TAU])
	_forest(n, spots, false, [Color(1, 1, 1), Color(0.9, 1.0, 0.85)])
	var first: Array = isles[0]
	var lp := first[0] as Vector2
	var ly: float = height.call(lp.x, lp.y)
	_lighthouse(n, Vector3(lp.x, ly - 0.5, lp.y))
	for k in 5:
		var at := _around(half, rng, 40.0, 180.0)
		if height.call(at.x, at.z) > -1.5:
			continue
		_boat(n, Vector3(at.x, -0.35, at.z), rng.randf() * TAU, rng)


static func _lighthouse(n: Node3D, at: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:   # red and white bands, tapering
		var y0 := k * 3.0
		var c := Color(0.85, 0.15, 0.12) if k % 2 == 0 else Color(0.95, 0.95, 0.92)
		_cone(st, at + Vector3(0, y0, 0), 3.0 - k * 0.3, 3.0 - (k + 1) * 0.3, 3.0, 14, c, c)
	_cone(st, at + Vector3(0, 18.0, 0), 1.6, 1.6, 2.2, 12, Color(0.95, 0.9, 0.6), Color(1.0, 0.95, 0.7))
	_cone(st, at + Vector3(0, 20.2, 0), 2.0, 0.0, 1.6, 12, Color(0.15, 0.15, 0.18), Color(0.2, 0.2, 0.22))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.7
	mi.material_override = m
	n.add_child(mi)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.9, 0.6)
	lamp.light_energy = 2.0
	lamp.omni_range = 30.0
	lamp.position = at + Vector3(0, 19.0, 0)
	n.add_child(lamp)


static func _boat(n: Node3D, at: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hull := Color(0.92, 0.92, 0.9) if rng.randf() < 0.5 else Color(0.25, 0.32, 0.5)
	var L := rng.randf_range(5.0, 8.0)
	var W := L * 0.32
	var deck := [Vector3(0, 0.6, L * 0.5), Vector3(W * 0.5, 0.6, L * 0.1), Vector3(W * 0.45, 0.6, -L * 0.5), Vector3(-W * 0.45, 0.6, -L * 0.5), Vector3(-W * 0.5, 0.6, L * 0.1)]
	var keel := [Vector3(0, -0.4, L * 0.45), Vector3(0, -0.5, -L * 0.45)]
	for i in 5:
		var a: Vector3 = deck[i]
		var b: Vector3 = deck[(i + 1) % 5]
		_tri_up(st, a, b, keel[0] if i < 2 or i == 4 else keel[1], hull)
	_tri_up(st, deck[0], deck[2], deck[3], Color(0.6, 0.45, 0.3))
	_tri_up(st, deck[0], deck[1], deck[2], Color(0.6, 0.45, 0.3))
	_tri_up(st, deck[0], deck[3], deck[4], Color(0.6, 0.45, 0.3))
	var mast := Vector3(0, 0.6, L * 0.05)
	_tri_up(st, mast, mast + Vector3(0, L * 1.1, 0), mast + Vector3(0, 0.3, -L * 0.45), Color(0.97, 0.96, 0.92))
	_tri_up(st, mast + Vector3(0, L * 0.9, 0.02), mast + Vector3(0, 0.3, L * 0.4), mast + Vector3(0, 0.25, 0.02), Color(0.95, 0.93, 0.88))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = at
	mi.rotation.y = yaw
	n.add_child(mi)


# ---------------------------------------------------------------- mountains: foothills, forests, snowy peaks

static func _mountains(n: Node3D, half: float, rng: RandomNumberGenerator) -> void:
	var s := rng.randi()
	var ridge := _noise(s, 0.007, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 5)
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var hills := _noise(s + 1, 0.012)
	var detail := _noise(s + 2, 0.06)
	var height := func(x: float, z: float) -> float:
		var d := Vector2(x, z).length() - half * 1.42
		var peaks := (ridge.get_noise_2d(x, z) * 0.5 + 0.5)
		var h := pow(peaks, 1.6) * 210.0 * smoothstep(60.0, 260.0, d)
		h += (hills.get_noise_2d(x, z) * 0.5 + 0.5) * 22.0 * _ramp(x, z, half, 50.0)
		return h + detail.get_noise_2d(x, z) * 2.0 * _ramp(x, z, half, 10.0)
	var white := _snowed
	var colour := func(x: float, z: float, h: float, slope: float) -> Color:
		var c := Color(0.36, 0.5, 0.27).lerp(Color(0.3, 0.42, 0.24), detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5)
		var rock := Color(0.44, 0.42, 0.45).lerp(Color(0.52, 0.47, 0.42), detail.get_noise_2d(x, z) * 0.5 + 0.5)
		c = c.lerp(rock, smoothstep(0.25, 0.45, slope) * smoothstep(20.0, 60.0, h) + smoothstep(55.0, 95.0, h))
		var snow := smoothstep(95.0, 125.0, h + detail.get_noise_2d(x * 2.0, z * 2.0) * 20.0) * (1.0 - smoothstep(0.45, 0.7, slope))
		if white:
			return load("res://scripts/snowed_look.gd").land(c, h, slope, detail.get_noise_2d(x * 2.0, z * 2.0))
		return c.lerp(Color(0.95, 0.96, 1.0), snow)
	_terrain(n, half, 620.0, height, colour)
	var where := _noise(s + 3, 0.01)
	_forest(n, _woods(half, rng, 1400, 8.0, 330.0, height, where, 70.0), true,
			load("res://scripts/snowed_look.gd").WOODS if white else [Color(1, 1, 1), Color(0.85, 0.95, 0.9), Color(0.95, 1.05, 0.95)])


# ---------------------------------------------------------------- city: roads in, suburbs, towers

static func _city(n: Node3D, half: float, rng: RandomNumberGenerator) -> void:
	var s := rng.randi()
	var detail := _noise(s, 0.03)
	var flat := func(x: float, z: float) -> float: return detail.get_noise_2d(x, z) * 0.3 * _ramp(x, z, half, 20.0)
	var colour := func(x: float, z: float, h: float, slope: float) -> Color:
		var c := Color(0.4, 0.52, 0.3).lerp(Color(0.34, 0.44, 0.27), detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5)
		var d := Vector2(x, z).length()
		return c.lerp(Color(0.45, 0.45, 0.46), smoothstep(half * 1.42 + 140.0, half * 1.42 + 170.0, d))   # paved downtown
	_terrain(n, half, 560.0, flat, colour)
	# roads leading off from each side of the map toward the city, with kerbs and dashes, and street lamps
	var asphalt := _mat(Color(0.2, 0.2, 0.22), 0.8)
	var kerb := _mat(Color(0.62, 0.62, 0.6), 0.9)
	var paint := _mat(Color(0.95, 0.85, 0.3), 0.6)
	for k in 4:
		var dir := Vector3(cos(k * PI / 2.0), 0, sin(k * PI / 2.0))
		var yaw := atan2(dir.x, dir.z)
		var road := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(8.0, 0.1, 240.0)
		road.mesh = rb
		road.material_override = asphalt
		road.position = dir * (half + 121.0) + Vector3.UP * 0.25
		road.rotation.y = yaw
		n.add_child(road)
		for sd in [-1.0, 1.0]:
			var kb := MeshInstance3D.new()
			var km := BoxMesh.new()
			km.size = Vector3(0.4, 0.3, 240.0)
			kb.mesh = km
			kb.material_override = kerb
			kb.position = road.position + Basis(Vector3.UP, yaw) * Vector3(sd * 4.2, 0.0, 0.0)
			kb.rotation.y = yaw
			n.add_child(kb)
		var dashes := MultiMesh.new()
		dashes.transform_format = MultiMesh.TRANSFORM_3D
		var dm := BoxMesh.new()
		dm.size = Vector3(0.22, 0.04, 2.4)
		dashes.mesh = dm
		dashes.instance_count = 55
		var put_in := MultiFill.of(dashes)
		for i in 55:
			put_in.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), dir * (half + 3.0 + i * 4.4) + Vector3(0, 0.32, 0)))
		put_in.done()
		var dmi := MultiMeshInstance3D.new()
		dmi.multimesh = dashes
		dmi.material_override = paint
		n.add_child(dmi)
	var homes := _houses(n, half, rng, flat, 46, 8.0, 120.0, true)
	var where := _noise(s + 5, 0.02)
	# trees: none in a house, none on a road
	var grown := []   # (and none inside another)
	var trees := _woods(half, rng, 260, 8.0, 130.0, flat, where).filter(func(spot) -> bool:
		var tp: Vector3 = spot[0]
		if minf(absf(tp.x), absf(tp.z)) < 7.0 and maxf(absf(tp.x), absf(tp.z)) > half:
			return false
		for home in homes:
			if Vector2(tp.x - (home[0] as Vector3).x, tp.z - (home[0] as Vector3).z).length() < float(home[1]) + 5.0:
				return false
		for other in grown:
			if (tp - (other as Vector3)).length() < 4.5:
				return false
		grown.append(tp)
		return true)
	_forest(n, trees, false, [Color(1, 1, 1), Color(0.9, 1.0, 0.85)])
	# the skyline: towers in a band, some stepped back as they rise, with rooftop clutter
	# (Sara, Nov 28: "give more variety to the skyscrapers", and none standing inside another. They used to be
	# five greys of the same punched-window box, some stepped. Now: stone, brick, concrete, steel and glass in
	# more colours; four ways of setting out the windows (the shader's `style`); slabs, slender towers and low
	# wide blocks; and tops that are flat, stepped like a ziggurat, pitched, pyramid-capped or spired.)
	var shades := [Vector3(0.55, 0.58, 0.65), Vector3(0.45, 0.48, 0.55), Vector3(0.66, 0.62, 0.58), Vector3(0.38, 0.4, 0.48), Vector3(0.7, 0.68, 0.62),
			Vector3(0.52, 0.3, 0.24), Vector3(0.78, 0.72, 0.6), Vector3(0.28, 0.31, 0.36), Vector3(0.84, 0.84, 0.82), Vector3(0.44, 0.36, 0.3)]
	var glasses := [Vector3(0.16, 0.2, 0.27), Vector3(0.2, 0.36, 0.48), Vector3(0.17, 0.36, 0.33), Vector3(0.38, 0.3, 0.2), Vector3(0.1, 0.12, 0.16)]
	var bm := BoxMesh.new()
	var pyramid := CylinderMesh.new()   # (four-sided: a square pyramid, its corners on the axes)
	pyramid.top_radius = 0.0
	pyramid.bottom_radius = 0.7071
	pyramid.height = 1.0
	pyramid.radial_segments = 4
	pyramid.rings = 1
	var gable := PrismMesh.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(TOWER_SHADER)
	var roof := _mat(Color(0.3, 0.3, 0.32), 0.8)
	var stood := []   # [where, radius]
	for i in 170:
		var at := _around(half, rng, 150.0, 260.0)
		var ang := fposmod(atan2(at.z, at.x), PI / 2.0)
		if ang < 0.07 or ang > PI / 2.0 - 0.07:
			continue   # (leave the roads clear)
		var build := rng.randf()   # which sort: a slender tower, a low wide block, or the usual
		var w := rng.randf_range(10.0, 22.0)
		var h := rng.randf_range(25.0, 70.0) * (1.6 if rng.randf() < 0.18 else 1.0)
		if build < 0.14:
			w = rng.randf_range(9.0, 12.0)
			h = rng.randf_range(85.0, 125.0)
		elif build < 0.3:
			w = rng.randf_range(24.0, 34.0)
			h = rng.randf_range(12.0, 22.0)
		var dpt := w * rng.randf_range(0.7, 1.3)
		var clear := true
		for other in stood:
			if (at - (other[0] as Vector3)).length() < float(other[1]) + maxf(w, dpt) * 0.62 + 2.0:
				clear = false
				break
		if not clear:
			continue
		stood.append([at, maxf(w, dpt) * 0.62])
		var m := ShaderMaterial.new()
		m.shader = sh
		var style := rng.randi() % 4
		m.set_shader_parameter("wall", shades[rng.randi() % shades.size()])
		m.set_shader_parameter("seed", float(i) * 3.7)
		m.set_shader_parameter("style", style)
		m.set_shader_parameter("pitch", Vector2(rng.randf_range(2.2, 3.4) if style != 1 else rng.randf_range(1.4, 2.0), rng.randf_range(3.2, 4.0)))
		m.set_shader_parameter("glass", glasses[0] if style == 0 else glasses[rng.randi() % glasses.size()])
		var yaw := atan2(at.x, at.z)
		var crown := rng.randi() % 5   # 0 flat, 1 stepped (2 or 3 tiers), 2 a ziggurat, 3 pitched or pyramid, 4 a spire
		var tiers := 1
		if crown == 1:
			tiers = rng.randi_range(2, 3)
		elif crown == 2:
			tiers = 5
		var base := 0.0
		var top_k := 1.0
		for t in tiers:
			var th := h
			if tiers > 1:
				th = h * (0.6 if t == 0 else 0.4 / (tiers - 1))
			var k := 1.0 - (0.18 if tiers <= 3 else 0.13) * t
			top_k = k
			var mi := MeshInstance3D.new()
			mi.mesh = bm
			mi.material_override = m
			mi.position = at + Vector3(0, base + th / 2.0, 0)
			mi.scale = Vector3(w * k, th, dpt * k)
			mi.rotation.y = yaw
			n.add_child(mi)
			base += th
		if crown == 3:
			var cap := MeshInstance3D.new()
			var cap_h := minf(w, dpt) * rng.randf_range(0.35, 0.8)
			if absf(w - dpt) < w * 0.12:   # square enough for a pyramid
				cap.mesh = pyramid
				cap.scale = Vector3(minf(w, dpt) * top_k, cap_h, minf(w, dpt) * top_k)
				cap.rotation.y = yaw + PI * 0.25
			else:
				cap.mesh = gable
				cap.scale = Vector3(w * top_k, cap_h * 0.7, dpt * top_k)
				cap.rotation.y = yaw
				cap_h *= 0.7
			cap.material_override = _mat(Color(0.25, 0.33, 0.3) if rng.randf() < 0.5 else Color(0.36, 0.24, 0.2), 0.6)
			cap.position = at + Vector3.UP * (base + cap_h * 0.5)
			n.add_child(cap)
			continue
		if crown == 4:
			var spire := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.0
			sm.bottom_radius = minf(w, dpt) * top_k * 0.28
			sm.height = h * rng.randf_range(0.25, 0.45)
			sm.radial_segments = 6
			sm.rings = 1
			spire.mesh = sm
			spire.material_override = roof
			spire.position = at + Vector3.UP * (base + sm.height * 0.5)
			n.add_child(spire)
			continue
		w *= top_k
		dpt *= top_k
		# rooftop: a water tank, an aerial, a plant room
		var top := at + Vector3.UP * base
		var b := Basis(Vector3.UP, yaw)
		var box := MeshInstance3D.new()
		box.mesh = bm
		box.material_override = roof
		box.position = top + b * Vector3(w * 0.15, 1.5, -dpt * 0.15)
		box.scale = Vector3(w * 0.3, 3.0, dpt * 0.25)
		box.rotation.y = yaw
		n.add_child(box)
		if rng.randf() < 0.45:
			var tank := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 1.6
			tm.bottom_radius = 1.6
			tm.height = 3.0
			tm.radial_segments = 10
			tank.mesh = tm
			tank.material_override = _mat(Color(0.45, 0.32, 0.22))
			tank.position = top + b * Vector3(-w * 0.2, 2.5, dpt * 0.15)
			n.add_child(tank)
		if rng.randf() < 0.5:
			var aer := MeshInstance3D.new()
			var am := CylinderMesh.new()
			am.top_radius = 0.1
			am.bottom_radius = 0.2
			am.height = rng.randf_range(6.0, 14.0)
			am.radial_segments = 5
			aer.mesh = am
			aer.material_override = roof
			aer.position = top + Vector3.UP * am.height * 0.5
			n.add_child(aer)


# ---------------------------------------------------------------- rainbow valley

# (Ted, Dec 2: "some kind of rainbow background or something with a nice rainbow in it... gentle, not a cartoon
# stripe"; built Dec 8.) Green hills opening into a valley, a lake at its far end under a tall waterfall, and the
# rainbow over it: the sky draws the bow (graphics.gd: Graphics.scenery_rainbow, by day), always opposite the sun,
# so the valley is laid out toward that side. ANTI_SUN is the sun's heading in graphics.gd (yaw 30 degrees) turned
# round: keep the two together.
const ANTI_SUN := Vector2(-0.5, -0.866)
const VALLEY_LAKE := 285.0    # how far out the lake's middle is, along the valley
const VALLEY_CLIFF := 338.0   # ...and the cliff the waterfall comes down


static func _rainbow_valley(n: Node3D, half: float, rng: RandomNumberGenerator) -> void:
	var s := rng.randi()
	var lump := _noise(s, 0.006, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4)
	var detail := _noise(s + 2, 0.08, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var bloom := _noise(s + 5, 0.35, FastNoiseLite.TYPE_CELLULAR, 1)
	bloom.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	var a := ANTI_SUN
	var side := Vector2(-a.y, a.x)
	var lake := func(x: float, z: float) -> float:   # 1 in the lake, 0 outside it
		var v := Vector2(x, z)
		var al := v.dot(a) - VALLEY_LAKE
		var ac := v.dot(side)
		return 1.0 - smoothstep(0.75, 1.0, sqrt(pow(al / 40.0, 2.0) + pow(ac / 58.0, 2.0)))
	var height := func(x: float, z: float) -> float:
		var v := Vector2(x, z)
		var al := v.dot(a)
		var ac := v.dot(side)
		var hills := (lump.get_noise_2d(x, z) * 0.5 + 0.5) * 44.0 * _ramp(x, z, half, 70.0) + detail.get_noise_2d(x, z) * 1.2 * _ramp(x, z, half, 10.0)
		var valley := exp(-pow(ac / (42.0 + 0.32 * maxf(al, 0.0)), 2.0)) * smoothstep(half * 1.3, half * 1.3 + 70.0, al)
		var h := hills * (1.0 - 0.88 * valley) + 6.0 * valley * _ramp(x, z, half, 40.0)
		# the cliff across the valley's end, and the high ground behind it
		h += 92.0 * smoothstep(VALLEY_CLIFF - 14.0, VALLEY_CLIFF + 2.0, al) * (0.75 + 0.25 * detail.get_noise_2d(x * 0.3, z * 0.3))
		var l: float = lake.call(x, z)
		return lerpf(h, 0.2, l)
	var colour := func(x: float, z: float, h: float, slope: float) -> Color:
		var c := Color(0.34, 0.56, 0.22).lerp(Color(0.42, 0.62, 0.26), detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5)
		# wildflowers in drifts on the gentle slopes
		var f := bloom.get_noise_2d(x, z) * 0.5 + 0.5
		var drift := smoothstep(0.1, 0.5, detail.get_noise_2d(x * 0.4 + 30.0, z * 0.4)) * (1.0 - smoothstep(0.15, 0.35, slope))
		if drift > 0.3 and f > 0.55:
			var petals := [Color(0.98, 0.86, 0.3), Color(0.97, 0.95, 0.92), Color(0.94, 0.6, 0.72), Color(0.7, 0.58, 0.9)]
			c = c.lerp(petals[int(f * 37.0) % petals.size()], 0.55 * drift)
		var rock := Color(0.5, 0.48, 0.45).lerp(Color(0.6, 0.56, 0.5), detail.get_noise_2d(x, z) * 0.5 + 0.5)
		c = c.lerp(rock, smoothstep(0.35, 0.6, slope))
		var l: float = lake.call(x, z)
		c = c.lerp(Color(0.72, 0.66, 0.5), smoothstep(0.02, 0.25, l) * (1.0 - smoothstep(0.6, 0.9, l)))   # a pale shore
		return c
	_terrain(n, half, 560.0, height, colour)
	# the lake
	var water := MeshInstance3D.new()
	water.name = "ValleyLake"
	var pm := PlaneMesh.new()
	pm.size = Vector2(124.0, 88.0)
	water.mesh = pm
	var wm := ShaderMaterial.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(SEA_SHADER)
	wm.shader = sh
	wm.set_shader_parameter("shore", 1.0e6)
	wm.set_shader_parameter("deep", Vector3(0.05, 0.22, 0.3))
	wm.set_shader_parameter("shallow", Vector3(0.14, 0.42, 0.45))
	water.material_override = wm
	var mid := a * VALLEY_LAKE
	water.position = Vector3(mid.x, 1.1, mid.y)
	water.rotation.y = atan2(side.x, side.y)
	n.add_child(water)
	# the waterfall down the cliff into it (the Creative waterfall's own water, on a big ribbon)
	n.add_child(_valley_fall(height, a, side))
	# woods on the hillsides (not in the valley's floor or the lake)
	var where := _noise(s + 3, 0.012)
	var spots := _woods(half, rng, 1100, 10.0, 300.0, height, where)
	spots = spots.filter(func(sp): var v := Vector2(sp[0].x, sp[0].z); return absf(v.dot(side)) > 40.0 + 0.3 * maxf(v.dot(a), 0.0) or v.dot(a) < half * 1.3)
	_forest(n, spots, false, [Color(1, 1, 1), Color(0.85, 0.98, 0.8), Color(1.05, 1.05, 0.88), Color(0.9, 1.02, 0.85)])
	_houses(n, half, rng, height, 4, 60.0, 200.0)


static func _valley_fall(height: Callable, a: Vector2, side: Vector2) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 30
	var cols := 6
	var grid := []
	for i in rows + 1:
		var t := float(i) / rows
		var row := []
		for j in cols + 1:
			var u := float(j) / cols
			var ac := lerpf(-13.0 - 5.0 * t, 13.0 + 5.0 * t, u)
			# down the cliff face: from just behind its top edge to the lake, held a little off the rock
			var al := lerpf(VALLEY_CLIFF + 6.0, VALLEY_CLIFF - 16.0, pow(t, 0.7))
			var v := a * al + side * ac
			var y: float = maxf(height.call(v.x, v.y), 1.1) + 2.5 * (1.0 - t)
			row.append([Vector3(v.x, y, v.y) - Vector3(a.x, 0, a.y) * 2.0, Vector2(u, t)])
		grid.append(row)
	for i in rows:
		for j in cols:
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "ValleyFall"
	mi.mesh = st.commit()
	var m: ShaderMaterial = load("res://scripts/waterfall.gd")._water_mat(0, 1).duplicate()   # (its own: the waterfalls on the map were as slow as this one)
	m.set_shader_parameter("speed", 0.35)
	mi.material_override = m
	return mi


# ---------------------------------------------------------------- floating island (Heaven's Gate)

# (Ted's wife, Dec 15: "add a land/scenery like this example floating island? The only playable/buildable space would
# be the surface of the island (which is flat). Maybe this could be the Heaven's Gate scenery? It's nice to have the
# farmland details drawn in that appear to be WAY below the floating island." Her picture was reference only.)
# The map's floor is the flat top of an island in the sky. Its top runs on past the walls (in the floor's own colour
# and ground texture) to a ragged edge a few metres out, then a soil lip, a cliff of layered rock and a craggy underside
# tapering to a point, hanging into a bank of cumulus. Far below: a patchwork of fields, hedges, roads, rivers and
# woods (one flat sheet, all drawn in its shader, its fields a fifth of real size so they read as a kilometre down),
# hazed in the fog's colour (`Haze`), with mountains round the horizon and big clouds drifting at the island's height.
# The outline: a square with rounded corners round the walls' outer faces (half + 1.5) grown by 1.6 to ~8 m (noise
# round the rim, so every edge is a little different), so the map sits on the island and the cliff is just past the
# walls wherever you stand: close enough that from the wall you look over it and down (from further in the edge hides
# what's below: the fields are for whoever goes to the edge, climbs or flies). Nothing here collides: the walls are what stop you, as on every map (main.gd), and
# anyone who gets out anyway falls through all of it and is put back at their start (main.lost_at, _rescue_lost_player).
const ISLAND_DROP := 170.0     # m from the island's top down to the farmland (a first guess, like every number here)
const ISLAND_MIN_RIM := 1.6    # the edge is never closer than this past the walls' outer faces (m)
const HAZE_FARM := 0.25        # the far things' haze, as a share of the map's fog density (first guesses)
const HAZE_HILLS := 0.3
const HAZE_CLOUDS := 0.45

# The far things (farmland, mountains, far clouds) take a lighter haze of their own instead of the map's fog: at the
# map's own density (tuned for a map ~60 m across) everything 170 m down was 80-90% fog. Same colour as the map's fog,
# kept in step by `Haze` (time of day, weather, the day/night cycle); `haze_k` is how much of the fog's density.
const HAZE_CODE := """
uniform vec3 haze : source_color = vec3(0.85, 0.62, 0.62);
uniform float haze_density = 0.0016;
"""
const HAZE_FOG := """
	FOG = vec4(haze, 1.0 - exp(-haze_density * length(VERTEX)));
"""

const PUFF_SHADER := """
shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled, shadows_disabled, ambient_light_disabled, alpha_to_coverage_and_one;
// One cumulus billow on one square (two triangles) that always faces the eye (the eye itself, not the way the camera looks: its
// flat base was cut away or grew back as you tilted your view, Dec 24): its lumpy round shape, its depth (so
// billows sink into each other like real ones) and its light are all worked out here, so there are no facets to see.
// The lumps are noise over the billow's own directions in the world, so they stay put as the camera moves round. The
// bottom is cut flat in the world (a cumulus's base) unless you're under it. The edge fades over a few hundredths of
// the radius (alpha to coverage: soft with MSAA, a clean cut without it).
// COLOR: the tint, and in alpha how open the billow is (1 out in the light, lower ones in the bank's own shade).
uniform vec3 fill = vec3(0.6, 0.63, 0.7);     // the shade's own light (linear): set by `Haze` from the fog's brightness
uniform float detail = 1.0;                  // 0 on Low: one octave, no lumps in the shading
uniform vec3 haze : source_color = vec3(0.85, 0.62, 0.62);
uniform float haze_density = 0.0;
varying vec3 cw;
varying float rad;
varying flat mat3 turn;                      // the square's own right, up and toward the eye, in the world
varying vec4 tint;
varying vec2 q;
varying float thin;
float hv(vec3 p) {   // (a whole-number hash: the same value at a lattice corner wherever it's asked from)
	uvec3 u = uvec3(ivec3(floor(p)) + 65536);
	uint h = u.x * 1597334677u ^ u.y * 3812015801u ^ u.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hv(i), hv(i + vec3(1, 0, 0)), f.x), mix(hv(i + vec3(0, 1, 0)), hv(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hv(i + vec3(0, 0, 1)), hv(i + vec3(1, 0, 1)), f.x), mix(hv(i + vec3(0, 1, 1)), hv(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float lumps(vec3 d) {   // 0..1 over the billow's directions: big lumps, smaller ones on them (cauliflower)
	float v = n3(d * 2.4 + cw * 0.173) * 0.6;
	if (detail > 0.5) {
		v += n3(d * 5.3 + cw * 0.291 + 11.0) * 0.3 + n3(d * 10.7 + 23.0) * 0.06;
	} else {
		v += 0.2;
	}
	return v;
}
void vertex() {
	cw = MODEL_MATRIX[3].xyz;
	rad = length(MODEL_MATRIX[0].xyz);
	tint = vec4(pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)), COLOR.a);
	q = VERTEX.xy * 2.0;
	vec3 to = CAMERA_POSITION_WORLD - cw;
	to = length(to) > 0.001 ? normalize(to) : vec3(0.0, 0.0, 1.0);
	vec3 right = cross(abs(to.y) > 0.999 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0), to);
	right = normalize(right);
	turn = mat3(right, cross(to, right), to);
	VERTEX = (VIEW_MATRIX * vec4(cw + turn * vec3(q * rad * 1.3, 0.0), 1.0)).xyz;   // (1.3: the lumps reach past the radius)
	NORMAL = normalize((VIEW_MATRIX * vec4(to, 0.0)).xyz);
}
void fragment() {
	vec2 p = q * 1.3;   // in radii
	float pl = length(p);
	vec3 dv = normalize(vec3(p, sqrt(max(1.0 - pl * pl, 0.0))));
	vec3 dw = turn * dv;
	float l0 = lumps(dw);
	// the outline: the lumps taken round the rim in the square's plane (star-shaped, so never a hole inside it)
	vec2 ed = pl > 1e-4 ? p / pl : vec2(1.0, 0.0);
	float rr = 0.82 + 0.4 * lumps(turn * vec3(ed, 0.0));
	float inside = rr - pl;
	if (inside <= 0.0) {
		discard;
	}
	float h = sqrt(max(rr * rr - pl * pl, 0.0));
	vec3 ow = turn * (vec3(p, h) * rad);
	float base = -0.3 * rad;
	float under = step(CAMERA_POSITION_WORLD.y, cw.y + base);
	float keep = max(smoothstep(0.0, 0.06 * rad, ow.y - base), under);
	vec3 n = vec3(p, h);
	if (detail > 0.5) {
		float e = 0.06;
		float gx = lumps(normalize(dw + turn[0] * e)) - l0;
		float gy = lumps(normalize(dw + turn[1] * e)) - l0;
		n -= vec3(gx, gy, 0.0) * 5.0;   // (stronger and the billows look crumbly, like popcorn)
	}
	vec3 nw = normalize(turn * n);
	vec3 pv = VERTEX + (VIEW_MATRIX * vec4(turn[2] * h * rad, 0.0)).xyz;
	if (pv.z > -0.05) {
		discard;
	}
	vec4 clip = PROJECTION_MATRIX * vec4(pv, 1.0);
	DEPTH = clip.z / clip.w;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	thin = 1.0 - h / rr;
	float up = smoothstep(-0.8, 0.75, nw.y);
	ALBEDO = tint.rgb * 0.95;
	// the shade's own light: white on top, a little blue-grey underneath and deeper in the bank
	EMISSION = ALBEDO * fill * mix(vec3(0.74, 0.79, 0.9), vec3(1.0), up) * mix(0.62, 1.0, tint.a);
	ROUGHNESS = 1.0;
	ALPHA = smoothstep(0.0, 0.06, inside) * keep;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	//FOG
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.55) / 1.55, 0.0, 1.0);   // (light wraps a long way round: sunlit cloud is soft)
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * wrap * (0.3 + 0.7 * wrap) * 1.1 / PI;
	// light coming through the thin edges, most when the sun is behind the cloud (its silver lining)
	float behind = pow(clamp(dot(LIGHT, -VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * thin * thin * (0.2 + 1.2 * behind) / PI;
}
"""

# The land far below, drawn on one flat sheet: big blocks of land (a warped grid) each split into strips of field,
# hedgerows round every field, lanes along some block edges with a hamlet where two meet, two winding rivers, woods in
# clumps. Everything is measured in world metres. Fine lines and field colours ease to their average as they get
# smaller than a pixel (fwidth), so nothing shimmers when you move.
const FARM_SHADER := """
shader_type spatial;
render_mode specular_disabled;
uniform float seed = 0.0;
uniform float low = 0.0;
uniform float hole = 0.0;   // (under the island: never seen, not drawn)
const float FARM_SCALE = 5.0;
varying vec3 wp;
""" + HAZE_CODE + """
float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 65536);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777215.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1, 0)), f.x), mix(hh(i + vec2(0, 1)), hh(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) { s += vn(p) * a; p = p * 2.03 + vec2(17.1, 9.3); a *= 0.5; }
	return s / 0.9375;
}
float rv(vec2 p) {   // (a river's noise: its zero line is the river)
	return vn(p) * 0.72 + vn(p * 2.1 + vec2(3.3, 8.1)) * 0.28 - 0.5;
}
// how much of a pixel a line `w` metres either side of d = 0 covers, eased to its average once it's thinner than a pixel
float line(float d, float w) {
	float f = max(fwidth(d), 1e-4);
	float hard = clamp((w - abs(d)) / f + 0.5, 0.0, 1.0);
	return mix(clamp(w / f, 0.0, 1.0) * 0.7, hard, clamp(w / f - 0.5, 0.0, 1.0));
}
vec3 crop(float h) {
	if (h < 0.2) return vec3(0.36, 0.52, 0.24);    // pasture
	if (h < 0.36) return vec3(0.46, 0.6, 0.29);    // young crop
	if (h < 0.5) return vec3(0.78, 0.71, 0.4);     // ripe wheat
	if (h < 0.62) return vec3(0.52, 0.41, 0.29);   // ploughed
	if (h < 0.74) return vec3(0.6, 0.65, 0.33);    // hay
	if (h < 0.8) return vec3(0.84, 0.79, 0.32);    // rapeseed
	if (h < 0.9) return vec3(0.3, 0.45, 0.22);     // dark pasture
	return vec3(0.68, 0.6, 0.44);                  // stubble
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (max(abs(wp.x), abs(wp.z)) < hole) { discard; }
	// (measured in "land metres": FARM_SCALE of them to a real one, so a field 150 land metres long is ~30 m here: from
	// 170 m up that reads as fields seen from a kilometre or so, i.e. WAY down)
	vec2 p = wp.xz * FARM_SCALE + vec2(seed * 131.0, seed * 77.0);
	float px = max(length(fwidth(p)), 1e-3);           // land metres per pixel here
	vec2 q = p + (vec2(fbm(p * 0.0035), fbm(p * 0.0035 + 7.3)) - 0.5) * 90.0;
	// blocks of land, each split into strips of field
	vec2 bs = vec2(150.0, 118.0);
	vec2 bid = floor(q / bs);
	vec2 bf = q / bs - bid;
	float hb = hh(bid + 0.5);
	float n = 2.0 + floor(hh(bid + 3.5) * 4.0);
	bool alx = hb < 0.5;
	float co = alx ? bf.x : bf.y;
	float sid = floor(co * n);
	float sf = fract(co * n);
	float hf = hh(bid * 7.0 + vec2(sid, alx ? 1.0 : 2.0) + 0.5);
	vec3 col = crop(hf) * (0.92 + 0.16 * vn(q * 0.03 + hf * 40.0));
	// furrows along the strips in ploughed land, crop rows in the rest, gone well before they'd shimmer
	float along = alx ? q.y : q.x;
	float rows = sin(along * 6.2832 / (hf < 0.62 && hf > 0.5 ? 1.4 : 2.6));
	col *= 1.0 + rows * 0.06 * (1.0 - smoothstep(0.25, 0.6, px)) * (1.0 - low);
	// far off: every field eases to one average colour
	col = mix(col, vec3(0.53, 0.58, 0.32), smoothstep(6.0, 22.0, px));
	// hedgerows round every field
	float de = min(min(bf.x, 1.0 - bf.x) * bs.x, min(bf.y, 1.0 - bf.y) * bs.y);
	float ds = min(sf, 1.0 - sf) * (alx ? bs.x : bs.y) / n;
	float hedge = line(min(de, ds), 1.1);
	col = mix(col, vec3(0.2, 0.32, 0.15) * (0.85 + 0.3 * vn(q * 0.5)), hedge);
	// woods
	float wd = fbm(p * 0.0055 + 11.0);
	float wood = smoothstep(0.6, 0.63, wd);
	float crowns = vn(p * 0.45) * 0.6 + vn(p * 1.1) * 0.4;
	col = mix(col, mix(vec3(0.13, 0.25, 0.11), vec3(0.26, 0.4, 0.18), mix(crowns, 0.5, smoothstep(0.4, 1.2, px))), wood);
	// lanes on some block edges, a hamlet where two meet
	float kx = floor(q.x / bs.x + 0.5);
	float kz = floor(q.y / bs.y + 0.5);
	float dx = abs(q.x - kx * bs.x);
	float dz = abs(q.y - kz * bs.y);
	float rx = step(hh(vec2(kx, 0.5) + 41.0), 0.55);
	float rz = step(hh(vec2(0.5, kz) + 83.0), 0.55);
	float lane = max(line(dx, 2.2) * rx, line(dz, 2.2) * rz);
	if (rx * rz > 0.5 && dx < 30.0 && dz < 30.0 && hh(vec2(kx, kz) + 7.0) < 0.6) {
		vec2 cell = floor(q / 7.0);
		float house = step(0.45, hh(cell + 2.0)) * (1.0 - step(26.0, max(dx, dz)));
		vec3 roof = hh(cell + 9.0) < 0.6 ? vec3(0.62, 0.3, 0.22) : vec3(0.48, 0.47, 0.5);
		vec2 inc = fract(q / 7.0);
		float body = step(0.18, inc.x) * step(inc.x, 0.82) * step(0.22, inc.y) * step(inc.y, 0.78);
		col = mix(col, roof, house * body * (1.0 - smoothstep(0.5, 2.0, px)) + house * 0.35 * smoothstep(0.5, 2.0, px));
	}
	col = mix(col, vec3(0.74, 0.7, 0.6), lane);
	// a river and a smaller one wandering across, with pale banks: the zero line of a noise, its width measured in land
	// metres (the noise's value over its slope), so it never swells into a lake where the noise runs flat
	// (two octaves at a low frequency, the place warped a little: a few long meanders, not a maze of loops)
	for (int r = 0; r < 2; r++) {
		float f = r == 0 ? 0.00042 : 0.0006;
		vec2 o = vec2(float(r) * 13.7, float(r) * 5.1);
		vec2 q = p + (vec2(vn(p * 0.0021 + o), vn(p * 0.0021 + o + 7.3)) - 0.5) * 700.0;
		float v = rv(q * f + o);
		float e = 4.0;
		vec2 g = vec2(rv((q + vec2(e, 0.0)) * f + o) - v, rv((q + vec2(0.0, e)) * f + o) - v) / e;
		float d = abs(v) / max(length(g), 1e-6);
		float w = (r == 0 ? 15.0 : 9.0) * (0.8 + 0.4 * vn(p * 0.004 + o));
		col = mix(col, vec3(0.62, 0.66, 0.5), line(d, w * 1.9) * 0.6);
		col = mix(col, vec3(0.28, 0.45, 0.56), line(d, w));
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 1.0;
""" + HAZE_FOG + """
}
"""

const MOUNT_SHADER := """
shader_type spatial;
render_mode specular_disabled;
""" + HAZE_CODE + """
void fragment() {
	ALBEDO = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));   // (vertex colours arrive as written; past a sliver's edge they can go below 0: a pixel of nothing, that the glow makes a white blot)
	ROUGHNESS = 1.0;
""" + HAZE_FOG + """
}
"""


# Keeps the far things' haze the colour of the map's fog, its density a share of the fog's (checked twice a second).
class Haze extends Node:
	var mats: Array = []   # [ShaderMaterial, share of the fog's density]
	var _wait := 0.0
	var _last := Color(-1, -1, -1)
	var _dens := -1.0

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = 0.5
		var w := get_viewport().find_world_3d() if get_viewport() != null else null
		var env: Environment = w.environment if w != null else null
		if env == null:
			return
		var d := env.fog_density if env.fog_enabled else 0.0
		if env.fog_light_color == _last and d == _dens:
			return
		_last = env.fog_light_color
		_dens = d
		var lum := _last.r * 0.3 + _last.g * 0.59 + _last.b * 0.11
		for m in mats:
			(m[0] as ShaderMaterial).set_shader_parameter("haze", Vector3(_last.r, _last.g, _last.b))
			(m[0] as ShaderMaterial).set_shader_parameter("haze_density", d * float(m[1]))
			# (the clouds' shade: as bright as the fog, a touch cooler; a first guess)
			(m[0] as ShaderMaterial).set_shader_parameter("fill", Vector3(0.88, 0.91, 1.0) * lum * 0.95)


static var _quad: QuadMesh


# Billows as camera-facing squares, one MultiMesh (two triangles each: the look is all PUFF_SHADER's). `far`: hazed
# with `haze_k` of the fog's density instead of the map's own fog. Every field's shade follows the fog's brightness
# through `haze` (`fill`).
static func _billow_field(n: Node3D, name: String, puffs: Array, haze: Haze, haze_k := 0.0, far := false) -> void:
	if puffs.is_empty():
		return
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _quad
	mm.instance_count = puffs.size()
	var put_in := MultiFill.of(mm)
	for i in puffs.size():
		var pf: Array = puffs[i]   # [centre, scale (Vector3: x is the radius), yaw (unused), tint (alpha: how open)]
		var rr: float = (pf[1] as Vector3).x
		put_in.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(rr, rr, rr)), pf[0]))
		put_in.set_instance_color(i, pf[3])
	put_in.done()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name
	mmi.multimesh = mm
	mmi.extra_cull_margin = 40.0   # (the squares turn to face you: the flat instances' box doesn't cover them)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(PUFF_SHADER.replace("//FOG", HAZE_FOG if far else ""))
	m.shader = sh
	m.set_shader_parameter("detail", 0.0 if _low() else 1.0)
	mmi.material_override = m
	n.add_child(mmi)
	haze.mats.append([m, haze_k])


# A heap of billows: one big one, others round its shoulders with their bottoms level (the base of a cumulus), and a
# couple of small ones on top (the cauliflower). Entries: [centre, Vector3(radius), yaw, tint (alpha: how open)].
static func _heap(out: Array, at: Vector3, size: float, n: int, open: float, tint: Color, rng: RandomNumberGenerator, stretch := 1.0) -> void:
	var b := Basis(Vector3.UP, rng.randf() * TAU)
	var r0 := size * 0.85
	var base := at.y - r0 * 0.3
	out.append([at, Vector3(r0, r0, r0), 0.0, Color(tint.r, tint.g, tint.b, open)])
	for k in n - 1:
		var a := TAU * (k + rng.randf_range(0.0, 0.7)) / maxf(1.0, n - 1)
		var r := size * rng.randf_range(0.42, 0.68)
		var reach := size * rng.randf_range(0.6, 1.0)
		var off := b * Vector3(cos(a) * reach * stretch, 0.0, sin(a) * reach * 0.75)
		var rise := size * rng.randf_range(0.0, 0.3) * clampf(1.0 - off.length() / (size * 1.2 * stretch), 0.0, 1.0)
		out.append([Vector3(at.x + off.x, base + r * 0.3 + rise, at.z + off.z), Vector3(r, r, r), 0.0, Color(tint.r, tint.g, tint.b, open * rng.randf_range(0.85, 1.0))])
	for k in 2:
		var r := size * rng.randf_range(0.3, 0.42)
		var off := b * Vector3(rng.randf_range(-0.4, 0.4) * size * stretch, 0.0, rng.randf_range(-0.3, 0.3) * size)
		out.append([at + off + Vector3(0, r0 * 0.5, 0), Vector3(r, r, r), 0.0, Color(tint.r, tint.g, tint.b, minf(1.0, open * 1.1))])


# Where a ray from the middle along `dir` leaves a square of half-size `b` with its corners rounded by `m` (the square
# grown by m all round).
static func _rounded_square(dir: Vector2, b: float, m: float) -> float:
	var lo := 0.0
	var hi := (b + m) * 1.5 + 1.0
	for it in 30:
		var r := (lo + hi) * 0.5
		var p := (dir * r).abs() - Vector2(b, b)
		var d := Vector2(maxf(p.x, 0.0), maxf(p.y, 0.0)).length() + minf(maxf(p.x, p.y), 0.0)
		if d < m:
			lo = r
		else:
			hi = r
	return (lo + hi) * 0.5


# The rim is broken in chunks: about RIM_CHUNK metres of rim each, their ends shifted by noise (0.25 of a chunk at
# most, so none comes out under ~1.7 m: no thin spikes). Each chunk is notched, stands out, or carries a ledge
# (`_chunk_rand` with its own salt), the same for every ray in it, so its sides run along rays: square, chunky breaks.
const RIM_CHUNK := 3.2   # m (a first guess)

static func _rim_warp(seed: int) -> FastNoiseLite:
	return _noise(seed + 11, 6.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 1)


static func _rim_chunk(half: float, a: float, warp: FastNoiseLite) -> int:
	var count := maxi(8, roundi(TAU * (half + 4.0) / RIM_CHUNK))
	var c := Vector2(cos(a), sin(a))
	return posmod(floori(a / TAU * count + 0.25 * warp.get_noise_2d(c.x * 0.6, c.y * 0.6)), count)


static func _chunk_rand(seed: int, chunk: int, salt: int) -> float:
	return float(hash(Vector3i(seed, chunk, salt)) % 10007) / 10007.0


# The island's rim: [angle, distance] for `around` angles from +x toward +z (around is a multiple of 8, so the square's
# corners fall on rays). On a map that isn't square (`edge`: map_edge.gd) it runs round that shape, just as far past its wall.
static func island_outline(half: float, seed: int, around: int, edge: RefCounted = null) -> PackedFloat32Array:
	var rim := _noise(seed, 1.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var fine := _noise(seed + 9, 6.0, FastNoiseLite.TYPE_SIMPLEX, 2)
	var warp := _rim_warp(seed)
	var out := PackedFloat32Array()
	var b := half + 1.5
	var k := clampf(half / 28.0, 0.7, 1.6)   # (bigger maps, bigger bites)
	for i in around:
		var a := TAU * i / around
		var c := Vector2(cos(a), sin(a))
		var big := rim.get_noise_2d(c.x * 1.3, c.y * 1.3) * 0.5 + 0.5          # (round the rim: the noise is sampled on a circle)
		# headlands and bays (`big`), wide shallow lobes (`fine` runs at 6 a unit: c * 0.35 is ~13 round the rim), then
		# the rim broken in chunks (`_rim_chunk`): some bitten in as square notches, a few standing out, most left be
		var lobe := fine.get_noise_2d(c.x * 0.35, c.y * 0.35)
		var v := _chunk_rand(seed, _rim_chunk(half, a, warp), 1)
		var step := -1.2 * k if v < 0.3 else (0.7 * k if v > 0.82 else 0.0)
		var m := 1.6 + 4.5 * k * smoothstep(0.25, 0.85, big) + 1.0 * lobe + step
		m = maxf(m, ISLAND_MIN_RIM)
		out.append(_rounded_square(c, b, m) if edge == null else edge.reach(c) + 1.0 + m)
	return out


static func _island(n: Node3D, half: float, rng: RandomNumberGenerator, ground: Color, edge: RefCounted = null) -> void:
	var low := _low()
	var s := rng.randi()
	var around := 200 if low else 320
	var rim := island_outline(half, s, around, edge)
	var R := 0.0
	for r in rim:
		R = maxf(R, r)
	var y0 := 0.0 if _hole <= 0.0 else -0.05   # (on a land map the land is level at 0 by the walls: stay just under it)
	var sq := half + 1.0 if _hole <= 0.0 else _hole   # (the floor reaches half + 1; a land map keeps half + 1.5 clear)
	var dirs := []
	for i in around:
		var a := TAU * i / around
		dirs.append(Vector3(cos(a), 0.0, sin(a)))
	var inners := []   # per ray, where the top starts: at the floor's edge, or (a shaped map: it draws the floor itself) in the middle
	for d: Vector3 in dirs:
		inners.append(d / maxf(absf(d.x), absf(d.z)) * sq if edge == null else Vector3.ZERO)
	# --- the top, from the floor's edge to the rim, in the floor's own colour and ground texture
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip := Color(0.62, 0.52, 0.42)
	# ledges: on about one chunk in six (not a notched one) the top ends short of the rim and the rest is a slumped
	# shelf 0.3-0.8 m lower, 0.8-1.6 m wide (first guesses). lip_y: where the cliff starts, per ray.
	var warp := _rim_warp(s)
	var ledge_w := PackedFloat32Array()
	var lip_y := PackedFloat32Array()
	for i in around:
		var ch := _rim_chunk(half, TAU * i / around, warp)
		var w := 0.0
		var dp := 0.32
		if _chunk_rand(s, ch, 2) < 0.17 and _chunk_rand(s, ch, 1) >= 0.3:
			var dd: Vector3 = dirs[i]
			var inner_r: float = (inners[i] as Vector3).length() if edge == null else edge.reach(Vector2(dd.x, dd.z)) + 0.5
			w = minf(lerpf(0.8, 1.6, _chunk_rand(s, ch, 3)), rim[i] - inner_r - 0.5)
			dp = lerpf(0.3, 0.8, _chunk_rand(s, ch, 4)) + 0.12
			if w < 0.5:
				w = 0.0
				dp = 0.32
		ledge_w.append(w)
		lip_y.append(y0 - dp)
	var rings := []   # per ring, per angle: [point, colour]
	for j in 6:
		var row := []
		for i in around:
			var d: Vector3 = dirs[i]
			var inner: Vector3 = inners[i]
			var r: float = rim[i]
			var w: float = ledge_w[i]
			var te := r - w   # (where the top ends: the rim, or the ledge's back)
			var pt: Vector3
			var col := Color.WHITE
			match j:
				0: pt = inner + Vector3(0, y0, 0)
				1: pt = d * maxf(te - 1.1, inner.length() + 0.05) + Vector3(0, y0, 0)
				2:
					pt = d * maxf(te - (0.15 if w > 0.0 else 0.35), inner.length() + 0.1) + Vector3(0, y0 - 0.06, 0)
					col = Color(0.9, 0.86, 0.8)
				3:
					if w > 0.0:   # (the slumped step's face, soil)
						pt = d * te + Vector3(0, lip_y[i] + 0.1, 0)
						col = lip
					else:
						pt = d * (r - 0.2) + Vector3(0, y0 - 0.14, 0)
						col = Color(0.86, 0.8, 0.72)
				4:
					if w > 0.0:   # (the ledge's grassy top)
						pt = d * (te + 0.15) + Vector3(0, lip_y[i] + 0.06, 0)
						col = Color(0.85, 0.85, 0.82)
					else:
						pt = d * (r - 0.1) + Vector3(0, y0 - 0.22, 0)
						col = lip.lerp(Color.WHITE, 0.4)
				_:
					pt = d * r + Vector3(0, lip_y[i], 0)
					col = lip if w <= 0.0 else Color(0.78, 0.74, 0.66)
			row.append([pt, col])
		rings.append(row)
	for j in 5:
		for i in around:
			var i1 := (i + 1) % around
			var q := [rings[j][i], rings[j][i1], rings[j + 1][i1], rings[j + 1][i]]
			for k in [0, 2, 1, 0, 3, 2]:   # (outward rings, angles toward +z: this winds clockwise seen from above)
				top.set_color(q[k][1])
				top.set_normal(Vector3.UP)
				top.add_vertex(q[k][0])
	var tm := StandardMaterial3D.new()
	tm.albedo_color = ground
	Surfaces.apply(tm, "ground")
	tm.uv1_world_triplanar = true   # (the same pattern as the floor it carries on from)
	tm.vertex_color_use_as_albedo = true
	tm.vertex_color_is_srgb = true
	var top_mi := MeshInstance3D.new()
	top_mi.name = "IslandTop"
	top_mi.mesh = top.commit()
	top_mi.material_override = tm
	n.add_child(top_mi)
	# --- the cliff and the underside: rows of the rim pulled in and down, crags from noise, to a point far below
	var crag := _noise(s + 1, 0.09, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var strata := _noise(s + 2, 0.02, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var hang := _noise(s + 3, 0.05, FastNoiseLite.TYPE_CELLULAR, 1)
	hang.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var tip_d := maxf(28.0, R * 1.05)
	var profile := [[1.0, y0 - 0.32], [1.0, -0.75], [1.012, -1.6], [0.995, -2.6], [1.004, -3.7], [0.975, -5.2], [0.985, -6.6], [0.955, -8.2], [0.93, -9.6]]
	var under := 7 if low else 10
	for u in range(1, under + 1):
		var t := float(u) / under
		profile.append([0.93 * pow(1.0 - t, 0.8) + 0.015 * (1.0 - t), -9.6 - pow(t, 1.25) * (tip_d - 9.6)])
	var soil := Color(0.3, 0.22, 0.15)
	var rows := []
	for j in profile.size():
		var kr: float = profile[j][0]
		var yy: float = profile[j][1]
		var deep := clampf(-yy / tip_d, 0.0, 1.0)
		var row := []
		for i in around:
			var d: Vector3 = dirs[i]
			var r: float = rim[i] * kr
			var y_here := yy
			if j == 0:
				y_here = lip_y[i]
			elif j == 1:
				y_here = minf(yy, lip_y[i] - 0.4)
			var p := d * r + Vector3(0, y_here, 0)
			if j > 0:
				# crags: out and in by noise, more of it lower down; hanging knobs pull the underside down
				var cn := crag.get_noise_3d(p.x, p.y * 1.7, p.z)
				r += cn * lerpf(0.35, 3.2, smoothstep(0.0, 0.5, deep)) * (1.0 if j > 2 else 0.25)
				p = d * maxf(r, 0.0) + Vector3(0, y_here, 0)
				if j >= 9:
					var hk := 1.0 - clampf(hang.get_noise_2d(p.x, p.z) * 1.4, 0.0, 1.0)
					p.y -= hk * hk * 6.0 * sin(deep * PI) * (R / 35.0)
			# colour: a thin band of soil at the very top, then grey rock in layers (paler and darker beds, slanting a
			# little), darker and cooler underneath
			var c := soil
			if j > 0:
				var band := sin(p.y * 1.1 + strata.get_noise_2d(p.x, p.z) * 5.0) * 0.5 + 0.5
				# (a little blue in the grey: the warm sky light would turn a neutral grey mauve)
				var rock := Color(0.43, 0.46, 0.52).lerp(Color(0.66, 0.69, 0.74), band * band)
				rock = rock.lerp(Color(0.32, 0.33, 0.38), smoothstep(0.15, 0.7, deep))
				c = rock.darkened(0.14 * (crag.get_noise_3d(p.x * 3.0, p.y * 3.0, p.z * 3.0) * 0.5 + 0.5))
			row.append([p, c])
		rows.append(row)
	var cliff := SurfaceTool.new()
	cliff.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows.size() - 1:
		for i in around:
			var i1 := (i + 1) % around
			var q := [rows[j][i], rows[j][i1], rows[j + 1][i1], rows[j + 1][i]]
			for k in [0, 2, 1, 0, 3, 2]:   # (facing out: the same order as the top's, these rows going down)
				cliff.set_color(q[k][1])
				cliff.add_vertex(q[k][0])
	var tip := Vector3(0, -tip_d - 3.0 * (R / 35.0), 0)
	var last: Array = rows[rows.size() - 1]
	for i in around:
		var i1 := (i + 1) % around
		for e in [[last[i], 0], [tip, 1], [last[i1], 0]]:
			if e[1] == 1:
				cliff.set_color(Color(0.33, 0.32, 0.34))
				cliff.add_vertex(e[0])
			else:
				cliff.set_color(e[0][1])
				cliff.add_vertex(e[0][0])
	cliff.generate_normals()
	cliff.index()
	var cliff_mi := MeshInstance3D.new()
	cliff_mi.name = "IslandRock"
	cliff_mi.mesh = cliff.commit()
	var rm := StandardMaterial3D.new()
	rm.vertex_color_use_as_albedo = true
	rm.vertex_color_is_srgb = true
	Surfaces.apply(rm, "stone")
	rm.roughness = 0.95
	rm.uv1_scale *= 0.5   # (a bigger grain: it's a cliff, not a cobble)
	cliff_mi.material_override = rm
	n.add_child(cliff_mi)
	var haze := Haze.new()
	haze.name = "Haze"
	n.add_child(haze)
	# --- the cloud bank the island hangs in: heaps round the rim (their tops just under it), more lower down, and a
	# collar standing out past the edge with its tops about level with the island's (the bank seen from on it)
	# Near the island, every heap's top stays under the line from an eye at the wall (1.6 m up, a capsule from it) over
	# the lip: from the map you see the fields between the heaps, not a wall of cloud. (A first guess at the margin.)
	var below_sight := func(dir: Vector3, r: float, out: float, sz: float) -> float:
		var wall: float = _rounded_square(Vector2(dir.x, dir.z), half + 0.6, 0.0) if edge == null else edge.reach(Vector2(dir.x, dir.z)) + 0.1
		var g := maxf(r - wall - 0.6, 0.5)   # (the lip rounds off over its last ~0.6 m)
		return -1.6 / g * out - 0.6 - sz * 0.9
	var puffs := []
	var deep := []   # (the bank's lower layers)
	var ks := R / 35.0
	var nb := 24 if low else 40
	for layer in 4:
		for b in nb:
			if layer == 3 and b % 3 != 0:
				continue
			if layer == 0 and b % 2 == 1:   # (gaps, so the rock shows between the heaps)
				continue
			if low and layer == 2 and b % 2 == 1:
				continue
			var i := (b * around / nb + rng.randi_range(0, around / nb - 1)) % around
			var d: Vector3 = dirs[i]
			var r: float = rim[i]
			var tint := Color(1.0, 1.0, 1.0).lerp(Color(0.96, 0.97, 1.0), rng.randf())
			match layer:
				0:   # the top of the bank, hugging the cliff just under the lip
					var sz := rng.randf_range(3.5, 6.0) * ks
					var out := rng.randf_range(0.1, 0.5) * sz
					var y := minf(-rng.randf_range(5.0, 9.0) * ks - sz * 0.78, below_sight.call(d, r, out, sz))
					_heap(puffs, d * (r + out) + Vector3(0, y, 0), sz, 3, 1.0, tint, rng, 1.3)
				1:   # its swelling middle, further out
					var sz := rng.randf_range(6.0, 9.0) * ks
					var out := rng.randf_range(0.2, 0.7) * sz
					var y := minf(-rng.randf_range(10.0, 15.0) * ks - sz * 0.4, below_sight.call(d, r, out, sz))
					_heap(deep, d * (r + out) + Vector3(0, y, 0), sz, 2, 0.85, tint, rng, 1.3)
				2:   # and its shaded underside, round the rock's lower half
					var sz := rng.randf_range(9.0, 13.0) * ks
					_heap(deep, d * r * rng.randf_range(0.55, 0.95) + Vector3(0, -rng.randf_range(14.0, 22.0) * ks, 0), sz, 2, 0.55, tint, rng, 1.2)
				_:   # a few heaps standing off the edge, a little below it (they frame the view down without hiding it)
					var sz := rng.randf_range(4.0, 6.5) * ks
					var out := 3.0 + sz * rng.randf_range(2.0, 3.0)
					var y := minf(-rng.randf_range(4.0, 8.0) * ks - sz * 0.78, below_sight.call(d, r, out, sz))
					_heap(puffs, d * (r + out) + Vector3(0, y, 0), sz, 4, 1.0, tint, rng, 1.25)
	# a few strays drifting away from the bank
	for k in (4 if low else 9):
		var a := rng.randf() * TAU
		var sz := rng.randf_range(3.0, 5.0) * ks
		var dir := Vector3(cos(a), 0, sin(a))
		var dist := R * rng.randf_range(1.45, 1.9)
		var y := minf(-rng.randf_range(5.0, 18.0) * ks, below_sight.call(dir, R, dist - R, sz))
		_heap(puffs, dir * dist + Vector3(0, y, 0), sz, 3, 0.95, Color.WHITE, rng)
	# a heap's side billows land anywhere round it: push down any that would still show over the lip
	for pf: Array in puffs + deep:
		var at: Vector3 = pf[0]
		var flat := Vector2(at.x, at.z)
		if flat.length() < 0.01:
			continue
		var i := posmod(roundi(atan2(at.z, at.x) / TAU * around), around)
		var out := flat.length() - rim[i]
		var peak: float = at.y + (pf[1] as Vector3).y * 1.22   # (the lumps reach to 1.22 of the radius)
		var limit: float = -1.0 if out <= 0.0 else below_sight.call(dirs[i], rim[i], out, 0.0) - 0.4
		if peak > limit:
			pf[0] = at - Vector3(0, peak - limit, 0)
	_billow_field(n, "CloudBank", puffs + deep, haze)
	# --- far below: the farmland, a ring of mountains round it, and big clouds drifting at about the island's height
	var farm := MeshInstance3D.new()
	farm.name = "Farmland"
	var fp := PlaneMesh.new()
	fp.size = Vector2(2000, 2000)   # (past the mountains' foot, 900 m out: no edge to see)
	farm.mesh = fp
	var fm := ShaderMaterial.new()
	var fsh: Shader = load("res://scripts/shader_ahead.gd").of(FARM_SHADER)
	fm.shader = fsh
	fm.set_shader_parameter("seed", float(s % 1000))
	fm.set_shader_parameter("low", 1.0 if low else 0.0)
	fm.set_shader_parameter("hole", 0.0)   # (no hole under the island: from far out you'd see the sky's ground through it)
	farm.material_override = fm
	farm.position.y = -ISLAND_DROP
	n.add_child(farm)
	haze.mats.append([fm, HAZE_FARM])
	_far_mountains(n, rng, s, haze)
	var far := []
	for c in (10 if low else 22):
		var a := rng.randf() * TAU
		var dist := rng.randf_range(maxf(R * 2.5, 130.0), 470.0)
		var at := Vector3(cos(a) * dist, rng.randf_range(-35.0, 45.0), sin(a) * dist)   # (none lower: from the island they would hide the fields)
		var size := rng.randf_range(12.0, 24.0)
		var tint := Color(1, 1, 1)
		if rng.randf() < 0.18:
			tint = Color(1.0, 0.86, 0.94) if rng.randf() < 0.5 else Color(0.9, 0.87, 1.0)   # (a few far ones blush or lavender: heaven's light)
		for k in rng.randi_range(1, 2 if low else 3):   # (a heap or a few side by side, a long low cloud)
			var off := Basis(Vector3.UP, a + PI * 0.5) * Vector3(rng.randf_range(-1.6, 1.6) * size, rng.randf_range(-0.15, 0.2) * size, rng.randf_range(-0.4, 0.4) * size)
			_heap(far, at + off, size * rng.randf_range(0.7, 1.0), rng.randi_range(4, 6), 0.95, tint, rng, 1.4)
	_billow_field(n, "FarClouds", far, haze, HAZE_CLOUDS, true)


# Hazy mountains all round the farmland, the ring rising to its crest at the outside (so its outer edge is a skyline).
static func _far_mountains(n: Node3D, rng: RandomNumberGenerator, s: int, haze: Haze) -> void:
	var ridge := _noise(s + 5, 0.003, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)   # (soft, rounded ranges: no spikes)
	var detail := _noise(s + 6, 0.012)
	var r0 := 480.0
	var r1 := 900.0
	var base := -ISLAND_DROP
	var around := 130 if _low() else 220
	var radial := 11 if _low() else 18
	var height := func(x: float, z: float) -> float:
		var d := Vector2(x, z).length()
		var t := clampf((d - r0) / (r1 - r0), 0.0, 1.0)
		var peaks := smoothstep(0.2, 0.95, ridge.get_noise_2d(x, z) * 0.5 + 0.5)
		return base + smoothstep(0.0, 0.8, t) * (25.0 + peaks * peaks * (3.0 - 2.0 * peaks) * 165.0) + detail.get_noise_2d(x, z) * 5.0 * t
	var pts := []
	for i in radial + 1:
		var t := float(i) / radial
		var r := lerpf(r0, r1, pow(t, 0.8))
		var row := []
		for j in around:
			var a := TAU * j / around
			var x := cos(a) * r
			var z := sin(a) * r
			row.append(Vector3(x, height.call(x, z), z))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in radial:
		for j in around:
			var j1 := (j + 1) % around
			for p: Vector3 in [pts[i][j], pts[i + 1][j], pts[i + 1][j1], pts[i][j], pts[i + 1][j1], pts[i][j1]]:
				var h := p.y - base
				var c := Color(0.3, 0.42, 0.27).lerp(Color(0.45, 0.46, 0.52), smoothstep(50.0, 140.0, h))
				c = c.lerp(Color(0.93, 0.95, 1.0), smoothstep(150.0, 190.0, h + detail.get_noise_2d(p.x, p.z) * 25.0))
				st.set_color(c)
				st.add_vertex(p)
	st.generate_normals()
	st.index()
	var mi := MeshInstance3D.new()
	mi.name = "FarMountains"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(MOUNT_SHADER)
	m.shader = sh
	mi.material_override = m
	n.add_child(mi)
	haze.mats.append([m, HAZE_HILLS])
