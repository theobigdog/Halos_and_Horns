# Deciduous trees (Ted's wife, Nov 26: "add deciduous trees"): an oak and a birch, grown in code. A trunk that
# flares at the foot, branches that fork as they reach out, and leafy crowns of clumps covered in leaf cards
# (classic_props.gd's leaves). Eight looks (LOOKS): summer, spring (fresh green with blossom), mixed autumn, late
# autumn (thin, rusty, the branches showing), autumn in gold, orange or red, and bare winter. Map pieces of type "building" (kind "oak" / "birch"), like the gates:
# placed, turned and coloured in Creative the same way. Only the trunk is solid; you can fly through leaves.
# Everything is seeded, so every screen grows the same tree.
extends RefCounted

const ClassicProps = preload("res://scripts/classic_props.gd")
const Surfaces = preload("res://scripts/surfaces.gd")

# (Sara, Nov 28: "add fall color options for the deciduous trees", with pictures of yellow, orange and red ones
# and a bare winter tree. The first four keep their numbers: maps store a look as its place in this list.)
const LOOKS := ["Summer", "Spring blossom", "Autumn (mixed)", "Late autumn", "Autumn gold", "Autumn orange", "Autumn red", "Winter (bare)"]
const LEAVES := [
	[Color(0.17, 0.36, 0.1), Color(0.13, 0.29, 0.08), Color(0.23, 0.42, 0.12)],
	[Color(0.32, 0.55, 0.16), Color(0.26, 0.5, 0.13), Color(0.38, 0.6, 0.2)],
	[Color(0.85, 0.48, 0.08), Color(0.72, 0.22, 0.06), Color(0.9, 0.7, 0.15), Color(0.55, 0.3, 0.08)],
	[Color(0.55, 0.28, 0.08), Color(0.45, 0.2, 0.06), Color(0.62, 0.42, 0.12)],
	[Color(0.95, 0.76, 0.1), Color(0.86, 0.62, 0.07), Color(0.98, 0.87, 0.28), Color(0.78, 0.7, 0.18)],
	[Color(0.93, 0.5, 0.08), Color(0.84, 0.36, 0.06), Color(0.98, 0.63, 0.14)],
	[Color(0.78, 0.13, 0.08), Color(0.6, 0.08, 0.07), Color(0.88, 0.26, 0.1), Color(0.68, 0.16, 0.2)],
	[],
]
const CLUMP := [Color(0.13, 0.28, 0.08), Color(0.24, 0.44, 0.12), Color(0.62, 0.3, 0.07), Color(0.4, 0.2, 0.06),
		Color(0.68, 0.52, 0.07), Color(0.64, 0.32, 0.06), Color(0.46, 0.09, 0.06), Color(0.3, 0.2, 0.1)]
const AUTUMN := [2, 3, 4, 5, 6]   # the looks that drop leaves round the foot

static var _cache := {}


# More kinds (Sara, Nov 28, with pictures: "add more varieties of deciduous trees", fall colours for them, an
# arborvitae, palms):
#   maple        a forked trunk and an airy crown of big five-pointed leaves; its autumn is orange and red
#   park_round   a slim street tree: a few big round faceted clumps on a forked trunk, dotted with little fruit
#   park_oval    a slim street tree with a tall oval crown of pointed olive leaves
#   arborvitae   a tall narrow evergreen flame, green to the ground (the conifers' skirts, drawn in tight)
#   palm         a leaning ringed trunk, a crown of arching fronds, coconuts under it
# How each leafy kind is dressed: leaves per clump, leaf size, which card, how much smaller the dark clump inside
# is than the reach of the leaves (0: none), and the trunk you bump into [radius, height].
const SPEC := {
	"oak": {"per": 85, "leaf": 0.52, "card": "spray", "shrink": 0.86, "body": [0.32, 2.6]},
	"birch": {"per": 75, "leaf": 0.4, "card": "spray", "shrink": 0.86, "body": [0.16, 5.0]},
	"maple": {"per": 62, "leaf": 0.56, "card": "maple", "shrink": 0.5, "body": [0.24, 2.3]},
	"park_round": {"per": 110, "leaf": 0.36, "card": "spray", "shrink": 0.9, "body": [0.13, 2.2]},
	"park_oval": {"per": 46, "leaf": 0.4, "card": "spray", "shrink": 0.8, "body": [0.11, 1.9]},
}
const SIZES := {"oak": Vector3(6.4, 7.2, 6.4), "birch": Vector3(3.6, 8.4, 3.6), "maple": Vector3(5.6, 7.0, 5.6),
		"park_round": Vector3(4.2, 5.6, 4.2), "park_oval": Vector3(2.8, 7.4, 2.8), "arborvitae": Vector3(1.7, 5.6, 1.7),
		"palm": Vector3(6.4, 7.2, 6.4)}
