# The model catalog: every KayKit model we ship (CC0, by Kay Lousberg; see assets/kaykit/LICENSE-*.txt).
# assets/kaykit/catalog.json is made by tools/build_catalog.py and says, for each model, whether it's a
# PROP (demons can possess it; prop_library.gd adds these to its list) or a STRUCTURE (solid scenery
# placed in Creative mode), which category it's shown under, and how it's scaled and centred.
extends RefCounted

const CATALOG := "res://assets/kaykit/catalog.json"

static var _all := {}          # id -> entry
static var _order := []        # ids in catalog order
static var _scenes := {}       # path -> PackedScene (loaded on first use)
static var _faces := {}        # id -> PackedVector3Array (collision for structures, scale 1)
static var _shapes := {}       # "id@scale" -> shared collision shape


# Grime (Ted, Nov 19: the free models look too clean and low-detail): drawn over every model, darkening
# it with soft blotches, little spots and patches of hairline cracks. Worked out from the model's own
# shape, so it sticks to a prop that gets knocked about, and a per-copy seed so no two look the same.
# Turned off on Low graphics (it's an extra pass for every model).
const Brush = preload("res://scripts/brush.gd")   # (Dec 20: water plants and wheat you push through)
const LookLayer = preload("res://scripts/look_layer.gd")   # (Dec 24: the moss, soot, ice and blood a look lays on)
static var ChoirColors: GDScript:   # (Dec 29: the medieval street's signs in any color)
	get:
		if ChoirColors == null:
			ChoirColors = load("res://scripts/choir_colors.gd")
		return ChoirColors
const GRIME_SHADER := """
shader_type spatial;
render_mode blend_mul, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

// No per-instance values at all (Ted, Dec 2: a traffic light went black as he became a prop). Godot's per-instance
// slots get handed round as short-lived effects come and go, and a model can end up reading another's: a black
// traffic light, solid red structures (v0.7.0), red ground blocks (v0.7.5). The look, whether the piece draws its
// own cracks and whether it stays put are a material each (Models.grime_for); the seed comes from where it stands.
uniform int look = 0;
uniform float own_cracks = 0.0;   // 1: the structure's own shader draws them (StructureLook)
uniform bool still = true;        // false: a prop that gets knocked about (one seed, or its grime would jump as it moved)
varying float seed;
// Creative's Colour (Ted's wife, Nov 27). A plain uniform, NOT a per-instance one: v0.7.0 had it as a fourth
// per-instance value and some pieces read their neighbours' values there instead (bright solid red after a test
// round; Ted, Nov 27). Coloured pieces get their own copy of this material (Models.tint).
uniform vec4 tint : source_color = vec4(1.0);
global uniform float grime_amount;
varying vec3 lp;
varying float win;   // 1 on a city building's window glass (marked in the mesh: _mark_windows)

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v;
}
// distance to the nearest edge between random cells: thin lines where it's small (the cracks)
float cell_edge(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int z = -1; z <= 1; z++)
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 o = vec3(hash3(i + g), hash3(i + g + 19.1), hash3(i + g + 47.7));
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}

void vertex() {
	lp = VERTEX;
	win = CUSTOM0.x;
	vec3 o = still ? floor(MODEL_MATRIX[3].xyz * 2.0 + 0.5) : vec3(0.0);
	seed = still ? fract(dot(o, vec3(0.1371, 0.2713, 0.1937)) + fract(o.x * 0.0618 + o.z * 0.0377)) * 10.0 : 3.7;
}

void fragment() {
	vec3 p = lp * 2.2 + vec3(seed * 13.7, seed * 7.3, seed * 3.1);
	vec3 col = vec3(1.0);
	// (Dec 14, performance audit: with grime off (Low) or the Clean look, this all blended back to white anyway, but its
	// noise was still worked out per pixel: 74.5 -> 51 ms on Muffy's Town on a weak GPU. Both are uniforms, so the
	// branch costs nothing and the picture is the same.)
	// (Dec 24: nor under what a look lays on: look_layer.gd brings its own damp and smoke)
	if (grime_amount > 0.0 && look != 1 && look != 2 && look != 3 && look < 6) {
	float blotch = smoothstep(0.35, 0.8, fbm(p * 0.8));                    // big soft stains
	float mottle = fbm(p * 3.5);                                          // fine unevenness everywhere
	float spots = smoothstep(0.8, 0.92, noise3(p * 6.0)) * 0.7;          // a few soft specks
	float crack_zone = smoothstep(0.56, 0.76, fbm(p * 0.35 + 40.0));       // cracks only in the odd patch
	// (Ted, Nov 26: "looks a lot more like shading than cracks"): jagged (the cell edges wander), and each
	// crack thins out and stops somewhere instead of outlining every cell
	vec3 wp3 = p * 1.8 + vec3(fbm(p * 2.5), fbm(p * 2.5 + 7.0), fbm(p * 2.5 + 13.0)) * 0.6;
	float live = smoothstep(0.42, 0.6, fbm(p * 0.9 + 21.0));
	float crack = (1.0 - smoothstep(0.004 + 0.012 * live, 0.012 + 0.02 * live, cell_edge(wp3))) * crack_zone * live;
	// Never on windows or doors (Ted, Nov 26, again: they still ran across the glass): no cracks at all on
	// window glass, and city buildings draw theirs on their plain wall faces only (StructureLook).
	float wall_cracks = step(0.4, fract(sin(seed * 91.37) * 4375.85));
	crack *= wall_cracks * (1.0 - step(0.5, win)) * (1.0 - own_cracks);
	vec3 dirt = vec3(0.62, 0.55, 0.47);                                   // brownish grime, not just grey
	col = mix(vec3(1.0), dirt, clamp(blotch * 0.55 + (mottle - 0.5) * 0.35, 0.0, 1.0));
	col *= 1.0 - spots * 0.3;
	col *= 1.0 - crack * 0.5;
	col = mix(vec3(1.0), col, grime_amount);
	}
	// Looks (Ted, Nov 20: cycle through options for the same piece). Only the ones that tone a piece are here: this pass
	// multiplies, so it can't put anything lighter or of another color on it (Dec 24: Icy was a blue cast, blood on green
	// came out black). Moss, soot, ice and blood are laid on by look_layer.gd; Clean (1) is this pass doing nothing.
	if (look == 4) {
		col *= vec3(0.86, 0.72, 0.55);                                         // aged, sepia
	} else if (look == 5) {
		col *= vec3(0.5, 0.46, 0.58);                                          // shadowy
	}
	ALBEDO = col * tint.rgb;
}
"""
static var _grime: ShaderMaterial
static var _grimes := {}   # "look|tint|own|still" -> its material


