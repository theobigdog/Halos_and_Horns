# The lanterns, rebuilt (Ted, Dec 3: "All of the lanterns I've looked at, props and structures, just have yellow
# rectangles for the lit-part, and it doesn't even fully cover the area it needs to... maybe we make the entire
# things a little more ornate, perhaps with different options for color and frame style?").
#
# Every lantern in the game is drawn here: the standing lantern props, the hanging lantern, the two lantern posts
# and the one hung on the decorated dead tree (refined_graveyard.gd and refined_trees.gd place them).
#
#   Panes of real glass sit IN the frame: every edge runs into a post, rail or arch (no gap round them), bevelled
#   round the front, faintly tinted, wavy like old glass. Inside is a candle in a drip pan; its flame is a mesh
#   (`own_flame`) that the prop's E action shows and hides (prop_animator.gd), and lit, the glass glows from the
#   flame outward and the wax glows near the top. Structures (hanging lantern, posts, tree) always burn.
#
#   Four frames (FRAMES): Iron (square, stepped plinth on bun feet, a ribbed bell roof with a pierced vent and a
#   door with hinges and a latch), Victorian (turned columns, scroll feet, scroll filigree in every pane, an ogee
#   roof with a crown of four S-scrolls), Gothic (pointed-arch panes under pierced spandrels, corner pinnacles,
#   a gablet over each face and a spire) and Carriage (six tapering panes, a round domed hood and a chimney with
#   a hat). Each has a ring bail through an eye on its finial.
#   Four colourways (COLOURS): black iron + clear glass, black iron + ruby glass, antique brass + amber glass,
#   verdigris copper + sea-green glass.
#
# A map piece's "style" (Models.set_style / RefinedModels.style) is frame * 4 + colourway, so style 0 is the iron
# lantern in black with clear glass: what old maps had, only better. The standing lantern is a prop, and props
# have no Style row: its other frames are props of their own (PROPS), each in one colourway.
#
# Colour: a chosen Colour (Models.tint) recolours the frame only. The glass, candle and flame are marked "extra"
# (tint leaves them alone) and "no_grime" (no grime overlay: it would muddy the glow).
#
# Materials: SOLID (metal by colourway, wax lit / unlit, flame, soot) and GLASS (by colourway, lit / unlit), all
# cached, none with per-instance values. Meshes are built once per frame at the standing lantern's size (0.694 m
# to the top of the bail) and placed by a scaled "Lantern" node.
extends RefCounted

const K = preload("res://scripts/demon_den.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")

const FRAMES := ["Iron", "Victorian", "Gothic", "Carriage"]
# name, metal colour (as seen), finish (0 black iron, 1 brass, 2 verdigris copper), glass colour (as seen), light
const COLOURS := [
	["black, clear glass", Color(0.13, 0.13, 0.14), 0, Color(0.92, 0.95, 0.9), Color(1.0, 0.72, 0.4)],
	["black, ruby glass", Color(0.13, 0.13, 0.14), 0, Color(0.95, 0.16, 0.12), Color(1.0, 0.36, 0.22)],
	["brass, amber glass", Color(0.82, 0.62, 0.3), 1, Color(1.0, 0.7, 0.28), Color(1.0, 0.64, 0.3)],
	["verdigris, green glass", Color(0.66, 0.4, 0.25), 2, Color(0.55, 0.88, 0.66), Color(0.78, 1.0, 0.66)],
]
# The standing lantern props: each frame is a prop of its own, in one colourway (style = frame * 4 + colourway).
const PROPS := {
	"halloween/lantern_standing": 0,
	"halloween/lantern_standing_victorian": 7,   # Victorian, verdigris
	"halloween/lantern_standing_gothic": 9,      # Gothic, ruby glass
	"halloween/lantern_standing_carriage": 14,   # Carriage, brass
}
# The structures that take a style (Creative's Style row).
const STYLED := ["halloween/lantern_hanging", "halloween/post_lantern", "halloween/post_lantern_base"]
const HEIGHT := 0.694          # a lantern as built: feet to the top of its bail
const WAX := Color(0.94, 0.88, 0.72)


static func style_names() -> Array:
	var out := []
	for f in FRAMES:
		for c in COLOURS:
			out.append("%s, %s" % [f, c[0]])
	return out


static func count() -> int:
	return FRAMES.size() * COLOURS.size()


static func frame_of(style: int) -> int:
	return clampi(style, 0, count() - 1) / COLOURS.size()


static func colour_of(style: int) -> int:
	return clampi(style, 0, count() - 1) % COLOURS.size()


# ---------------------------------------------------------------- placing one

# Puts a lantern of `style` into `root`: `at` is the middle of its feet (or, `hang`, the top of its bail), `height`
# how tall it is feet to bail, `max_w` the most it may be across. `live`: it always burns (structures); otherwise
# it starts out and the prop's E action lights it (prop_animator.gd swaps the materials marked here). Returns
# where its flame is, in root's space.
static func put(root: Node3D, style: int, at: Vector3, height: float, max_w: float, hang := false, live := true) -> Vector3:
	var f := frame_of(style)
	var c := colour_of(style)
	var made := _made(f)
	var box: AABB = made["box"]
	var k := minf(height / box.size.y, max_w / maxf(box.size.x, box.size.z))
	var node := Node3D.new()
	node.name = "Lantern"
	node.scale = Vector3.ONE * k
	node.position = at - Vector3(0.0, box.end.y * k if hang else 0.0, 0.0)
	root.add_child(node)
	_add(node, "LanternFrame", made["metal"], metal_mat(c), true)
	_add(node, "LanternSoot", made["soot"], solid_mat("soot"), false)
	var glass := _add(node, "LanternGlass", made["glass"], glass_mat(c, live), false)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wax := _add(node, "LanternCandle", made["wax"], solid_mat("wax_lit" if live else "wax"), false)
	var flame := _add(node, "LanternFlame", made["flame"], FlameFX.material("candle"), false)
	FlameFX.dress(flame)
	flame.set_meta("own_flame", true)
	flame.visible = live
	for mi: MeshInstance3D in [glass, wax, flame]:
		mi.set_meta("extra", true)      # (a chosen Colour is for the frame: Models.tint)
		mi.set_meta("no_grime", true)   # (grime multiplied over glass and flame turns the glow to mud)
	if not live:
		glass.set_meta("lit_mat", glass_mat(c, true))
		glass.set_meta("unlit_mat", glass_mat(c, false))
		wax.set_meta("lit_mat", solid_mat("wax_lit"))
		wax.set_meta("unlit_mat", solid_mat("wax"))
	root.set_meta("light_color", COLOURS[c][4])
	var spot: Vector3 = node.transform * (made["flame_at"] as Vector3)
	return spot


# How big a lantern of this frame comes out at `height` (to fit things round it).
static func size_at(style: int, height: float, max_w: float) -> Vector3:
	var box: AABB = _made(frame_of(style))["box"]
	var k := minf(height / box.size.y, max_w / maxf(box.size.x, box.size.z))
	return box.size * k