const EVERGREEN := ["arborvitae", "palm"]   # one look: the seasons pass them by
# a maple's own colours by look (its autumn is the reason to plant one)
const MAPLE_LEAVES := [
	[Color(0.2, 0.42, 0.12), Color(0.15, 0.34, 0.1), Color(0.28, 0.48, 0.14)],
	[Color(0.36, 0.58, 0.18), Color(0.3, 0.52, 0.15), Color(0.5, 0.62, 0.2)],
	[Color(0.93, 0.42, 0.08), Color(0.85, 0.2, 0.08), Color(0.98, 0.62, 0.12), Color(0.7, 0.14, 0.08)],
	[Color(0.75, 0.22, 0.08), Color(0.6, 0.16, 0.07), Color(0.85, 0.45, 0.1)],
	[Color(0.97, 0.8, 0.12), Color(0.9, 0.66, 0.08), Color(0.98, 0.9, 0.32)],
	[Color(0.95, 0.5, 0.07), Color(0.9, 0.38, 0.06), Color(0.99, 0.64, 0.14)],
	[Color(0.8, 0.1, 0.07), Color(0.64, 0.06, 0.06), Color(0.9, 0.22, 0.08)],
	[],
]


static func size(kind: String) -> Vector3:
	return SIZES.get(kind, SIZES["oak"])


static func make(kind: String, look: int) -> Node3D:
	look = clampi(look, 0, 7)
	if kind in EVERGREEN:
		return _make_evergreen(kind)
	if not SPEC.has(kind):
		kind = "oak"
	var spec: Dictionary = SPEC[kind]
	var g := _grow(kind)
	var root := Node3D.new()
	root.name = "Tree"
	var bark := MeshInstance3D.new()
	bark.mesh = g["bark"]
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.vertex_color_is_srgb = true
	Surfaces.apply(bm, "wood")
	bm.roughness = 0.95
	bark.material_override = bm
	if kind == "birch":
		bark.material_override = _birch_bark()
	root.add_child(bark)
	var spots: Array = g["crown"]
	var thin := look == 3 or look == 7   # (late autumn and winter: no leafy mass)
	if not thin:
		var cl := MeshInstance3D.new()
		cl.mesh = _clumps(kind, look, spots)
		cl.material_override = _clump_mat()
		root.add_child(cl)
	# Leafy shoots rooted in the clumps (Nov 28: single leaves were a fuzz floating off them). Late autumn has
	# no clumps to root them in, so what leaves are left hang in bunches at the ends of the branches. Winter
	# has none at all.
	var per: int = spec["per"]
	if look == 3:
		spots = []
		for k in int(g["tips"]):
			spots.append([g["crown"][k][0], float(g["crown"][k][1]) * 0.4])
		per = maxi(per / 6, 5)
	var leaves: Array = MAPLE_LEAVES[look] if kind == "maple" else LEAVES[look]
	if kind == "park_oval" and look < 2:
		leaves = [Color(0.36, 0.42, 0.14), Color(0.28, 0.34, 0.1), Color(0.5, 0.54, 0.22)]   # (olive, like the picture)
	if look != 7:
		ClassicProps._foliage(root, "tree_%s_%d" % [kind, look], spots, spots.size() * per, spec["leaf"], leaves, 500 + look * 7 + hash(kind) % 90, spec["card"])
	spots = g["crown"]
	if look == 1:
		ClassicProps._foliage(root, "tree_%s_bloom" % kind, spots, spots.size() * 60, 0.24, [Color(1.0, 0.8, 0.88), Color(1.0, 0.97, 0.97)], 909, "petal")
	if kind == "park_round" and not thin:   # little orange fruit dotted over it
		ClassicProps._foliage(root, "tree_%s_fruit" % kind, spots, spots.size() * 10, 0.15, [Color(1.0, 0.55, 0.12), Color(0.95, 0.4, 0.1)], 77, "petal")
	if look in AUTUMN:   # (her autumn pictures: fallen leaves round the foot)
		var reach: float = SIZES[kind].x * 0.5
		_fallen(root, "%s_%d" % [kind, look], reach, int(reach * reach * (22.0 if look == 3 else 14.0)), 0.3 if kind == "maple" else 0.17, leaves, "maple" if kind == "maple" else "leaf")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = spec["body"][0]
	cyl.height = spec["body"][1]
	cs.shape = cyl
	cs.position.y = cyl.height * 0.5
	body.add_child(cs)
	root.add_child(body)
	return root