static func grime_material() -> ShaderMaterial:
	if _grime == null:
		RenderingServer.global_shader_parameter_add("grime_amount", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1.0 if grime_on else 0.0)
		RenderingServer.global_shader_parameter_add("snow_cover", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(GRIME_SHADER)
		_grime = ShaderMaterial.new()
		_grime.shader = sh
		_grimes["0|ffffff|0|1"] = _grime
	return _grime


# The end of an overlay's own passes (a color and, over it, what the look lays on): the snow comes after it.
static func _last_pass(m: ShaderMaterial) -> ShaderMaterial:
	return m.next_pass if m.next_pass is ShaderMaterial and (m.next_pass as ShaderMaterial).shader == LookLayer.layer_shader() else m


# What is drawn over a piece in a look: the grime and the tones, or the layer of moss, soot, ice or blood (with a pass for
# the color under it, if it has one). A piece whose own shader lays the look (meta "lays_look") only needs the first.
static func overlay_for(gi: GeometryInstance3D, look: int, color := Color.WHITE, still := true, seats := PackedVector4Array()) -> ShaderMaterial:
	if not look in LookLayer.LAID or gi.get_meta("lays_look", false):
		return grime_for(look, Color.WHITE if gi.get_meta("lays_look", false) else color, gi.get_meta("own_cracks", false), still)
	var surf := _surface_of(gi)
	var key := "%d|%s|%s|%d|%d" % [look, color.to_html(false), hash(seats) if not seats.is_empty() else 0, int(still), surf]
	if not _grimes.has(key):
		var lay: ShaderMaterial = LookLayer.layer(look, surf, still, seats)
		lay.next_pass = grime_material().next_pass
		if color.to_html(false) == "ffffff":
			_grimes[key] = lay
		else:
			var m := grime_for(look, color, false, still).duplicate() as ShaderMaterial
			m.render_priority = -1   # (always under it: two passes of one priority swap over as you move)
			m.next_pass = lay
			_grimes[key] = m
	return _grimes[key]


# What the look lies on, for look_layer.gd: 0 stone, plaster and cloth; 1 wood; 2 paint and metal; 3 glass and lamps;
# 4 bars and poles of it (a swing's frame: splats and moss meant for a wall would miss them).
static func _surface_of(gi: GeometryInstance3D) -> int:
	if gi.has_meta("surf"):
		return gi.get_meta("surf")
	var n := str(gi.get_meta("part", gi.name)).to_lower()
	for w in ["glass", "lamp", "window"]:
		if n.contains(w):
			return 3
	for w in ["wood", "oak", "plank", "deck", "table", "timber", "lumber", "ladder", "shake", "board"]:
		if n.contains(w):
			return 1
	var m := gi.material_override
	if m == null and gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null and (gi as MeshInstance3D).mesh.get_surface_count() > 0:
		m = (gi as MeshInstance3D).get_active_material(0)
	if m is BaseMaterial3D and ((m as BaseMaterial3D).metallic > 0.05 or (m as BaseMaterial3D).roughness < 0.62):
		return 4 if gi is MeshInstance3D and LookLayer.is_bars((gi as MeshInstance3D).mesh) else 2
	return 0


# A look reaches a piece's own material too (Clean: no moss, cracks or stains of its own; Mossy, Charred, Icy and Bloodstained:
# laid on in its own shader, where it has a place for one). Marks the piece "lays_look" when it needs no layer over it.
static func _own_look(gi: GeometryInstance3D, look: int, color: Color, still: bool, seats: PackedVector4Array) -> void:
	var lays := false
	if gi.has_meta("weather_only"):
		gi.visible = look != 1   # (rust runs, stains: parts that are only dirt)
	if gi.material_override != null:
		var o := LookLayer.own(gi.material_override, look, color, seats, still)
		if o != gi.material_override:
			gi.material_override = o
		lays = LookLayer.lays(o)
	elif gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
		var mi: MeshInstance3D = gi
		lays = mi.mesh.get_surface_count() > 0
		for si in mi.mesh.get_surface_count():
			var was := mi.get_active_material(si)
			var o := LookLayer.own(was, look, color, seats, still)
			if o != was:
				mi.set_surface_override_material(si, o)
			lays = lays and LookLayer.lays(o)
	elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null and (gi as MultiMeshInstance3D).multimesh.mesh != null:
		# (a long row, colored after it was made: its materials are built into its mesh)
		var mm := (gi as MultiMeshInstance3D).multimesh
		var copy: Mesh = null
		lays = mm.mesh.get_surface_count() > 0
		for si in mm.mesh.get_surface_count():
			var was := mm.mesh.surface_get_material(si)
			var o := LookLayer.own(was, look, color, seats, still)
			if o != was:
				copy = copy if copy != null else mm.mesh.duplicate(false) as Mesh
				copy.surface_set_material(si, o)
			lays = lays and LookLayer.lays(o)
		if copy != null:
			mm.mesh = copy
	if lays:
		gi.set_meta("lays_look", true)
	elif gi.has_meta("lays_look"):
		gi.remove_meta("lays_look")


static func grime_for(look: int, color := Color.WHITE, own := false, still := true) -> ShaderMaterial:
	var key := "%d|%s|%d|%d" % [look, color.to_html(false), int(own), int(still)]
	if not _grimes.has(key):
		var g := grime_material()
		var m := ShaderMaterial.new()
		m.shader = g.shader
		m.set_shader_parameter("look", look)
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("own_cracks", 1.0 if own else 0.0)
		m.set_shader_parameter("still", still)
		m.next_pass = _snow_for(m)   # (snow on it too: set_snow keeps these in step)
		_grimes[key] = m
	return _grimes[key]


# Snow lying on the tops of things (trees, lamp posts, cars, roofs): a second pass over every model
# while it's snowing, whitening upward-facing surfaces more as snow_cover grows (graphics.gd).
const SNOW_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
global uniform float snow_cover;
uniform bool still = true;        // false: a prop: its patches of snow are its own, or they would crawl over it as it slides (Dec 25)
varying float up;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	wp = still ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX * length(MODEL_MATRIX[0].xyz) + vec3(3.7, 0.0, 8.1);
}
void fragment() {
	float n = n2(wp.xz * 2.5) * 0.6 + n2(wp.xz * 9.0) * 0.4;
	float lying = smoothstep(0.35, 0.75, up + (n - 0.5) * 0.35 - (1.0 - snow_cover) * 0.4);
	ALBEDO = vec3(0.93, 0.95, 1.0);
	ROUGHNESS = 0.85;
	ALPHA = lying * clamp(snow_cover * 1.4, 0.0, 1.0);
}
"""
static var _snow_pass: ShaderMaterial
static var _snow_loose: ShaderMaterial   # (the props')
static var title_up := false      # the title screen's set is what shows: no snow lies on it (snow_cover is global, both worlds read it)
static var festive := false       # snowy maps: Christmas lights on trees and buildings (set by graphics.gd)


static func set_snow(cover: float) -> void:
	var g := grime_material()
	RenderingServer.global_shader_parameter_set("snow_cover", 0.0 if title_up else cover)
	if cover > 0.0 and g.next_pass == null:
		if _snow_pass == null:
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(SNOW_SHADER)
			_snow_pass = ShaderMaterial.new()
			_snow_pass.shader = sh
			_snow_pass.render_priority = 2   # (always after the grime: their order used to flip as you moved)
			_snow_loose = _snow_pass.duplicate()
			_snow_loose.set_shader_parameter("still", false)
		g.next_pass = _snow_pass
	elif cover <= 0.0 and g.next_pass != null:
		g.next_pass = null
	for t in _grimes.values():
		_last_pass(t).next_pass = _snow_for(t)


# The snow that lies over a piece's overlay: a prop's is its own.
static func _snow_for(m: ShaderMaterial) -> ShaderMaterial:
	return _snow_loose if grime_material().next_pass != null and m.get_shader_parameter("still") == false else grime_material().next_pass


# Graphics quality: grime on Medium and High, off on Low.
static func set_grime(on: bool) -> void:
	grime_material()
	RenderingServer.global_shader_parameter_set("grime_amount", 1.0 if on else 0.0)
	grime_on = on


static var grime_on := true
static var smooth_on := true      # Medium and High: the KayKit models are rounded out (model_smooth.gd)


const LOOK_NAMES := ["Weathered", "Clean", "Mossy", "Charred", "Aged", "Shadowy", "Icy", "Bloodstained"]


# City buildings: a copy of the mesh with each window pane marked (CUSTOM0), so the grime shader can crack
# windows and walls separately. Panes are the faces set back behind the wall and facing out.
static var _marked := {}
static var _knobs := {}   # the same key -> the door knobs cut out of that mesh (AABBs, mesh space)


static func _mark_windows(id: String, holder: Node3D, extra_scale := Vector3.ONE) -> void:
	if not id.begins_with("city/building"):
		return
	if Refined.has(id):
		# (the hand-built town buildings, Dec 9 night: town_buildings.gd knows where its doors, windows and solid core
		# are, so nothing is read off the mesh; the same records and the same dressing as the KayKit ones get)
		load("res://scripts/town_buildings.gd").mark(id, holder, extra_scale, _cores, _knobs)
		return
	if not _cores.has(id + "@" + str(Vector3.ONE)):
		var f := PackedVector3Array()
		var bare := _raw(id)   # (not faces(): that builds an instance, which would come back here)
		_collect(bare, Transform3D.IDENTITY, f)
		bare.free()
		_cores[id + "@" + str(Vector3.ONE)] = _measure_core(f)
	var core: AABB = _cores[id + "@" + str(Vector3.ONE)]
	if core.size == Vector3.ZERO:
		return
	for c in holder.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if not mi.mesh is ArrayMesh:
			continue
		# (keyed by the piece's size as well: Sara's stretched building F, 2.08 x 1.28 x 1.93, was marked and its
		# knob judged at the size of whichever F was built first, and the knob measured stretched was too big to
		# count as one: no handle on any F that session, Ted's "you missed a spot", Dec 3)
		var key := "%s:%s@%s" % [id, mi.name, extra_scale]
		var xf := holder.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else _to_holder(mi, holder)
		var per := xf.basis.get_scale()   # metres per mesh unit along each axis, as this piece stands
		var base := per.x / maxf(extra_scale.x, 0.001)   # ... and at the model's own size
		if not _marked.has(key):
			var knobs := []
			_marked[key] = _marked_mesh(mi.mesh, xf, core, knobs, base)
			_knobs[key] = knobs
		mi.mesh = _marked[key]
		# (Ted, Dec 3: the doors, handles and blank shop signs: _marked_mesh cut the old door out; town_fronts.gd)
		for k: Dictionary in _knobs.get(key, []):
			mi.add_child(TownFronts.dress(id, k, per))


static func _to_holder(n: Node, holder: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while n != null and n != holder:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


static func _marked_mesh(src: ArrayMesh, xf: Transform3D, core: AABB, knobs := [], base := -1.0) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx = arrays[Mesh.ARRAY_INDEX]
		var mark := PackedByteArray()
		mark.resize(verts.size() * 4)
		mark.fill(0)
		var tris: int = (idx.size() if idx != null else verts.size()) / 3
		var uvs = arrays[Mesh.ARRAY_TEX_UV]
		var walls := {}       # the wall paint colours found (quantised), for the reveals below
		var reveals := []     # [ia, ib, ic, uv] upright faces of one flat colour that weren't taken for wall
		var img := _atlas_image(src.surface_get_material(si))
		for t in tris:
			var ia: int = idx[t * 3] if idx != null else t * 3
			var ib: int = idx[t * 3 + 1] if idx != null else t * 3 + 1
			var ic: int = idx[t * 3 + 2] if idx != null else t * 3 + 2
			var a := xf * verts[ia]
			var b := xf * verts[ib]
			var cc := xf * verts[ic]
			var nrm := (b - a).cross(cc - a)
			if nrm.length() < 0.000001:
				continue
			nrm = nrm.normalized()
			var mid := (a + b + cc) / 3.0
			# What the face is, for StructureLook (Ted, Dec 1: bricks "more refined"). The shader used to judge it pixel by
			# pixel and missed half the walls. y: a plain wall (its three corners sample one column of the atlas, and
			# the gradient takes a whole storey); z: a canopy (a broad slope).
			if uvs != null:
				var ua: Vector2 = uvs[ia]
				var ub: Vector2 = uvs[ib]
				var uc: Vector2 = uvs[ic]
				var across := maxf(ua.x, maxf(ub.x, uc.x)) - minf(ua.x, minf(ub.x, uc.x))
				var run := maxf(ua.y, maxf(ub.y, uc.y)) - minf(ua.y, minf(ub.y, uc.y))
				var tall := maxf(verts[ia].y, maxf(verts[ib].y, verts[ic].y)) - minf(verts[ia].y, minf(verts[ib].y, verts[ic].y))
				var col := fposmod(ua.x * 8.0, 1.0) * 128.0
				var one := across < 0.006 and ((col > 25.0 and col < 33.0) or (col > 57.0 and col < 65.0))
				if absf(nrm.y) < 0.3 and one and run < tall * 0.45:
					for v in [ia, ib, ic]:
						mark[v * 4 + 1] = 255
					if img != null:
						walls[_paint_key(img, (ua + ub + uc) / 3.0)] = true
						walls[_cell_key((ua + ub + uc) / 3.0)] = true
					continue   # (a wall is never a window: the test below, which reads facing backwards, took end walls for glass)
				elif absf(nrm.y) < 0.3 and across < 0.006 and img != null:
					reveals.append([ia, ib, ic, (ua + ub + uc) / 3.0])
				elif absf(nrm.y) > 0.25 and absf(nrm.y) < 0.93 and (b - a).cross(cc - a).length() > 0.12:
					for v in [ia, ib, ic]:
						mark[v * 4 + 2] = 255
			if absf(nrm.y) > 0.3 or mid.y < 0.3 or mid.y > core.end.y:
				continue
			var ax := 0 if absf(nrm.x) > absf(nrm.z) else 2
			var wall: float = core.end[ax] if nrm[ax] > 0.0 else core.position[ax]   # (the wall it faces out of)
			var depth := absf(wall - mid[ax])
			var inside: bool = mid[ax] < core.end[ax] - 0.02 and mid[ax] > core.position[ax] + 0.02
			if inside and depth > 0.04 and depth < 0.7 and absf(nrm[ax]) > 0.9:
				for v in [ia, ib, ic]:
					if mark[v * 4 + 1] == 0:
						mark[v * 4] = 255
		# The reveals: the inside faces of door and window openings (Ted, Dec 3: "zero brick texture - just rectangles
		# that match the general building color"). They're painted the wall's colour but from another column of
		# the atlas cell, so the test above passed them by. An upright face of one flat colour that matches a wall
		# paint of this building is brick too (doors, frames and signs spread their UVs or are other colours).
		for r in reveals:
			if (walls.has(_paint_key(img, r[3])) or walls.has(_cell_key(r[3]))) and mark[r[0] * 4] == 0:
				for v in [r[0], r[1], r[2]]:
					mark[v * 4 + 1] = 255
		arrays[Mesh.ARRAY_CUSTOM0] = mark
		TownFronts.cut(arrays, base if base > 0.0 else xf.basis.get_scale().x, knobs)
		var fmt := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	return out


static var _atlas_images := {}


# The town atlas as an Image (decompressed, cached), or null if the material has no texture to read.
static func _atlas_image(m: Material) -> Image:
	if not m is BaseMaterial3D or (m as BaseMaterial3D).albedo_texture == null:
		return null
	var tex: Texture2D = (m as BaseMaterial3D).albedo_texture
	if not _atlas_images.has(tex.resource_path):
		var im := tex.get_image()
		if im != null:
			im = im.duplicate()
			if im.is_compressed():
				im.decompress()
		_atlas_images[tex.resource_path] = im
	return _atlas_images[tex.resource_path]


# Which of the atlas's 8 x 4 colour cells a UV is in (as a key that can't be taken for a colour's).
static func _cell_key(uv: Vector2) -> int:
	return -1 - (int(fposmod(uv.x, 1.0) * 8.0) + 8 * int(fposmod(uv.y, 1.0) * 4.0))


# A paint colour at a UV, quantised so the same paint matches (5 bits a channel).
static func _paint_key(img: Image, uv: Vector2) -> int:
	var c := img.get_pixel(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1),
			clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
	return (int(c.r * 31.0 + 0.5) << 10) | (int(c.g * 31.0 + 0.5) << 5) | int(c.b * 31.0 + 0.5)


# Christmas lights when it snows: a string wound round every tree and one along a town building's top band.
static func _add_festive(id: String, holder: Node3D, extra_scale: Vector3) -> void:
	var walls: Array = load("res://scripts/town_buildings.gd").core(id, extra_scale) if id.begins_with("city/building") else []
	load("res://scripts/tree_lights.gd").add(id, holder, extra_scale, walls)


static func _add_grime(node: Node, look := 0, still := true, comes_clean := false) -> void:
	if not grime_on and look == 0 and not comes_clean:
		return   # (Low graphics: no grime; a chosen look still shows)
	var seats := LookLayer.spots_of(node, look)
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if mi.get_meta("no_grime", false):
			if look in [3, 6] and str(mi.name).to_lower().contains("glass"):
				mi.material_overlay = LookLayer.layer(look, 3, still, seats)   # (sooted panes, frosted panes)
			continue   # (glass, brass, flames, lettering: dirt blotches over glass or a glow turn it to mud)
		var lk := 1 if look == 0 and (comes_clean or mi.get_meta("clean", false)) else look   # (food, tableware, wax: fine_kit.gd: the blotches are for wood and stone)
		if look > 0:
			_own_look(mi, look, Color.WHITE, still, seats)
		mi.material_overlay = overlay_for(mi, lk, Color.WHITE, still, seats)
		mi.set_meta("grime", [lk, still])
	load("res://scripts/finish_land.gd").dress(node, 1 if look == 0 and comes_clean else look)   # (cards cut from a picture take a look in their own shader)


# Any structure in a chosen colour (Ted's wife, Nov 27: "give all structure blocks the ability to change their
# look and/or color"): the grime overlay multiplies it in, per piece, so the shared materials stay shared. Rugs
# keep their own recolour (recolor(), the pattern turned to the hue). White leaves it as it comes.
static func tint(node: Node, color: Color, look := 0) -> void:
	var seats := LookLayer.spots_of(node, look)
	for c in node.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = c
		if _is_extra(gi, node):
			continue   # (lamps, street-name signs, bulbs: a colour is for the model, not what lights it up: Ted, Dec 2)
		if gi.has_meta("cards"):
			continue   # (dressed below)
		if gi.has_meta("colored_as"):   # (a sign: its boards or its paper change, white too, and what lies over it stays as it is: Dec 29)
			ChoirColors.paint_parts([gi], gi.get_meta("colored_as"), 0, color)
			continue
		var had := gi.material_overlay != null
		var lk := 1 if look == 0 and gi.get_meta("clean", false) else look   # (no blotches on a clean mesh: as _add_grime)
		# (Low graphics has no grime: this still tints, clean)
		if had and look > 0:
			_own_look(gi, look, color, true, seats)
		gi.material_overlay = overlay_for(gi, lk if had else maxi(look, 1), color, true, seats)
	load("res://scripts/finish_land.gd").dress(node, look, color)


# Is this part one of the things added to a model (a traffic light's lamps and street signs, festive bulbs...)?
static func _is_extra(n: Node, root: Node) -> bool:
	var at := n
	while at != null and at != root:
		if at.has_meta("extra") or at.get_script() != null and at is Node3D and not (at is GeometryInstance3D) and not at.has_meta("own_look"):
			return true
		at = at.get_parent()
	return false


static func _load() -> void:
	if not _order.is_empty():
		return
	var f := FileAccess.open(CATALOG, FileAccess.READ)
	if f == null:
		push_error("model catalog missing: " + CATALOG)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		return
	for e in parsed:
		_all[e["id"]] = e
		_order.append(e["id"])


static func has(id: String) -> bool:
	_load()
	return _all.has(id)


static func entry(id: String) -> Dictionary:
	_load()
	return _all.get(id, {})


static func ids(kind := "") -> Array:
	_load()
	if kind == "":
		return _order.duplicate()
	return _order.filter(func(i): return _all[i]["kind"] == kind)


static func is_structure(id: String) -> bool:
	return entry(id).get("kind", "") == "structure"


# Names of our own for models whose catalog name is another piece's too (Ted, Dec 21: no two rows of Creative's
# palette may read the same; tests/test_creative_menus.gd checks).
const LABELS := {
	"dungeon/wall": "Wall (dungeon stone)", "restaurant/wall": "Wall (kitchen)",
	"dungeon/wall_doorway": "Wall doorway (dungeon stone)", "restaurant/wall_doorway": "Wall doorway (kitchen)",
	"dungeon/wall_half": "Wall half (dungeon stone)", "restaurant/wall_half": "Wall half (kitchen)",
	"dungeon/wall_window_closed": "Wall window closed (dungeon stone)", "restaurant/wall_window_closed": "Wall window closed (kitchen)",
	"dungeon/wall_window_open": "Wall window open (dungeon stone)", "restaurant/wall_window_open": "Wall window open (kitchen)",
	"dungeon/pillar": "Pillar (dungeon)", "halloween/pillar": "Pillar (graveyard)", "halloween/shrine": "Stone shrine (graveyard)",
	"halloween/candle": "Candle on a dish", "halloween/candle_melted": "Candle melted on a dish",
	"halloween/candle_triple": "Candle triple on dishes", "halloween/candle_thin": "Candle thin on a dish",
	"dungeon/plate": "Plate (pewter)", "restaurant/plate": "Plate (white)",
	"dungeon/plate_small": "Plate small (pewter)", "restaurant/plate_small": "Plate small (white)",
	"dungeon/table_medium": "Table medium (heavy planks)", "furniture/table_medium": "Table medium (turned legs)",
	"dungeon/table_small": "Table small (heavy planks)", "furniture/table_small": "Table small (turned legs)",
	"halloween/bench": "Bench (old plank)", "city/bench": "Park bench", "city/bush": "Bush in a pot",
	"furniture/chair_A": "Chair A (blue cushion)", "restaurant/chair_A": "Chair A (orange, diner)",
	"furniture/chair_B": "Chair B (blue cushion)", "restaurant/chair_B": "Chair B (plain wood)",
	"furniture/chair_stool": "Stool (blue cushion)", "restaurant/chair_stool": "Stool (orange, diner)",
	"restaurant/crate": "Crate (open, empty)",
	"furniture/book_single": "Single book",   # (a prop again: Ted, Dec 21)
}


static func label(id: String) -> String:
	return LABELS[id] if LABELS.has(id) else entry(id).get("label", id)


static func category(id: String) -> String:
	if is_ground(id):
		return "Ground"
	return entry(id).get("cat", "")


# Floors, roads, paths and dirt (Creative's "Ground" list, with ice).
static func is_ground(id: String) -> bool:
	var name := id.get_slice("/", 1)
	if name == "bed_floor" or not is_structure(id):
		return false
	return name.begins_with("road_") or name.begins_with("floor_") or name.begins_with("path_") or name.begins_with("sidewalk")


# The pieces maps are built out of by the hundred or the thousand: floors, roads, walls, fences, stairs. They're
# never rounded out (model_smooth.gd): their worn edges are real curves, but a floor tile that goes from 66
# triangles to 250 took one town map (4,755 tiles) from 1.06 to 1.94 million triangles, to round off edges you
# look down on from two metres up. (Nov 27 audit, measured on Sara's maps.)
static func is_building_block(id: String) -> bool:
	if not is_structure(id):
		return false
	var name := id.get_slice("/", 1)
	return is_ground(id) or name.begins_with("wall") or name.begins_with("fence") or name.begins_with("stairs") \
			or name.begins_with("barrier") or name.begins_with("bridge")


# Its size in metres at scale 1 (already converted to our world).
static func size(id: String) -> Vector3:
	if Refined.SIZES.has(id):
		return Refined.SIZES[id]
	var s: Array = entry(id).get("size", [1, 1, 1])
	return Vector3(s[0], s[1], s[2])


# The model, scaled to our world and stood with its bottom-centre on (0, 0, 0).
# The bare model, scaled to our world and stood with its bottom-centre on (0, 0, 0), nothing added.
static func _raw(id: String, extra_scale := Vector3.ONE) -> Node3D:
	var e := entry(id)
	var holder := Node3D.new()
	if e.is_empty():
		return holder
	if Refined.has(id):   # (rebuilt in code with real detail: refined_models.gd, Ted's wife's Nov 27 list)
		var built: Node3D = Refined.build(id)
		built.scale = extra_scale
		holder.add_child(built)
		return holder
	var scene := _scene(e["path"])
	if scene == null:
		return holder
	var model: Node3D = scene.instantiate()
	var o: Array = e["offset"]
	model.scale = Vector3.ONE * float(e["scale"]) * extra_scale
	model.position = Vector3(o[0], o[1], o[2]) * extra_scale
	holder.add_child(model)
	return holder


# Turns a model's yellow/orange leaves green (the green pines), leaving brown bark alone.
const GREEN_SHADER := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * clamp(p - 1.0, 0.0, 1.0);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb * tint.rgb;
	vec3 h = rgb2hsv(c);
	// leaves: yellow to orange and fairly bright/saturated; bark is darker brown
	float leaf = smoothstep(0.03, 0.07, h.x) * (1.0 - smoothstep(0.2, 0.26, h.x)) * smoothstep(0.35, 0.5, h.y) * smoothstep(0.3, 0.45, h.z);
	vec3 g = hsv2rgb(vec3(0.3 + (h.x - 0.12) * 0.3, min(h.y * 0.95, 0.85), h.z * 0.62));
	ALBEDO = mix(c, g, leaf);
	ROUGHNESS = 0.9;
}
"""
static var _green_shader: Shader


