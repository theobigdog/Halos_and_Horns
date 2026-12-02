# The chapel's fine work: everything too round or too delicate for the builder's boxes (HollowBuildings.make adds
# it as extra nodes, as DemonDen.dress does for the Den). Ted, Nov 29, third look: the doors "should be a much
# more continuous shape", their hinges and handles "kinda low res. Please make them look nicer, shinier, higher
# quality", the chandelier "needs a lot of graphical refinement", the relics "refine the hell out of them", the
# round window's "circle of rectangles" too. So: the two door leaves (one smooth arched shape each, hung on
# pintles, strap hinges ending in scrolls on both faces, a ring pull on both faces, a knocker on one), the
# chandelier (a turned stem, a hoop, eight scrolled arms, candles that burn), the relic on the altar, the Star
# hung before it, the font's halo and spout, the tower's finial and the rose window's moulded ring and tracery.
# Looks only: what you bump into is in HollowBuildings._chapel. Built with the Den's kit (sweeps, lathes).
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const K = preload("res://scripts/demon_den.gd")

# the chapel's own numbers (HollowBuildings._chapel)
const W := 7.0
const D := 12.0
const H := 4.4
const RIDGE := 8.425          # H + W / 2 * 1.15
const BEAM := 7.785           # the underside of the ridge beam: things hang from it
const TOWER_TOP := 13.888     # the tower roof's ridge
const TOWER_Z := 5.8
const ROSE := Vector3(0.0, 5.6, 6.0)
# a door leaf: hinged at x = +-LEAF_X on the wall's face, standing open along +z
const LEAF_X := 1.06
const LEAF_Z := 6.06
const LEAF_W := 1.06
const LEAF_TH := 0.06
const LEAF_FOOT := 0.13
const SPRING := 2.4
const ALTAR_TOP := 1.372
const ALTAR_Z := -4.62
const CHANDELIER := Vector3(0.0, 3.7, 0.0)
const STAR := Vector3(0.0, 4.55, -3.2)
const FONT := Vector3(-3.25, 0.0, 4.85)   # (the wall's inside face, the font's middle)
const STATUE := Vector3(2.8, 1.0, 4.85)   # (the top of its plinth: HollowBuildings._chapel builds that)

const GOLD := Color(0.93, 0.72, 0.26)
const GOLD_DEEP := Color(0.78, 0.55, 0.16)
const IRON := Color(0.15, 0.15, 0.17)
const WAX := Color(0.93, 0.86, 0.68)   # (beeswax: ivory gone a little yellow)
const LIGHT := Color(1.0, 0.9, 0.62)
const WOOD := Color("#6b4428")

const PARTS := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
varying vec3 lp;