# Fallen leaves: leaf cards lying flat on the ground under the crown, thickest near the trunk's shade line.
# (They lie at the tree's own foot height: a tree planted on a slope shows them floating, like its roots.)
static func _fallen(root: Node3D, key: String, reach: float, count: int, size: float, cols: Array, card: String) -> void:
	if not _cache.has("fall:" + key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = ClassicProps._card(size, 1.0 if card == "maple" else 0.7)
		mm.instance_count = count
		for i in count:
			var a := rng.randf() * TAU
			var d := reach * (0.12 + 0.95 * pow(rng.randf(), 0.7))
			var head := rng.randf() * TAU
			var yax := Vector3(cos(head), 0, sin(head))
			var xax := yax.cross(Vector3.UP)
			var b := Basis(xax, yax, xax.cross(yax)).rotated(yax, rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.15))
			mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * d, 0.02 + 0.03 * rng.randf(), sin(a) * d)))
			var col: Color = cols[rng.randi() % cols.size()]
			mm.set_instance_color(i, col.darkened(rng.randf_range(0.0, 0.25)))
		_cache["fall:" + key] = mm
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Fallen"
	mmi.multimesh = _cache["fall:" + key]
	mmi.material_override = ClassicProps._leaf_mat(card)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


# The arborvitae and the palm: evergreen, one look, built from classic_props' shapes.
static func _make_evergreen(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Tree"
	var CP := ClassicProps
	if not _cache.has("ever_" + kind):
		var trunk := CP._begin()
		var green := CP._begin()
		var nuts := CP._begin()
		var spots := []
		if kind == "arborvitae":
			_arborvitae(trunk, green, spots)
		else:
			_palm(trunk, green, nuts)
		_cache["ever_" + kind] = [CP._end(trunk, true), CP._end(green, kind == "arborvitae"), CP._end(nuts, true), spots]
	var parts: Array = _cache["ever_" + kind]
	var mats := [CP._vmat("wood", 0.95), CP._vmat("plant", 0.85, -1.0, true), CP._vmat("wood", 0.8)]
	var names := ["Trunk", "Green", "Coconuts"]
	for k in 3:
		if (parts[k] as Mesh).get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = names[k]
		mi.mesh = parts[k]
		mi.material_override = mats[k]
		root.add_child(mi)
	if kind == "arborvitae":
		CP._foliage(root, "scales_arborvitae", parts[3], (parts[3] as Array).size() * 4, 0.44,
				[Color(0.2, 0.46, 0.16), Color(0.26, 0.54, 0.2), Color(0.15, 0.38, 0.14), Color(0.32, 0.58, 0.22)], 311, "sprig")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55 if kind == "arborvitae" else 0.24
	cyl.height = 4.6 if kind == "arborvitae" else 5.2
	cs.shape = cyl
	cs.position = Vector3(0.0 if kind == "arborvitae" else 0.35, cyl.height * 0.5, 0)
	body.add_child(cs)
	root.add_child(body)
	return root


# How wide an arborvitae is at each height (0 the ground, 1 the tip), as a share of its widest: a flame.
static func _flame(t: float) -> float:
	if t < 0.28:
		return lerpf(0.7, 1.0, sin(t / 0.28 * PI * 0.5))
	return 1.0 - pow((t - 0.28) / 0.72, 1.7)


# An arborvitae (Sara's picture): a tall narrow flame, green to the ground. A lumpy dark body, and flat scaly
# sprays all over it, lying against the body and pointing up, each fanning out a little to its sides.
static func _arborvitae(trunk: SurfaceTool, green: SurfaceTool, spots: Array) -> void:
	var CP := ClassicProps
	var h: float = SIZES["arborvitae"].y
	var w: float = SIZES["arborvitae"].x * 0.5
	CP._tube(trunk, [Vector3.ZERO, Vector3(0, 0.5, 0)], [0.09, 0.07], Color(0.36, 0.26, 0.18), 6)
	var prof := [[0.0, 0.1]]
	var n := 14
	for k in n + 1:
		var t := float(k) / n
		prof.append([_flame(t) * w * 0.84, 0.1 + t * (h - 0.14)])
	CP._lathe(green, prof, 14, func(i: int, a: float) -> Color: return Color(0.1, 0.27, 0.1).lightened(0.1 * sin(a * 3.0 + i)),
			Vector3.ZERO, func(i: int, a: float) -> float: return 1.0 + 0.07 * sin(a * 5.0 + i * 1.9))
	for lvl in 19:
		var t := 0.02 + 0.95 * lvl / 18.0
		var r := _flame(t) * w
		var cnt := maxi(3, roundi(r * TAU / 0.3))
		for j in cnt:
			var a := TAU * j / cnt + lvl * 0.7
			var out := Vector3(cos(a), 0, sin(a))
			spots.append([out * r * 0.88 + Vector3.UP * (0.1 + t * (h - 0.3)), 0.24, (Vector3.UP + out * 0.32).normalized()])


# A coconut palm (Sara's three pictures): a trunk that leans and straightens, ringed all the way up, swelling at
# the foot; thirteen long fronds arching out of the top and drooping at their ends, each a spine with a blade
# either side cut into teeth; a cluster of coconuts tucked under them.
static func _palm(trunk: SurfaceTool, green: SurfaceTool, nuts: SurfaceTool) -> void:
	var CP := ClassicProps
	var bark := Color(0.5, 0.36, 0.22)
	var pts := []
	var rad := []
	var n := 26
	var top := PALM_TOP
	for k in n + 1:
		var t := float(k) / n
		pts.append(Vector3(top.x * pow(t, 1.6), top.y * t, 0.06 * sin(t * 4.0)))
		rad.append((lerpf(0.26, 0.15, t) + 0.14 * pow(1.0 - t, 5.0)) * (1.0 + 0.14 * (k % 2)))   # (rings: every other one stands out)
	CP._tube(trunk, pts, rad, bark, 10)
	var crown: Vector3 = pts[n]
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	for f in 13:
		var a := TAU * f / 13.0 + rng.randf_range(-0.12, 0.12)
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP)
		var len := rng.randf_range(2.8, 3.3)
		var rise := rng.randf_range(0.75, 1.25) if f % 3 == 0 else rng.randf_range(0.2, 0.6)   # (some stand up, most hang)
		var segs := 11
		var spine := []
		for k in segs + 1:
			var t := float(k) / segs
			# out along an arch: up at first, then over and down
			spine.append(crown + Vector3.UP * 0.12 + out * len * t * (1.0 - 0.15 * t) + Vector3.UP * len * (rise * t - (rise + 0.38) * t * t))
		var col := Color(0.2, 0.47, 0.14).lerp(Color(0.34, 0.58, 0.18), rng.randf())
		for k in segs:
			var p0: Vector3 = spine[k]
			var p1: Vector3 = spine[k + 1]
			var w0 := 0.48 * sin(PI * clampf(float(k) / segs * 0.9 + 0.1, 0.0, 1.0))
			var w1 := 0.48 * sin(PI * clampf(float(k + 1) / segs * 0.9 + 0.1, 0.0, 1.0)) * 0.42   # (a tooth: wide where it leaves the spine, cut back before the next)
			for sd: float in [-1.0, 1.0]:   # a blade either side of the spine, hanging away from it
				CP._quad(green, p0, p1, p1 + side * sd * w1 + Vector3.DOWN * w1 * 0.5, p0 + side * sd * w0 + Vector3.DOWN * w0 * 0.5 + (p1 - p0) * 0.35,
						col.darkened(0.12 * float(k % 2)), Vector3.UP + side * sd * 0.4)
		CP._tube(trunk, [spine[0], spine[4], spine[8], spine[segs]], [0.04, 0.028, 0.016, 0.006], Color(0.42, 0.5, 0.2), 5)
	# the heart of the crown, and the coconuts under it
	CP._lathe(trunk, [[0.0, -0.3], [0.24, -0.2], [0.28, 0.0], [0.16, 0.2], [0.0, 0.26]], 10, func(_i, _a): return bark.darkened(0.15), crown)
	for at: Vector3 in coconut_spots():
		CP._lathe(nuts, [[0.0, -0.13], [0.09, -0.1], [0.125, 0.0], [0.09, 0.1], [0.0, 0.13]], 9, func(_i, _a): return Color(0.36, 0.25, 0.13), at)