static func _make_green(model: Node3D) -> void:
	if _green_shader == null:
		_green_shader = load("res://scripts/shader_ahead.gd").of(GREEN_SHADER)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for si in m.mesh.get_surface_count():
			var src = m.get_active_material(si)
			if src is StandardMaterial3D:
				var sm := ShaderMaterial.new()
				sm.shader = _green_shader
				sm.set_shader_parameter("tex", src.albedo_texture)
				sm.set_shader_parameter("tint", src.albedo_color)
				m.set_surface_override_material(si, sm)


static func instance(id: String, extra_scale := Vector3.ONE, look := 0) -> Node3D:
	var e := entry(id)
	var holder := _raw(id, extra_scale)
	if holder.get_child_count() == 0:
		return holder
	var model: Node3D = holder.get_child(0)
	# (the low-poly KayKit models get the triangles to be properly round: model_smooth.gd; not on Low)
	if smooth_on and not Refined.has(id) and not is_building_block(id):
		ModelSmooth.apply(holder, extra_scale, ModelSmooth.TOLERANCE if e.get("kind", "") == "prop" else ModelSmooth.STRUCTURE_MIN_BOW)
	_mark_windows(id, holder, extra_scale)
	if festive:
		_add_festive(id, holder, extra_scale)
	_add_glow(id, holder)
	if e.get("extra", "") == "crosswalk_end" and not Refined.has(id):
		_add_crosswalk(id, holder, size(id) * extra_scale, extra_scale)
	# finer materials (nature_look.gd / structure_look.gd; Nov 24)
	if Refined.has(id):
		pass   # (its own materials)
	elif NatureLook.is_nature(id):
		NatureLook.apply(id, model, e.get("extra", ""))
	else:
		StructureLook.apply(id, model, look)
		if e.get("extra", "") == "green":
			_make_green(model)
	# (vehicles come clean, like Sara's examples, unless a look is picked; snow still settles on them)
	_add_grime(model, look, e.get("kind", "") != "prop", is_car(id))
	if id == "city/trafficlight_C":
		_drop_blank_sign(id, holder, extra_scale)
	if id.begins_with("city/trafficlight"):
		var heads := lamp_spots(id)
		if not heads.is_empty():
			var sig: Node3D = TrafficSignal.new()
			for h in heads:
				sig.heads.append([h[0] * extra_scale, h[1] * extra_scale, h[2]])
			sig.lamp_radius = h_radius(heads) * extra_scale.x
			holder.add_child(sig)
		holder.add_child(_street_signs(id, extra_scale))
	return holder


