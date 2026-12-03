# The bakery's props (Ted, Dec 3: "cakes and whatnot, but keep all props big enough to be shot!!... a blender or a
# large Hobart-kitchen-aid thingy or a cheese grater that can animate with leaving little shreds of cheese as you
# run around"), and Cakie, a very special cake (E: it squirts frosting at your own screen, which drips down and
# dissolves; it can be copied through the floor it is hidden under: "through").
#
# Built with the kitchen's kit (kitchen_parts.gd) into buckets of one material each. Everything edible is drawn by
# FOOD_SHADER, its vertex colour as seen and its ALPHA saying what it is made of:
#   1.0 icing / ganache / fondant (smooth, glossy)    0.75 sponge and crumb (pores)
#   0.5 crust (bread, pastry: matt, blistered, a dusting of flour on top)
#   0.25 glossy (fruit, jam, sprinkles, glaze)        0.0 matt (paper, board, wicker)
# Oversized like the kitchen's food (a 60 cm cupcake), so nothing is too small to hit.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

# Same fields as PropLib.CLASSIC, plus "cat" (the Creative palette section). First guesses for health and speed.
const TYPES := {
	"cake_layer": {"shape": "cylinder", "radius": 0.36, "height": 0.74, "label": "Chocolate layer cake", "hp": 80, "speed": 6.0, "mass": 1.0, "cat": "Bakery"},
	"cake_tiered": {"shape": "cylinder", "radius": 0.42, "height": 0.92, "label": "Tiered celebration cake", "hp": 100, "speed": 5.5, "mass": 1.4, "cat": "Bakery"},
	"cupcake_giant": {"shape": "cylinder", "radius": 0.27, "height": 0.78, "label": "Giant cupcake", "hp": 65, "speed": 6.5, "mass": 0.8, "cat": "Bakery"},
	"bread_basket": {"shape": "box", "size": Vector3(0.82, 0.5, 0.56), "label": "Basket of loaves", "hp": 80, "speed": 6.0, "mass": 1.0, "cat": "Bakery"},
	"pie_cherry": {"shape": "cylinder", "radius": 0.36, "height": 0.2, "label": "Cherry pie", "hp": 50, "speed": 7.0, "mass": 0.6, "cat": "Bakery"},
	"donut_tower": {"shape": "cylinder", "radius": 0.25, "height": 0.96, "label": "Donut tower", "hp": 70, "speed": 6.0, "mass": 0.9, "cat": "Bakery"},
	"stand_mixer": {"shape": "box", "size": Vector3(0.46, 0.8, 0.7), "label": "Stand mixer", "hp": 110, "speed": 5.0, "mass": 2.2, "cat": "Bakery"},
	"cheese_grater": {"shape": "box", "size": Vector3(0.34, 0.74, 0.26), "label": "Cheese grater", "hp": 60, "speed": 6.5, "mass": 0.7, "cat": "Bakery"},
	"flour_sack": {"shape": "box", "size": Vector3(0.56, 0.78, 0.42), "label": "Flour sack", "hp": 100, "speed": 5.0, "mass": 2.0, "cat": "Bakery"},
	"cakie": {"shape": "cylinder", "radius": 0.33, "height": 0.62, "label": "Cakie", "hp": 80, "speed": 6.0, "mass": 1.0, "cat": "Bakery", "through": true},
}

const ICING := 1.0
const SPONGE := 0.75
const CRUST := 0.5
const GLOSS := 0.25
const MATT := 0.0