# Where a palm's coconuts hang (their middles, in the tree's own space). Sara: they "should fall off the tree
# when impacted". So in a game they are real loose props (main.gd hangs a "coconut" on each spot and takes the
# tree's own painted-on ones away): a blessing, a kick or a blast that reaches one knocks it down like any other
# prop, and a demon can hide as one. Creative and the palette show the tree's own.
const PALM_TOP := Vector3(1.05, 5.3, 0.0)


static func coconut_spots() -> Array:
	var crown := PALM_TOP + Vector3(0, 0, 0.06 * sin(4.0))
	var out := []
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		out.append(crown + Vector3(cos(a) * 0.3, -0.44 - 0.1 * (k % 2), sin(a) * 0.3))
	return out


# Birch bark (Sara, Nov 28: "more of a birch tree look (white with smaller dark speckles)"; it had big dark bands
# painted on its few vertices). Chalk white with a faint peel, lots of small dark dashes lying across the trunk
# (the lenticels), and here and there a black eye where a branch was.
const BIRCH_SHADER := """
shader_type spatial;
varying vec3 op;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { op = VERTEX; }
void fragment() {
	vec3 white = vec3(0.86, 0.85, 0.8) * (0.9 + 0.12 * n3(op * vec3(3.0, 1.2, 3.0)));
	white *= 0.95 + 0.06 * n3(op * vec3(9.0, 60.0, 9.0));                      // the papery peel, in thin bands
	float dash = smoothstep(0.7, 0.8, n3(op * vec3(22.0, 95.0, 22.0)));         // small dark dashes, lying across
	float eye = smoothstep(0.8, 0.88, n3(op * vec3(5.0, 8.0, 5.0) + 3.0));     // a black eye now and then
	vec3 col = mix(white, vec3(0.1, 0.09, 0.08), max(dash * 0.9, eye));
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = 0.85;
}
"""