# Two green street-name signs crossed on a traffic light's pole (Wife's notes, Nov 21).
const STREETS := ["Angel Avenue", "Devil Drive"]
# How high they sit (Sara, Nov 25: they were hidden behind the walk signal box): above the lights on the short
# poles (on a little pole extension), and above the walk signal on the long-armed one.
const SIGN_HEIGHT := {"city/trafficlight_A": 3.42, "city/trafficlight_B": 3.42, "city/trafficlight_C": 2.95}
static var _no_sign := {}


# The long-armed traffic light's own street sign is blank (Sara, Nov 25: "remove the blank green sign"):
# drop its green triangles out by the pole (the lamps are far off on the arm).
static func _drop_blank_sign(id: String, holder: Node3D, extra_scale: Vector3) -> void:
	for c in holder.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if not mi.mesh is ArrayMesh:
			continue
		var key := "%s:%s" % [id, mi.name]
		if not _no_sign.has(key):
			var xf := _to_holder(mi, holder)
			xf = Transform3D(Basis.from_scale(Vector3.ONE / extra_scale), Vector3.ZERO) * xf
			_no_sign[key] = _without_sign(mi.mesh, xf)
		mi.mesh = _no_sign[key]


static func _without_sign(src: ArrayMesh, xf: Transform3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var mat := src.surface_get_material(si)
		var smat := mat as StandardMaterial3D
		var img: Image = _image_of(smat.albedo_texture) if smat != null and smat.albedo_texture != null else null
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var idx = arrays[Mesh.ARRAY_INDEX]
		var tris: int = (idx.size() if idx != null else verts.size()) / 3
		var keep := PackedInt32Array()
		for t in tris:
			var abc := [idx[t * 3] if idx != null else t * 3, idx[t * 3 + 1] if idx != null else t * 3 + 1,
					idx[t * 3 + 2] if idx != null else t * 3 + 2]
			var drop := false
			if img != null:
				var centre: Vector3 = xf * ((verts[abc[0]] + verts[abc[1]] + verts[abc[2]]) / 3.0)
				if centre.x > 1.3 and centre.y > 2.3 and centre.y < 2.8:
					var uv := (uvs[abc[0]] + uvs[abc[1]] + uvs[abc[2]]) / 3.0
					var col := img.get_pixelv(Vector2i(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1),
							clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1)))
					drop = col.g > 0.3 and col.g > col.r * 1.3 and col.g > col.b * 1.1
			if not drop:
				keep.append_array(PackedInt32Array(abc))
		arrays[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(si, mat)
	return out


static func _street_signs(id: String, extra_scale: Vector3) -> Node3D:
	# the pole: the middle of everything near the ground
	var f := PackedVector3Array()
	var bare := _raw(id)
	_collect(bare, Transform3D.IDENTITY, f)
	bare.free()
	var sum := Vector3.ZERO
	var n := 0
	for v in f:
		if v.y < 0.6:
			sum += v
			n += 1
	var pole := sum / maxi(n, 1)
	var root := Node3D.new()
	root.name = "StreetSigns"
	root.set_meta("extra", true)   # (not part of the model's own shape: tests measure without it)
	var at_y: float = SIGN_HEIGHT.get(id, 1.95)
	root.position = Vector3(pole.x, at_y, pole.z) * extra_scale
	if id == "city/trafficlight_A":   # (its pole stops at the lights: a short extension carries the signs)
		var ext := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 0.045
		cm.height = 0.75
		cm.radial_segments = 10
		ext.mesh = cm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.5, 0.45, 0.5)
		pm.metallic = 0.4
		pm.roughness = 0.45
		ext.material_override = pm
		ext.position = Vector3(0, 0.05, 0)
		root.add_child(ext)
		var cap := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radial_segments = 10   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
		sm.rings = 5
		sm.radius = 0.055
		sm.height = 0.07
		cap.mesh = sm
		cap.material_override = pm
		cap.position = Vector3(0, 0.43, 0)
		root.add_child(cap)
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.05, 0.42, 0.2)
	green.roughness = 0.5
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(0.92, 0.92, 0.9)
	var names: Array = TownFronts.street_names()   # (the map piece's own "streets", or the two standard names)
	for k in 2:
		var arm := Node3D.new()
		arm.position.y = 0.2 * k
		arm.rotation.y = PI / 2 * k
		root.add_child(arm)
		var off := Vector3(0.47 * (1.0 if k == 0 else -1.0), 0, 0)   # (hanging off the pole, so it doesn't hide the name)
		var plate := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.95, 0.19, 0.025)
		plate.mesh = b
		plate.material_override = green
		plate.position = off
		arm.add_child(plate)
		var rim := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(0.97, 0.21, 0.008)   # (it was 2.5 mm behind the plate's face and flickered at a distance: Ted, Dec 2)
		rim.mesh = rb
		rim.material_override = edge
		rim.position = off
		arm.add_child(rim)
		for side in [1.0, -1.0]:
			var t := Label3D.new()
			t.text = names[k]
			t.font_size = 40
			t.pixel_size = TownFronts.street_pixel_size(names[k])
			t.outline_size = 0
			t.modulate = Color(1, 1, 1)
			t.double_sided = false
			t.position = off + Vector3(0, 0, 0.03 * side)   # (it was 1 mm off the plate, and flickered: Ted, Dec 2)
			t.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
			t.rotation.y = 0.0 if side > 0.0 else PI
			arm.add_child(t)
	return root


# ---- traffic lights: where the painted lamps are ----
# Found from the model itself: triangles whose spot on the texture is red or green, grouped into
# small patches (big green patches are street signs). Each red lamp pairs with the nearest green.
const TrafficSignal = preload("res://scripts/traffic_signal.gd")
const Lamp = preload("res://scripts/lamp.gd")
static var Refined: GDScript:
	get:
		if Refined == null:
			Refined = load("res://scripts/refined_models.gd")
		return Refined
static var NatureLook: GDScript:
	get:
		if NatureLook == null:
			NatureLook = load("res://scripts/nature_look.gd")
		return NatureLook
const StructureLook = preload("res://scripts/structure_look.gd")
static var ModelSmooth: GDScript:
	get:
		if ModelSmooth == null:
			ModelSmooth = load("res://scripts/model_smooth.gd")
		return ModelSmooth
static var TownFronts: GDScript:
	get:
		if TownFronts == null:
			TownFronts = load("res://scripts/town_fronts.gd")
		return TownFronts
static var _lamp_cache := {}
static var _images := {}


static func lamp_spots(id: String) -> Array:
	if _lamp_cache.has(id):
		return _lamp_cache[id]
	var reds := []
	var greens := []
	var node := _raw(id)
	_scan_lamps(node, Transform3D.IDENTITY, reds, greens)
	node.free()
	var red_spots := _patches(reds)
	var green_spots := _patches(greens)
	var heads := []
	for r in red_spots:
		var best = null
		for g in green_spots:
			if r[0].distance_to(g[0]) < 0.9 and (best == null or r[0].distance_to(g[0]) < r[0].distance_to(best[0])):
				best = g
		if best != null:
			heads.append([r[0], best[0], ((r[1] + best[1]) * 0.5).normalized(), maxf(r[2], best[2])])
	_lamp_cache[id] = heads
	return heads