const FOOD_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// (a 2D pattern laid on whichever way the surface faces)
float tri(vec3 p, vec3 n, float s) {
	vec3 w = abs(n);
	w /= (w.x + w.y + w.z + 0.0001);
	return vn(p.yz * s) * w.x + vn(p.xz * s + 7.0) * w.y + vn(p.xy * s + 13.0) * w.z;
}
void fragment() {
	vec3 col = COLOR.rgb;
	float a = COLOR.a;
	float rough = 0.6;
	float spec = 0.4;
	float h = 0.0;
	float sss = 0.0;
	if (a > 0.9) {                      // icing: smooth, glossy, the faintest palette-knife swirl
		float sw = tri(lp, ln, 18.0);
		col *= 0.96 + 0.08 * sw;
		rough = 0.24 + 0.1 * tri(lp, ln, 60.0);
		spec = 0.55;
		h = sw * 0.0005;
		sss = 0.3;
	} else if (a > 0.6) {               // sponge: open crumb, pores of every size
		float p1 = tri(lp, ln, 150.0);
		float p2 = tri(lp, ln, 320.0);
		float pore = smoothstep(0.62, 0.82, p1) + 0.6 * smoothstep(0.7, 0.86, p2);
		col *= (1.0 - 0.32 * clamp(pore, 0.0, 1.0)) * (0.9 + 0.16 * tri(lp, ln, 40.0));
		rough = 0.92;
		spec = 0.2;
		h = -pore * 0.0009;
		sss = 0.2;
	} else if (a > 0.4) {               // crust: baked colour that varies, blisters, flour where it faces up
		float b = tri(lp, ln, 22.0);
		col *= 0.78 + 0.36 * b;
		float blis = smoothstep(0.7, 0.85, tri(lp, ln, 70.0));
		col = mix(col, col * 1.25, blis * 0.5);
		float flour = smoothstep(0.35, 0.8, ln.y) * smoothstep(0.45, 0.8, tri(lp, ln, 9.0));
		col = mix(col, vec3(0.93, 0.91, 0.86), flour * 0.55);
		rough = 0.82;
		spec = 0.3;
		h = blis * 0.0012 + b * 0.0006;
	} else if (a > 0.15) {              // glossy: fruit, jam, sugar, glaze
		col *= 0.92 + 0.12 * tri(lp, ln, 50.0);
		rough = 0.1;
		spec = 0.75;
		sss = 0.4;
	} else {                            // matt: paper, board, wicker, cloth
		col *= 0.88 + 0.16 * tri(lp, ln, 70.0);
		rough = 0.88;
		spec = 0.2;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	BACKLIGHT = ALBEDO * sss;
	if (h != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	}
}
"""

# The grater's steel: rows of raised cutting slots on its four sides (object space: x across, z through, y up).
const GRATER_SHADER := """
shader_type spatial;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 col = COLOR.rgb;
	float rough = 0.32;
	float metal = 0.5;   // (higher only mirrors the flat sky and goes black)
	if (COLOR.a < 0.5) {
		bool side_x = abs(ln.x) > abs(ln.z);
		vec2 q = vec2(side_x ? lp.z : lp.x, lp.y);
		bool coarse = (side_x ? ln.x : ln.z) > 0.0;
		vec2 cell = coarse ? vec2(0.034, 0.03) : vec2(0.018, 0.016);
		vec2 g = q / cell;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 f = fract(g) - 0.5;
		float hole = 1.0 - smoothstep(0.24, 0.3, length(f * vec2(1.0, coarse ? 1.6 : 1.0)));
		float lip = smoothstep(0.1, 0.3, f.y) * (1.0 - smoothstep(0.3, 0.42, length(f * vec2(1.0, 1.4)))) * (1.0 - hole);
		col = mix(col, vec3(0.05), hole * 0.92);
		col += vec3(0.25) * lip;
		rough = mix(0.3, 0.6, hole);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
}
"""

static var _mats := {}
static var _cache := {}


static func has(type_name: String) -> bool:
	return TYPES.has(type_name)


static func make(type_name: String) -> Node3D:
	var root := Node3D.new()
	fill(root, type_name)
	return root


# Puts a prop's meshes under `root`: one MeshInstance a bucket, named after it; moving parts by their own name.
static func fill(root: Node3D, type_name: String) -> void:
	if not _cache.has(type_name):
		var k := {}
		match type_name:
			"cake_layer": _layer_cake(k, Transform3D.IDENTITY)
			"cake_tiered": _tiered_cake(k, Transform3D.IDENTITY)
			"cupcake_giant": _cupcake(k, Transform3D.IDENTITY)
			"bread_basket": _bread_basket(k)
			"pie_cherry": _pie(k, Transform3D.IDENTITY)
			"donut_tower": _donut_tower(k)
			"stand_mixer": _mixer(k)
			"cheese_grater": _grater(k)
			"flour_sack": _sack(k)
			"cakie": _cakie(k)
		var out := []
		var names: Array = k.keys()
		names.sort()
		for n: String in names:
			if n.begins_with("@"):
				continue
			var st: SurfaceTool = k[n]
			var place: Transform3D = (k.get("@" + n, {}) as Dictionary).get("at", Transform3D.IDENTITY)
			out.append([n, CP._end(st, true), place])
		_cache[type_name] = out
	for e: Array in _cache[type_name]:
		var mi := MeshInstance3D.new()
		var n: String = e[0]
		mi.name = n.get_slice(":", 0).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = material(n.get_slice(":", 1) if ":" in n else n)
		mi.transform = e[2]
		root.add_child(mi)


static func _s(k: Dictionary, n: String) -> SurfaceTool:
	if not k.has(n):
		k[n] = P.begin()
	return k[n]


static func material(n: String) -> Material:
	if _mats.has(n):
		return _mats[n]
	var m: Material
	match n:
		"food":
			var sh := Shader.new()
			sh.code = FOOD_SHADER
			var sm := ShaderMaterial.new()
			sm.shader = sh
			m = sm
		"grater":
			var sh2 := Shader.new()
			sh2.code = GRATER_SHADER
			var sm2 := ShaderMaterial.new()
			sm2.shader = sh2
			m = sm2
		"steel": m = CP._vmat("metal", 0.3, 0.5)
		"enamel": m = CP._vmat("glossy", 0.18)
		"china": m = CP._vmat("glossy", 0.12)
		"wood": m = CP._vmat("wood", 0.7)
		"cloth": m = CP._vmat("cloth", 0.95)
		"rubber": m = CP._vmat("leather", 0.7)
		"flame":
			var f := StandardMaterial3D.new()
			f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			f.vertex_color_use_as_albedo = true
			f.vertex_color_is_srgb = true
			f.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = f
		_: m = CP._vmat("plaster", 0.8)
	_mats[n] = m
	return m


static func _c(r: float, g: float, b: float, a: float) -> Color:
	return Color(r, g, b, a)


# ---------------------------------------------------------------- pieces (each writes through xf)

# A lathe written through a transform.
static func _lathe(st: SurfaceTool, xf: Transform3D, prof: Array, n := 0, squash := Vector2.ONE) -> void:
	P.into(st, xf, func(t: SurfaceTool) -> void: P.lathe(t, prof, Vector3.ZERO, n, squash))


# A ring of piped icing (a bead border): little shells all round, radius r at height y.
static func _beads(st: SurfaceTool, xf: Transform3D, r: float, y: float, s: float, col: Color, n := 0) -> void:
	if n <= 0:
		n = maxi(10, int(TAU * r / (s * 1.9)))
	for i in n:
		var a := TAU * i / n
		var at := Vector3(cos(a) * r, y, sin(a) * r)
		P.into(st, xf * Transform3D(Basis(Vector3.UP, -a), at), func(t: SurfaceTool) -> void:
			P.blob(t, Vector3.ZERO, Vector3(s * 0.8, s * 0.55, s * 1.05), col, 0.12, float(i), Color(-1, 0, 0), 3))


# A rosette of piped icing (a swirl of a few lumps) standing on `at`.
static func _rosette(st: SurfaceTool, xf: Transform3D, at: Vector3, s: float, col: Color) -> void:
	for i in 5:
		var a := TAU * i / 5.0
		P.into(st, xf, func(t: SurfaceTool) -> void:
			P.blob(t, at + Vector3(cos(a), 0, sin(a)) * s * 0.45, Vector3(s * 0.42, s * 0.36, s * 0.42), col, 0.15, a, Color(-1, 0, 0), 4))
	P.into(st, xf, func(t: SurfaceTool) -> void: P.blob(t, at + Vector3(0, s * 0.3, 0), Vector3(s * 0.4, s * 0.5, s * 0.4), col, 0.1, 0.0, Color(-1, 0, 0), 5))


# A strawberry, point down, its leaves on top.
static func _strawberry(food: SurfaceTool, xf: Transform3D, at: Vector3, s: float, tilt := 0.0) -> void:
	var red := _c(0.82, 0.1, 0.12, GLOSS)
	var bas := Basis(Vector3.RIGHT, tilt)
	_lathe(food, xf * Transform3D(bas, at), [[0.0, 0.0, red], [s * 0.35, s * 0.18], [s * 0.5, s * 0.45], [s * 0.48, s * 0.68], [s * 0.36, s * 0.84],
			[s * 0.12, s * 0.92, _c(0.25, 0.5, 0.15, MATT)], [0.0, s * 0.95]], 10)
	for i in 5:   # leaves
		var a := TAU * i / 5.0
		var tip := at + bas * Vector3(cos(a) * s * 0.42, s * 0.98, sin(a) * s * 0.42)
		P.into(food, xf, func(t: SurfaceTool) -> void: P.tube(t, [at + bas * Vector3(0, s * 0.93, 0), tip], s * 0.05, _c(0.22, 0.48, 0.14, MATT), 4))


# A sprinkle (a little rod of sugar).
static func _sprinkle(food: SurfaceTool, xf: Transform3D, at: Vector3, dir: Vector3, col: Color, len := 0.02) -> void:
	P.into(food, xf, func(t: SurfaceTool) -> void: P.tube(t, [at - dir * len * 0.5, at + dir * len * 0.5], len * 0.18, col, 4))


const SPRINKLES := [Color(0.95, 0.3, 0.45, GLOSS), Color(0.98, 0.82, 0.2, GLOSS), Color(0.3, 0.7, 0.95, GLOSS),
		Color(0.45, 0.85, 0.4, GLOSS), Color(0.98, 0.97, 0.94, GLOSS), Color(0.75, 0.45, 0.95, GLOSS)]


# ---------------------------------------------------------------- the props

# A chocolate layer cake on a white china stand: three layers of sponge with cream between showing at the sides
# ("naked" sides, lightly scraped), a ganache top running down in drips, cream rosettes and strawberries.
static func _layer_cake(k: Dictionary, xf: Transform3D, stand := true) -> void:
	var food := _s(k, "food")
	var y := 0.0
	if stand:
		var china := _s(k, "china")
		_lathe(china, xf, [[0.0, 0.0, Color(0.95, 0.95, 0.93)], [0.17, 0.0], [0.17, 0.02], [0.08, 0.05], [0.045, 0.1], [0.045, 0.16],
				[0.1, 0.19], [0.36, 0.2], [0.36, 0.225], [0.0, 0.225]])
		y = 0.225
	var r := 0.3
	var sponge := _c(0.33, 0.18, 0.1, SPONGE)
	var cream := _c(0.95, 0.9, 0.82, ICING)
	var prof := [[0.0, y, sponge], [r - 0.01, y]]
	var yy := y
	for i in 3:
		prof.append([r, yy + 0.01, sponge])
		prof.append([r + 0.004, yy + 0.05])
		prof.append([r, yy + 0.09])
		yy += 0.095
		if i < 2:
			prof.append([r - 0.004, yy, cream])
			prof.append([r + 0.003, yy + 0.012])
			prof.append([r - 0.002, yy + 0.026])
			yy += 0.028
	var top := yy
	var gan := _c(0.16, 0.08, 0.05, ICING)
	prof.append([r + 0.008, top, gan])
	prof.append([r + 0.006, top + 0.018])
	prof.append([r - 0.02, top + 0.028])
	prof.append([0.0, top + 0.034])
	_lathe(food, xf, prof)
	# drips of ganache down the sides
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 14:
		var a := TAU * i / 14.0 + rng.randf() * 0.12
		var drop := rng.randf_range(0.03, 0.13)
		var o := Vector3(cos(a), 0, sin(a))
		var p0 := o * (r + 0.006) + Vector3(0, top + 0.012, 0)
		var p1 := o * (r + 0.008) + Vector3(0, top - drop, 0)
		P.into(food, xf, func(t: SurfaceTool) -> void:
			P.tube(t, [p0, p1], 0.012, gan, 6)
			P.blob(t, p1 + Vector3(0, -0.012, 0) - o * 0.002, Vector3(0.016, 0.017, 0.016), gan, 0.0, 0.0, Color(-1, 0, 0), 4))
	# cream rosettes round the edge, strawberries in the middle
	for i in 8:
		var a := TAU * i / 8.0
		_rosette(food, xf, Vector3(cos(a) * 0.235, top + 0.03, sin(a) * 0.235), 0.05, cream)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		_strawberry(food, xf, Vector3(cos(a) * 0.1, top + 0.025, sin(a) * 0.1), 0.085, 0.3)
	_strawberry(food, xf, Vector3(0, top + 0.03, 0), 0.1)


# A three-tier celebration cake: white fondant, pink piped bead borders and swags, sugar roses tumbling down one
# side and a cluster on top, on a silver board.
static func _tiered_cake(k: Dictionary, xf: Transform3D) -> void:
	var food := _s(k, "food")
	var steel := _s(k, "steel")
	_lathe(steel, xf, [[0.0, 0.0, Color(0.85, 0.86, 0.88)], [0.42, 0.0], [0.42, 0.025], [0.0, 0.025]], 40)
	var fond := _c(0.97, 0.95, 0.92, ICING)
	var pink := _c(0.96, 0.62, 0.72, ICING)
	var tiers := [[0.36, 0.28], [0.26, 0.24], [0.17, 0.2]]
	var y := 0.025
	var tops := []
	for t: Array in tiers:
		var r: float = t[0]
		var h: float = t[1]
		_lathe(food, xf, [[0.0, y, fond], [r - 0.004, y], [r, y + 0.006], [r, y + h - 0.012], [r - 0.008, y + h - 0.002], [r - 0.02, y + h], [0.0, y + h]])
		_beads(food, xf, r + 0.002, y, 0.026, pink)
		# swags: drooping loops of piping round the side
		var n := int(TAU * r / 0.16)
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var pts := []
			for s in 5:
				var f := s / 4.0
				var a := lerpf(a0, a1, f)
				pts.append(Vector3(cos(a) * (r + 0.006), y + h - 0.04 - sin(f * PI) * h * 0.28, sin(a) * (r + 0.006)))
			P.into(food, xf, func(tt: SurfaceTool) -> void: P.tube(tt, pts, 0.007, pink, 4))
			P.into(food, xf, func(tt: SurfaceTool) -> void: P.blob(tt, pts[0] - Vector3(0, 0.01, 0), Vector3(0.012, 0.012, 0.012), pink, 0.0, 0.0, Color(-1, 0, 0), 3))
		y += h
		tops.append(y)
	_beads(food, xf, 0.17, y - 0.004, 0.02, pink)
	# sugar roses: a cluster on top and a cascade down the front
	var spots := [[Vector3(0, y, 0), 0.07], [Vector3(0.07, y - 0.005, 0.05), 0.055], [Vector3(-0.07, y - 0.005, 0.04), 0.055],
			[Vector3(0.12, tops[1] - 0.02, 0.21), 0.06], [Vector3(0.2, tops[0] - 0.03, 0.29), 0.065], [Vector3(0.27, tops[0] - 0.12, 0.25), 0.05]]
	for sp: Array in spots:
		_rose(food, xf, sp[0], sp[1], _c(0.9, 0.38, 0.52, ICING) if spots.find(sp) % 2 == 0 else _c(0.98, 0.78, 0.82, ICING))


# A sugar rose: three rings of cupped petals round a tight bud.
static func _rose(food: SurfaceTool, xf: Transform3D, at: Vector3, s: float, col: Color) -> void:
	P.into(food, xf, func(t: SurfaceTool) -> void: P.blob(t, at, Vector3(s * 0.32, s * 0.5, s * 0.32), col.darkened(0.15), 0.1, 0.0, Color(-1, 0, 0), 5))
	for ring in 3:
		var n := 4 + ring
		var rr := s * (0.28 + ring * 0.22)
		for i in n:
			var a := TAU * (i + ring * 0.5) / n
			var o := Vector3(cos(a), 0, sin(a))
			var bas := Basis.looking_at(o, Vector3.UP).rotated(o.cross(Vector3.UP).normalized(), -0.25 - ring * 0.25)
			P.into(food, xf * Transform3D(bas, at + o * rr * 0.6), func(t: SurfaceTool) -> void:
				P.blob(t, Vector3.ZERO, Vector3(s * 0.34, s * (0.55 - ring * 0.08), s * 0.09), col.darkened(0.06 * (2 - ring)), 0.05, 0.0, Color(-1, 0, 0), 3))


# A giant cupcake: a pleated paper case in stripes, a golden domed top, a tall swirl of strawberry frosting,
# sprinkles all over it and a cherry with its stalk.
static func _cupcake(k: Dictionary, xf: Transform3D) -> void:
	var food := _s(k, "food")
	var stripe_a := _c(0.35, 0.72, 0.8, MATT)
	var stripe_b := _c(0.97, 0.96, 0.93, MATT)
	var paper := P.begin()
	CP._lathe(paper, [[0.0, 0.0], [0.19, 0.0], [0.2, 0.01], [0.255, 0.28], [0.262, 0.29]], 48,
			func(_i: int, a: float) -> Color: return stripe_a if int(floor(a / TAU * 12.0)) % 2 == 0 else stripe_b, Vector3.ZERO,
			func(i: int, a: float) -> float: return 1.0 + (0.035 * cos(a * 48.0) if i >= 2 else 0.0))
	var arr := paper.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	P.grp(food)
	for i in verts.size():
		food.set_color(cols[i])
		food.add_vertex(xf * verts[i])
	P.grp0(food)
	var cake := _c(0.78, 0.52, 0.26, CRUST)
	_lathe(food, xf, [[0.262, 0.285, cake], [0.27, 0.31], [0.25, 0.35], [0.18, 0.38], [0.0, 0.39]])
	var pink := _c(0.97, 0.6, 0.72, ICING)
	var pts := []
	var radii := []
	var turns := 3.4
	var steps := 70
	for i in steps + 1:
		var f := float(i) / steps
		var a := f * turns * TAU
		var rr := lerpf(0.19, 0.0, pow(f, 0.85))
		pts.append(Vector3(cos(a) * rr, 0.4 + f * 0.27, sin(a) * rr))
		radii.append(lerpf(0.075, 0.03, f))
	P.into(food, xf, func(t: SurfaceTool) -> void:
		P.grp(t)
		CP._tube(t, pts, radii, pink, 10)
		P.blob(t, pts[steps] - Vector3(0, 0.03, 0), Vector3(0.035, 0.045, 0.035), pink))
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in 70:
		var j := rng.randi_range(2, steps - 4)
		var c: Vector3 = pts[j]
		var out := Vector3(c.x, 0.0, c.z).normalized() if Vector2(c.x, c.z).length() > 0.01 else Vector3.UP
		var a := rng.randf() * TAU
		var on := c + (out * cos(a * 0.3) + Vector3.UP * 0.6).normalized() * float(radii[j]) * 0.98
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.4), rng.randf_range(-1, 1)).normalized()
		_sprinkle(food, xf, on, dir, SPRINKLES[i % SPRINKLES.size()], 0.022)
	var top := (pts[steps] as Vector3) + Vector3(0, 0.03, 0)
	P.into(food, xf, func(t: SurfaceTool) -> void:
		P.blob(t, top, Vector3(0.042, 0.04, 0.042), _c(0.78, 0.04, 0.08, GLOSS))
		P.tube(t, [top + Vector3(0, 0.075, 0), top + Vector3(0.02, 0.11, 0.01), top + Vector3(0.05, 0.12, 0.0)], 0.004, _c(0.3, 0.42, 0.14, MATT), 4))


# A wicker basket of loaves: woven rattan rows round an oval, uprights through them; three baguettes leaning
# across, two round loaves scored with a cross.
static func _bread_basket(k: Dictionary) -> void:
	var food := _s(k, "food")
	var wick := _c(0.72, 0.55, 0.32, MATT)
	var outline := P.round_rect(0.8, 0.54, 0.2, 6)
	for row in 9:
		var y := 0.02 + row * 0.03
		var grow := 1.0 + row * 0.012
		var pts := []
		for p: Vector2 in outline:
			pts.append(Vector3(p.x * grow, y, p.y * grow))
		pts.append(pts[0])
		P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void: P.tube(t, pts, 0.016, wick.darkened(0.08 * (row % 2)), 6))
	for i in range(0, outline.size(), 2):
		var p: Vector2 = outline[i]
		P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
			P.tube(t, [Vector3(p.x, 0.0, p.y), Vector3(p.x * 1.1, 0.29, p.y * 1.1)], 0.009, wick.darkened(0.15), 5))
	P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void: P.slab(t, outline, 0.0, 0.02, wick.darkened(0.1)))
	var crust := _c(0.8, 0.52, 0.24, CRUST)
	var dark := _c(0.62, 0.36, 0.15, CRUST)
	for b in 3:   # baguettes
		var bas := Basis(Vector3.UP, 0.25 - b * 0.22) * Basis(Vector3.FORWARD, 0.32 + b * 0.05)
		var at := Vector3(-0.08 + b * 0.1, 0.24 + b * 0.02, -0.1 + b * 0.09)
		P.into(food, Transform3D(bas * Basis(Vector3.FORWARD, PI * 0.5), at), func(t: SurfaceTool) -> void:
			P.blob(t, Vector3(0, -0.34, 0), Vector3(0.055, 0.34, 0.05), crust, 0.04, float(b), dark))
		for s in 4:   # the scores along its back
			var sx := -0.22 + s * 0.15
			P.into(food, Transform3D(bas, at + bas * Vector3(sx, 0.048, 0)), func(t: SurfaceTool) -> void:
				P.blob(t, Vector3.ZERO, Vector3(0.05, 0.01, 0.016), _c(0.9, 0.72, 0.45, CRUST)))
	for b in 2:   # round loaves
		var at := Vector3(0.22 - b * 0.46, 0.18, 0.12 - b * 0.06)
		P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void: P.blob(t, at, Vector3(0.15, 0.11, 0.15), crust, 0.03, float(b), dark))
		for c in 2:
			P.into(food, Transform3D(Basis(Vector3.UP, c * PI * 0.5 + b), at + Vector3(0, 0.212, 0)), func(t: SurfaceTool) -> void:
				P.blob(t, Vector3.ZERO, Vector3(0.1, 0.012, 0.012), _c(0.92, 0.76, 0.5, CRUST)))


# A cherry pie in a fluted tin: a crimped rim, glossy filling showing through a woven lattice, sugar on top.
static func _pie(k: Dictionary, xf: Transform3D) -> void:
	var food := _s(k, "food")
	var steel := _s(k, "steel")
	var tin := P.begin()
	CP._lathe(tin, [[0.0, 0.0], [0.3, 0.0], [0.36, 0.1], [0.37, 0.105]], 64, CP._flat(Color(0.72, 0.73, 0.75)), Vector3.ZERO,
			func(i: int, a: float) -> float: return 1.0 + (0.02 * cos(a * 40.0) if i >= 2 else 0.0))
	var arr := tin.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	P.grp(steel)
	for v in verts:
		steel.set_color(Color(0.72, 0.73, 0.75))
		steel.add_vertex(xf * v)
	P.grp0(steel)
	var crust := _c(0.86, 0.6, 0.3, CRUST)
	var fill := _c(0.55, 0.03, 0.08, GLOSS)
	_lathe(food, xf, [[0.31, 0.12, fill], [0.3, 0.125], [0.0, 0.13]])   # (traced inward: faces up)
	# the crimped rim: a ring of pinched lumps
	for i in 26:
		var a := TAU * i / 26.0
		P.into(food, xf * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.33, 0.1, sin(a) * 0.33)), func(t: SurfaceTool) -> void:
			P.blob(t, Vector3.ZERO, Vector3(0.045, 0.035, 0.03), crust, 0.08, a, crust.lightened(0.1), 4))
	for d in 2:   # lattice strips, woven over and under
		for i in 6:
			var off := -0.25 + i * 0.1
			var len := sqrt(maxf(0.0, 0.31 * 0.31 - off * off)) * 2.0
			var bas := Basis(Vector3.UP, d * PI * 0.5)
			var lift := 0.012 if (i + d) % 2 == 0 else 0.004
			P.into(food, xf * Transform3D(bas, bas * Vector3(off, 0.135 + lift, 0)), func(t: SurfaceTool) -> void:
				P.sb(t, Vector3.ZERO, Vector3(0.05, 0.014, len), 0.006, crust))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 28:   # cherries showing in the gaps
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * 0.27
		P.into(food, xf, func(t: SurfaceTool) -> void:
			P.blob(t, Vector3(cos(a) * rr, 0.125, sin(a) * rr), Vector3(0.03, 0.016, 0.03), _c(0.62, 0.02, 0.07, GLOSS), 0.0, 0.0, Color(-1, 0, 0), 4))


# A tower of iced donuts on a wooden dowel stand: six of them, each its own icing and sprinkles.
static func _donut_tower(k: Dictionary) -> void:
	var food := _s(k, "food")
	var wood := _s(k, "wood")
	P.lathe(wood, [[0.0, 0.0, Color(0.7, 0.5, 0.3)], [0.24, 0.0], [0.25, 0.015], [0.24, 0.04], [0.0, 0.04]])
	P.tube(wood, [Vector3(0, 0.04, 0), Vector3(0, 0.92, 0)], 0.03, Color(0.74, 0.54, 0.33), 10)
	P.blob(wood, Vector3(0, 0.9, 0), Vector3(0.04, 0.04, 0.04), Color(0.74, 0.54, 0.33))
	var icings := [_c(0.96, 0.55, 0.7, ICING), _c(0.3, 0.16, 0.09, ICING), _c(0.97, 0.94, 0.86, ICING),
			_c(0.98, 0.8, 0.3, ICING), _c(0.6, 0.45, 0.85, ICING), _c(0.96, 0.55, 0.7, ICING)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for d in 6:
		var y := 0.04 + d * 0.138
		var r := 0.2 - d * 0.012
		_donut(food, Transform3D(Basis(Vector3.UP, d * 1.3), Vector3(0, y, 0)), r, icings[d], d != 2, rng)


# One donut lying flat on `xf` (its underside at y = 0): ring radius r, dough below, icing on top with a wavy edge.
static func _donut(food: SurfaceTool, xf: Transform3D, r: float, icing: Color, sprinkled: bool, rng: RandomNumberGenerator) -> void:
	var small := r * 0.46
	var dough := _c(0.82, 0.55, 0.28, CRUST)
	var big := r - small
	var tube := 12
	var sides := 32
	var st := P.begin()
	var pt := func(i: int, j: int) -> Vector3:
		var a := TAU * j / sides
		var t := TAU * i / tube - PI * 0.5
		return Vector3(cos(a) * (big + cos(t) * small), small + sin(t) * small, sin(a) * (big + cos(t) * small))
	for i in tube:
		for j in sides:
			var t := TAU * (i + 0.5) / tube - PI * 0.5
			var a := TAU * (j + 0.5) / sides
			var edge := sin(t) > -0.05 - 0.18 * sin(a * 5.0) * 0.5 - 0.1 * sin(a * 3.0 + 1.0)
			var col := icing if edge else dough
			var mid := Vector3(cos(a) * big, small, sin(a) * big)
			var v00: Vector3 = pt.call(i, j)
			var v01: Vector3 = pt.call(i, j + 1)
			var v10: Vector3 = pt.call(i + 1, j)
			var v11: Vector3 = pt.call(i + 1, j + 1)
			CP._quad(st, v00, v10, v11, v01, col, (v00 + v11) * 0.5 - mid)
	var arr := st.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	P.grp(food)
	for i in verts.size():
		food.set_color(cols[i])
		food.add_vertex(xf * verts[i])
	P.grp0(food)
	if sprinkled:
		for i in 26:
			var a := rng.randf() * TAU
			var t := rng.randf_range(0.2, 1.3)
			var on := Vector3(cos(a) * (big + cos(t) * small * 1.02), small + sin(t) * small * 1.02, sin(a) * (big + cos(t) * small * 1.02))
			var dir := Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)).normalized()
			_sprinkle(food, xf, on, dir, SPRINKLES[rng.randi() % SPRINKLES.size()], r * 0.12)


# A big stand mixer in mint enamel: a rounded base, the column at the back, the tilt-head over a steel bowl of
# batter, a flat beater. E switches it on: the "Beater" spins, the "Head" hums (prop_animator.gd's _mixer).
static func _mixer(k: Dictionary) -> void:
	var en := _s(k, "enamel")
	var mint := Color(0.55, 0.82, 0.74)
	var cream := Color(0.95, 0.93, 0.87)
	P.sb(en, Vector3(0, 0.04, 0.02), Vector3(0.4, 0.08, 0.6), 0.04, mint)
	P.sb(en, Vector3(0, 0.33, -0.21), Vector3(0.24, 0.56, 0.2), 0.09, mint)
	var head := _s(k, "Head:enamel")
	k["@Head:enamel"] = {"at": Transform3D(Basis(), Vector3(0, 0.66, -0.06))}
	P.sb(head, Vector3(0, 0, 0.05), Vector3(0.26, 0.2, 0.62), 0.1, mint)
	P.lathe(head, [[0.0, -0.02, cream], [0.07, -0.02], [0.08, 0.0], [0.0, 0.0]], Vector3(0, -0.1, 0.13))   # (the hub the beater hangs from)
	P.knob(head, Vector3(0.13, 0.03, -0.12), Vector3.RIGHT, 0.025, cream)
	P.lathe(head, [[0.0, 0.0, Color(0.85, 0.86, 0.88)], [0.04, 0.0], [0.045, 0.02], [0.0, 0.025]], Vector3(0, 0.0, 0.35))
	var steel := _s(k, "steel")
	P.sb(steel, Vector3(0, 0.1, 0.07), Vector3(0.3, 0.03, 0.34), 0.012, Color(0.72, 0.74, 0.76))   # bowl clamp plate
	P.lathe(steel, [[0.0, 0.11, Color(0.8, 0.82, 0.84)], [0.09, 0.11], [0.15, 0.16], [0.19, 0.27], [0.2, 0.36], [0.215, 0.37], [0.205, 0.375],
			[0.19, 0.36], [0.18, 0.27], [0.14, 0.17], [0.0, 0.13]], Vector3(0, 0, 0.07))
	P.tube(steel, [Vector3(-0.2, 0.34, 0.07), Vector3(-0.25, 0.31, 0.07), Vector3(-0.25, 0.22, 0.07), Vector3(-0.18, 0.2, 0.07)], 0.012, Color(0.75, 0.77, 0.79), 8)
	var food := _s(k, "food")
	_lathe(food, Transform3D.IDENTITY, [[0.0, 0.29, _c(0.95, 0.86, 0.66, ICING)], [0.17, 0.29], [0.175, 0.3]], 0)
	for i in 5:
		var a := TAU * i / 5.0
		P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
			P.blob(t, Vector3(cos(a) * 0.08, 0.285, 0.07 + sin(a) * 0.08), Vector3(0.05, 0.022, 0.05), _c(0.95, 0.86, 0.66, ICING), 0.2, a))
	var beat := _s(k, "Beater:steel")
	k["@Beater:steel"] = {"at": Transform3D(Basis(), Vector3(0, 0.54, 0.07))}
	P.tube(beat, [Vector3(0, 0.0, 0), Vector3(0, -0.06, 0)], 0.014, Color(0.8, 0.82, 0.84), 8)
	var loop := []
	for s in 17:
		var a := PI * s / 16.0
		loop.append(Vector3(cos(a) * 0.075 * (1.0 - 0.15 * sin(a)), -0.06 - sin(a) * 0.17 - (1.0 - absf(cos(a))) * 0.02, 0))
	var lp2 := []
	for p: Vector3 in loop:
		lp2.append(Vector3(p.x, p.y, 0))
	P.tube(beat, [Vector3(-0.075, -0.06, 0)] + lp2 + [Vector3(0.075, -0.06, 0)], 0.011, Color(0.82, 0.84, 0.86), 6)
	P.tube(beat, [Vector3(-0.075, -0.06, 0), Vector3(0.075, -0.06, 0)], 0.012, Color(0.82, 0.84, 0.86), 6)
	P.tube(beat, [Vector3(0, -0.06, 0), Vector3(0, -0.22, 0)], 0.009, Color(0.82, 0.84, 0.86), 6)


# A four-sided box grater, tall, in steel: coarse slots on the front and back, fine ones on the sides
# (GRATER_SHADER), a black handle looped over the top, a rolled rim, a few shreds of cheese at its foot.
static func _grater(k: Dictionary) -> void:
	var gr := _s(k, "grater")
	var sides := Color(0.78, 0.8, 0.82, 0.0)
	var rim := Color(0.82, 0.84, 0.86, 1.0)
	var b0 := Vector2(0.15, 0.11)
	var b1 := Vector2(0.12, 0.085)
	var h := 0.62
	var c00 := [Vector3(-b0.x, 0.02, -b0.y), Vector3(b0.x, 0.02, -b0.y), Vector3(b0.x, 0.02, b0.y), Vector3(-b0.x, 0.02, b0.y)]
	var c11 := [Vector3(-b1.x, h, -b1.y), Vector3(b1.x, h, -b1.y), Vector3(b1.x, h, b1.y), Vector3(-b1.x, h, b1.y)]
	for i in 4:
		var j := (i + 1) % 4
		var out: Vector3 = ((c00[i] + c00[j]) * 0.5 - Vector3(0, 0.02, 0))
		out.y = 0.0
		P.grp(gr)
		CP._quad(gr, c00[i], c00[j], c11[j], c11[i], sides, out)
		CP._quad(gr, c00[j], c00[i], c11[i], c11[j], Color(0.6, 0.62, 0.64, 1.0), -out)   # (the inside)
	P.grp0(gr)
	for ring: Array in [[c00, 0.02], [c11, h]]:
		var cs: Array = ring[0]
		var pts := []
		for p: Vector3 in cs:
			pts.append(p)
		pts.append(cs[0])
		P.tube(gr, pts, 0.008, rim, 6)
	var rub := _s(k, "rubber")
	P.tube(rub, [Vector3(-b1.x + 0.01, h, 0), Vector3(-0.08, h + 0.07, 0), Vector3(0, h + 0.1, 0), Vector3(0.08, h + 0.07, 0), Vector3(b1.x - 0.01, h, 0)], 0.018, Color(0.08, 0.08, 0.09), 8)
	var food := _s(k, "food")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 16:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.16, 0.2)
		var at := Vector3(cos(a) * rr, 0.006, sin(a) * rr * 0.75)
		var dir := Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)).normalized()
		P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
			P.tube(t, [at - dir * 0.025, at + Vector3(0, 0.006, 0), at + dir * 0.025 + Vector3(0, 0.002, 0)], 0.005, _c(0.98, 0.78, 0.3, GLOSS), 4))


# A sack of flour: plump, slumped a little, its neck gathered and tied with twine, a printed wheat sheaf and
# the word FLOUR on the front.
static func _sack(k: Dictionary) -> void:
	var cl := _s(k, "cloth")
	var hess := Color(0.86, 0.8, 0.66)
	P.blob(cl, Vector3(0, 0.0, 0), Vector3(0.27, 0.34, 0.2), hess, 0.06, 1.0, hess.lightened(0.05), 10)
	P.lathe(cl, [[0.12, 0.6, hess], [0.07, 0.66], [0.055, 0.7, Color(0.55, 0.42, 0.25)], [0.06, 0.72], [0.055, 0.74, hess], [0.09, 0.77], [0.1, 0.785], [0.0, 0.78]])
	P.tube(cl, [Vector3(0.05, 0.71, 0.03), Vector3(0.1, 0.66, 0.08), Vector3(0.12, 0.6, 0.1)], 0.006, Color(0.55, 0.42, 0.25), 5)
	var ink := Color(0.62, 0.22, 0.14)
	var TF = load("res://scripts/town_fronts.gd")
	var print_st := P.begin()
	TF._text_flat(print_st, "FLOUR", Vector3(0, 0.3, 0.0), 0.065, 0.3, ink, 0.4)
	# a wheat sheaf above the word: a stem and grains either side
	for s in 3:
		var x := (s - 1) * 0.035
		P.into(print_st, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
			CP._quad(t, Vector3(x - 0.003, 0.4, 0), Vector3(x + 0.003, 0.4, 0), Vector3(x + 0.003 + (s - 1) * 0.015, 0.52, 0), Vector3(x - 0.003 + (s - 1) * 0.015, 0.52, 0), ink, Vector3.BACK))
		for g in 4:
			var gy := 0.47 + g * 0.025
			var gx := x + (s - 1) * 0.015 * (gy - 0.4) / 0.12
			for sd: float in [-1.0, 1.0]:
				P.into(print_st, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
					CP._tri(t, Vector3(gx, gy, 0), Vector3(gx + sd * 0.018, gy + 0.012, 0), Vector3(gx + sd * 0.004, gy + 0.024, 0), ink, Vector3.BACK))
	# laid on the sack's front: each point pushed out onto the blob's surface
	var arr := print_st.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	P.grp(cl)
	for i in verts.size():
		var v := verts[i]
		var ty := 1.0 - v.y / 0.34
		var ring := sqrt(maxf(0.0, 1.0 - ty * ty))
		var zx := 1.0 - pow(v.x / maxf(0.27 * ring, 0.01), 2.0)
		var z := 0.2 * ring * sqrt(maxf(zx, 0.0)) + 0.004
		cl.set_color(cols[i])
		cl.add_vertex(Vector3(v.x, v.y, z))
	P.grp0(cl)


# Cakie: a round two-layer cake in lilac buttercream with pink shell borders, a little face piped on the front
# (two chocolate eyes with a shine, rosy cheeks, a smile), sprinkles, three candles lit on top and a big
# strawberry. E: it squashes and squirts frosting at you (prop_animator.gd's _frost; main.gd puts the splat on
# your own screen).
static func _cakie(k: Dictionary) -> void:
	var food := _s(k, "food")
	var china := _s(k, "china")
	P.lathe(china, [[0.0, 0.0, Color(0.96, 0.96, 0.95)], [0.33, 0.0], [0.33, 0.02], [0.0, 0.02]], Vector3.ZERO, 48)
	var lilac := _c(0.82, 0.7, 0.95, ICING)
	var pink := _c(0.97, 0.58, 0.72, ICING)
	_lathe(food, Transform3D.IDENTITY, [[0.0, 0.02, lilac], [0.28, 0.02], [0.285, 0.03], [0.285, 0.42], [0.275, 0.435], [0.25, 0.44], [0.0, 0.44]])
	_beads(food, Transform3D.IDENTITY, 0.285, 0.02, 0.03, pink)
	_beads(food, Transform3D.IDENTITY, 0.262, 0.435, 0.026, pink)
	# the face, on the front (+z)
	var face_z := 0.285
	for sx: float in [-1.0, 1.0]:
		var eye := Vector3(sx * 0.075, 0.27, 0.0)
		eye.z = sqrt(face_z * face_z - eye.x * eye.x) - 0.004
		P.into(food, Transform3D(Basis(Vector3.UP, atan2(eye.x, eye.z)), eye), func(t: SurfaceTool) -> void:
			P.blob(t, Vector3(0, -0.035, 0), Vector3(0.026, 0.035, 0.012), _c(0.16, 0.08, 0.05, GLOSS))
			P.blob(t, Vector3(-sx * 0.008, 0.004, 0.011), Vector3(0.007, 0.007, 0.004), _c(0.98, 0.98, 0.98, GLOSS)))
		var cheek := Vector3(sx * 0.14, 0.19, 0.0)
		cheek.z = sqrt(face_z * face_z - cheek.x * cheek.x) - 0.006
		P.into(food, Transform3D(Basis(Vector3.UP, atan2(cheek.x, cheek.z)), cheek), func(t: SurfaceTool) -> void:
			P.blob(t, Vector3(0, -0.02, 0), Vector3(0.03, 0.02, 0.008), _c(0.98, 0.55, 0.62, ICING)))
	var smile := []
	for s in 11:
		var a := lerpf(-0.95, 0.95, s / 10.0)
		var x := sin(a) * 0.07
		var y := 0.2 - cos(a) * 0.04
		smile.append(Vector3(x, y, sqrt(face_z * face_z - x * x) + 0.004))
	P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void: P.tube(t, smile, 0.008, _c(0.16, 0.08, 0.05, GLOSS), 6))
	# sprinkles on top, and round the sides (not over the face)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 90:
		var on: Vector3
		var dir: Vector3
		if i < 40:
			var a := rng.randf() * TAU
			var rr := sqrt(rng.randf()) * 0.22
			on = Vector3(cos(a) * rr, 0.442, sin(a) * rr)
			dir = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		else:
			var a := rng.randf_range(0.0, TAU)
			if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.75:
				continue
			on = Vector3(cos(a) * 0.288, rng.randf_range(0.07, 0.4), sin(a) * 0.288)
			dir = Vector3(-sin(a), rng.randf_range(-1, 1), cos(a)).normalized()
		_sprinkle(food, Transform3D.IDENTITY, on, dir, SPRINKLES[rng.randi() % SPRINKLES.size()], 0.024)
	_strawberry(food, Transform3D.IDENTITY, Vector3(0.0, 0.44, 0.0), 0.11, -0.2)
	# three candles, striped, lit
	for c in 3:
		var a := TAU * c / 3.0 + 0.6
		var at := Vector3(cos(a) * 0.19, 0.44, sin(a) * 0.19)
		for s in 6:
			P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.016, s * 0.02, _c(0.98, 0.96, 0.9, GLOSS) if s % 2 == 0 else _c(0.4, 0.7, 0.95, GLOSS)], [0.016, (s + 1) * 0.02]], at, 10))
		P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
			P.tube(t, [at + Vector3(0, 0.12, 0), at + Vector3(0, 0.135, 0)], 0.002, _c(0.1, 0.08, 0.06, MATT), 4))
		var fl := _s(k, "Flame%d:flame" % c)
		k["@Flame%d:flame" % c] = {"at": Transform3D(Basis(), at + Vector3(0, 0.135, 0))}
		P.lathe(fl, [[0.0, 0.0, Color(1.0, 0.75, 0.3)], [0.012, 0.012], [0.014, 0.025, Color(1.0, 0.9, 0.55)], [0.009, 0.042], [0.0, 0.06]], Vector3.ZERO, 8)