static func _add(node: Node3D, nm: String, mesh: Mesh, mat: Material, collide: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	if not collide:
		mi.set_meta("no_collide", true)
	node.add_child(mi)
	return mi


# The chain a hanging lantern hangs by: from the bail's top at `from` up to a ring at `to` (to hang on a hook or a
# nail), in the frame's metal.
static func chain(root: Node3D, style: int, from: Vector3, to: Vector3) -> void:
	var key := "chain_%s_%s" % [from, to]
	if not _cache.has(key):
		var k := {}
		var m := K._st(k, "metal")
		K._ring(m, to + Vector3(0, -0.026, 0), Vector3.UP, Vector3.RIGHT, 0.02, 0.0045, W, 16, 6)
		K._chain(m, to + Vector3(0, -0.05, 0), from + Vector3(0, -0.004, 0), W, 0.045, 0.0042)
		_cache[key] = _commit(k)["metal"]
	_add(root, "LanternChain", _cache[key], metal_mat(colour_of(style)), false)


# ---------------------------------------------------------------- materials

const SOLID := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;          // 0 metal, 1 wax, 2 flame, 3 soot
uniform vec3 metal = vec3(0.13, 0.13, 0.14);   // the metal's colour, as seen
uniform int finish = 0;        // 0 black iron, 1 brass, 2 verdigris copper
uniform float lit = 0.0;       // wax: the flame above it is burning
varying vec3 lp;
varying vec3 wn;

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
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (mode == 2) {
		// the flame leans and shivers, its tip most (the vertex colour's alpha), each to its own time
		vec3 o = MODEL_MATRIX[3].xyz;
		float ph = VERTEX.x * 9.0 + VERTEX.z * 13.0 + o.x * 3.1 + o.z * 1.7;
		VERTEX.x += COLOR.a * 0.0035 * sin(TIME * 7.0 + ph) * (0.6 + 0.4 * sin(TIME * 2.3 + ph * 1.7));
		VERTEX.z += COLOR.a * 0.0035 * sin(TIME * 5.3 + ph * 2.1);
		VERTEX.y += COLOR.a * 0.0025 * sin(TIME * 11.0 + ph * 0.7);
	}
}

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 emit = vec3(0.0);
	float rough = 0.6;
	float met = 0.0;
	float spec = 0.5;
	float height = 0.0;
	float g = n3(lp * 60.0);
	if (mode == 0) {
		vec3 nn = normalize(NORMAL);
		vec3 vv = normalize(VIEW);
		vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, nn), 0.0)).xyz;
		float above = smoothstep(-0.3, 0.8, rw.y);
		float edge = pow(1.0 - clamp(dot(nn, vv), 0.0, 1.0), 3.0);
		if (finish == 0) {
			// black wrought iron, oiled: hammer marks, a soft polish on the high spots
			float ham = n3(lp * 140.0);
			col *= metal * (0.9 + 0.16 * ham + 0.06 * g);
			met = 0.5;
			rough = 0.28 + 0.16 * ham;
			spec = 0.7;
			height = ham * 0.0005;
			emit = vec3(0.5, 0.52, 0.56) * (0.02 * above + 0.05 * edge);
		} else if (finish == 1) {
			// antique brass: polished, gone brown in patches and in the hollows (the vertex colour)
			float tarn = smoothstep(0.55, 0.85, n3(lp * 90.0) * 0.7 + n3(lp * 25.0) * 0.3) * 0.3 + (1.0 - COLOR.r) * 0.7;
			col = metal * (0.94 + 0.12 * g);
			col = mix(col, col * vec3(0.5, 0.4, 0.27), clamp(tarn, 0.0, 1.0));
			met = 0.6;
			rough = 0.15 + 0.25 * tarn;
			spec = 0.9;
			float glint = smoothstep(0.9, 0.98, n3(lp * 220.0)) * 0.5;
			// (a little of its own shine, so it reads as brass under a plain sky, but not so much it glows at night)
			emit = col * (0.03 + 0.1 * above * above + 0.12 * edge) * (1.0 - 0.6 * clamp(tarn, 0.0, 1.0)) + vec3(1.0, 0.9, 0.7) * glint * above * 0.2;
		} else {
			// copper gone to verdigris: a soft blue-green crust nearly all over, thicker and paler on top and in
			// the hollows, the warm copper only glinting through in small worn specks
			float up = clamp(normalize(wn).y, 0.0, 1.0);
			float wear = smoothstep(0.7, 0.85, n3(lp * 160.0) * 0.6 + n3(lp * 45.0) * 0.4 - 0.25 * up - 0.3 * (1.0 - COLOR.r));
			float pat = 1.0 - wear * 0.85;
			vec3 verd = mix(vec3(0.24, 0.47, 0.42), vec3(0.45, 0.66, 0.57), clamp(n3(lp * 70.0) * 0.6 + 0.35 * up + 0.3 * (1.0 - COLOR.r), 0.0, 1.0));
			verd *= 0.88 + 0.2 * n3(lp * 300.0);
			col = mix(metal * (0.88 + 0.24 * g), verd, pat);
			met = mix(0.55, 0.0, pat);
			rough = mix(0.3, 0.88, pat);
			spec = mix(0.8, 0.25, pat);
			height = pat * n3(lp * 260.0) * 0.0005;
			emit = col * (1.0 - pat) * (0.03 + 0.1 * above * above + 0.12 * edge);
		}
	} else if (mode == 1) {
		// beeswax: matt, a little mottled, and near a burning flame the light comes through it (the vertex
		// colour's alpha is how near the top of the candle this is)
		float lump = n3(lp * 220.0);
		col *= 0.88 + 0.1 * g + 0.06 * lump;
		col = mix(col, col * vec3(1.0, 0.9, 0.72), n3(lp * 90.0) * 0.5);
		rough = 0.72 + 0.12 * lump;
		spec = 0.2;
		emit = col * vec3(1.0, 0.62, 0.3) * (0.03 + lit * 0.85 * pow(max(COLOR.a, 0.0), 3.0));
		height = lump * 0.0003;
	} else if (mode == 2) {
		// a flame: blue at the wick, white-gold in the body, amber toward the tip
		col = vec3(0.0);
		emit = mix(vec3(1.0, 0.82, 0.4), vec3(1.0, 0.42, 0.07), smoothstep(0.3, 1.0, COLOR.a));
		emit = mix(vec3(0.35, 0.3, 0.55), emit, smoothstep(0.0, 0.06, COLOR.a));
		emit *= 1.25 + 0.2 * sin(TIME * 9.0 + lp.x * 40.0 + lp.z * 31.0);
		rough = 1.0;
		spec = 0.0;
	} else {
		// soot: wicks, the dark of a pierced hole
		col *= 0.03;
		rough = 0.95;
		spec = 0.05;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) * (mode == 2 ? 2.2 : 1.0);
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = met;
	SPECULAR = spec;
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes)
	{
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		vec3 bent = abs(det) * NORMAL - grad;
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""

# Glass: faintly tinted, wavy like old glass, brighter and more solid at a glancing angle and on the bevel round
# its edge (the vertex colour's alpha is 1 on the flat, 0 on the bevel), and lit, glowing from the flame outward
# (UV runs 0..1 across each pane, up from its foot).
const GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, shadows_disabled;
uniform vec3 tint = vec3(0.92, 0.95, 0.9);    // as seen
uniform vec3 glow = vec3(1.0, 0.72, 0.4);     // the flame's light, as seen
uniform float lit = 0.0;
varying vec3 lp;

float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float bevel = 1.0 - COLOR.a;
	// old glass: long faint waves and the odd seed (a bubble)
	float wave = n2(UV * vec2(3.0, 7.0) + lp.xz * 9.0) - 0.5;
	vec3 nn = normalize(NORMAL + (TANGENT * wave * 0.06 + BINORMAL * wave * 0.03));
	vec3 vv = normalize(VIEW);
	float facing = clamp(dot(nn, vv), 0.0, 1.0);
	float fres = pow(1.0 - facing, 4.0);
	vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, nn), 0.0)).xyz;
	float above = smoothstep(-0.2, 0.9, rw.y);
	float streak = pow(0.5 + 0.5 * sin(rw.x * 4.0 + rw.z * 3.0 + rw.y * 6.0 + wave * 3.0), 14.0);
	float seed = smoothstep(0.955, 0.985, n2(UV * vec2(22.0, 34.0) + lp.xz * 31.0)) * 0.6;
	vec2 d = (UV - vec2(0.5, 0.42)) * vec2(1.3, 1.0);
	float heat = exp(-dot(d, d) * 6.0);
	float g = lit * (0.12 + 0.88 * heat);
	vec3 refl = mix(vec3(0.5, 0.55, 0.62), vec3(0.92, 0.95, 1.0), above) * (0.25 + 0.75 * fres) + vec3(1.0) * streak * above * 0.6;
	float sat = 1.0 - min(min(tint.r, tint.g), tint.b);
	vec3 alb = tint * (0.3 + 0.2 * seed);
	// (lit, the glass only warms round where the flame shows through it, and its bevel catches the light: the
	// panes stay clear enough to see the candle; a flat glowing pane is what Ted asked to be rid of)
	vec3 emit = glow * mix(vec3(1.0), tint, 0.7) * g * (0.7 + 0.8 * bevel) + refl * (0.1 + 0.3 * bevel + 0.2 * seed) * (1.0 - 0.6 * g);
	ALBEDO = pow(alb, vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ALPHA = clamp(0.1 + 0.22 * sat + 0.45 * fres + 0.3 * bevel + 0.2 * seed + 0.12 * g, 0.0, 0.9);
	ROUGHNESS = 0.05;
	METALLIC = 0.0;
	SPECULAR = 0.7;
}
"""

const SOLID_MODES := {"metal": 0, "wax": 1, "wax_lit": 1, "flame": 2, "soot": 3}

static var _solid: Shader
static var _glass: Shader
static var _mats := {}
static var _cache := {}


static func solid_mat(bucket: String) -> ShaderMaterial:
	if not _mats.has(bucket):
		if _solid == null:
			_solid = load("res://scripts/shader_ahead.gd").of(SOLID)
		var m := ShaderMaterial.new()
		m.shader = _solid
		m.set_shader_parameter("mode", SOLID_MODES[bucket])
		m.set_shader_parameter("lit", 1.0 if bucket == "wax_lit" else 0.0)
		_mats[bucket] = m
	return _mats[bucket]


static func metal_mat(c: int) -> ShaderMaterial:
	var key := "metal_%d" % c
	if not _mats.has(key):
		var m := solid_mat("metal").duplicate() as ShaderMaterial
		var col: Color = COLOURS[c][1]
		m.set_shader_parameter("metal", Vector3(col.r, col.g, col.b))
		m.set_shader_parameter("finish", int(COLOURS[c][2]))
		_mats[key] = m
	return _mats[key]


static func glass_mat(c: int, lit: bool) -> ShaderMaterial:
	var key := "glass_%d_%d" % [c, int(lit)]
	if not _mats.has(key):
		if _glass == null:
			_glass = load("res://scripts/shader_ahead.gd").of(GLASS)
		var m := ShaderMaterial.new()
		m.shader = _glass
		var t: Color = COLOURS[c][3]
		var l: Color = COLOURS[c][4]
		m.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
		m.set_shader_parameter("glow", Vector3(l.r, l.g, l.b))
		m.set_shader_parameter("lit", 1.0 if lit else 0.0)
		_mats[key] = m
	return _mats[key]


# ---------------------------------------------------------------- building a frame (once each)

static func _made(f: int) -> Dictionary:
	var key := "frame_%d" % f
	if not _cache.has(key):
		var k := {}
		for b in ["metal", "glass", "wax", "flame", "soot"]:
			K._st(k, b)
		var flame_at: Vector3
		match f:
			0: flame_at = _iron(k)
			1: flame_at = _victorian(k)
			2: flame_at = _gothic(k)
			_: flame_at = _carriage(k)
		var made := _commit(k)
		var box := AABB()
		var first := true
		for b in ["metal", "glass"]:
			var bb: AABB = (made[b] as Mesh).get_aabb()
			box = bb if first else box.merge(bb)
			first = false
		made["box"] = box
		made["flame_at"] = flame_at
		_cache[key] = made
	return _cache[key]


static func _commit(k: Dictionary) -> Dictionary:
	var out := {}
	for b: String in k:
		var st: SurfaceTool = k[b]
		st.generate_normals()
		st.index()
		if b == "glass":
			st.generate_tangents()
		var mesh := ArrayMesh.new()
		st.commit(mesh)
		out[b] = mesh
	return out


# ---------------------------------------------------------------- the kit

const W := Color(1, 1, 1)
const SHADE := Color(0.72, 0.72, 0.72)   # (hollows and undersides: brass tarnishes there, verdigris gathers)


# A turned profile with flat sides (a square or a hexagon...): prof = [[apothem, height], ...] bottom to top round
# the outside, a third element true starts a crisp edge. Each side is flat and its own smoothing group (a lathe
# with 4 sides would shade like a pillow), `rot` turns it (PI / 4: a square's faces square to the axes).
static func _plathe(st: SurfaceTool, prof: Array, at: Vector3, sides: int, col: Color, rot := PI / 4.0) -> void:
	var kk := 1.0 / cos(PI / sides)
	for j in sides:
		var a0 := rot + TAU * j / sides
		var a1 := rot + TAU * (j + 1) / sides
		var d0 := Vector3(cos(a0), 0.0, sin(a0)) * kk
		var d1 := Vector3(cos(a1), 0.0, sin(a1)) * kk
		var mid := Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5))
		K._grp(st)
		for i in prof.size() - 1:
			var p0: Array = prof[i]
			var p1: Array = prof[i + 1]
			if p0.size() > 2 and i > 0:
				K._grp(st)
			var r0: float = p0[0]
			var r1: float = p1[0]
			var y0: float = p0[1]
			var y1: float = p1[1]
			var out := mid * (y1 - y0) - Vector3.UP * (r1 - r0)
			if out.length() < 0.000001:
				continue
			var v00 := at + d0 * r0 + Vector3.UP * y0
			var v01 := at + d1 * r0 + Vector3.UP * y0
			var v10 := at + d0 * r1 + Vector3.UP * y1
			var v11 := at + d1 * r1 + Vector3.UP * y1
			var cc := col if out.y >= -0.001 else col * SHADE
			if r0 < 0.000001:
				K._t(st, v00, v10, v11, cc, out)
			elif r1 < 0.000001:
				K._t(st, v00, v10, v01, cc, out)
			else:
				K._q(st, v00, v10, v11, v01, cc, out)


# The corner (hip) line of a _plathe: where its profile runs along the corner at angle `a`.
static func _hip(prof: Array, at: Vector3, sides: int, a: float, lift := 0.0) -> Array:
	var kk := 1.0 / cos(PI / sides)
	var out := []
	for p: Array in prof:
		out.append(at + Vector3(cos(a), 0.0, sin(a)) * (float(p[0]) * kk + lift) + Vector3.UP * float(p[1]))
	return out


# A flat disc (soot in a pierced hole, a rivet head), facing n.
static func _disc(st: SurfaceTool, c: Vector3, n: Vector3, r: float, col: Color, sides := 10) -> void:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	K._flat(st)
	for j in sides:
		var a0 := TAU * j / sides
		var a1 := TAU * (j + 1) / sides
		K._t(st, c, c + (u * cos(a0) + v * sin(a0)) * r, c + (u * cos(a1) + v * sin(a1)) * r, col, n)


# A pane of glass: `pts` its outline (3D, in one plane, convex, in order), `n` its outside, t thick. Its front is
# bevelled `b` wide round the edge; UV runs 0..1 across it and up it (the glow is placed by UV).
static func _pane(st: SurfaceTool, pts: Array, n: Vector3, t: float, b: float) -> void:
	var cen := Vector3.ZERO
	for p: Vector3 in pts:
		cen += p
	cen /= pts.size()
	var ay := (Vector3.UP - n * Vector3.UP.dot(n)).normalized()
	var ax := ay.cross(n).normalized()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in pts:
		var q := Vector2((p - cen).dot(ax), (p - cen).dot(ay))
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var span := hi - lo
	var uv := func(p: Vector3) -> Vector2:
		return Vector2(((p - cen).dot(ax) - lo.x) / span.x, ((p - cen).dot(ay) - lo.y) / span.y)
	var inner := []
	for p: Vector3 in pts:
		var q := Vector2((p - cen).dot(ax), (p - cen).dot(ay))
		var hw := span * 0.5
		var c2 := (lo + hi) * 0.5
		var s := Vector2((hw.x - b) / hw.x, (hw.y - b) / hw.y)
		var q2 := c2 + (q - c2) * s
		inner.append(cen + ax * q2.x + ay * q2.y)
	var cin := Vector3.ZERO
	for p: Vector3 in inner:
		cin += p
	cin /= inner.size()
	var front := n * t * 0.5
	var drop := n * t * 0.2   # (the bevel falls to here at the edge)
	var flat := Color(1, 1, 1, 1)
	var bev := Color(1, 1, 1, 0)
	K._flat(st)
	var m := pts.size()
	for i in m:
		var j := (i + 1) % m
		var a: Vector3 = pts[i]
		var bb: Vector3 = pts[j]
		var ia: Vector3 = inner[i]
		var ib: Vector3 = inner[j]
		# the flat front, the bevel, the back, the edge
		K._t(st, cin + front, ia + front, ib + front, flat, n, uv.call(cin), uv.call(ia), uv.call(ib))
		var bn := n + ((a + bb) * 0.5 - (ia + ib) * 0.5).normalized() * 0.35
		K._t(st, ia + front, a + drop, bb + drop, flat, bn, uv.call(ia), uv.call(a), uv.call(bb), bev, bev)
		K._t(st, ia + front, bb + drop, ib + front, flat, bn, uv.call(ia), uv.call(bb), uv.call(ib), bev, flat)
		K._t(st, cen - front, a - front, bb - front, flat, -n, uv.call(cen), uv.call(a), uv.call(bb))
		var en := ((a + bb) * 0.5 - cen).normalized()
		K._t(st, a + drop, a - front, bb - front, bev, en, uv.call(a), uv.call(a), uv.call(bb), bev, bev)
		K._t(st, a + drop, bb - front, bb + drop, bev, en, uv.call(a), uv.call(bb), uv.call(bb), bev, bev)


# Points along a scroll: a spiral round c (in the plane of u and v), from angle a0 to a1, radius r0 to r1.
static func _spiral(c: Vector3, u: Vector3, v: Vector3, r0: float, r1: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for j in n:
		var t := float(j) / (n - 1)
		var a := lerpf(a0, a1, t)
		var r := lerpf(r0, r1, t)
		out.append(c + (u * cos(a) + v * sin(a)) * r)
	return out


# A flat strap of iron swept along pts (filigree, scrolls): wider than thick, the flat facing `side` x along.
static func _strap(st: SurfaceTool, pts: Array, w: float, th: float, side: Vector3, taper := 0.6) -> void:
	var radii := []
	for j in pts.size():
		var t := float(j) / maxf(1.0, pts.size() - 1)
		radii.append(w * lerpf(1.0, taper, t))
	K._sweep(st, pts, radii, 6, W, {"squash": Vector2(1.0, th / w), "side": side})


# The ring bail: an eye on top of the finial at `eye` and a ring through it (its top about HEIGHT).
static func _bail(k: Dictionary, eye: Vector3) -> void:
	var m := K._st(k, "metal")
	K._ring(m, eye, Vector3.RIGHT, Vector3.UP, 0.0085, 0.0028, W, 12, 6)
	var big := 0.034
	var wire := 0.0055
	K._ring(m, eye + Vector3.UP * big, Vector3.UP, Vector3.BACK, big, wire, W, 26, 7)


# A candle in a drip pan standing on `foot`. Returns where its flame is.
static func _candle(k: Dictionary, foot: Vector3, h := 0.11, r := 0.019) -> Vector3:
	var m := K._st(k, "metal")
	var wax := K._st(k, "wax")
	K._lathe(m, [[0.0, 0.0], [0.042, 0.0, true], [0.047, 0.007], [0.049, 0.012, true], [0.046, 0.013, true], [0.03, 0.007], [0.024, 0.008, true],
			[0.023, 0.03, true], [0.0, 0.03]], foot, 18, W)
	var base := foot + Vector3(0, 0.026, 0)
	var top := base + Vector3(0, h, 0)
	var pts := []
	var radii := []
	for q: Array in [[0.0, 1.06], [0.05, 1.0], [0.5, 0.99], [0.9, 1.0], [1.0, 0.97]]:
		pts.append(base + Vector3(0, h * float(q[0]), 0))
		radii.append(r * float(q[1]))
	K._sweep(wax, pts, radii, 14, WAX, {"open": true, "col": func(u: float) -> Color: return Color(WAX.r, WAX.g, WAX.b, u)})
	# the top: melted into a hollow round the wick, lower on one side
	var lit := Color(WAX.r, WAX.g, WAX.b, 1.0)
	K._grp(wax)
	for j in 14:
		var a0 := TAU * j / 14.0
		var a1 := TAU * (j + 1) / 14.0
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var dip0 := 0.004 * (0.5 + 0.5 * cos(a0 - 0.8))
		var dip1 := 0.004 * (0.5 + 0.5 * cos(a1 - 0.8))
		var o0 := top + d0 * r * 0.97 + Vector3(0, -dip0, 0)
		var o1 := top + d1 * r * 0.97 + Vector3(0, -dip1, 0)
		var i0 := top + d0 * r * 0.55 + Vector3(0, -0.006, 0)
		var i1 := top + d1 * r * 0.55 + Vector3(0, -0.006, 0)
		K._q(wax, o0, o1, i1, i0, lit, Vector3.UP)
		K._t(wax, i0, i1, top + Vector3(0, -0.008, 0), lit, Vector3.UP)
		K._q(wax, top + d0 * r * 0.97 + Vector3(0, -0.006, 0), top + d1 * r * 0.97 + Vector3(0, -0.006, 0), o1, o0, lit, d0 + d1)
	# wax run over the lip: short fat beads half sunk in the side
	for j in 3:
		var a := 0.8 + (j - 1.0) * 0.7
		var d := Vector3(cos(a), 0, sin(a))
		var ln := 0.014 + 0.016 * absf(sin(j * 2.3 + 0.4))
		var start := top + d * (r * 0.9) + Vector3(0, -0.004, 0)
		var run := []
		var rr := []
		for q: Array in [[0.0, 0.0035], [0.4, 0.0045], [0.85, 0.005], [1.0, 0.003]]:
			run.append(start + Vector3(0, -ln * float(q[0]), 0) + d * (r * 0.08 * float(q[0])))
			rr.append(q[1])
		var uu := 1.0 - ln / h
		K._sweep(wax, run, rr, 5, WAX, {"side": d.cross(Vector3.UP), "squash": Vector2(1.3, 0.8),
				"col": func(t: float) -> Color: return Color(WAX.r, WAX.g, WAX.b, lerpf(1.0, uu, t))})
	# the wick and the flame on it
	var wick := top + Vector3(0, -0.006, 0)
	K._sweep(K._st(k, "soot"), [wick, wick + Vector3(0.001, 0.012, 0.0)], [0.0014, 0.0011], 5, W)
	var s := 0.8
	var fc := wick + Vector3(0, 0.046 * s, 0)
	# the shared flame (flame_fx.gd, Dec 14): a card that turns to the camera, drawn by its shader
	FlameFX.add(K._st(k, "flame"), wick + Vector3(0, 0.004, 0), 0.075 * s, 0.0115 * s, {"seed": 0.3})
	return fc


# A square frame of four rails at height y (centre of the rails), apothem `a`, rails `w` deep and `h` tall.
static func _rails(st: SurfaceTool, y: float, a: float, w: float, h: float, col := W) -> void:
	for s: float in [-1.0, 1.0]:
		K._box(st, Vector3(0, y, s * a), Vector3(a * 2.0 + w, h, w), col)
		K._box(st, Vector3(s * a, y, 0), Vector3(w, h * 0.96, a * 2.0 - w * 0.4), col)   # (a hair lower: no shared faces)


# Four panes on the faces of a square body (apothem a), from y0 to y1, each `hw` either side of the middle.
static func _square_panes(k: Dictionary, a: float, y0: float, y1: float, hw: float) -> void:
	var g := K._st(k, "glass")
	for side in 4:
		var n := Vector3(sin(side * PI * 0.5), 0.0, cos(side * PI * 0.5))
		var t := Vector3(n.z, 0.0, -n.x)
		var c := n * a
		_pane(g, [c + t * hw + Vector3.UP * y0, c - t * hw + Vector3.UP * y0, c - t * hw + Vector3.UP * y1, c + t * hw + Vector3.UP * y1], n, 0.004, 0.007)


# ---------------------------------------------------------------- 0: Iron

# A square iron lantern: four bun feet, a moulded plinth, corner posts with collars, rails top and bottom, a door
# in the front pane (two hinge knuckles, a latch), a bell roof with ribbed hips and a ball at each corner, a pierced
# vent drum with its own little roof, a turned finial, the bail.
static func _iron(k: Dictionary) -> Vector3:
	var m := K._st(k, "metal")
	var soot := K._st(k, "soot")
	var a := 0.12        # the posts' centre lines
	var floor_y := 0.07
	var top := 0.4
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K._lathe(m, [[0.0, 0.0], [0.019, 0.0, true], [0.024, 0.008], [0.021, 0.017], [0.012, 0.023], [0.0, 0.024]], Vector3(sx * 0.13, 0.0, sz * 0.13), 12, W)
	_plathe(m, [[0.0, 0.021], [0.153, 0.021, true], [0.153, 0.031, true], [0.149, 0.034, true], [0.143, 0.038], [0.139, 0.044], [0.138, 0.05], [0.134, 0.055, true],
			[0.134, floor_y, true], [0.0, floor_y]], Vector3.ZERO, 4, W)
	_rails(m, floor_y + 0.011, a, 0.018, 0.022)
	_rails(m, top - 0.011, a, 0.018, 0.022)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * a, 0.0, sz * a)
			K._box(m, c + Vector3(0, (floor_y + top) * 0.5, 0), Vector3(0.022, top - floor_y, 0.022), W)
			for y: float in [floor_y + 0.03, top - 0.03]:   # turned-looking collars
				_plathe(m, [[0.0, y - 0.006], [0.0145, y - 0.006, true], [0.016, y - 0.003], [0.016, y + 0.003], [0.0145, y + 0.006, true], [0.0, y + 0.006]], c, 4, W)
	_square_panes(k, a, floor_y + 0.006, top - 0.006, a - 0.004)
	# the door (front, +z): hinge knuckles on the right post, a latch on the left
	for y: float in [floor_y + 0.07, top - 0.07]:
		K._lathe(m, [[0.0, -0.014], [0.0055, -0.014, true], [0.0055, 0.014, true], [0.0, 0.014]], Vector3(a + 0.006, y, a + 0.014), 10, W)
		K._box(m, Vector3(a - 0.004, y, a + 0.0125), Vector3(0.018, 0.012, 0.003), W)
	var latch := Vector3(-a + 0.006, (floor_y + top) * 0.5, a + 0.016)
	K._box(m, latch + Vector3(0.012, 0, -0.003), Vector3(0.028, 0.006, 0.003), W)
	K._lathe(m, [[0.0, 0.0], [0.006, 0.0, true], [0.006, 0.004], [0.009, 0.008], [0.006, 0.013], [0.0, 0.014]], latch, 10, W, Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN))
	# the roof: a bell, its hips ribbed, a ball at each corner of the eave
	var roof := [[0.0, top], [0.168, top, true], [0.168, top + 0.01, true], [0.158, top + 0.017, true], [0.133, top + 0.03], [0.108, top + 0.05],
			[0.085, top + 0.077], [0.068, top + 0.105], [0.056, top + 0.13, true], [0.0, top + 0.13]]
	_plathe(m, roof, Vector3.ZERO, 4, W)
	for j in 4:
		var hip := _hip(roof.slice(3, 9), Vector3.ZERO, 4, PI / 4.0 + j * PI * 0.5, 0.0015)
		var radii := []
		for p in hip:
			radii.append(0.0055)
		K._sweep(m, hip, radii, 6, W)
		var corner: Vector3 = _hip([roof[1]], Vector3.ZERO, 4, PI / 4.0 + j * PI * 0.5, -0.004)[0]
		K._blob(m, corner + Vector3(0, 0.012, 0), Vector3.ONE * 0.0095, W, {"lat": 5, "lon": 10})
	# the vent: a drum pierced with holes, a little flared roof over it
	var v0 := top + 0.128
	_plathe(m, [[0.0, v0], [0.042, v0, true], [0.042, v0 + 0.036, true], [0.0, v0 + 0.036]], Vector3.ZERO, 4, W)
	for side in 4:
		var n := Vector3(sin(side * PI * 0.5), 0.0, cos(side * PI * 0.5))
		var t := Vector3(n.z, 0.0, -n.x)
		for i in 3:
			_disc(soot, n * 0.0425 + t * (i - 1) * 0.024 + Vector3.UP * (v0 + 0.018), n, 0.0068, W)
	_plathe(m, [[0.0, v0 + 0.034], [0.06, v0 + 0.034, true], [0.06, v0 + 0.04, true], [0.045, v0 + 0.048], [0.022, v0 + 0.056], [0.0, v0 + 0.058]], Vector3.ZERO, 4, W)
	var fin := v0 + 0.055
	K._lathe(m, [[0.0, fin], [0.012, fin], [0.017, fin + 0.008], [0.014, fin + 0.016], [0.006, fin + 0.021, true], [0.006, fin + 0.027], [0.0085, fin + 0.03], [0.0, fin + 0.034]], Vector3.ZERO, 12, W)
	_bail(k, Vector3(0, fin + 0.04, 0))
	return _candle(k, Vector3(0, floor_y, 0))


# ---------------------------------------------------------------- 1: Victorian

# Turned columns at the corners, four scroll feet under a moulded plinth, scroll filigree at the top of every pane,
# an ogee roof with a crown of four S-scrolls rising from its corners to an urn finial, the bail.
static func _victorian(k: Dictionary) -> Vector3:
	var m := K._st(k, "metal")
	var a := 0.115
	var floor_y := 0.08
	var top := 0.41
	_plathe(m, [[0.0, 0.034], [0.142, 0.034, true], [0.146, 0.04], [0.146, 0.046, true], [0.138, 0.05, true], [0.134, 0.056], [0.13, 0.064], [0.13, floor_y, true], [0.0, floor_y]], Vector3.ZERO, 4, W)
	# scroll feet: from under each corner of the plinth out and down to a curl on the floor
	for j in 4:
		var ang := PI / 4.0 + j * PI * 0.5
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var side := d.cross(Vector3.UP)
		var pts := [d * 0.15 + Vector3.UP * 0.05, d * 0.175 + Vector3.UP * 0.042, d * 0.19 + Vector3.UP * 0.028]
		pts.append_array(_spiral(d * 0.178 + Vector3.UP * 0.017, d, Vector3.UP, 0.014, 0.004, 0.3, -PI * 1.6, 12))
		_strap(m, pts, 0.008, 0.0045, side, 0.55)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * a, floor_y - 0.002, sz * a)
			var h := top - floor_y + 0.004
			K._lathe(m, [[0.0, 0.0], [0.014, 0.0, true], [0.014, 0.008, true], [0.0095, 0.012], [0.0085, h * 0.2], [0.012, h * 0.24], [0.0085, h * 0.28],
					[0.0078, h * 0.5], [0.0085, h * 0.72], [0.012, h * 0.76], [0.0085, h * 0.8], [0.0095, h - 0.012], [0.014, h - 0.008, true], [0.014, h, true], [0.0, h]], c, 9, W)
	_rails(m, floor_y + 0.01, a, 0.016, 0.02)
	_rails(m, top - 0.01, a, 0.016, 0.02)
	_square_panes(k, a, floor_y + 0.006, top - 0.006, a - 0.004)
	# filigree: in each pane, two C-scrolls hanging from the top rail's middle, curling into the corners
	for side in 4:
		var n := Vector3(sin(side * PI * 0.5), 0.0, cos(side * PI * 0.5))
		var t := Vector3(n.z, 0.0, -n.x)
		var face := n * (a + 0.006)
		for s: float in [-1.0, 1.0]:
			var pts := [face + Vector3.UP * (top - 0.02), face + t * s * 0.02 + Vector3.UP * (top - 0.038), face + t * s * 0.05 + Vector3.UP * (top - 0.046)]
			pts.append_array(_spiral(face + t * s * 0.072 + Vector3.UP * (top - 0.034), t * s, Vector3.UP, 0.018, 0.005, -PI * 0.55, PI * 1.25, 12))
			_strap(m, pts, 0.003, 0.0042, n, 0.7)
			K._blob(m, face + t * s * (a - 0.016) + Vector3.UP * (floor_y + 0.026), Vector3.ONE * 0.0055, W, {"lat": 4, "lon": 8})
	# the roof: an ogee, swelling then drawn in to a neck
	var r0 := top
	var roof := [[0.0, r0], [0.158, r0, true], [0.158, r0 + 0.012, true], [0.152, r0 + 0.018, true], [0.148, r0 + 0.026], [0.138, r0 + 0.038], [0.118, r0 + 0.05],
			[0.092, r0 + 0.058], [0.07, r0 + 0.066], [0.055, r0 + 0.078], [0.045, r0 + 0.095], [0.04, r0 + 0.11, true], [0.0, r0 + 0.11]]
	_plathe(m, roof, Vector3.ZERO, 4, W)
	# the finial: an urn on a stem
	var u0 := r0 + 0.108
	K._lathe(m, [[0.0, u0], [0.028, u0], [0.031, u0 + 0.006, true], [0.02, u0 + 0.012], [0.012, u0 + 0.02], [0.011, u0 + 0.05], [0.018, u0 + 0.058],
			[0.025, u0 + 0.07], [0.02, u0 + 0.082], [0.009, u0 + 0.088], [0.0095, u0 + 0.094], [0.0, u0 + 0.1]], Vector3.ZERO, 14, W)
	# the crown: four S-scrolls from the eave corners up to the stem
	for j in 4:
		var ang := PI / 4.0 + j * PI * 0.5
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var side := d.cross(Vector3.UP)
		# (a curl sitting on the hip near the eave, winding out, then the strap rising and leaning in)
		var pts := _spiral(d * 0.2 + Vector3.UP * (r0 + 0.05), d, Vector3.UP, 0.003, 0.014, PI * 3.0, PI, 12)
		for q: Array in [[0.183, 0.075], [0.165, 0.1], [0.13, 0.122], [0.09, 0.138], [0.055, 0.148], [0.03, 0.155], [0.016, 0.16]]:
			pts.append(d * float(q[0]) + Vector3.UP * (r0 + float(q[1])))
		_strap(m, pts, 0.0045, 0.008, side, 0.75)
	_bail(k, Vector3(0, u0 + 0.106, 0))
	return _candle(k, Vector3(0, floor_y, 0), 0.115)


# ---------------------------------------------------------------- 2: Gothic

# Pointed-arch panes under pierced spandrels, diamond-set corner posts that rise into pinnacles, a gablet over
# each face and a spire, a ball and spike finial, the bail.
static func _gothic(k: Dictionary) -> Vector3:
	var m := K._st(k, "metal")
	var soot := K._st(k, "soot")
	var g := K._st(k, "glass")
	var a := 0.112
	var floor_y := 0.06
	var top := 0.415
	# the plinth: an octagon, stepped like a buttress's weathering
	_plathe(m, [[0.0, 0.0], [0.15, 0.0, true], [0.15, 0.022, true], [0.138, 0.034, true], [0.134, 0.046, true], [0.126, floor_y, true], [0.0, floor_y]], Vector3.ZERO, 8, W, PI / 8.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * a, 0.0, sz * a)
			var d := Vector3(sx, 0.0, sz).normalized()
			# a diamond-set post up past the roof into a pinnacle with little crockets
			_plathe(m, [[0.0, floor_y - 0.004], [0.0105, floor_y - 0.004, true], [0.0105, top + 0.06, true], [0.014, top + 0.066, true], [0.014, top + 0.072, true], [0.0, top + 0.072]], c, 4, W, 0.0)
			var tip := c + Vector3.UP * (top + 0.135)
			K._point(m, c + Vector3.UP * (top + 0.072), Vector3(0.0148, 0, 0), Vector3(0, 0, 0.0148), tip, W, 4)
			for i in 2:
				var y := top + 0.088 + i * 0.022
				var r := 0.0148 * (1.0 - (y - top - 0.072) / 0.063)
				for q in 4:
					var qd := Vector3(cos(q * PI * 0.5), 0.0, sin(q * PI * 0.5))
					K._blob(m, c + qd * (r + 0.002) + Vector3.UP * y, Vector3(0.0032, 0.0045, 0.0032), W, {"lat": 3, "lon": 6})
			K._blob(m, tip + Vector3.UP * 0.004, Vector3.ONE * 0.0045, W, {"lat": 4, "lon": 6})
	_rails(m, floor_y + 0.01, a, 0.016, 0.02)
	_rails(m, top - 0.01, a, 0.016, 0.02)
	# each face: a pointed arch springing at `spring`, glass under it, pierced iron plates over its shoulders
	var hw := a - 0.009
	var cc := hw * 0.45            # the arcs' centres stand this far from the middle
	var rr := hw + cc
	var apex := sqrt(rr * rr - cc * cc)
	var spring := top - 0.02 - apex   # (the apex just under the top rail)
	var arc := []                  # the right half of the arch, from the springing to the apex (x, y)
	for j in 9:
		var ang := acos(cc / rr) * j / 8.0
		arc.append(Vector2(-cc + cos(ang) * rr, spring + sin(ang) * rr))
	for side in 4:
		var n := Vector3(sin(side * PI * 0.5), 0.0, cos(side * PI * 0.5))
		var t := Vector3(n.z, 0.0, -n.x)
		var face := n * a
		var at := func(x: float, y: float, out: float) -> Vector3:
			return face + t * x + Vector3.UP * y + n * out
		# the glass: up to the springing, then the arch, 3 mm into the iron all round
		var outline := [at.call(hw + 0.004, floor_y + 0.006, 0.0)]
		for p: Vector2 in arc:
			var q := Vector2(p.x + cc, p.y - spring).normalized() * 0.003
			outline.append(at.call(p.x + q.x, p.y + q.y, 0.0))
		for j in range(arc.size() - 2, -1, -1):
			var p: Vector2 = arc[j]
			var q := Vector2(p.x + cc, p.y - spring).normalized() * 0.003
			outline.append(at.call(-p.x - q.x, p.y + q.y, 0.0))
		outline.append(at.call(-hw - 0.004, floor_y + 0.006, 0.0))
		_pane(g, outline, n, 0.004, 0.006)
		# the arch's iron, both halves, and the plates over its shoulders, pierced with a round hole each
		for s: float in [-1.0, 1.0]:
			var pts := []
			var radii := []
			for p: Vector2 in arc:
				pts.append(at.call(s * p.x, p.y, 0.0))
				radii.append(0.0055)
			K._sweep(m, pts, radii, 6, W, {"squash": Vector2(1.0, 1.4), "side": n})
			K._flat(m)
			var corner: Vector3 = at.call(s * (hw + 0.006), top - 0.012, 0.0)
			for side2: float in [1.0, -1.0]:
				for j in arc.size() - 1:
					var p0: Vector2 = arc[j]
					var p1: Vector2 = arc[j + 1]
					K._t(m, corner + n * side2 * 0.0035, at.call(s * p0.x, p0.y, side2 * 0.0035), at.call(s * p1.x, p1.y, side2 * 0.0035), W, n * side2)
				K._t(m, corner + n * side2 * 0.0035, at.call(s * (hw + 0.006), spring, side2 * 0.0035), at.call(s * arc[0].x, arc[0].y, side2 * 0.0035), W, n * side2)
				K._t(m, corner + n * side2 * 0.0035, at.call(s * arc[arc.size() - 1].x, arc[arc.size() - 1].y, side2 * 0.0035), at.call(0.0, top - 0.012, side2 * 0.0035), W, n * side2)
				var hole: Vector3 = at.call(s * (hw - 0.012), top - 0.03, side2 * 0.0037)
				for lobe in 3:
					var la := PI * 0.5 + lobe * TAU / 3.0
					_disc(soot, hole + (t * cos(la) * s + Vector3.UP * sin(la)) * 0.0055, n * side2, 0.0048, W, 8)
		# a mullion-like bar up the middle of the glass to the apex
		K._box(m, at.call(0.0, (floor_y + spring + apex) * 0.5, 0.0), Vector3(0.006, spring + apex - floor_y, 0.008), W, Basis(t, Vector3.UP, n))
		# the gablet over the face: a steep pointed gable with a rolled edge and a ball on its point
		var gb := [at.call(-a + 0.004, top, 0.004), at.call(a - 0.004, top, 0.004), at.call(0.0, top + 0.085, 0.004)]
		K._flat(m)
		K._t(m, gb[0], gb[1], gb[2], W, n)
		K._t(m, gb[0] - n * 0.008, gb[1] - n * 0.008, gb[2] - n * 0.008, W * SHADE, -n)
		for s: float in [-1.0, 1.0]:
			var e0: Vector3 = gb[0] if s < 0.0 else gb[1]
			K._sweep(m, [e0 + Vector3.UP * 0.004, gb[2] + Vector3.UP * 0.006], [0.0045, 0.0045], 6, W)
		K._blob(m, gb[2] + Vector3.UP * 0.013, Vector3.ONE * 0.0065, W, {"lat": 4, "lon": 8})
		_disc(soot, at.call(0.0, top + 0.03, 0.0045), n, 0.009, W, 12)
	# the spire, and a ball and spike on it
	_plathe(m, [[0.0, top], [0.1, top, true], [0.1, top + 0.012, true], [0.03, top + 0.15, true], [0.0, top + 0.17]], Vector3.ZERO, 4, W)
	var b0 := top + 0.162
	K._lathe(m, [[0.0, b0], [0.008, b0], [0.013, b0 + 0.01], [0.009, b0 + 0.019], [0.004, b0 + 0.024], [0.0035, b0 + 0.05], [0.0, b0 + 0.056]], Vector3.ZERO, 10, W)
	_bail(k, Vector3(0, b0 + 0.06, 0))
	return _candle(k, Vector3(0, floor_y, 0), 0.12)


# ---------------------------------------------------------------- 3: Carriage

# A brass carriage lamp: a turned round foot, six panes in a hexagon widening upward between beaded rods, a
# domed hood with a beaded eave, a pierced chimney under a hat, a ball finial, the bail.
static func _carriage(k: Dictionary) -> Vector3:
	var m := K._st(k, "metal")
	var soot := K._st(k, "soot")
	var g := K._st(k, "glass")
	var floor_y := 0.095
	var top := 0.4
	var a0 := 0.104     # the hexagon's apothem at the foot of the glass
	var a1 := 0.122     # ...and at the top
	K._lathe(m, [[0.0, 0.0], [0.1, 0.0, true], [0.106, 0.006], [0.104, 0.014], [0.09, 0.02], [0.072, 0.03], [0.064, 0.04], [0.068, 0.05, true], [0.09, 0.058],
			[0.118, 0.066], [0.128, 0.074], [0.13, 0.082], [0.126, 0.088, true], [0.0, 0.088]], Vector3.ZERO, 32, W)
	K._ring(m, Vector3(0, 0.07, 0), Vector3.RIGHT, Vector3.BACK, 0.122, 0.004, W, 30, 5)
	var hexa := func(apo: float, y: float, j: int) -> Vector3:
		var ang := TAU * j / 6.0
		return Vector3(cos(ang), 0.0, sin(ang)) * apo / cos(PI / 6.0) + Vector3.UP * y
	# bottom and top rings of the frame (hexagons)
	_plathe(m, [[a0 - 0.012, floor_y - 0.008], [a0 + 0.007, floor_y - 0.008, true], [a0 + 0.008, floor_y + 0.012, true], [a0 - 0.012, floor_y + 0.012, true], [a0 - 0.012, floor_y - 0.008]], Vector3.ZERO, 6, W, 0.0)
	_plathe(m, [[a1 - 0.012, top - 0.014], [a1 + 0.008, top - 0.014, true], [a1 + 0.008, top + 0.004, true], [a1 - 0.012, top + 0.004, true], [a1 - 0.012, top - 0.014]], Vector3.ZERO, 6, W, 0.0)
	for j in 6:
		var b: Vector3 = hexa.call(a0, floor_y, j)
		var tp: Vector3 = hexa.call(a1, top, j)
		var dir := (tp - b).normalized()
		K._sweep(m, [b - dir * 0.006, tp + dir * 0.002], [0.0062, 0.0062], 8, W)
		for u: float in [0.33, 0.66]:
			K._blob(m, b.lerp(tp, u), Vector3.ONE * 0.0085, W, {"lat": 4, "lon": 8})
		# the pane between this rod and the next, its edges under the rods and the rings
		var b2: Vector3 = hexa.call(a0, floor_y, j + 1)
		var tp2: Vector3 = hexa.call(a1, top, j + 1)
		var n := ((b + b2) * 0.5 - Vector3.UP * floor_y).normalized()
		n = (n + Vector3.UP * -((a1 - a0) / (top - floor_y))).normalized()
		_pane(g, [b + Vector3.UP * 0.004, b2 + Vector3.UP * 0.004, tp2 - Vector3.UP * 0.006, tp - Vector3.UP * 0.006], n, 0.004, 0.006)
	# the hood: a dome with a beaded eave
	var h0 := top + 0.002
	K._lathe(m, [[0.0, h0], [0.155, h0, true], [0.158, h0 + 0.008], [0.154, h0 + 0.014, true], [0.142, h0 + 0.024], [0.122, h0 + 0.044], [0.098, h0 + 0.064],
			[0.07, h0 + 0.08], [0.045, h0 + 0.09], [0.034, h0 + 0.094, true], [0.0, h0 + 0.094]], Vector3.ZERO, 32, W)
	K._ring(m, Vector3(0, h0 + 0.011, 0), Vector3.RIGHT, Vector3.BACK, 0.158, 0.0045, W, 34, 5)
	for j in 12:
		var ang := TAU * j / 12.0
		var d := Vector3(cos(ang), 0, sin(ang))
		K._sweep(m, [d * 0.15 + Vector3.UP * (h0 + 0.018), d * 0.124 + Vector3.UP * (h0 + 0.045), d * 0.094 + Vector3.UP * (h0 + 0.068), d * 0.05 + Vector3.UP * (h0 + 0.091)],
				[0.003, 0.003, 0.003, 0.0025], 5, W)   # (ribs down the dome)
	# the chimney, pierced, and its hat on three little stays
	var c0 := h0 + 0.092
	K._lathe(m, [[0.0, c0], [0.032, c0, true], [0.032, c0 + 0.006, true], [0.028, c0 + 0.008, true], [0.028, c0 + 0.052, true], [0.033, c0 + 0.055], [0.033, c0 + 0.06, true], [0.0, c0 + 0.06]], Vector3.ZERO, 20, W)
	for j in 8:
		var ang := TAU * j / 8.0
		var d := Vector3(cos(ang), 0, sin(ang))
		_disc(soot, d * 0.0284 + Vector3.UP * (c0 + 0.03), d, 0.0055, W, 8)
	for j in 3:
		var ang := TAU * j / 3.0
		var d := Vector3(cos(ang), 0, sin(ang))
		K._sweep(m, [d * 0.026 + Vector3.UP * (c0 + 0.058), d * 0.03 + Vector3.UP * (c0 + 0.072)], [0.0025, 0.0025], 5, W)
	var hat := c0 + 0.07
	K._lathe(m, [[0.0, hat], [0.06, hat, true], [0.064, hat + 0.004], [0.062, hat + 0.008, true], [0.046, hat + 0.014], [0.026, hat + 0.02], [0.0, hat + 0.022]], Vector3.ZERO, 28, W)
	K._blob(m, Vector3(0, hat + 0.032, 0), Vector3(0.011, 0.012, 0.011), W, {"lat": 6, "lon": 12})
	_bail(k, Vector3(0, hat + 0.052, 0))
	return _candle(k, Vector3(0, 0.088, 0), 0.12)