static func h_radius(heads: Array) -> float:
	var r := 0.0
	for h in heads:
		r = maxf(r, h[3])
	return clampf(r * 0.5, 0.05, 0.14)


static func _scan_lamps(node: Node, xf: Transform3D, reds: Array, greens: Array) -> void:
	if node is Node3D:
		xf = xf * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh is ArrayMesh:
		var mesh: ArrayMesh = (node as MeshInstance3D).mesh
		for si in mesh.get_surface_count():
			var mat := mesh.surface_get_material(si) as StandardMaterial3D
			if mat == null or mat.albedo_texture == null:
				continue
			var img := _image_of(mat.albedo_texture)
			if img == null:
				continue
			var arrays := mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var idx = arrays[Mesh.ARRAY_INDEX]
			var tri_count: int = (idx.size() if idx != null else verts.size()) / 3
			for t in tri_count:
				var a: int = idx[t * 3] if idx != null else t * 3
				var b: int = idx[t * 3 + 1] if idx != null else t * 3 + 1
				var c: int = idx[t * 3 + 2] if idx != null else t * 3 + 2
				var uv := (uvs[a] + uvs[b] + uvs[c]) / 3.0
				var px := Vector2i(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1),
						clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
				var col := img.get_pixelv(px)
				var is_red := col.r > 0.6 and col.g < 0.3 and col.b < 0.3
				var is_green := col.g > 0.45 and col.r < 0.35 and col.b < 0.55
				if not (is_red or is_green):
					continue
				var p0: Vector3 = xf * verts[a]
				var p1: Vector3 = xf * verts[b]
				var p2: Vector3 = xf * verts[c]
				var n := (p2 - p0).cross(p1 - p0)   # (Godot's front faces wind clockwise)
				if n.length() < 0.000001:
					continue
				(reds if is_red else greens).append([(p0 + p1 + p2) / 3.0, n.normalized()])
	for ch in node.get_children():
		_scan_lamps(ch, xf, reds, greens)


static func _image_of(tex: Texture2D) -> Image:
	var key := tex.resource_path
	if not _images.has(key):
		var img := tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_images[key] = img
	return _images[key]


# Group points into patches (within 0.2 m of each other); keep the small ones: [centre, facing, size]
static func _patches(pts: Array) -> Array:
	var groups := []
	for p in pts:
		var placed := false
		for g in groups:
			if g[0].distance_to(p[0]) < 0.2:
				g[2].append(p)
				g[0] = (g[0] * (g[2].size() - 1) + p[0]) / g[2].size()
				placed = true
				break
		if not placed:
			groups.append([p[0], p[1], [p]])
	var out := []
	for g in groups:
		var box := AABB(g[2][0][0], Vector3.ZERO)
		var facing := Vector3.ZERO
		for p in g[2]:
			box = box.expand(p[0])
			facing += p[1]
		if box.size.length() < 0.45:
			out.append([g[0], facing.normalized() if facing.length() > 0.01 else Vector3.FORWARD, box.size.length()])
	return out


# ---- car lights (a map option per car) ----
static func is_car(id: String) -> bool:
	return id.begins_with("city/car_")


# Headlights shining ahead (+Z is a car's front) and red tail lights.
# (Sara, Nov 28: "The vehicles have togglable lights, but they are not well done. They are rectangular and
# visible and the two headlights give off a single beam of light instead of two distinct ones. The tail lights
# are causing a weird reflection in the middle of the back of the car." They were four glowing rectangles put
# where a car's lamps roughly are, one beam from the middle of the nose and one red light behind the boot.)
# Now every lamp the vehicle really has lights up: its own lens glows (a round disc laid on it), each headlight
# throws its own beam, and each tail light is a small red glow of its own that puts no shine on the paint.
static func car_lights(id: String, extra_scale := Vector3.ONE) -> Node3D:
	var n := Node3D.new()
	var lamps := _vehicle_lamps(id)
	for front in [true, false]:
		var col := Color(1.0, 0.95, 0.8) if front else Color(1.0, 0.08, 0.05)
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 3.5 if front else 2.5
		for lamp in lamps["head" if front else "tail"]:
			var at: Vector3 = (lamp[0] as Vector3) * extra_scale
			var r: float = float(lamp[1]) * minf(extra_scale.x, extra_scale.y)
			var facing := 1.0 if front else -1.0
			var lens := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = r
			disc.bottom_radius = r
			disc.height = 0.012
			disc.radial_segments = 16
			disc.rings = 1
			lens.mesh = disc
			lens.material_override = m
			lens.rotation.x = PI * 0.5
			lens.position = at + Vector3(0, 0, facing * 0.012)
			if lamp.size() > 2:   # (a lamp that isn't round, Dec 29: its own lens, a hair bigger, glows instead of a disc)
				lens.mesh = lamp[2]
				lens.transform = Transform3D(Basis.from_scale(extra_scale), Vector3.ZERO) * (lamp[3] as Transform3D)
				lens.visible = lamp[4]
				m.grow = true
				m.grow_amount = 0.002
			lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(lens)
			if front:
				var beam := SpotLight3D.new()
				beam.light_color = Color(1.0, 0.95, 0.85)
				beam.light_energy = 5.0
				beam.spot_range = 20.0
				# (two beams you can tell apart: narrow, brightest down the middle, each turned a little outward)
				beam.spot_angle = 12.0
				beam.spot_angle_attenuation = 1.6
				beam.light_specular = 0.2
				beam.position = at + Vector3(0, 0, 0.1)
				beam.rotation = Vector3(-0.1, PI + 0.07 * signf(at.x) * float(absf(at.x) > 0.2), 0)   # (lights shine along -Z: turned round to face the front)
				n.add_child(beam)
			else:
				var tail := OmniLight3D.new()
				tail.light_color = Color(1.0, 0.1, 0.05)
				tail.light_energy = 0.35
				tail.omni_range = 1.8
				tail.light_specular = 0.0   # (no red glare on the boot)
				tail.position = at + Vector3(0, 0, -0.3)
				n.add_child(tail)
	return n


# Where a vehicle's lamps are, in its own space: {"head": [[where, radius], ...], "tail": [...]} (for lamps marked "whole_lens"
# also the lens's mesh, its place, and whether this lamp is the one that shows it: both sides are one mesh), read off the
# lens meshes vehicles.gd marks ("lamps"): the ones at the front are headlights, the ones behind tail lights.
static var _lamp_spots := {}


static func _vehicle_lamps(id: String) -> Dictionary:
	if _lamp_spots.has(id):
		return _lamp_spots[id]
	var out := {"head": [], "tail": []}
	var holder := _raw(id)
	for c in holder.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if not mi.has_meta("lamps") or mi.mesh == null:
			continue
		var xf := _to_holder(mi, holder)
		var groups := {}   # "side|end" -> [points]
		for v in mi.mesh.get_faces():
			var pt: Vector3 = xf * v
			var key := "%d|%d" % [0 if absf(pt.x) < 0.2 else (1 if pt.x > 0.0 else -1), 1 if pt.z >= 0.0 else -1]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(pt)
		for key in groups:
			var pts: Array = groups[key]
			var mid := Vector3.ZERO
			for pt in pts:
				mid += pt
			mid /= pts.size()
			var reach := 0.0
			for pt in pts:
				reach = maxf(reach, Vector2((pt as Vector3).x - mid.x, (pt as Vector3).y - mid.y).length())
			var lamp := [mid, clampf(reach, 0.04, 0.25)]
			if mi.has_meta("whole_lens"):
				lamp.append_array([mi.mesh, xf, key == groups.keys()[0]])
			out["head" if str(key).ends_with("|1") else "tail"].append(lamp)
	holder.free()
	_lamp_spots[id] = out
	return out


# A plain road with the crosswalk painted near one end (the city pack only has it in the middle,
# which looks odd at junctions). Turn the piece to put it at the other end.
static var _road_top := {}


# Painted right on the road (Sara, Nov 25: they floated at the height of the curbs): flat quads a hair above
# the asphalt, found by looking straight down onto the model's own road surface.
static func _add_crosswalk(id: String, holder: Node3D, s: Vector3, extra_scale: Vector3) -> void:
	if not _road_top.has(id):
		var f := PackedVector3Array()
		var bare := _raw(id)
		_collect(bare, Transform3D.IDENTITY, f)
		bare.free()
		var z0 := size(id).z * 0.3
		var top := -1.0
		for t in range(0, f.size() - 2, 3):
			var hit = Geometry3D.ray_intersects_triangle(Vector3(0.0, 50.0, z0), Vector3.DOWN, f[t], f[t + 1], f[t + 2])
			if hit != null:
				top = maxf(top, (hit as Vector3).y)
		_road_top[id] = top if top >= 0.0 else size(id).y
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.9, 0.86)
	m.roughness = 0.85
	var stripe := PlaneMesh.new()
	stripe.size = Vector2(s.x * 0.075, s.z * 0.28)
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = stripe
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3((i - 2.5) * s.x * 0.147, _road_top[id] * extra_scale.y + 0.006, s.z * 0.5 - s.z * 0.2)
		holder.add_child(mi)


const FLICKER_SPEEDS := 10.0   # a flickering street light's speed setting: 1 (slow) .. 10 (the old speed, the fastest safe)


# Lit things (torches, candles, lanterns, jack-o'-lanterns, street lights) give off a little light,
# which matters on dusk and night maps.
const LIT := {"torch_lit": Color(1.0, 0.6, 0.25), "candle_lit": Color(1.0, 0.75, 0.4), "candle_thin_lit": Color(1.0, 0.75, 0.4),
		"lantern_standing": Color(1.0, 0.7, 0.35), "lantern_hanging": Color(1.0, 0.7, 0.35), "post_lantern": Color(1.0, 0.7, 0.35),
		"post_lantern_base": Color(1.0, 0.7, 0.35),
		"pumpkin_orange_jackolantern": Color(1.0, 0.55, 0.15), "pumpkin_yellow_jackolantern": Color(1.0, 0.7, 0.2),
		"skull_candle": Color(1.0, 0.7, 0.35), "shrine_candles": Color(1.0, 0.75, 0.4), "plaque_candles": Color(1.0, 0.75, 0.4),
		"streetlight": Color(1.0, 0.9, 0.7), "shelf_small_candles": Color(1.0, 0.75, 0.4)}