float h3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
	if (mode == 3) {
		// a candle flame leans and shivers (its tip most: the vertex colour's alpha), each to its own time
		float ph = VERTEX.x * 9.0 + VERTEX.z * 13.0;
		VERTEX.x += COLOR.a * 0.006 * sin(TIME * 7.0 + ph) * (0.6 + 0.4 * sin(TIME * 2.3 + ph * 1.7));
		VERTEX.z += COLOR.a * 0.006 * sin(TIME * 5.3 + ph * 2.1);
		VERTEX.y += COLOR.a * 0.004 * sin(TIME * 11.0 + ph * 0.7);
	}
}

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 emit = vec3(0.0);
	float rough = 0.6;
	float metal = 0.0;
	float spec = 0.5;
	float height = 0.0;
	float g = n3(lp * 40.0);
	if (mode == 0) {
		// gilding: bright, burnished on the high spots, a shade deeper in the hollows. Not a full mirror (under
		// a plain sky that goes black), and a little of its own light so it reads as gold indoors.
		float chase = n3(lp * 160.0);
		col *= 0.88 + 0.16 * g + 0.06 * chase;
		metal = 0.6;
		rough = 0.15 + 0.1 * chase;
		spec = 0.8;
		emit = col * 0.11;
		height = chase * 0.0004;
	} else if (mode == 1) {
		// black wrought iron, oiled: hammer marks, a soft polish
		float ham = n3(lp * 55.0);
		col *= 0.7 + 0.6 * ham;
		metal = 0.55;
		rough = 0.22 + 0.12 * ham;
		spec = 0.8;
		height = ham * 0.0012;
	} else if (mode == 2) {
		// beeswax: matt, a little mottled and lumpy, and near the flame the light comes through it (the vertex
		// colour's alpha is how near the top of its candle this is). No shine: it read as plastic.
		float lump = n3(lp * 150.0);
		col *= 0.88 + 0.1 * g + 0.06 * lump;
		col = mix(col, col * vec3(1.0, 0.9, 0.72), n3(lp * 60.0) * 0.5);
		rough = 0.72 + 0.12 * lump;
		spec = 0.2;
		emit = col * vec3(1.0, 0.62, 0.3) * (0.05 + 0.75 * pow(COLOR.a, 3.0));
		height = lump * 0.0005 + g * 0.0003;
	} else if (mode == 3) {
		// a flame: blue at the wick, white-gold in the body, amber toward the tip
		col = vec3(0.0);
		emit = mix(vec3(1.0, 0.8, 0.36), vec3(1.0, 0.4, 0.06), smoothstep(0.3, 1.0, COLOR.a));
		emit = mix(vec3(0.35, 0.3, 0.5), emit, smoothstep(0.0, 0.05, COLOR.a));
		emit *= 1.15 + 0.2 * sin(TIME * 9.0 + lp.x * 40.0 + lp.z * 31.0);
		rough = 1.0;
		spec = 0.0;
	} else if (mode == 4) {
		// a relic's star: light held in crystal. It breathes, and (Ted, Dec 1: "can the star be made a little
		// twinkly?") it twinkles: flashes run over its rays, each ray in its own time, and hair-fine needles
		// of light between the rays (the vertex colour's alpha under 1; its blue is the needle's own time)
		// flare up and die away.
		float needle = step(COLOR.a, 0.75);
		vec3 sc = mix(col, vec3(1.0, 0.93, 0.72), needle);
		float breath = 0.45 * sin(TIME * 1.7 + lp.y * 3.0);
		float tw = pow(0.5 + 0.5 * sin(TIME * 4.3 + dot(lp, vec3(31.0, 47.0, 23.0))), 10.0);
		float flare = pow(0.5 + 0.5 * sin(TIME * (1.9 + COLOR.b * 2.6) + COLOR.b * 60.0), 7.0);
		emit = sc * mix(1.8 + breath + 2.8 * tw, 0.2 + 4.0 * flare, needle);
		col = mix(col, sc * 0.35, needle);
		rough = 0.08;
		spec = 0.9;
	} else if (mode == 5) {
		// carved limestone (the rose's ring): smooth, a faint mottle
		col *= 0.93 + 0.1 * n3(lp * 9.0) + 0.03 * g;
		rough = 0.82;
		spec = 0.3;
		height = n3(lp * 90.0) * 0.0006;
	} else if (mode == 7) {
		// the gold of the relics, the chandelier and the font (Ted, Nov 30: "a little more shiny"; Dec 1: "a
		// higher level of shininess"). Burnished to a mirror. Indoors there is nothing bright for a mirror to
		// show, so it carries its own: the room's light as it would lie on polished gold (brighter where the
		// surface mirrors what is overhead, bright bars where it would mirror a window or the candles, a
		// bright edge), all of it sliding over the metal as you walk past, and glints that wink.
		col *= 1.02 + 0.08 * g;
		metal = 0.6;
		rough = 0.06;
		spec = 1.0;
		vec3 nn = normalize(NORMAL);
		vec3 vv = normalize(VIEW);
		vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, nn), 0.0)).xyz;
		float above = smoothstep(-0.3, 0.8, rw.y);
		float bars = pow(0.5 + 0.5 * sin(rw.x * 6.0 + rw.z * 4.0 + rw.y * 2.0), 10.0);
		float edge = pow(1.0 - clamp(dot(nn, vv), 0.0, 1.0), 3.0);
		float glint = smoothstep(0.9, 0.98, n3(lp * 180.0 + vec3(0.0, TIME * 0.5, 0.0))) * (0.6 + 0.4 * sin(TIME * 2.3 + lp.x * 90.0));
		emit = col * (0.2 + 0.4 * above * above + 0.45 * edge) + vec3(1.0, 0.95, 0.78) * (bars * above * 0.8 + glint * 1.3);
	} else {
		// a cut gem set in gold (Ted, Dec 1: "fancier, shinier"): lit from within, darker toward its edges,
		// and each facet flashes white, then a colour, as it turns to you
		vec3 nn = normalize(NORMAL);
		vec3 vv = normalize(VIEW);
		vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, nn), 0.0)).xyz;
		float flash = pow(0.5 + 0.5 * sin(rw.x * 9.0 + rw.y * 7.0 + rw.z * 5.0), 14.0);
		float fire = pow(0.5 + 0.5 * sin(rw.x * 5.0 - rw.z * 8.0 + 1.7 + TIME * 0.6), 20.0);
		float deep = 0.5 + 0.5 * clamp(dot(nn, vv), 0.0, 1.0);
		emit = col * (0.25 + 0.6 * deep) + vec3(0.85, 0.95, 1.0) * flash * 1.1 + col.gbr * fire;
		rough = 0.04;
		spec = 1.0;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
	if (detail && height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
}
"""
const MODES := {"gold": 0, "iron": 1, "wax": 2, "flame": 3, "star": 4, "stone": 5, "gem": 6, "gilt": 7}

static var _shader: Shader
static var _mats := {}
static var _cache := {}


static func material(bucket: String, low: bool) -> ShaderMaterial:
	var key := "%s_%d" % [bucket, int(low)]
	if not _mats.has(key):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = PARTS
		var sm := ShaderMaterial.new()
		sm.shader = _shader
		sm.set_shader_parameter("mode", MODES.get(bucket, 0))
		sm.set_shader_parameter("detail", not low)
		_mats[key] = sm
	return _mats[key]


# Adds the chapel's extra nodes to a building made by HollowBuildings.make. `boards` is the builder's own
# material for upright boards (the leaves are drawn with it, so they match every other door).
static func dress(root: Node3D, look: int, boards: Material) -> void:
	var low := Graphics.quality <= 0
	var key := "dress_%d" % int(low)
	if not _cache.has(key):
		_cache[key] = _dressing(low)
	var made: Dictionary = _cache[key]
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = made["mesh"]
	root.add_child(mi)
	var doors := MeshInstance3D.new()
	doors.name = "Doors"
	var dm: ArrayMesh = made["doors"]
	dm.surface_set_material(0, boards)
	doors.mesh = dm
	root.add_child(doors)
	# the candles light the nave a little (no glint, no haze: see main.make_lamp)
	var lamp := OmniLight3D.new()
	lamp.name = "Candles"
	lamp.light_color = Color(1.0, 0.82, 0.55)
	lamp.light_energy = 0.7
	lamp.omni_range = 6.5
	lamp.light_specular = 0.0
	lamp.light_volumetric_fog_energy = 0.0
	lamp.position = CHANDELIER + Vector3(0.0, 0.2, 0.0)
	root.add_child(lamp)
	# the stars shed a little light of their own (Ted, Dec 1: "maybe even cast a small amount of light"): the
	# Star hung before the altar, the one in the relic on it, the one the statue holds up
	for s: Array in [["StarLight", STAR, 0.6, 3.4], ["RelicLight", Vector3(0.0, ALTAR_TOP + 0.56, ALTAR_Z + 0.3), 0.4, 2.2],
			["StatueLight", STATUE + Vector3(-0.3, 1.3, 0.0), 0.35, 2.2]]:
		var star := OmniLight3D.new()
		star.name = s[0]
		star.light_color = Color(1.0, 0.94, 0.74)
		star.light_energy = s[2]
		star.omni_range = s[3]
		star.light_specular = 0.0
		star.light_volumetric_fog_energy = 0.0
		star.position = s[1]
		root.add_child(star)


static func _dressing(low: bool) -> Dictionary:
	var k := {}
	for sx: float in [-1.0, 1.0]:
		_door_iron(k, sx)
	_chandelier(k)
	_relic(k)
	_star(k)
	_font(k)
	_statue(k)
	_finial(k)
	_rose_ring(k)
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = k[m]
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(m, low))
	return {"mesh": mesh, "doors": _leaves()}


# ---------------------------------------------------------------- the door leaves

# How tall a leaf is `u` along it from its hinge: straight to the springing, then a quarter round to the meeting
# edge, so the two shut make one round-headed door that covers the arch.
static func leaf_top(u: float) -> float:
	return SPRING + sqrt(maxf(0.0, LEAF_W * LEAF_W - pow(LEAF_W - u, 2.0)))


# Both leaves as one surface for the builder's BOARDS material: seven upright boards each (the shader's board
# lines fall on them: its boards are 0.3 wide in UV), each board's face a hair proud of the joints, the head
# one smooth curve.
static func _leaves() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var planks := 7
	var pw := LEAF_W / planks
	var half := LEAF_TH * 0.5
	for sx: float in [-1.0, 1.0]:
		var at := func(u: float, v: float, t: float) -> Vector3:
			return Vector3(sx * LEAF_X + t, v, LEAF_Z + u)
		for fs: float in [-1.0, 1.0]:
			var n := Vector3(fs, 0, 0)
			for i in planks:
				var col := WOOD.lightened(0.05 * (i % 2) + 0.03 * absf(sin(i * 1.9 + sx))).srgb_to_linear()
				var sub := 4
				for j in sub:
					var u0 := pw * (i + float(j) / sub)
					var u1 := pw * (i + float(j + 1) / sub)
					var pts := [at.call(u0, LEAF_FOOT, fs * half), at.call(u1, LEAF_FOOT, fs * half), at.call(u1, leaf_top(u1), fs * half), at.call(u0, leaf_top(u0), fs * half)]
					var uvs := [Vector2(u0 * 0.3 / pw, LEAF_FOOT), Vector2(u1 * 0.3 / pw, LEAF_FOOT), Vector2(u1 * 0.3 / pw, leaf_top(u1)), Vector2(u0 * 0.3 / pw, leaf_top(u0))]
					_flat_quad(st, pts, uvs, n, col)
		# its edges: the hinge side, the foot, the meeting side (a sliver) and the curved head
		var edge := WOOD.darkened(0.1).srgb_to_linear()
		var rim := [[0.0, LEAF_FOOT], [0.0, SPRING]]
		var steps := 28
		for j in range(1, steps + 1):
			var u := LEAF_W * j / steps
			rim.append([u, leaf_top(u)])
		rim.append([LEAF_W, LEAF_FOOT])
		rim.append([0.0, LEAF_FOOT])
		var run := 0.0
		for j in rim.size() - 1:
			var a: Array = rim[j]
			var c: Array = rim[j + 1]
			var seg := Vector2(c[0] - a[0], c[1] - a[1])
			if seg.length() < 0.0005:
				continue
			var out2 := Vector2(-seg.y, seg.x).normalized()   # (the outline runs clockwise seen from +x... turned below if not)
			var mid := Vector2((a[0] + c[0]) * 0.5, (a[1] + c[1]) * 0.5)
			if out2.dot(mid - Vector2(LEAF_W * 0.5, 1.6)) < 0.0:
				out2 = -out2
			var n := Vector3(0, out2.y, out2.x)
			var pts := [at.call(a[0], a[1], -half), at.call(c[0], c[1], -half), at.call(c[0], c[1], half), at.call(a[0], a[1], half)]
			var uvs := [Vector2(0.0, run), Vector2(0.0, run + seg.length()), Vector2(LEAF_TH, run + seg.length()), Vector2(LEAF_TH, run)]
			run += seg.length()
			_flat_quad(st, pts, uvs, n, edge)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	return mesh


static func _flat_quad(st: SurfaceTool, p: Array, uv: Array, n: Vector3, col: Color) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0:   # (Godot's front faces wind clockwise)
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		st.set_color(col)
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])


# A leaf's ironwork. Three hinges: on the jamb a pintle (a spiked bracket carrying an upright pin), on the leaf
# a barrel turning on it and, on BOTH faces, a strap that tapers across the boards to a spear between two scrolls,
# nailed. A gilt ring pull on a rose on both faces. On the outside of the right-hand leaf, a knocker.
static func _door_iron(k: Dictionary, sx: float) -> void:
	var iron := K._st(k, "iron")
	var gold := K._st(k, "gold")
	var half := LEAF_TH * 0.5
	var hx := sx * LEAF_X
	for hy: float in [0.6, 1.48, 2.24]:
		# the pin and its barrel, on the leaf's hinge edge; the bracket runs back into the jamb
		var pin := Vector3(hx, hy, LEAF_Z - 0.024)
		K._lathe(iron, [[0.0, -0.105], [0.012, -0.1], [0.02, -0.088], [0.012, -0.076, true], [0.024, -0.07, true], [0.024, -0.026], [0.02, -0.022, true], [0.02, 0.022], [0.024, 0.026, true],
				[0.024, 0.07], [0.012, 0.076, true], [0.02, 0.088], [0.012, 0.1], [0.0, 0.105]], pin, 12, IRON)
		K._box(iron, pin + Vector3(sx * 0.045, 0.0, -0.012), Vector3(0.1, 0.05, 0.026), IRON)
		K._point(iron, pin + Vector3(sx * 0.095, 0.0, -0.012), Vector3(0, 0.025, 0), Vector3(0, 0, 0.013), pin + Vector3(sx * 0.15, 0.0, -0.014), IRON)
		for fs: float in [-1.0, 1.0]:
			var n := Vector3(fs, 0, 0)
			var face := hx + fs * half
			var plate := Basis(Vector3.UP, Vector3.BACK, n)   # (a bar lying along the leaf: its width up, its depth off the face)
			var o := Vector3(face + fs * 0.007, hy, LEAF_Z)
			# the strap, from the barrel across the boards: a little wider where it starts
			K._block(iron, o + Vector3(0, 0, -0.03), Vector2(0.04, 0.007), o + Vector3(0, 0, 0.12), Vector2(0.036, 0.007), IRON, plate)
			K._block(iron, o + Vector3(0, 0, 0.12), Vector2(0.036, 0.007), o + Vector3(0, 0, 0.5), Vector2(0.022, 0.006), IRON, plate, false)
			# a collar, then the spear
			K._block(iron, o + Vector3(fs * 0.003, 0, 0.5), Vector2(0.03, 0.009), o + Vector3(fs * 0.003, 0, 0.53), Vector2(0.03, 0.009), IRON, plate)
			K._block(iron, o + Vector3(0, 0, 0.53), Vector2(0.012, 0.006), o + Vector3(0, 0, 0.6), Vector2(0.034, 0.006), IRON, plate, false)
			K._block(iron, o + Vector3(0, 0, 0.6), Vector2(0.034, 0.006), o + Vector3(0, 0, 0.74), Vector2(0.002, 0.003), IRON, plate, false)
			# the two scrolls springing from the collar, one up and one down
			for cs: float in [-1.0, 1.0]:
				var r0 := 0.07
				var c0 := o + Vector3(0, cs * r0, 0.51)
				var pts := []
				var radii := []
				for j in 11:
					var t := j / 10.0
					var a := t * PI * 1.62
					var rr := r0 * (1.0 - 0.62 * t)
					pts.append(c0 + Vector3(0, -cs * cos(a), sin(a)) * rr + Vector3(0, cs * 0.012 * t, -0.012 * t))
					radii.append(lerpf(0.0085, 0.0045, t))
				K._sweep(iron, pts, radii, 5, IRON, {"side": n, "squash": Vector2(0.8, 1.0)})
				K._blob(iron, pts[10], Vector3.ONE * 0.0085, IRON, {"lat": 4, "lon": 6})
			# nails
			for nz: float in [0.03, 0.2, 0.36, 0.565]:
				K._point(iron, o + Vector3(fs * 0.006, 0, nz), Vector3(0, 0.011, 0), Vector3(0, 0, 0.011), o + Vector3(fs * 0.015, 0, nz), IRON.lightened(0.12))
	# the pulls: a gilt rose and a ring hanging from it, both faces
	for fs: float in [-1.0, 1.0]:
		var n := Vector3(fs, 0, 0)
		var c := Vector3(hx + fs * half, 1.18, LEAF_Z + LEAF_W * 0.8)
		_rosette(gold, c, n, 0.062)
		var eye := c + n * 0.03 + Vector3(0, -0.012, 0)
		K._ring(gold, eye + Vector3(0, -0.058, 0) + n * 0.004, Vector3.BACK, Vector3.UP, 0.058, 0.0085, GOLD, 22, 8)
		K._ring(iron, eye, n, Vector3.UP, 0.014, 0.005, IRON, 10, 6)
	# the knocker: on the outside of the right-hand leaf (the face that is outermost when the doors are shut)
	if sx > 0.0:
		var n := Vector3(sx, 0, 0)
		var c := Vector3(hx + half, 1.74, LEAF_Z + LEAF_W * 0.8)
		for turn: float in [0.0, PI * 0.25]:   # an eight-pointed plate: two squares
			K._box(gold, c + n * (0.004 + turn * 0.003), Vector3(0.11, 0.008, 0.11), GOLD_DEEP, Basis(n.cross(Vector3.UP), n, Vector3.UP).rotated(n, turn))
		K._lathe(gold, [[0.036, 0.008, true], [0.03, 0.022], [0.016, 0.03], [0.0, 0.032]], c, 14, GOLD, Basis(Vector3.UP, n, Vector3.UP.cross(n)))
		var eye := c + n * 0.03
		K._ring(iron, eye, n, Vector3.UP, 0.013, 0.005, IRON, 10, 6)
		# a heavy drop ring, thick at the bottom where it strikes
		var pts := []
		var radii := []
		for j in 25:
			var a := TAU * j / 24.0
			pts.append(eye + n * 0.006 + Vector3(0, -0.07 + cos(a) * 0.062, sin(a) * 0.05))
			radii.append(0.0075 + 0.007 * pow(0.5 - 0.5 * cos(a), 2.0))
		K._sweep(iron, pts, radii, 8, IRON, {"side": n, "open": true})
		K._lathe(iron, [[0.02, 0.0, true], [0.02, 0.012], [0.012, 0.02], [0.0, 0.021]], c + Vector3(0, -0.146, 0), 10, IRON, Basis(Vector3.UP, n, Vector3.UP.cross(n)))


# A gilt rose on a face that looks along n: eight petals round a boss.
static func _rosette(st: SurfaceTool, c: Vector3, n: Vector3, r: float) -> void:
	var bas := Basis(n.cross(Vector3.UP).normalized(), n, n.cross(n.cross(Vector3.UP)).normalized())
	K._lathe(st, [[r, 0.0, true], [r * 0.96, 0.005], [r * 0.6, 0.007]], c, 16, GOLD_DEEP, bas)
	for j in 8:
		var a := TAU * j / 8.0
		var dir := bas.x * cos(a) + bas.z * sin(a)
		K._blob(st, c + dir * r * 0.58 + n * 0.006, Vector3(r * 0.36, 0.007, r * 0.22), GOLD, {"lat": 4, "lon": 8}, Basis(dir, n, dir.cross(n)))
	K._lathe(st, [[r * 0.34, 0.006, true], [r * 0.3, 0.02], [r * 0.16, 0.03], [0.0, 0.032]], c, 12, GOLD, bas)


# ---------------------------------------------------------------- the chandelier

# A turned stem on a chain from the ridge beam; a hoop on eight scrolled arms and four stays; on the hoop eight
# candles in drip pans, burning.
static func _chandelier(k: Dictionary) -> void:
	var gold := K._st(k, "gilt")
	var c := CHANDELIER
	K._chain(gold, Vector3(c.x, BEAM, c.z), c + Vector3(0, 1.3, 0), GOLD_DEEP, 0.11, 0.011)
	K._ring(gold, c + Vector3(0, 1.27, 0), Vector3.RIGHT, Vector3.UP, 0.03, 0.008, GOLD, 12, 6)
	# the stem (traced top to bottom)
	K._lathe(gold, _up([[0.0, 1.24], [0.022, 1.235], [0.03, 1.2], [0.022, 1.17, true], [0.06, 1.15, true], [0.066, 1.12], [0.03, 1.07, true], [0.022, 0.86], [0.03, 0.8, true], [0.075, 0.7],
			[0.095, 0.58], [0.075, 0.47], [0.034, 0.4, true], [0.026, 0.2], [0.04, 0.13, true], [0.085, 0.07], [0.1, 0.0], [0.09, -0.06], [0.05, -0.12, true], [0.028, -0.17],
			[0.045, -0.21, true], [0.05, -0.25], [0.03, -0.3], [0.0, -0.335]]), c, 20, GOLD)
	# the drop under it (Ted, Dec 1: "the blue gem at the base of the chandelier - can we make that a little
	# bigger, fancier, shinier?" It was a bead 5 cm across.) A great cut sapphire, a pear 22 cm long, every
	# facet flat; held by six golden claws under a collar set with small stones, a gold bead on its point.
	var gem := K._st(k, "gem")
	var gy := c.y - 0.345
	K._lathe(gold, [[0.03, -0.012], [0.05, -0.006, true], [0.056, 0.004], [0.05, 0.014], [0.03, 0.02]], Vector3(c.x, gy, c.z), 12, GOLD)
	for j in 6:
		var a := TAU * j / 6.0
		K._blob(gem, Vector3(c.x + cos(a) * 0.056, gy + 0.004, c.z + sin(a) * 0.056), Vector3.ONE * 0.011, Color(0.9, 0.12, 0.16) if j % 2 == 0 else Color(0.95, 0.9, 0.7), {"lat": 4, "lon": 6})
	var blue := Color(0.16, 0.4, 1.0)
	var girdle := [[0.03, -0.01], [0.066, -0.045], [0.08, -0.085], [0.06, -0.14], [0.0, -0.225]]
	K._flat(gem)
	for i in girdle.size() - 1:
		var r0: float = girdle[i][0]
		var r1: float = girdle[i + 1][0]
		var y0: float = gy + float(girdle[i][1])
		var y1: float = gy + float(girdle[i + 1][1])
		for j in 8:
			# (each ring turned half a facet from the one above: kite and triangle facets, as a stone is cut)
			var a0 := TAU * (j + 0.5 * (i % 2)) / 8.0
			var a1 := TAU * (j + 1.0 + 0.5 * (i % 2)) / 8.0
			var am := (a0 + a1) * 0.5
			var b0 := am - TAU / 8.0
			var p0 := Vector3(c.x + cos(a0) * r0, y0, c.z + sin(a0) * r0)
			var p1 := Vector3(c.x + cos(a1) * r0, y0, c.z + sin(a1) * r0)
			var q := Vector3(c.x + cos(am) * r1, y1, c.z + sin(am) * r1)
			var q0 := Vector3(c.x + cos(b0) * r1, y1, c.z + sin(b0) * r1)
			var tone := blue.lightened(0.16 * absf(sin(j * 2.4 + i * 1.3)))
			K._t(gem, p0, p1, q, tone, Vector3(cos(am), 0.2, sin(am)))
			if r1 > 0.0:
				K._t(gem, q0, q, p0, tone.darkened(0.12), Vector3(cos(a0), 0.2, sin(a0)))
	for j in 6:
		var a := TAU * (j + 0.5) / 6.0
		var dir := Vector3(cos(a), 0, sin(a))
		K._sweep(gold, [Vector3(c.x, gy - 0.004, c.z) + dir * 0.03, Vector3(c.x, gy - 0.04, c.z) + dir * 0.068, Vector3(c.x, gy - 0.08, c.z) + dir * 0.085,
				Vector3(c.x, gy - 0.105, c.z) + dir * 0.076], [0.007, 0.007, 0.006, 0.003], 5, GOLD, {"side": dir.cross(Vector3.UP)})
	K._blob(gold, Vector3(c.x, gy - 0.232, c.z), Vector3.ONE * 0.012, GOLD, {"lat": 4, "lon": 6})
	# the hoop: a flat band between two beads
	var hoop := 0.8
	K._lathe(gold, [[hoop + 0.022, -0.04, true], [hoop + 0.022, 0.04, true], [hoop - 0.022, 0.04, true], [hoop - 0.022, -0.04, true], [hoop + 0.022, -0.04]], c, 28, GOLD_DEEP)
	for y: float in [-0.046, 0.046]:
		K._ring(gold, c + Vector3(0, y, 0), Vector3.RIGHT, Vector3.BACK, hoop, 0.017, GOLD, 28, 6)
	for i in 8:
		var a := TAU * i / 8.0
		var dir := Vector3(cos(a), 0, sin(a))
		# an arm: an S from the stem's bulb out to the hoop, a curl under it
		var pts := []
		var radii := []
		for j in 10:
			var t := j / 9.0
			pts.append(c + dir * lerpf(0.07, hoop - 0.02, t) + Vector3(0, 0.03 - 0.17 * sin(t * PI) * (1.0 - 0.4 * t) + 0.02 * sin(t * TAU), 0))
			radii.append(lerpf(0.016, 0.011, t))
		K._sweep(gold, pts, radii, 6, GOLD, {"side": dir.cross(Vector3.UP)})
		var curl := []
		var cr := []
		for j in 8:
			var t := j / 7.0
			var ca := t * PI * 1.5
			var rr := 0.06 * (1.0 - 0.6 * t)
			curl.append(c + dir * (hoop - 0.15 - sin(ca) * rr) + Vector3(0, -0.05 - (1.0 - cos(ca)) * rr, 0))   # (it springs from the arm's underside)
			cr.append(lerpf(0.01, 0.005, t))
		K._sweep(gold, curl, cr, 5, GOLD, {"side": dir.cross(Vector3.UP)})
		# a candle on the hoop over each arm: a pan, a socket, the candle, its flame
		var foot := c + dir * hoop + Vector3(0, 0.046, 0)
		K._lathe(gold, [[0.0, 0.05], [0.058, 0.044, true], [0.07, 0.066, true], [0.064, 0.068], [0.05, 0.05], [0.03, 0.046, true], [0.03, 0.085, true], [0.022, 0.085], [0.022, 0.05]], foot, 10, GOLD)
		K._lathe(gold, [[0.016, 0.0], [0.03, 0.02], [0.02, 0.046]], foot, 10, GOLD)
		_candle(k, foot + Vector3(0, 0.05, 0), 0.15 + 0.07 * absf(sin(i * 2.7 + 0.4)), 0.021, float(i) * 1.9 + 0.3)
	# four stays from the hoop up to the stem's shoulder
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var dir := Vector3(cos(a), 0, sin(a))
		K._sweep(gold, [c + dir * (hoop - 0.01) + Vector3(0, 0.05, 0), c + dir * 0.4 + Vector3(0, 0.56, 0), c + dir * 0.03 + Vector3(0, 1.12, 0)], [0.007, 0.007, 0.007], 5, GOLD_DEEP)


# A lathe profile written top to bottom, turned to run bottom to top (K._lathe faces a profile outward only that way).
static func _up(prof: Array) -> Array:
	var out := prof.duplicate()
	out.reverse()
	return out


# A candle standing on `foot`, burning. (Ted, Nov 30: the candles "look too much like plastic, especially the
# dripping wax off the sides... they just look like stretched taffy". They were smooth white tubes with two long
# strands down them.) A real one: a little crooked, its rim melted down unevenly round a hollow, wax that has
# run over the lip and frozen in short fat beads, some of it pooled round the foot; matt, and lit from within
# near the flame (the vertex colour's alpha is how near the top: the shader glows by it).
static func _candle(k: Dictionary, foot: Vector3, h: float, r: float, seed: float) -> void:
	var wax := K._st(k, "wax")
	var lean := Vector3(sin(seed * 2.1), 0, cos(seed * 1.3)) * 0.004
	var pts := []
	var radii := []
	for q: Array in [[0.0, 1.22], [0.04, 1.12], [0.1, 1.0], [0.5, 0.97], [0.9, 0.98], [1.0, 0.92]]:
		var u: float = q[0]
		pts.append(foot + Vector3(0, (h - 0.012) * u, 0) + lean * u * u * 4.0)
		radii.append(r * float(q[1]))
	var glow := func(u: float) -> Color:
		return Color(WAX.r, WAX.g, WAX.b, u)
	K._sweep(wax, pts, radii, 9, WAX, {"col": glow, "open": true})
	var top: Vector3 = pts[pts.size() - 1] + Vector3(0, 0.012, 0)   # (the rim's highest side; the wall stops 12 mm under it)
	# the rim: melted lower on one side, a hollow inside it round the wick
	var low := seed * 1.7
	K._grp(wax)
	var lit := Color(WAX.r, WAX.g, WAX.b, 1.0)
	for j in 9:
		var a0 := TAU * j / 9.0
		var a1 := TAU * (j + 1) / 9.0
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var dip0 := 0.008 * (0.5 + 0.5 * cos(a0 - low)) + 0.003 * sin(a0 * 3.0 + seed)
		var dip1 := 0.008 * (0.5 + 0.5 * cos(a1 - low)) + 0.003 * sin(a1 * 3.0 + seed)
		var o0 := top + d0 * r * 0.92 + Vector3(0, -dip0, 0)
		var o1 := top + d1 * r * 0.92 + Vector3(0, -dip1, 0)
		var i0 := top + d0 * r * 0.5 + Vector3(0, -0.011, 0)
		var i1 := top + d1 * r * 0.5 + Vector3(0, -0.011, 0)
		K._q(wax, o0, o1, i1, i0, lit, Vector3.UP)
		K._t(wax, i0, i1, top + Vector3(0, -0.013, 0), lit, Vector3.UP)
		# (the wall of the candle rises to meet the uneven rim)
		K._q(wax, top + d0 * r * 0.92 + Vector3(0, -0.012, 0), top + d1 * r * 0.92 + Vector3(0, -0.012, 0), o1, o0, lit, (d0 + d1))
	# wax that ran over the lip: short, fat, each ending in a bead, hugging the candle
	for j in 4:
		var a := low + (j - 1.5) * 0.9 + 0.3 * sin(seed + j * 2.0)
		var d := Vector3(cos(a), 0, sin(a))
		var ln := 0.016 + 0.026 * absf(sin(seed * 3.1 + j * 1.7))
		var start := top + d * (r * 0.9) + Vector3(0, -0.006 - 0.008 * (0.5 + 0.5 * cos(a - low)), 0)
		var run := []
		var rr := []
		# (half sunk in the candle's side all the way down, so it is a swelling on the candle and not a strand beside it)
		for q: Array in [[0.0, 0.004], [0.3, 0.0055], [0.7, 0.0052], [0.9, 0.0072], [1.0, 0.004]]:
			var t: float = q[0]
			run.append(start + Vector3(0, -ln * t, 0) + d * (r * 0.06 * t))
			rr.append(q[1])
		var uu := 1.0 - ln / h
		K._sweep(wax, run, rr, 5, WAX, {"side": d.cross(Vector3.UP), "squash": Vector2(1.35, 0.75),
				"col": func(t: float) -> Color: return Color(WAX.r, WAX.g, WAX.b, lerpf(1.0, uu, t))})
	# a bead or two that fell and froze on the pan
	for j in 2:
		var a := seed * 2.3 + j * 2.6
		K._blob(wax, foot + Vector3(cos(a), 0, sin(a)) * (r * 1.45) + Vector3(0, 0.003, 0), Vector3(0.006, 0.0035, 0.006), Color(WAX.r, WAX.g, WAX.b, 0.0), {"lat": 3, "lon": 6})
	_flame(k, top + Vector3(0, -0.012, 0), 1.0)


# A candle flame on a wick: a teardrop, black wick in its foot.
static func _flame(k: Dictionary, at: Vector3, s: float) -> void:
	K._sweep(K._st(k, "iron"), [at + Vector3(0, -0.008, 0), at + Vector3(0, 0.012 * s, 0)], [0.0018, 0.0015], 4, Color(0.03, 0.03, 0.03))
	var shape := func(d: Vector3) -> float:
		return 1.0 - 0.86 * smoothstep(-0.35, 1.0, d.y) - 0.2 * smoothstep(-0.5, -1.0, d.y)   # (full low down, drawn to a point)
	var colf := func(d: Vector3) -> Color:
		return Color(1.0, 0.8, 0.4, smoothstep(-0.6, 1.0, d.y))
	K._blob(K._st(k, "flame"), at + Vector3(0, 0.046 * s, 0), Vector3(0.0125, 0.044, 0.0125) * s, Color(1, 0.8, 0.4, 0.5), {"lat": 8, "lon": 10, "def": shape, "col": colf})


# ---------------------------------------------------------------- relics

# A star of light: six long rays along the axes and eight short ones between, round a faceted heart.
static func _starburst(st: SurfaceTool, c: Vector3, r: float, col: Color, bas := Basis(), needles := false) -> void:
	if needles:
		_needles(st, c, r, bas)
	for ax: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		var x: Vector3 = bas * ax
		var y: Vector3 = bas * Vector3(ax.z, ax.x, ax.y)
		var z := x.cross(y)
		for sg: float in [-1.0, 1.0]:
			K._point(st, c, y * r * 0.2, z * r * 0.2, c + x * sg * r * (1.0 if ax != Vector3.UP else 1.2), col, 4)
	for sxx: float in [-1.0, 1.0]:
		for syy: float in [-1.0, 1.0]:
			for szz: float in [-1.0, 1.0]:
				var d: Vector3 = bas * Vector3(sxx, syy, szz).normalized()
				var u := d.cross(bas.y).normalized()
				K._point(st, c, u * r * 0.2, d.cross(u) * r * 0.2, c + d * r * 0.56, col, 3)


# What twinkles: twelve hair-fine rays between a star's others, each flaring in its own time ("star" bucket,
# PARTS mode 4: a colour alpha of 0.5 marks a needle, its blue the needle's own time). w: how wide, as a share of r.
static func _needles(st: SurfaceTool, c: Vector3, r: float, bas := Basis(), w := 0.035) -> void:
	var j := 0
	for d0: Vector3 in [Vector3(1, 1, 0), Vector3(1, -1, 0), Vector3(0, 1, 1), Vector3(0, 1, -1), Vector3(1, 0, 1), Vector3(1, 0, -1)]:
		for sg: float in [-1.0, 1.0]:
			var d: Vector3 = bas * d0.normalized() * sg
			var u := d.cross(bas.y + bas.x * 0.3).normalized()
			K._point(st, c, u * r * w, d.cross(u) * r * w, c + d * r * (1.55 + 0.5 * absf(sin(j * 1.7))), Color(1.0, 0.9, fmod(j * 0.381, 1.0), 0.5), 3)
			j += 1


# The same for a star laid flat on a wall that looks along +x: eight needles in the wall's plane, between its
# rays, standing a hair off its face.
static func _needles_flat(st: SurfaceTool, c: Vector3, r: float) -> void:
	for j in 8:
		var a := TAU * (j + 0.5) / 8.0
		var d := Vector3(0, cos(a), sin(a))
		K._point(st, c, d.cross(Vector3.RIGHT) * r * 0.04, Vector3(0.002, 0, 0), c + d * r * (1.25 + 0.35 * absf(sin(j * 1.7))), Color(1.0, 0.9, fmod(j * 0.381, 1.0), 0.5), 3)


# The relic on the altar: a monstrance. A stepped foot, a turned stem with a jewelled knop, and on it a halo
# with a sunburst of rays behind a star of light.
static func _relic(k: Dictionary) -> void:
	var gold := K._st(k, "gilt")   # (its own, brighter gold: PARTS mode 7)
	var at := Vector3(0.0, ALTAR_TOP, ALTAR_Z)
	K._lathe(gold, _up([[0.0, 0.385], [0.014, 0.38], [0.012, 0.3, true], [0.03, 0.285, true], [0.04, 0.265], [0.03, 0.245, true], [0.013, 0.23], [0.011, 0.12], [0.02, 0.1, true], [0.03, 0.085],
			[0.05, 0.05], [0.085, 0.03], [0.1, 0.022, true], [0.1, 0.012], [0.112, 0.01, true], [0.112, 0.0]]), at, 20, GOLD)
	for j in 6:   # jewels round the knop
		var a := TAU * j / 6.0
		K._blob(K._st(k, "gem"), at + Vector3(cos(a) * 0.04, 0.265, sin(a) * 0.04), Vector3.ONE * 0.008, Color(0.85, 0.1, 0.15) if j % 2 == 0 else Color(0.15, 0.35, 0.95), {"lat": 4, "lon": 6})
	var c := at + Vector3(0, 0.56, 0)
	K._ring(gold, c, Vector3.RIGHT, Vector3.UP, 0.15, 0.013, GOLD, 24, 6)
	K._ring(gold, c, Vector3.RIGHT, Vector3.UP, 0.118, 0.006, GOLD_DEEP, 20, 6)
	for j in 24:   # the sunburst: long and short rays, flat, in the halo's plane
		var a := TAU * j / 24.0
		var dir := Vector3(cos(a), sin(a), 0)
		var ln := 0.13 if j % 2 == 0 else 0.075
		K._point(gold, c + dir * 0.16, dir.cross(Vector3.BACK) * (0.017 if j % 2 == 0 else 0.012), Vector3(0, 0, 0.006), c + dir * (0.16 + ln), GOLD, 4, GOLD.lightened(0.2))
	for j in 4:
		var a := TAU * (j + 0.5) / 4.0
		K._blob(K._st(k, "gem"), c + Vector3(cos(a), sin(a), 0) * 0.15 + Vector3(0, 0, 0.012), Vector3(0.012, 0.012, 0.008), Color(0.15, 0.35, 0.95), {"lat": 4, "lon": 8})
	_starburst(K._st(k, "star"), c, 0.1, LIGHT, Basis(Vector3.BACK, PI * 0.25), true)


# The Star, hung before the altar: a star of light in an armillary of golden rings, on a chain, a drop under it.
static func _star(k: Dictionary) -> void:
	var gold := K._st(k, "gilt")
	var c := STAR
	K._chain(gold, Vector3(c.x, BEAM, c.z), c + Vector3(0, 0.56, 0), GOLD_DEEP, 0.11, 0.011)
	K._lathe(gold, _up([[0.0, 0.57], [0.02, 0.56], [0.03, 0.52], [0.016, 0.48, true], [0.05, 0.455, true], [0.05, 0.44], [0.014, 0.425]]), c, 14, GOLD)
	K._ring(gold, c, Vector3.RIGHT, Vector3.UP, 0.42, 0.016, GOLD, 28, 6)
	K._ring(gold, c, Vector3.BACK, Vector3.UP, 0.4, 0.014, GOLD_DEEP, 28, 6)
	K._ring(gold, c, Vector3.RIGHT, Vector3.BACK, 0.41, 0.012, GOLD, 28, 6)
	var tilt := Basis(Vector3.BACK, 0.42) * Basis(Vector3.RIGHT, 0.3)
	K._lathe(gold, [[0.33, -0.022, true], [0.33, 0.022, true], [0.315, 0.022, true], [0.315, -0.022, true], [0.33, -0.022]], c, 26, GOLD_DEEP, tilt)
	for j in 12:   # (studs round the tilted band: the hours)
		var a := TAU * j / 12.0
		K._blob(K._st(k, "gem"), c + tilt * (Vector3(cos(a), 0, sin(a)) * 0.335), Vector3.ONE * 0.011, Color(0.15, 0.35, 0.95) if j % 3 else Color(0.85, 0.1, 0.15), {"lat": 4, "lon": 6})
	_starburst(K._st(k, "star"), c, 0.24, LIGHT, Basis(Vector3.UP, 0.4), true)
	K._lathe(gold, _up([[0.014, -0.42, true], [0.03, -0.45], [0.036, -0.49], [0.02, -0.55], [0.0, -0.6]]), c, 12, GOLD)


# The font's golden halo on its marble slab and the spout the water runs from: a fluted rose and a curved pipe.
static func _font(k: Dictionary) -> void:
	var gold := K._st(k, "gilt")
	var wall := FONT + Vector3(0.07, 0.0, 0.0)   # (the slab's face)
	K._ring(gold, wall + Vector3(0.022, 1.95, 0), Vector3.BACK, Vector3.UP, 0.17, 0.016, GOLD, 24, 6)
	K._ring(gold, wall + Vector3(0.016, 1.95, 0), Vector3.BACK, Vector3.UP, 0.135, 0.007, GOLD_DEEP, 28, 6)
	_starburst_flat(gold, wall + Vector3(0.012, 1.95, 0), 0.1)
	_needles_flat(K._st(k, "star"), wall + Vector3(0.016, 1.95, 0), 0.1)   # (Ted, Dec 2: every star should sparkle)
	_rosette(gold, wall + Vector3(0.0, 1.56, 0.0), Vector3.RIGHT, 0.075)
	var pts := []
	var radii := []
	for j in 11:
		var t := j / 10.0
		var a := t * PI * 0.5
		pts.append(wall + Vector3(0.03 + 0.175 * sin(a), 1.56 - 0.045 * (1.0 - cos(a)) - 0.02 * t, 0))
		radii.append(lerpf(0.03, 0.024, t) * (1.0 + 0.25 * smoothstep(0.85, 1.0, t)))
	K._sweep(gold, pts, radii, 12, GOLD, {"side": Vector3.BACK})
	K._lathe(K._st(k, "iron"), [[0.02, 0.0], [0.0, 0.004]], pts[10] + Vector3(0, 0.002, 0), 10, Color(0.02, 0.03, 0.05), Basis(Vector3.RIGHT, PI))


# The statue across from the font (Ted, Dec 1: "can we put something fun in the 'empty' corner across from the
# water basin? Maybe another shiny holy relic, but more of a statue or other sculpture"). A gilded angel on a
# marble plinth (the plinth: HollowBuildings._chapel), looking into the nave: a robe falling in folds, wings
# raised behind it, a halo, both hands lifting a star of light over its head. All of it turned and swept, no
# face: a figure, not a portrait.
static func _statue(k: Dictionary) -> void:
	var gold := K._st(k, "gilt")
	var at := STATUE
	var fwd := Vector3.LEFT          # it faces the nave
	var sd := Vector3.BACK
	var up := Vector3.UP
	# a moulded foot
	K._lathe(gold, [[0.2, 0.0, true], [0.2, 0.025], [0.185, 0.04, true], [0.16, 0.05], [0.15, 0.065], [0.0, 0.065]], at, 16, GOLD_DEEP)
	# the robe: fourteen folds, deep at the hem and dying out toward the waist
	var robe := []
	var rr := []
	for q: Array in [[0.06, 0.15], [0.1, 0.158], [0.22, 0.14], [0.4, 0.115], [0.56, 0.094], [0.64, 0.086], [0.72, 0.098], [0.8, 0.104], [0.85, 0.09], [0.875, 0.05]]:
		robe.append(at + up * float(q[0]) + fwd * 0.012 * sin(float(q[0]) * 4.0))
		rr.append(q[1])
	K._sweep(gold, robe, rr, 14, GOLD, {"side": sd, "squash": Vector2(1.0, 0.82), "open": true,
			"sec": func(a: float, u: float) -> float: return 1.0 + 0.1 * sin(a * 7.0 + 1.5708) * pow(1.0 - u, 1.3),   # (fourteen sides: a fold out, a fold in)
			"col": func(u: float) -> Color: return GOLD_DEEP.lerp(GOLD, smoothstep(0.0, 0.5, u))})
	# a girdle, its ends hanging
	K._ring(gold, at + up * 0.64 + fwd * 0.005, sd, fwd, 0.078, 0.008, GOLD.lightened(0.1), 14, 5)
	K._sweep(gold, [at + up * 0.64 + fwd * 0.076 + sd * 0.02, at + up * 0.52 + fwd * 0.094 + sd * 0.03, at + up * 0.42 + fwd * 0.1 + sd * 0.026], [0.007, 0.006, 0.009], 4, GOLD.lightened(0.1))
	# neck and head (bowed a little), hair gathered behind
	K._sweep(gold, [at + up * 0.86, at + up * 0.93 + fwd * 0.008], [0.03, 0.026], 8, GOLD, {"open": true})
	var head := at + up * 0.985 + fwd * 0.014
	K._blob(gold, head, Vector3(0.052, 0.064, 0.058), GOLD, {"lat": 6, "lon": 10})
	K._blob(gold, head - fwd * 0.028 + up * 0.004, Vector3(0.052, 0.058, 0.046), GOLD_DEEP, {"lat": 5, "lon": 8, "lump": 0.08, "seed": 2.0})
	# the halo: a ring behind the head, rays in it
	var hc := head - fwd * 0.07 + up * 0.02
	K._ring(gold, hc, sd, up, 0.105, 0.008, GOLD.lightened(0.15), 20, 5)
	for j in 12:
		var a := TAU * j / 12.0
		var d := sd * cos(a) + up * sin(a)
		K._point(gold, hc + d * 0.062, d.cross(fwd) * 0.008, fwd * 0.004, hc + d * 0.1, GOLD.lightened(0.2), 3)
	# the arms: up and forward, the hands together under the star
	var star := at + up * 1.3 + fwd * 0.1
	for s: float in [-1.0, 1.0]:
		var sh := at + up * 0.825 + sd * s * 0.092
		var el := at + up * 0.98 + sd * s * 0.2 + fwd * 0.06
		var hand := star - up * 0.085 + sd * s * 0.03
		K._blob(gold, sh, Vector3(0.036, 0.034, 0.036), GOLD, {"lat": 4, "lon": 8})
		# (a wide sleeve, falling open from the forearm)
		K._sweep(gold, [sh, (sh + el) * 0.5 - up * 0.012, el, el.lerp(hand, 0.55), hand - up * 0.02], [0.028, 0.03, 0.03, 0.024, 0.013], 7, GOLD, {"side": sd})
		K._blob(gold, hand, Vector3(0.016, 0.03, 0.02), GOLD.lightened(0.08), {"lat": 4, "lon": 6})
	_starburst(K._st(k, "star"), star, 0.065, LIGHT, Basis(Vector3.UP, 0.5), true)
	K._blob(K._st(k, "gem"), star, Vector3.ONE * 0.016, Color(1.0, 0.95, 0.75), {"lat": 4, "lon": 6})
	# the wings, raised: an arm of bone from each shoulder blade up and out, long flight feathers fanned from it
	# (the tallest standing over the head), and a row of short covering feathers laid over their roots
	for s: float in [-1.0, 1.0]:
		var root := at + up * 0.79 - fwd * 0.075 + sd * s * 0.045
		var wrist := root + up * 0.3 + sd * s * 0.2 - fwd * 0.05
		K._sweep(gold, [root, root.lerp(wrist, 0.5) + sd * s * 0.03, wrist, wrist + up * 0.05 + sd * s * 0.012], [0.03, 0.034, 0.026, 0.008], 6, GOLD, {"side": sd})
		for row in 2:
			var n := 9 if row == 0 else 7
			for i in n:
				var t := float(i) / (n - 1)
				var th := deg_to_rad(lerpf(4.0, 150.0, t) if row == 0 else lerpf(30.0, 165.0, t))
				var d := (up * cos(th) + sd * s * sin(th)).normalized()
				var ln := (lerpf(0.52, 0.27, t) + 0.07 * sin(t * PI)) * (1.0 if row == 0 else 0.5)
				var foot := wrist.lerp(root, t * 0.92) + fwd * (0.014 * row)
				var bend := -fwd * ln * 0.06 + (up * -sin(th) + sd * s * cos(th)) * ln * 0.07   # (each curves a little, out and back)
				var w := (0.05 if row == 0 else 0.042) * (0.85 + 0.25 * sin(t * PI))
				K._sweep(gold, [foot - d * 0.01, foot + d * ln * 0.4 + bend * 0.7, foot + d * ln * 0.8 + bend, foot + d * ln + bend * 0.6],
						[w * 0.55, w, w * 0.8, 0.004], 4, GOLD if row == 0 else GOLD.lightened(0.08), {"side": d.cross(fwd), "squash": Vector2(1.0, 0.16), "open": true,
						"col": func(u: float) -> Color: return GOLD_DEEP.lerp(GOLD.lightened(0.12), u)})


# An eight-pointed star laid flat on a wall that looks along +x.
static func _starburst_flat(st: SurfaceTool, c: Vector3, r: float) -> void:
	for j in 8:
		var a := TAU * j / 8.0
		var dir := Vector3(0, cos(a), sin(a))
		K._point(st, c, dir.cross(Vector3.RIGHT) * r * 0.24, Vector3(0.008, 0, 0), c + dir * r * (1.0 if j % 2 == 0 else 0.62), GOLD, 4, GOLD.lightened(0.15))


# The tower's finial: a spike with a knop, a halo, an eight-rayed star in it.
static func _finial(k: Dictionary) -> void:
	var gold := K._st(k, "gold")
	var at := Vector3(0.0, TOWER_TOP + 0.3, TOWER_Z)
	K._lathe(gold, _up([[0.0, 0.52], [0.02, 0.5], [0.028, 0.34, true], [0.06, 0.31, true], [0.07, 0.27], [0.055, 0.23, true], [0.034, 0.2], [0.05, 0.03], [0.075, 0.0]]), at, 14, GOLD)
	var c := at + Vector3(0, 0.8, 0)
	K._ring(gold, c, Vector3.RIGHT, Vector3.UP, 0.33, 0.028, GOLD, 26, 6)
	_starburst(gold, c, 0.21, GOLD.lightened(0.1), Basis(Vector3.UP, PI * 0.25))
	_needles(K._st(k, "star"), c, 0.21, Basis(Vector3.UP, PI * 0.25), 0.06)   # (Ted, Dec 2: the bell tower's star should sparkle too)


# The round window's stone: a moulded ring standing off the gable (two rolls and a hollow), and tracery over
# the glass: a boss and eight slender spokes on the leads of the rose's petals.
static func _rose_ring(k: Dictionary) -> void:
	var st := K._st(k, "stone")
	var stone := Color(0.86, 0.84, 0.79)
	var face := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)   # (turned round +z: the window looks out along it)
	K._lathe(st, [[0.69, -0.02, true], [0.69, 0.05], [0.665, 0.085], [0.625, 0.095], [0.6, 0.075, true], [0.575, 0.06], [0.55, 0.075, true], [0.525, 0.105], [0.49, 0.105],
			[0.462, 0.08, true], [0.455, 0.02], [0.455, -0.02]], ROSE, 36, stone, face)
	for j in 8:   # (four keystones and four lesser, breaking the ring)
		var a := TAU * j / 8.0 + PI * 0.5
		var dir := Vector3(cos(a), sin(a), 0)
		var big := j % 2 == 0
		K._block(st, ROSE + dir * 0.6 + Vector3(0, 0, 0.0), Vector2(0.075 if big else 0.05, 0.1 if big else 0.07), ROSE + dir * 0.6 + Vector3(0, 0, 0.125 if big else 0.112), Vector2(0.062 if big else 0.042, 0.088 if big else 0.06),
				stone.lightened(0.05), Basis(dir.cross(Vector3.BACK), Vector3.BACK, dir))
	K._lathe(st, [[0.05, 0.01, true], [0.05, 0.04], [0.036, 0.055], [0.018, 0.06], [0.0, 0.06]], ROSE, 14, stone, face)
	for j in 8:
		var a := TAU * j / 8.0
		var dir := Vector3(cos(a), sin(a), 0)
		K._sweep(st, [ROSE + dir * 0.04 + Vector3(0, 0, 0.03), ROSE + dir * 0.27 + Vector3(0, 0, 0.03), ROSE + dir * 0.47 + Vector3(0, 0, 0.03)], [0.02, 0.016, 0.02], 6, stone, {"side": Vector3.BACK, "squash": Vector2(1.0, 1.0)})