static func _birch_bark() -> ShaderMaterial:
	if not _cache.has("birch_bark"):
		var sh := Shader.new()
		sh.code = BIRCH_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		_cache["birch_bark"] = m
	return _cache["birch_bark"]


# What the mass inside a crown is made of (Ted, Nov 29: "the tree bodies, under the leaves, are just bulbous
# blobs"). It was a smooth dark lump. Its surface is drawn as leaves now: two layers of pointed leaves, each
# its own shade and lie, a pale midrib down each, and the gaps between them cut right out, so you see through
# to the far side of the crown and the branches in it. Every leaf tilts the light its own way, which is what
# stops it shading like a ball. Its colour is the clump's own (the season's), from the mesh.
const CLUMP_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 lp;
varying vec3 ln;

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 an = abs(ln);
	vec2 p = (an.y > an.x && an.y > an.z) ? lp.xz : (an.x > an.z ? lp.zy : lp.xy);
	float top = -1.0;      // the leaf on top here (by its own number), -1: a gap
	float shade = 1.0;
	float rib = 0.0;
	vec2 lie = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * (layer == 0 ? 5.6 : 7.9) + float(layer) * 17.3;
		vec2 id = floor(q);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = id + vec2(float(x), float(y));
				float hh = h21(g + float(layer) * 5.0);
				vec2 c = g + vec2(h21(g + 3.1), h21(g + 7.7));
				float a = h21(g + 11.3) * 6.28318;
				vec2 d = q - c;
				vec2 r = vec2(d.x * cos(a) + d.y * sin(a), -d.x * sin(a) + d.y * cos(a));
				float along = r.x / 0.66;
				if (abs(along) < 1.0) {
					float w = 0.3 * (1.0 - along * along) * (1.0 - 0.25 * along);
					float rank = hh + (layer == 0 ? 1.0 : 0.0);
					if (abs(r.y) < w && rank > top) {
						top = rank;
						shade = (0.62 + 0.6 * hh) * (layer == 0 ? 1.0 : 0.62) * (0.85 + 0.15 * (1.0 - abs(r.y) / w));
						rib = 1.0 - smoothstep(0.012, 0.03, abs(r.y));
						lie = vec2(cos(a), sin(a)) * (h21(g + 19.0) - 0.5) + vec2(-sin(a), cos(a)) * sign(r.y) * 0.25;
					}
				}
			}
		}
	}
	if (top < 0.0) {
		discard;
	}
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * 1.5 * shade;   // (the mesh can carry a channel just under 0)
	col = mix(col, col * 1.5 + 0.01, rib * 0.5);
	if (!FRONT_FACING) {
		col *= 0.45;
	}
	ALBEDO = col;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	NORMAL = normalize(NORMAL + vec3(lie, 0.0) * 0.9);   // (no tangents on this mesh: tilted in view space)
}
"""


static func _clump_mat() -> ShaderMaterial:
	if not _cache.has("clump_mat"):
		var sh := Shader.new()
		sh.code = CLUMP_SHADER
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_cache["clump_mat"] = sm
	return _cache["clump_mat"]


static func _clumps(kind: String, look: int, spots: Array) -> ArrayMesh:
	var key := "cl_%s_%d" % [kind, look]
	if not _cache.has(key):
		var shrunk := []
		for s in spots:
			shrunk.append([s[0], float(s[1]) * float(SPEC.get(kind, SPEC["oak"])["shrink"])])
		_cache[key] = ClassicProps._clumps(shrunk, CLUMP[look], 3 + look, 10, 5)   # (under thousands of leaves: coarse is plenty)
	return _cache[key]


# The trunk and branches (one mesh), and where the leafy clumps go: {bark, crown: [[centre, radius], ...], tips}.
static func _grow(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 if kind == "oak" else 5151
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown := []
	var tips := 0   # how many of the crown's clumps sit on the ends of branches (the first ones)
	var oak := kind == "oak"
	var bark_col := Color(0.3, 0.22, 0.16) if oak else Color(0.88, 0.86, 0.8)
	var top := Vector3(0, 2.4, 0) if oak else Vector3(0.1, 6.2, -0.05)
	# (the new kinds: the trunk's top, how thick it is at the foot and the top, and its bark)
	var girth := [0.34, 0.22] if oak else [0.17, 0.07]
	if kind == "maple":
		top = Vector3(0.05, 2.5, 0.0)
		girth = [0.27, 0.19]
		bark_col = Color(0.27, 0.2, 0.17)
	elif kind == "park_round":
		top = Vector3(0.0, 2.5, 0.05)
		girth = [0.14, 0.1]
		bark_col = Color(0.4, 0.33, 0.28)
	elif kind == "park_oval":
		top = Vector3(0.05, 5.6, 0.0)
		girth = [0.12, 0.04]
		bark_col = Color(0.33, 0.26, 0.2)
	# the trunk, flared at the foot, a slight lean
	var tpts := []
	var trad := []
	var n := 8
	for k in n + 1:
		var t := float(k) / n
		tpts.append(Vector3(0.0, 0.0, 0.0).lerp(top, t) + Vector3(sin(t * 3.0) * 0.06, 0, cos(t * 2.0) * 0.04 - 0.04))
		var r: float = lerpf(girth[0], girth[1], t) + float(girth[0]) * 0.45 * pow(1.0 - t, 6.0)
		trad.append(r)
	_bark(st, tpts, trad, bark_col, oak, 10)
	# roots spreading at the foot
	for k in (5 if oak else 3):
		var a := TAU * k / (5 if oak else 3) + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var rk := 1.0 if oak else clampf(float(girth[0]) / 0.17, 0.6, 1.5)   # (roots in proportion: the slim street trees had spider legs)
		_bark(st, [d * 0.1 * rk + Vector3.UP * 0.3 * rk, d * 0.45 * rk + Vector3.UP * 0.06, d * 0.75 * rk + Vector3.DOWN * 0.04], [0.12 if oak else 0.06 * rk, 0.07 if oak else 0.035 * rk, 0.02 * rk], bark_col, oak, 6)
	if kind == "maple":
		# three big limbs off a forking trunk, each forking twice, and an airy round crown
		for k in 3:
			var a := TAU * k / 3.0 + rng.randf_range(-0.2, 0.2)
			var dir := (Vector3(cos(a), 0, sin(a)) * 0.75 + Vector3.UP).normalized()
			_limb(st, rng, tpts[n - 1], dir, 2.0, 0.15, 2, crown, bark_col, true)
		tips = crown.size()
		_fill(crown, rng, Vector3(0, 4.6, 0), Vector3(2.3, 1.8, 2.3), 16, 0.8, 1.05)
	elif kind == "park_round":
		# four short limbs, a big round clump on the end of each and two more over the middle
		for k in 4:
			var a := TAU * k / 4.0 + 0.5
			var dir := (Vector3(cos(a), 0, sin(a)) * 0.8 + Vector3.UP * 0.9).normalized()
			_limb(st, rng, tpts[n], dir, 1.25, 0.075, 0, crown, bark_col, true)
			crown[crown.size() - 1] = [crown[crown.size() - 1][0], rng.randf_range(1.0, 1.2)]
		tips = crown.size()
		crown.append([Vector3(0.1, 4.4, 0.0), 1.15])
		crown.append([Vector3(-0.3, 3.7, 0.3), 1.0])
	elif kind == "park_oval":
		# short twigs up a slim trunk, and a tall oval crown
		for k in 7:
			var t := 0.4 + 0.6 * float(k) / 6.0
			var a := k * 2.4
			var dir := (Vector3(cos(a), 0, sin(a)) * 0.6 + Vector3.UP).normalized()
			_limb(st, rng, Vector3.ZERO.lerp(top, t), dir, lerpf(1.0, 0.6, t), lerpf(0.045, 0.02, t), 0, crown, bark_col, true)
			crown[crown.size() - 1] = [crown[crown.size() - 1][0], rng.randf_range(0.55, 0.7)]
		tips = crown.size()
		_fill(crown, rng, Vector3(0, 4.5, 0), Vector3(1.05, 2.5, 1.05), 22, 0.5, 0.7)
	elif oak:
		# five big limbs reaching out and up, each forking twice
		for k in 5:
			var a := TAU * k / 5.0 + rng.randf_range(-0.25, 0.25)
			var d := Vector3(cos(a), 0, sin(a))
			var base: Vector3 = tpts[n - rng.randi_range(0, 2)]
			var dir := (d * 0.7 + Vector3.UP * rng.randf_range(0.9, 1.2)).normalized()
			_limb(st, rng, base, dir, 1.9, 0.18, 2, crown, bark_col, oak)
		tips = crown.size()
		_fill(crown, rng, Vector3(0, 4.7, 0), Vector3(2.5, 1.9, 2.5), 30, 0.85, 1.2)
	else:
		# short branches up the trunk, angled up, and a narrow crown of clumps along the top half
		for k in 9:
			var t := 0.42 + 0.58 * float(k) / 8.0
			var base: Vector3 = Vector3.ZERO.lerp(top, t)
			var a := k * 2.4
			var dir := (Vector3(cos(a), 0, sin(a)) * 0.7 + Vector3.UP * 0.9).normalized()
			_limb(st, rng, base, dir, lerpf(1.3, 0.7, t), lerpf(0.05, 0.025, t), 1, crown, bark_col, oak)
		tips = crown.size()
		_fill(crown, rng, top + Vector3(0, -0.9, 0), Vector3(1.15, 2.4, 1.15), 24, 0.5, 0.72)
	st.index()
	st.generate_normals()
	var out := {"bark": st.commit(), "crown": crown, "tips": tips}
	_cache[kind] = out
	return out


# Clumps filling a rounded crown (an ellipsoid), so it reads as one leafy dome, not a bunch of balls.
static func _fill(crown: Array, rng: RandomNumberGenerator, c: Vector3, radii: Vector3, n: int, r0: float, r1: float) -> void:
	for k in n:
		var y := 1.0 - 2.0 * (k + 0.5) / n
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var a := k * 2.39996
		var dir := Vector3(cos(a) * ring, y, sin(a) * ring)
		crown.append([c + dir * radii * rng.randf_range(0.55, 0.8), rng.randf_range(r0, r1)])


static func _limb(st: SurfaceTool, rng: RandomNumberGenerator, base: Vector3, dir: Vector3, len: float, r: float, forks: int,
		crown: Array, col: Color, oak: bool) -> void:
	var pts := []
	var rad := []
	var p := base
	var d := dir
	for k in 5:
		pts.append(p)
		rad.append(r * lerpf(1.0, 0.55, k / 4.0))
		d = (d + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.05, 0.12), rng.randf_range(-0.2, 0.2))).normalized()
		p += d * len / 4.0
	_bark(st, pts, rad, col, oak, 7)
	var tip: Vector3 = pts[4]
	if forks > 0:
		for s in [-1.0, 1.0]:
			var side: Vector3 = d.cross(Vector3.UP).normalized() * s
			_limb(st, rng, tip, (d + side * 0.6 + Vector3.UP * 0.25).normalized(), len * 0.6, r * 0.5, forks - 1, crown, col, oak)
	else:
		crown.append([tip + Vector3.UP * (0.3 if oak else 0.2), rng.randf_range(1.0, 1.35) if oak else rng.randf_range(0.6, 0.8)])


# A bark-covered tube: oak furrowed (ribs, darker in the cracks), birch white with dark bands and marks.
static func _bark(st: SurfaceTool, pts: Array, radii: Array, col: Color, oak: bool, sides: int) -> void:
	var n := pts.size()
	var rings := []
	var side := Vector3.RIGHT
	for i in n:
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := t.cross(side)
		var ring := []
		for j in sides + 1:
			var a := TAU * j / sides
			var furrow := 0.5 + 0.5 * cos(a * 5.0 + float(i) * 0.7)
			var r: float = radii[i] * (1.0 + (0.09 * (furrow - 0.5) if oak else 0.0))
			var c := col
			if oak:
				c = col.darkened(0.35 * (1.0 - furrow)).lightened(0.06 * furrow)
			else:
				var pv: Vector3 = pts[i]
				if ClassicProps._h(floor(pv.y * 7.0) + float(j % 3) * 0.37) > 0.72:
					c = Color(0.12, 0.1, 0.09)   # birch's dark marks
			ring.append([pts[i] + (side * cos(a) + up * sin(a)) * r, c])
		rings.append(ring)
	for i in n - 1:
		var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5
		for j in sides:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
			var out: Vector3 = (q[0][0] + q[2][0]) * 0.5 - mid
			for tr in [[0, 1, 2], [0, 2, 3]]:
				var a: Array = q[tr[0]]
				var b: Array = q[tr[1]]
				var c: Array = q[tr[2]]
				var pa: Vector3 = a[0]
				var pb: Vector3 = b[0]
				var pc: Vector3 = c[0]
				var cb: Color = b[1]
				var cc: Color = c[1]
				if (pb - pa).cross(pc - pa).dot(out) > 0.0:
					var tp := pb
					pb = pc
					pc = tp
					var tc := cb
					cb = cc
					cc = tc
				st.set_color(a[1])
				st.add_vertex(pa)
				st.set_color(cb)
				st.add_vertex(pb)
				st.set_color(cc)
				st.add_vertex(pc)