# Its name in LIT (the flickering street light and the standing lantern's other frames go by the plain one's).
static func _lit_name(id: String) -> String:
	var name := id.get_slice("/", 1).trim_suffix("_flicker")
	if name.begins_with("lantern_standing_"):
		name = "lantern_standing"   # (the standing lantern in its other frames: lanterns.gd)
	return name


# It gives off light of its own (so Creative offers its Brightness slider: light_dim.gd).
static func is_lit(id: String) -> bool:
	return LIT.has(_lit_name(id))


static func _add_glow(id: String, holder: Node3D) -> void:
	var name := _lit_name(id)
	var bad_bulb: bool = entry(id).get("extra", "") == "flicker"   # (a street light that flickers: Ted's wife, Nov 27)
	if not LIT.has(name):
		return
	var s := size(id)
	var l := OmniLight3D.new()
	l.light_color = LIT[name]
	l.light_energy = 1.6 if name == "streetlight" else 0.9
	l.omni_range = 9.0 if name == "streetlight" else 4.5
	# street lights and lantern posts have a daylight sensor (on at dusk); candles and torches are just lit
	var lamp := Lamp.new()
	lamp.position.y = s.y * 0.8
	var built: Node3D = holder.get_child(0) if holder.get_child_count() > 0 else null
	if built != null and built.has_meta("light_color"):
		# a rebuilt lantern (lanterns.gd): the light is its flame's, coloured by its glass, and it sits at the
		# flame; no glint of it on the glass and no haze round it (as main.make_lamp: Ted's "orbs", Nov 29)
		l.light_color = built.get_meta("light_color")
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		var spots: Array = built.get_meta("flame_spots", [])
		if not spots.is_empty():
			lamp.position = built.transform * (spots[0] as Vector3)
	# (RL 27 note 7: a flickering street light is an option of the street light, with its own speed 1-10 (key
	# "flicker"; 10, the old one's, is as fast as the lamp's flicker safety allows); an old map's has no key: 10)
	var hz := 0.0
	if bad_bulb:
		hz = clampf(float(piece.get("flicker", FLICKER_SPEEDS)), 1.0, FLICKER_SPEEDS) / FLICKER_SPEEDS * Lamp.MAX_RATE
	lamp.setup(l, name in ["streetlight", "post_lantern", "post_lantern_base", "lantern_standing"], hz, bad_bulb)
	holder.add_child(lamp)


static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path) as PackedScene
	return _scenes[path]


# The model's real shape as triangles (so doorways, arches and stairs work), for a structure's collision.
# Scaled by extra_scale and placed like instance().
static func faces(id: String, extra_scale := Vector3.ONE) -> PackedVector3Array:
	var key := _solid_key(id)
	if not _faces.has(key):
		var out := PackedVector3Array()
		# (the bare model: the same solid shape on every screen whatever the graphics setting, and none of the
		# trimmings instance() adds, like Christmas lights or painted crosswalk stripes)
		var style: int = Refined.style
		if key == id:
			Refined.style = 0   # (or it would be that of whichever style is asked for first: lantern posts have frames of four shapes, and only the first has a plain solid)
		var node := _raw(id)
		Refined.style = style
		_collect(node, Transform3D.IDENTITY, out)
		node.free()
		out = TownFronts.solid_faces(id, out)   # (the town buildings' back bars and patches are cut away: nothing to bump)
		if id.begins_with("city/road"):
			out = _flatten_paint(out)
		_faces[key] = out
	if extra_scale == Vector3.ONE:
		return _faces[key]
	var scaled := PackedVector3Array()
	scaled.resize(_faces[key].size())
	var i := 0
	for v in _faces[key]:
		scaled[i] = v * extra_scale
		i += 1
	return scaled


# What a model's solid shape is kept under: the style is part of it where a style is another shape (a crosswalk's
# curbs, Dec 24; a water tower's tank). Every other style is only paint, or a lantern's frame.
static func _solid_key(id: String) -> String:
	return "%s#%d" % [id, Refined.style] if Refined.style > 0 and (id.begins_with("city/road_") or id == "city/watertower") and not styles(id).is_empty() else id


# The road's painted lines stand 2 cm proud of the asphalt (0.33 vs 0.31), enough for a prop or a disguised
# demon to snag on them (playtest, Nov 26). The collision gets them pressed flat into the road; you still
# see them. Their sides become slivers with no area, which are dropped.
const PAINT_LOW := 0.305
const PAINT_HIGH := 0.345
const ROAD_TOP := 0.31


static func _flatten_paint(f: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, f.size() - 2, 3):
		var tri := [f[i], f[i + 1], f[i + 2]]
		for k in 3:
			if tri[k].y > PAINT_LOW and tri[k].y < PAINT_HIGH:
				tri[k].y = ROAD_TOP
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]).length() > 0.00001:
			out.append_array(PackedVector3Array(tri))
	return out


static func _collect(node: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if node is Node3D:
		xf = xf * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh and not node.has_meta("no_collide"):
		for v in (node as MeshInstance3D).mesh.get_faces():
			out.append(xf * v)
	if node.has_meta("solid"):   # (solid as something plainer than what is drawn: the dumpster, Dec 27)
		for v: Vector3 in node.get_meta("solid"):
			out.append(xf * v)
	for c in node.get_children():
		_collect(c, xf, out)


# How far apart repeated copies of a structure sit (a wall extended by dragging): its own length,
# along whichever way it's longer. Stairs instead go up: each copy starts at the top of the last one
# (Ted, Nov 20), so a staircase gets longer rather than doubling up beside itself.
static func row_step(id: String, extra_scale := Vector3.ONE) -> Vector3:
	if is_ladder(id) and Ladders().step(id) != Vector3.ZERO:   # (a ladder goes on up, or back as it leans)
		return Ladders().step(id) * extra_scale
	if is_stairs(id):
		return stair_step(id) * extra_scale
	var s := size(id) * extra_scale
	return Vector3(s.x, 0, 0) if s.x >= s.z else Vector3(0, 0, s.z)


static var _ladders_gd: GDScript


static func Ladders() -> GDScript:
	if _ladders_gd == null:
		_ladders_gd = load("res://scripts/ladders.gd")
	return _ladders_gd


static func is_ladder(id: String) -> bool:
	return Ladders().is_ladder(id)


static func is_stairs(id: String) -> bool:
	return id.get_slice("/", 1).begins_with("stairs")


static var _stair_cache := {}


# Which way a staircase climbs and how high: from the model's own shape, the walkable height at each end
# of its middle line. The next flight starts where this one's top step is.
static func stair_step(id: String) -> Vector3:
	if _stair_cache.has(id):
		return _stair_cache[id]
	var s := size(id)
	var f := faces(id)
	var ends := {
		"+z": _height_at(f, Vector2(0, s.z * 0.5 - 0.15)), "-z": _height_at(f, Vector2(0, -s.z * 0.5 + 0.15)),
		"+x": _height_at(f, Vector2(s.x * 0.5 - 0.15, 0)), "-x": _height_at(f, Vector2(-s.x * 0.5 + 0.15, 0)),
	}
	# Which way it climbs is judged a quarter of the way in from each end, clear of the edges: a flight with a wall
	# along one side (stairs_wall_left / _right) has that wall's top at its edge, which looked like the climb and
	# laid the ramp across the steps, so nobody could walk up them (Ted, Dec 6).
	var mid := {
		"+z": _height_at(f, Vector2(0, s.z * 0.25)), "-z": _height_at(f, Vector2(0, -s.z * 0.25)),
		"+x": _height_at(f, Vector2(s.x * 0.25, 0)), "-x": _height_at(f, Vector2(-s.x * 0.25, 0)),
	}
	var along_z := absf(mid["+z"] - mid["-z"]) >= absf(mid["+x"] - mid["-x"])
	var step: Vector3
	if along_z:
		var up_pos: bool = ends["+z"] > ends["-z"]
		step = Vector3(0, maxf(ends["+z"], ends["-z"]), s.z * (1.0 if up_pos else -1.0))
	else:
		var up_pos: bool = ends["+x"] > ends["-x"]
		step = Vector3(s.x * (1.0 if up_pos else -1.0), maxf(ends["+x"], ends["-x"]), 0)
	_stair_cache[id] = step
	return step


# The highest surface over a spot (x, z), from a model's triangles.
static func _height_at(f: PackedVector3Array, p: Vector2) -> float:
	var best := 0.0
	for i in range(0, f.size() - 2, 3):
		var a := f[i]
		var b := f[i + 1]
		var c := f[i + 2]
		var v0 := Vector2(b.x - a.x, b.z - a.z)
		var v1 := Vector2(c.x - a.x, c.z - a.z)
		var v2 := Vector2(p.x - a.x, p.y - a.z)
		var den := v0.x * v1.y - v1.x * v0.y
		if absf(den) < 0.000001:
			continue
		var u := (v2.x * v1.y - v1.x * v2.y) / den
		var v := (v0.x * v2.y - v2.x * v0.y) / den
		if u < 0.0 or v < 0.0 or u + v > 1.0:
			continue
		best = maxf(best, a.y + u * (b.y - a.y) + v * (c.y - a.y))
	return best


# The other way across (for flat things like floors, which can be pulled out into a grid).
static func row_step2(id: String, extra_scale := Vector3.ONE) -> Vector3:
	var s := size(id) * extra_scale
	return Vector3(0, 0, s.z) if s.x >= s.z else Vector3(s.x, 0, 0)


# Flat pieces (floors, rugs, roads, paths) can be repeated both ways; walls and fences just in a row.
static func is_flat(id: String) -> bool:
	var s := size(id)
	return s.y <= 0.35 * minf(s.x, s.z)


# A structure repeated end to end (count), and for floors also side by side (count2): each copy
# exactly like the first, posts, columns and all.
# Rugs can be any colour (Sara, Nov 25): the rug's own pattern, hue-turned to the chosen colour (its light and
# dark parts stay light and dark, so stripes and borders still show).
const RECOLOR_SHADER := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 base_tint : source_color = vec4(1.0);
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * clamp(p - 1.0, 0.0, 1.0);
}
void fragment() {
	vec3 src = texture(tex, UV).rgb * base_tint.rgb;
	vec3 hs = rgb2hsv(src);
	vec3 want = rgb2hsv(tint.rgb);
	// every part takes the chosen hue; how strongly coloured follows the choice; light/dark follows the rug
	float v = clamp(hs.z * (0.35 + 0.9 * want.z), 0.0, 1.0);
	float s = clamp(mix(hs.y, want.y, 0.75), 0.0, 1.0);
	ALBEDO = hsv2rgb(vec3(want.x, s, v));
	ROUGHNESS = 0.95;
}
"""
static var _recolor_shader: Shader
static var _recolor_vc: Shader


# A piece's preset styles (a rug's patterns, a vehicle's paints, a lantern's frames and glass), by name; none for everything else.
static func styles(id: String) -> Array:
	if TownFronts.is_town(id):
		return TownFronts.styles(id)   # (the town buildings' front doors)
	return Refined.styles(id)


# How many, for the check of a map (map_data.gd `clean`): from the table of whatever has some or would have to ask its script (building_owners.gd).
static func count_styles(id: String) -> int:
	var n = load("res://scripts/building_owners.gd").STYLES.get(id)
	return n if n != null else styles(id).size()


# Before building a map piece: which style it has (and whether a rug keeps its fringe). Call it again with {}
# after, so the next thing built comes as it comes.
static var piece := {}   # the map piece being built (set_style): a flickering street light's speed (RL 27 note 7)


static func set_style(p: Dictionary) -> void:
	piece = p
	Refined.style = int(p.get("style", 0))
	Refined.fringe = p.get("fringe", true) != false
	TownFronts.piece = p   # (a town building's door style, a shop's card and lettering)


static func is_rug(id: String) -> bool:
	return id.get_slice("/", 1).begins_with("rug_")


static func recolor(node: Node, color: Color) -> void:
	if _recolor_shader == null:
		_recolor_shader = load("res://scripts/shader_ahead.gd").of(RECOLOR_SHADER)
		_recolor_vc = load("res://scripts/shader_ahead.gd").of(RECOLOR_SHADER.replace("texture(tex, UV).rgb", "COLOR.rgb"))   # (the refined rugs: their pattern is in the vertex colours)
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		var again := m.material_override as ShaderMaterial
		if again != null and again.shader == _recolor_vc:   # (picked a new colour)
			again.set_shader_parameter("tint", color)
			continue
		if again != null and again.get_shader_parameter("mode") != null:   # (the woven ones, finish_home.gd: fine_shaders.gd has a dye)
			var dm: ShaderMaterial = again if again.has_meta("dyed") else again.duplicate()
			dm.set_meta("dyed", true)
			dm.set_shader_parameter("dye", Color(color.r, color.g, color.b, 1.0))
			m.material_override = dm
			continue
		var own := m.material_override as StandardMaterial3D
		if own != null and own.vertex_color_use_as_albedo:
			var vm := ShaderMaterial.new()
			vm.shader = _recolor_vc
			vm.set_shader_parameter("tint", color)
			m.material_override = vm
			continue
		for si in m.mesh.get_surface_count():
			var src = m.mesh.surface_get_material(si)
			if src is StandardMaterial3D:
				var sm := ShaderMaterial.new()
				sm.shader = _recolor_shader
				sm.set_shader_parameter("tex", src.albedo_texture)
				sm.set_shader_parameter("base_tint", src.albedo_color)
				sm.set_shader_parameter("tint", color)
				m.set_surface_override_material(si, sm)


# Square floor tiles whose pattern isn't the same every quarter turn (Ted's wife, Nov 27: "you can tell if the
# piece was going the same direction as the neighboring ones or if it was rotated 90 degrees"): each tile is
# turned back by the piece's quarter turns, so its pattern always lines up with the world's. (Square: the
# collision is the same either way.)
const WORLD_ALIGNED := ["dungeon/floor_tile_small", "dungeon/floor_tile_small_broken_A", "dungeon/floor_tile_small_broken_B",
		"dungeon/floor_tile_small_decorated", "dungeon/floor_tile_small_weeds_A", "dungeon/floor_tile_small_weeds_B",
		"dungeon/floor_tile_large", "dungeon/floor_tile_large_rocks"]


static func _align_turn(id: String, extra_scale: Vector3, world_yaw: float) -> float:
	if not id in WORLD_ALIGNED or not is_equal_approx(extra_scale.x, extra_scale.z):
		return 0.0
	return -roundf(world_yaw / (PI * 0.5)) * PI * 0.5


static func make_row(id: String, extra_scale := Vector3.ONE, count := 1, count2 := 1, look := 0, batched := false, world_yaw := 0.0) -> Node3D:
	var turn := _align_turn(id, extra_scale, world_yaw)
	if count <= 1 and count2 <= 1:
		var one := make_structure(id, extra_scale, look)
		if turn != 0.0:
			var holder := Node3D.new()   # (the piece keeps its own turn; only the tile inside turns back)
			one.rotation.y = turn
			holder.add_child(one)
			return holder
		return one
	if batched and count * count2 >= BATCH_FROM:
		var b := _batched_row(id, extra_scale, count, count2, look, turn)
		if b:
			return b
	var row := Node3D.new()
	var step := row_step(id, extra_scale)
	var step2 := row_step2(id, extra_scale)
	for j in maxi(count2, 1):
		for i in maxi(count, 1):
			var b := make_structure(id, extra_scale, look)
			b.position = step * i + step2 * j
			b.rotation.y = turn
			row.add_child(b)
	return row


# A long row (or a whole floor) of the same piece, in a game (Nov 26 performance audit: the Town map's
# floor was 2,362 tiles, each its own object to cull and draw). Each mesh of the piece becomes one
# MultiMesh holding every copy, so the graphics card gets one draw per mesh instead of one per tile.
# The collision is exactly what the separate copies had. Only plain pieces (meshes, no lights, signals
# or anything with a script); stairs and city buildings keep their extra ramps and cores the usual way.
const BATCH_FROM := 4
static var _baked := {}


static func _batched_row(id: String, extra_scale: Vector3, count: int, count2: int, look: int, turn := 0.0) -> Node3D:
	if Brush.MODELS.has(id) or id.begins_with("dungeon/banner_") or is_rug(id) or is_stairs(id) or id.begins_with("city/building") or is_ladder(id) 			or load("res://scripts/door_sets.gd").BUILDERS.has(id):   # (a batched row has no Door node or ladder marker)
		return null
	var tmpl := instance(id, extra_scale, look)
	var parts := []
	if not _plain_parts(tmpl, tmpl, parts):
		tmpl.free()
		return null
	var body := StaticBody3D.new()
	var step := row_step(id, extra_scale)
	var step2 := row_step2(id, extra_scale)
	var offsets := []
	for j in maxi(count2, 1):
		for i in maxi(count, 1):
			offsets.append(step * i + step2 * j)
	for part in parts:
		var mi: MeshInstance3D = part[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _baked_mesh(mi)
		mm.instance_count = offsets.size()
		load("res://scripts/multi_fill.gd").fill(mm, offsets.map(func(o): return Transform3D(Basis(Vector3.UP, turn), o) * part[1]))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if DisplayServer.get_name() == "headless":   # (for the tests: without a window the engine keeps no places for a MultiMesh)
			mmi.set_meta("spots", offsets.map(func(o: Vector3) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn), o) * part[1]))
		mmi.material_override = mi.material_override
		mmi.material_overlay = mi.material_overlay
		mmi.set_meta("part", str(mi.name))   # (what it is made of: _surface_of)
		if mi.has_meta("lays_look"):
			mmi.set_meta("lays_look", true)
		mmi.cast_shadow = mi.cast_shadow
		body.add_child(mmi)
	tmpl.free()
	var shape := _shape(id, extra_scale)
	for o in offsets:
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = o
		body.add_child(cs)
	return body


# The piece's meshes and where each sits, or false if it has anything else (a light, a script...).
static func _plain_parts(n: Node, holder: Node, out: Array) -> bool:
	if n.get_script() != null or not (n.get_class() == "Node3D" or n.get_class() == "MeshInstance3D"):
		return false
	if not (n as Node3D).visible:
		return true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out.append([n, _to_holder(n, holder)])
	for c in n.get_children():
		if not _plain_parts(c, holder, out):
			return false
	return true


# The mesh with any per-surface materials the looks gave it built in (a MultiMesh can't override them).
static func _baked_mesh(mi: MeshInstance3D) -> Mesh:
	var overrides := []
	var any := false
	for si in mi.mesh.get_surface_count():
		var m := mi.get_surface_override_material(si)
		overrides.append(m.get_instance_id() if m else 0)
		any = any or m != null
	if not any:
		return mi.mesh
	var key := "%d:%s" % [mi.mesh.get_instance_id(), overrides]
	if not _baked.has(key) and mi.mesh is ArrayMesh:
		var copy: ArrayMesh = mi.mesh.duplicate(false)
		for si in copy.get_surface_count():
			if mi.get_surface_override_material(si):
				copy.surface_set_material(si, mi.get_surface_override_material(si))
		_baked[key] = copy
	return _baked.get(key, mi.mesh)


# What you bump into: the model as drawn, or, where that is thousands of triangles within an arm's length (a hydrant 7,484),
# the plain shape tools/make_model_solids.gd baked for it, within 3 cm (Dec 26: one step beside such a thing took the
# physics up to 0.2 s). A model that has changed since (another number of triangles) is solid as drawn until it is baked again.
const SOLIDS := "res://assets/model_solids.res"
static var _plain = null   # id -> {"n": triangles it was made from, "v": corners, "i": three a triangle}


static func solid_faces(id: String, extra_scale := Vector3.ONE) -> PackedVector3Array:
	if _plain == null:
		_plain = (load(SOLIDS) as Resource).get_meta("kinds", {}) if ResourceLoader.exists(SOLIDS) else {}
	var k = _plain.get(id)
	if k == null or _solid_key(id) != id or int(k["n"]) != faces(id).size() / 3:
		return faces(id, extra_scale)
	var out := PackedVector3Array()
	out.resize(k["i"].size())
	for i in out.size():
		out[i] = k["v"][k["i"][i]] * extra_scale
	return out


# Bumpers, hub caps, bolts: nothing to step up onto from beside it, or running round it is one long hop (player.gd _try_step_up).
static func no_foothold(id: String) -> bool:
	return is_car(id) or id.begins_with("village/wagon_") or id == "city/firehydrant" or id.begins_with("city/trafficlight") or id.begins_with("city/streetlight")


static func _shape(id: String, extra_scale: Vector3) -> ConcavePolygonShape3D:
	var key := "%s@%s" % [_solid_key(id), extra_scale]
	if not _shapes.has(key):
		var made := ConcavePolygonShape3D.new()
		made.set_faces(solid_faces(id, extra_scale))
		made.backface_collision = true
		_shapes[key] = made
	return _shapes[key]


# A solid structure: the model plus collision matching its real shape.
static func make_structure(id: String, extra_scale := Vector3.ONE, look := 0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var inst := instance(id, extra_scale, look)
	body.add_child(inst)
	var cs := CollisionShape3D.new()
	cs.shape = _shape(id, extra_scale)
	body.add_child(cs)
	var crown := load("res://scripts/classic_props.gd").crown_collider(inst, body) as CollisionShape3D   # (land on a tree's leaves)
	if crown != null:
		body.add_child(crown)
	if is_stairs(id):
		body.add_child(_stair_ramp(id, extra_scale))
	if id.begins_with("city/building"):
		for core in _building_core(id, extra_scale):
			body.add_child(core)
		for ab: AABB in load("res://scripts/town_buildings.gd").roof_boxes(id, extra_scale):   # (the air conditioners on its roof: Dec 21)
			var unit := CollisionShape3D.new()
			unit.shape = BoxShape3D.new()
			(unit.shape as BoxShape3D).size = ab.size
			unit.position = ab.get_center()
			body.add_child(unit)
	if no_foothold(id):
		body.set_meta("no_foothold", true)
	if id.begins_with("halloween/post"):   # (a post or lantern a hand wide: the third-person camera looks past it, player.gd _update_boom)
		body.set_meta("see_through", true)
	if is_ladder(id):
		body.add_child(Ladders().marker(id, size(id), extra_scale))
	if Brush.MODELS.has(id):   # (water plants and the wheat: pushed through, Dec 20)
		Brush.soften(body, id, size(id) * extra_scale, extra_scale)
	if id.begins_with("dungeon/banner_"):   # (hanging cloth: nobody bumps into it, only its rod is solid; Creative clicks it)
		var b := size(id) * extra_scale
		body.add_child(load("res://scripts/cloth_give.gd").pick(Vector3(b.x, b.y, 0.12 * extra_scale.z), Vector3(0, b.y * 0.5, 0.03 * extra_scale.z)))
	return body


# City buildings get a solid block inside, flush with their outer walls (Wife's notes, Nov 21: angels got
# wedged in the window recesses, and could slip through a wall into the hollow inside). The walls are
# found by casting rays in at many heights: the distance most of them stop at is the wall's face; window
# recesses (deeper) and sills (further out) are rarer. The block stops just under the lowest roof.
static var _cores := {}


# The block is cut back wherever the building itself steps in at ground level: a recessed doorway, a porch, an
# L-shaped front (Sara, Nov 28: "Town building F you can't get near the front door - it behaves as though the
# building is just a rectangular solid"). So it's a few boxes, not always one.
static var _core_parts := {}


static func _building_core(id: String, extra_scale: Vector3) -> Array:
	var key := "%s@%s" % [id, extra_scale]
	if Refined.has(id) and not _core_parts.has(key):
		# (hand-built: its own boxes, flush with its walls, open where its doorways are set back: town_buildings.gd)
		var parts: Array = load("res://scripts/town_buildings.gd").core(id, extra_scale)
		_core_parts[key] = parts
		var all := AABB()
		for i in parts.size():
			all = parts[i] if i == 0 else all.merge(parts[i])
		_cores[key] = all
	if not _cores.has(key):
		_cores[key] = _measure_core(faces(id, extra_scale))
	var box: AABB = _cores[key]
	if box.size.x < 0.5 or box.size.z < 0.5 or box.size.y < 0.5:
		return []
	if not _core_parts.has(key):
		_core_parts[key] = _carve_core(faces(id, extra_scale), box)
	var out := []
	for part in _core_parts[key]:
		var pb: AABB = part
		var shape := BoxShape3D.new()
		shape.size = pb.size
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = pb.get_center()
		out.append(cs)
	return out


# The core box with the building's ground-level recesses cut out of it. From each side, rays go in at door
# heights along strips a quarter of a metre wide; where even the outermost of them stops well inside the wall's
# face (a doorway set back, not a window: the wall under a window is still at the face), the block stops there
# too. What's left is covered with as few boxes as it takes.
static func _carve_core(f: PackedVector3Array, core: AABB) -> Array:
	const CELL := 0.25
	const RECESS := 0.3
	var tm := TriangleMesh.new()
	tm.create_from_faces(f)
	var nx := maxi(1, int(round(core.size.x / CELL)))
	var nz := maxi(1, int(round(core.size.z / CELL)))
	var dx := core.size.x / nx
	var dz := core.size.z / nz
	var x0 := core.position.x
	var z0 := core.position.z
	var x1 := x0 + core.size.x
	var z1 := z0 + core.size.z
	var heights := [0.5, 1.0, 1.5, 2.0].filter(func(h): return h < core.size.y - 0.2)
	if heights.is_empty():
		return [core]
	# how far in the solid starts, from each side, for every strip (never outside the core's own faces)
	var from_lo_z := []   # per x strip: the z the solid starts at, coming from -z
	var from_hi_z := []
	for i in nx:
		var x := x0 + (i + 0.5) * dx
		var lo := z1
		var hi := z0
		for h in heights:
			var a: Dictionary = tm.intersect_ray(Vector3(x, h, z0 - 3.0), Vector3(0, 0, 1))
			if not a.is_empty():
				lo = minf(lo, (a["position"] as Vector3).z)
			var b: Dictionary = tm.intersect_ray(Vector3(x, h, z1 + 3.0), Vector3(0, 0, -1))
			if not b.is_empty():
				hi = maxf(hi, (b["position"] as Vector3).z)
		from_lo_z.append(lo if lo > z0 + RECESS else z0)
		from_hi_z.append(hi if hi < z1 - RECESS else z1)
	var from_lo_x := []   # per z strip
	var from_hi_x := []
	for j in nz:
		var z := z0 + (j + 0.5) * dz
		var lo := x1
		var hi := x0
		for h in heights:
			var a: Dictionary = tm.intersect_ray(Vector3(x0 - 3.0, h, z), Vector3(1, 0, 0))
			if not a.is_empty():
				lo = minf(lo, (a["position"] as Vector3).x)
			var b: Dictionary = tm.intersect_ray(Vector3(x1 + 3.0, h, z), Vector3(-1, 0, 0))
			if not b.is_empty():
				hi = maxf(hi, (b["position"] as Vector3).x)
		from_lo_x.append(lo if lo > x0 + RECESS else x0)
		from_hi_x.append(hi if hi < x1 - RECESS else x1)
	# rows of cells along x, each a list of solid runs [first, last]; rows with the same runs stack into one box
	var out := []
	var open_runs := []    # the runs of the row before
	var open_from := 0
	for j in nz + 1:
		var runs := []
		if j < nz:
			var z := z0 + (j + 0.5) * dz
			var start := -1
			for i in nx + 1:
				var solid := false
				if i < nx:
					var x := x0 + (i + 0.5) * dx
					solid = z >= from_lo_z[i] and z <= from_hi_z[i] and x >= from_lo_x[j] and x <= from_hi_x[j]
				if solid and start < 0:
					start = i
				elif not solid and start >= 0:
					runs.append([start, i - 1])
					start = -1
		if runs != open_runs:
			for r in open_runs:
				out.append(AABB(Vector3(x0 + r[0] * dx, core.position.y, z0 + open_from * dz),
						Vector3((r[1] - r[0] + 1) * dx, core.size.y, (j - open_from) * dz)))
			open_runs = runs
			open_from = j
	return out


static func _measure_core(f: PackedVector3Array) -> AABB:
	if f.is_empty():
		return AABB()
	var tm := TriangleMesh.new()
	tm.create_from_faces(f)
	var lo := f[0]
	var hi := f[0]
	for v in f:
		lo = lo.min(v)
		hi = hi.max(v)
	# the lowest roof: the lowest top surface over the middle part of the footprint
	var roof := hi.y
	for i in 5:
		for j in 5:
			var px := lerpf(lo.x, hi.x, 0.2 + 0.15 * i)
			var pz := lerpf(lo.z, hi.z, 0.2 + 0.15 * j)
			var h := _height_at(f, Vector2(px, pz))
			if h > 1.0:   # (skip gaps with nothing over them)
				roof = minf(roof, h)
	var top := roof - 0.05
	var wall := {}
	for side in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var counts := {}
		var across := Vector3(absf(side.z), 0, absf(side.x))   # the axis along this wall
		for hy in 12:
			var y := lerpf(0.4, top - 0.3, hy / 11.0)
			for k in 9:
				var t := 0.15 + 0.7 * k / 8.0
				var from := Vector3(lerpf(lo.x, hi.x, t), y, lerpf(lo.z, hi.z, t)) * across
				from += side * (absf((hi * side).x + (hi * side).z) + absf((lo * side).x + (lo * side).z) + 2.0) + Vector3(0, y, 0)
				var hit: Dictionary = tm.intersect_ray(from, -side)
				if hit.is_empty():
					continue
				var d := snappedf((hit["position"] as Vector3).dot(side), 0.02)
				counts[d] = int(counts.get(d, 0)) + 1
		var best := 0.0
		var best_n := -1
		for d in counts:
			if counts[d] > best_n:
				best_n = counts[d]
				best = d
		if best_n < 6:
			return AABB()
		wall[side] = best
	var a := Vector3(-wall[Vector3.LEFT], 0.0, -wall[Vector3.FORWARD])
	var b := Vector3(wall[Vector3.RIGHT], top, wall[Vector3.BACK])
	return AABB(a, b - a)


# Stairs get an invisible smooth ramp over the steps (Ted, Nov 20), so walking up them is a glide, not a
# climb over every riser. It runs from the bottom step's edge to the top step.
static func _stair_ramp(id: String, extra_scale: Vector3) -> CollisionShape3D:
	var step := stair_step(id) * extra_scale
	var s := size(id) * extra_scale
	var along := Vector3(step.x, 0, step.z)
	var run := along.length()
	var d := along / maxf(run, 0.001)
	var side := Vector3(-d.z, 0, d.x) * (absf(s.x * d.z) + absf(s.z * d.x)) * 0.5 * 0.9
	var low := -d * run * 0.5
	var high := d * run * 0.5
	var top := Vector3.UP * (step.y + 0.03)
	# The ramp follows the front edges of the steps (so none of them pokes through and snags you):
	# it meets the ground a step's depth in front of the stairs, rises along the step edges, and runs
	# flat across the top step.
	var first: float = _height_at(faces(id, extra_scale), Vector2(low.x + d.x * 0.05, low.z + d.z * 0.05))
	var lead_len := first * run / maxf(step.y, 0.01)
	var foot := low - d * (lead_len + 0.05)
	var knee := high - d * lead_len
	var pts := PackedVector3Array([foot + side, foot - side, high + side, high - side,
			knee + side + top, knee - side + top, high + side + top, high - side + top])
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	shape.set_meta("ramp", true)   # (nobody sees it: a fire lies on the steps, fire_lay.gd)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	return cs
