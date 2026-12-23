# The bakery's props (Ted, Dec 3: "cakes and whatnot, but keep all props big enough to be shot!!... a blender or a
# large Hobart-kitchen-aid thingy or a cheese grater that can animate with leaving little shreds of cheese as you
# run around"), and Cakie, a very special cake (E: it squirts frosting at your own screen, which drips down and
# dissolves; it can be copied through the floor it is hidden under: "through").
#
# Built with the kitchen's kit (kitchen_parts.gd) into buckets of one material each. Everything edible is drawn by
# FOOD_SHADER, its vertex colour as seen and its ALPHA saying what it is made of:
#   1.0 buttercream / fondant (soft, sugary)          0.875 glaze / ganache (a wet sheen)
#   0.75 sponge and crumb (pores)
#   0.5 crust (bread, pastry: matt, blistered, a dusting of flour on top)
#   0.25 glossy (fruit, jam, sprinkles, glaze)        0.0 matt (paper, board, wicker)
# Oversized like the kitchen's food (a 60 cm cupcake), so nothing is too small to hit.
extends RefCounted

const FW = preload("res://scripts/fine_ware.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const BG = preload("res://scripts/bakery_goods.gd")
const Street = preload("res://scripts/finish_street.gd")   # (the loaf, Dec 23)

# Same fields as PropLib.CLASSIC, plus "cat" (the Creative palette section). First guesses for health and speed.
const TYPES := {
	"cake_layer": {"shape": "cylinder", "radius": 0.36, "height": 0.74, "label": "Chocolate layer cake", "hp": 80, "speed": 6.0, "mass": 1.0, "cat": "Bakery"},
	"cake_tiered": {"shape": "cylinder", "radius": 0.42, "height": 0.92, "label": "Tiered celebration cake", "hp": 100, "speed": 5.5, "mass": 1.4, "cat": "Bakery"},
	"cupcake_giant": {"shape": "cylinder", "radius": 0.29, "height": 0.95, "label": "Giant cupcake", "hp": 65, "speed": 6.5, "mass": 0.8, "cat": "Bakery"},
	"bread_basket": {"shape": "box", "size": Vector3(0.88, 0.22, 0.6), "label": "Basket of loaves", "hp": 80, "speed": 6.0, "mass": 1.0, "cat": "Bakery"},
	"pie_cherry": {"shape": "cylinder", "radius": 0.36, "height": 0.2, "label": "Cherry pie", "hp": 50, "speed": 7.0, "mass": 0.6, "cat": "Bakery"},
	"donut_tower": {"shape": "cylinder", "radius": 0.25, "height": 0.96, "label": "Donut tower", "hp": 70, "speed": 6.0, "mass": 0.9, "cat": "Bakery"},
	"stand_mixer": {"shape": "box", "size": Vector3(0.66, 1.46, 0.92), "label": "Bakery mixer", "hp": 160, "speed": 4.0, "mass": 3.5, "cat": "Bakery"},
	"cheese_grater": {"shape": "box", "size": Vector3(0.34, 0.74, 0.26), "label": "Cheese grater", "hp": 60, "speed": 6.5, "mass": 0.7, "cat": "Bakery"},
	"flour_sack": {"shape": "box", "size": Vector3(0.8, 0.16, 1.0), "label": "Flour sack", "hp": 100, "speed": 5.0, "mass": 2.0, "cat": "Bakery"},
	"bakery_baguette": {"shape": "box", "size": Vector3(1.1, 0.15, 0.17), "label": "Baguette in a bag", "hp": 50, "speed": 7.0, "mass": 0.5, "cat": "Bakery"},
	"bakery_loaf": {"shape": "cylinder", "radius": 0.36, "height": 0.32, "label": "Country loaf on a board", "hp": 70, "speed": 6.0, "mass": 0.9, "cat": "Bakery"},
	"bakery_buns": {"shape": "box", "size": Vector3(0.72, 0.12, 0.6), "label": "Tray of buns", "hp": 60, "speed": 6.5, "mass": 0.8, "cat": "Bakery"},
	"bakery_croissants": {"shape": "box", "size": Vector3(0.76, 0.11, 0.5), "label": "Board of croissants", "hp": 60, "speed": 6.5, "mass": 0.7, "cat": "Bakery"},
	"bakery_macarons": {"shape": "cylinder", "radius": 0.27, "height": 0.8, "label": "Macaron tower", "hp": 70, "speed": 6.0, "mass": 0.8, "cat": "Bakery"},
	"bakery_rolling_pin": {"shape": "box", "size": Vector3(1.12, 0.17, 0.56), "label": "Rolling pin", "hp": 55, "speed": 7.0, "mass": 0.6, "cat": "Bakery"},
	"cakie": {"shape": "cylinder", "radius": 0.33, "height": 0.62, "label": "Cakie", "hp": 80, "speed": 6.0, "mass": 1.0, "cat": "Bakery", "through": true},
}

const ICING := 1.0
const GLAZE := 0.875
const SPONGE := 0.75
const CRUST := 0.5
const GLOSS := 0.25
const MATT := 0.0

const FOOD_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform float warm = 0.0;   // (in a hot oven: a glow)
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
	if (a > 0.93) {                     // buttercream, fondant: soft and sugary, a faint sheen (never plastic)
		float g1 = tri(lp, ln, 260.0);  // (the sugar's grain)
		float g2 = tri(lp, ln, 40.0);   // (where the knife or the bag went)
		col *= 0.92 + 0.11 * g2;
		col = mix(col, col * 1.07 + 0.015, smoothstep(0.62, 0.9, g1) * 0.5);
		rough = 0.55 + 0.15 * g1;
		spec = 0.28;
		h = g1 * 0.0004 + g2 * 0.0007;
		sss = 0.55;
	} else if (a > 0.81) {              // glaze, ganache: a wet sheen, thinner and paler at its edges
		float g = tri(lp, ln, 28.0);
		col *= 0.94 + 0.1 * g;
		rough = 0.16 + 0.14 * tri(lp, ln, 110.0);
		spec = 0.42;
		h = g * 0.0005;
		sss = 0.45;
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
	EMISSION = ALBEDO * warm * vec3(1.0, 0.5, 0.2) * 0.7;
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
			"cheese_grater": Street.grater(k)
			"flour_sack": Street.sack(k)
			"cakie": _cakie(k)
			"bakery_baguette": Street.baguette(k)
			"bakery_loaf": Street.country_loaf(k)
			"bakery_buns": _buns(k)
			"bakery_croissants": _croissants(k)
			"bakery_macarons": _macarons(k)
			"bakery_rolling_pin": _rolling_pin(k)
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
		if n.ends_with(":flame"):
			FlameFX.dress(mi)
		root.add_child(mi)


static func _s(k: Dictionary, n: String) -> SurfaceTool:
	if not k.has(n):
		k[n] = FW.FK.begin() if FW.FK.owns(n) else P.begin()
	return k[n]


static func material(n: String) -> Material:
	if Street.owns(n):
		return Street.material(n)
	if FW.FK.owns(n):
		return FW.FK.material(n)
	if n == "sack":
		return Street.sack_material()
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
		"food_warm":
			var shw := Shader.new()
			shw.code = FOOD_SHADER
			var smw := ShaderMaterial.new()
			smw.shader = shw
			smw.set_shader_parameter("warm", 1.0)
			m = smw
		"sack", "sleeve":
			var tm := StandardMaterial3D.new()
			tm.albedo_texture = load("res://assets/textures/bakery/%s.png" % n)
			tm.vertex_color_use_as_albedo = true
			tm.vertex_color_is_srgb = true
			tm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			tm.roughness = 0.95 if n == "sack" else 0.8
			tm.cull_mode = BaseMaterial3D.CULL_DISABLED if n == "sleeve" else BaseMaterial3D.CULL_BACK
			m = tm
		"brass": m = CP._vmat("metal", 0.28, 0.55)
		"steel": m = CP._vmat("metal", 0.3, 0.5)
		"enamel": m = CP._vmat("glossy", 0.18)
		"china": m = CP._vmat("glossy", 0.12)
		"wood": m = CP._vmat("wood", 0.7)
		"cloth": m = CP._vmat("cloth", 0.95)
		"rubber": m = CP._vmat("leather", 0.7)
		"flame":
			m = FlameFX.material("candle")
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


# A giant cupcake (Ted, Dec 6: its frosting looked like plastic): a pleated striped case, a golden domed top, a
# tall swirl of strawberry buttercream piped from a star tip (ridges that turn as they rise), sprinkles, a cherry.
static func _cupcake(k: Dictionary, xf: Transform3D) -> void:
	BG.cupcake(_s(k, "food"), xf * Transform3D(Basis().scaled(Vector3.ONE * 6.2), Vector3.ZERO), 0, 30)


# A wicker basket of loaves (Ted, Dec 6: the bread's scoring floated over it, the bread over the basket's floor):
# woven rows round an oval, uprights through them, a floor; two batards and a boule sitting ON that floor, two
# baguettes lying across them, every cut opened on the crust itself (bakery_goods' loaf).
static func _bread_basket(k: Dictionary) -> void:
	var food := _s(k, "food")
	var wick := _c(0.72, 0.55, 0.32, MATT)
	var outline := P.round_rect(0.8, 0.54, 0.2, 6)
	var rows := 7
	for row in rows:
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
			P.tube(t, [Vector3(p.x, 0.0, p.y), Vector3(p.x * 1.085, 0.02 + (rows - 1) * 0.03, p.y * 1.085)], 0.009, wick.darkened(0.15), 5))
	P.into(food, Transform3D.IDENTITY, func(t: SurfaceTool) -> void: P.slab(t, outline, 0.0, 0.02, wick.darkened(0.1)))
	var floor_y := 0.02
	var sc := 1.15
	for z: float in [-0.1, 0.1]:
		BG.loaf(food, Transform3D(Basis(Vector3.UP, z * 0.8).scaled(Vector3.ONE * sc), Vector3(-0.15, floor_y, z)), 1 if z < 0.0 else 4, 1.0, 1)
	BG.loaf(food, Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 1.2), Vector3(0.2, floor_y, 0.0)), 3, 1.0, 0)
	var t0 := floor_y + 1.3 * 0.075 * sc
	var t1 := floor_y + 1.3 * 0.085 * 1.2
	var slope := atan2(t1 - t0, 0.35)
	for e: Array in [[-0.045, 0.1, 6], [0.06, -0.12, 9]]:
		var z: float = e[0]
		var bas := Basis(Vector3.UP, float(e[1])) * Basis(Vector3.BACK, slope)
		var mid_y := t0 + (0.15 + 0.01) * tan(slope) - 0.012
		BG.loaf(food, Transform3D(bas.scaled(Vector3.ONE * 1.1), Vector3(0.01, mid_y, z)), int(e[2]), 1.0, 2)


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


# A tower of iced donuts on a wooden dowel stand: six of them, each its own glaze (Ted, Dec 6: it looked like
# plastic): a poured glaze with a lip where it ends, running down the outside in drips; sprinkles on some.
static func _donut_tower(k: Dictionary) -> void:
	var food := _s(k, "food")
	var wood := _s(k, "wood")
	P.lathe(wood, [[0.0, 0.0, Color(0.7, 0.5, 0.3)], [0.24, 0.0], [0.25, 0.015], [0.24, 0.04], [0.0, 0.04]])
	P.tube(wood, [Vector3(0, 0.04, 0), Vector3(0, 0.92, 0)], 0.03, Color(0.74, 0.54, 0.33), 10)
	P.blob(wood, Vector3(0, 0.9, 0), Vector3(0.04, 0.04, 0.04), Color(0.74, 0.54, 0.33))
	var glazes := [_c(0.96, 0.6, 0.72, GLAZE), _c(0.3, 0.16, 0.09, GLAZE), _c(0.98, 0.95, 0.88, GLAZE),
			_c(0.99, 0.82, 0.35, GLAZE), _c(0.62, 0.48, 0.86, GLAZE), _c(0.96, 0.6, 0.72, GLAZE)]
	for d in 6:
		var y := 0.04 + d * 0.138
		var r := 0.2 - d * 0.012
		BG.donut(food, Transform3D(Basis(Vector3.UP, d * 1.3), Vector3(0, y, 0)), r, glazes[d], d != 2, d, 14, 36)


# A bakery's planetary mixer (Ted, Dec 6: the stand mixer was "far too small"): a floor-standing one about 1.45 m
# tall in mint enamel: a foot plate, the column at the back, a bowl lift with its hand wheel, a big steel bowl of
# batter, the head over it with the beater. E switches it on: the "Beater" turns and walks round the bowl, the
# "Head" hums (prop_animator.gd's _mixer).
static func _mixer(k: Dictionary) -> void:
	var en := _s(k, "enamel")
	var mint := Color(0.55, 0.82, 0.74)
	var cream := Color(0.95, 0.93, 0.87)
	var steel := _s(k, "steel")
	var sc := Color(0.8, 0.82, 0.84)
	P.sb(en, Vector3(0, 0.04, 0.02), Vector3(0.62, 0.08, 0.86), 0.035, mint.darkened(0.08))
	P.sb(en, Vector3(0, 0.66, -0.27), Vector3(0.36, 1.2, 0.3), 0.1, mint)
	P.sb(en, Vector3(0, 0.1, -0.27), Vector3(0.42, 0.06, 0.36), 0.03, cream)
	# the bowl lift: two arms round the bowl from the column, a hand wheel on the right
	for sx: float in [-1.0, 1.0]:
		P.tube(en, [Vector3(sx * 0.17, 0.78, -0.14), Vector3(sx * 0.27, 0.78, 0.0), Vector3(sx * 0.3, 0.78, 0.16), Vector3(sx * 0.28, 0.78, 0.3)], 0.03, mint.darkened(0.05), 10)
		P.lathe(steel, [[0.0, -0.02, sc], [0.04, -0.02], [0.045, 0.0], [0.04, 0.02], [0.0, 0.02]], Vector3(sx * 0.28, 0.78, 0.3), 10)
	var wheel := []
	for s in 17:
		var a := TAU * s / 16.0
		wheel.append(Vector3(0.24, 0.56 + cos(a) * 0.09, -0.2 + sin(a) * 0.09))
	P.tube(steel, wheel, 0.012, sc, 8)
	P.tube(steel, [Vector3(0.17, 0.56, -0.2), Vector3(0.25, 0.56, -0.2)], 0.015, sc, 8)
	for s in 4:
		var a := PI * 0.5 * s
		P.tube(steel, [Vector3(0.24, 0.56, -0.2), Vector3(0.24, 0.56 + cos(a) * 0.09, -0.2 + sin(a) * 0.09)], 0.007, sc, 6)
	P.blob(steel, Vector3(0.27, 0.56 + 0.09, -0.2), Vector3(0.022, 0.03, 0.022), Color(0.15, 0.15, 0.16))
	# controls on the column's side
	P.sb(en, Vector3(-0.19, 1.05, -0.27), Vector3(0.04, 0.22, 0.16), 0.01, cream)
	P.knob(steel, Vector3(-0.215, 1.1, -0.27), Vector3.LEFT, 0.026, Color(0.15, 0.15, 0.16), true)
	P.knob(steel, Vector3(-0.215, 1.0, -0.3), Vector3.LEFT, 0.016, Color(0.85, 0.12, 0.12))
	P.knob(steel, Vector3(-0.215, 1.0, -0.24), Vector3.LEFT, 0.016, Color(0.15, 0.6, 0.25))
	# the bowl
	var bc := Vector3(0, 0.5, 0.16)
	P.lathe(steel, [[0.0, 0.0, sc], [0.12, 0.0], [0.2, 0.06], [0.26, 0.2], [0.275, 0.4], [0.29, 0.41], [0.28, 0.42], [0.262, 0.4, sc.darkened(0.08)], [0.246, 0.2], [0.19, 0.07], [0.0, 0.016]], bc, 32)
	var food := _s(k, "food")
	var bat := _c(0.96, 0.87, 0.66, ICING)
	BG._rev(food, Transform3D(Basis(), bc), [[0.24, 0.27], [0.2, 0.285], [0.12, 0.3], [0.0, 0.305]], 24, bat, func(i: int, j: int) -> float:
		return 1.0 + (0.06 * sin(j * 1.7 + i * 2.0) if i > 0 else 0.0))
	# the head
	var head := _s(k, "Head:enamel")
	k["@Head:enamel"] = {"at": Transform3D(Basis(), Vector3(0, 1.34, -0.02))}
	P.sb(head, Vector3(0, 0, 0.0), Vector3(0.38, 0.24, 0.66), 0.1, mint)
	P.sb(head, Vector3(0, 0.1, -0.2), Vector3(0.3, 0.06, 0.24), 0.03, mint.lightened(0.06))
	P.lathe(head, [[0.0, -0.02, cream], [0.08, -0.02], [0.09, 0.0], [0.0, 0.0]], Vector3(0, -0.12, 0.18))
	P.lathe(head, [[0.0, 0.0, cream], [0.05, 0.0], [0.05, 0.004], [0.0, 0.006]], Vector3(0, 0.0, 0.33), 14)
	# the beater, hanging from the hub over the bowl's middle
	var beat := _s(k, "Beater:steel")
	k["@Beater:steel"] = {"at": Transform3D(Basis(), Vector3(0, 1.2, 0.16))}
	P.tube(beat, [Vector3(0, 0.0, 0), Vector3(0, -0.1, 0)], 0.018, Color(0.82, 0.84, 0.86), 8)
	var loop := []
	for s in 17:
		var a := PI * s / 16.0
		loop.append(Vector3(cos(a) * 0.12 * (1.0 - 0.15 * sin(a)), -0.1 - sin(a) * 0.34, 0))
	P.tube(beat, [Vector3(-0.12, -0.1, 0)] + loop.slice(1, 16) + [Vector3(0.12, -0.1, 0)], 0.014, Color(0.82, 0.84, 0.86), 6)
	P.tube(beat, [Vector3(-0.12, -0.1, 0), Vector3(0.12, -0.1, 0)], 0.016, Color(0.82, 0.84, 0.86), 6)
	P.tube(beat, [Vector3(0, -0.1, 0), Vector3(0, -0.42, 0)], 0.011, Color(0.82, 0.84, 0.86), 6)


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
		for i in 4:   # (a point mid-side too: corner to corner, the tube's rings twisted half round: Dec 15 sweep)
			pts.append(cs[i])
			pts.append(((cs[i] as Vector3) + cs[(i + 1) % 4]) * 0.5)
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


# A sack of flour (Ted, Dec 6: "looks like a Minecraft bundle"): a big flat sack of cotton lying on its back,
# plump in the middle, flat at its stitched seams, its two top corners pulled into ears, the mill's print on its
# face (sack.png), a fold of the top turned under and stitched.
static func _sack(k: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	k["sack"] = st
	var hx := 0.33
	var hz := 0.48
	var hh := 0.14
	var nu := 18
	var nv := 24
	var cloth := Color(0.97, 0.95, 0.9)
	var surf := func(u: float, v: float, sg: float) -> Vector3:   # (u, v in -1..1; sg: +1 the face, -1 the back)
		var x := u * hx * (1.0 + 0.04 * (1.0 - v * v)) * (1.0 + (0.06 if v > 0.9 else 0.0) * absf(u))
		var z := v * hz
		var bulge := pow(maxf(0.0, 1.0 - pow(absf(u), 3.0)), 0.6) * pow(maxf(0.0, 1.0 - pow(absf(v), 3.0)), 0.6)
		var sag := 1.0 - 0.1 * absf(sin(u * 3.0 + v * 2.0))
		var e := 0.03
		var y := e + (hh - e) * bulge * sag if sg > 0.0 else e * (1.0 - bulge)
		return Vector3(x, y + 0.004, z)
	for side: float in [1.0, -1.0]:
		for i in nu:
			for j in nv:
				var u0 := lerpf(-1.0, 1.0, float(i) / nu)
				var u1 := lerpf(-1.0, 1.0, float(i + 1) / nu)
				var v0 := lerpf(-1.0, 1.0, float(j) / nv)
				var v1 := lerpf(-1.0, 1.0, float(j + 1) / nv)
				var a: Vector3 = surf.call(u0, v0, side)
				var b: Vector3 = surf.call(u1, v0, side)
				var c: Vector3 = surf.call(u1, v1, side)
				var d: Vector3 = surf.call(u0, v1, side)
				var uv := func(u: float, v: float) -> Vector2:
					return Vector2((u * 0.5 + 0.5) * 0.92 + 0.04, (v * 0.5 + 0.5) * 0.92 + 0.04) if side > 0.0 else Vector2(0.01, 0.99)
				var col := cloth if side > 0.0 else cloth.darkened(0.08)
				BG._uvt(st, a, b, c, uv.call(u0, v0), uv.call(u1, v0), uv.call(u1, v1), col, Vector3.UP * side)
				BG._uvt(st, a, c, d, uv.call(u0, v0), uv.call(u1, v1), uv.call(u0, v1), col, Vector3.UP * side)
	# the stitched seam all round: a flat band of the cloth where face and back meet
	var cl := _s(k, "cloth")
	var rim := []
	for i in nu + 1:
		rim.append(surf.call(lerpf(-1.0, 1.0, float(i) / nu), -1.0, 1.0))
	for j in range(1, nv + 1):
		rim.append(surf.call(1.0, lerpf(-1.0, 1.0, float(j) / nv), 1.0))
	for i in range(nu - 1, -1, -1):
		rim.append(surf.call(lerpf(-1.0, 1.0, float(i) / nu), 1.0, 1.0))
	for j in range(nv - 1, -1, -1):
		rim.append(surf.call(-1.0, lerpf(-1.0, 1.0, float(j) / nv), 1.0))
	P.tube(cl, rim, 0.012, cloth.darkened(0.05), 5)
	# the ears at the top corners, and twine stitching across the top
	for sx: float in [-1.0, 1.0]:
		P.blob(cl, Vector3(sx * (hx + 0.03), 0.005, hz - 0.01), Vector3(0.05, 0.022, 0.04), cloth.darkened(0.04), 0.1, sx, Color(-1, 0, 0), 4)
	var stitch := []
	for i in 13:
		var u := lerpf(-0.95, 0.95, i / 12.0)
		var p: Vector3 = surf.call(u, 0.9, 1.0)
		stitch.append(p + Vector3(0, 0.004 + (0.003 if i % 2 == 0 else 0.0), 0))
	P.tube(cl, stitch, 0.0035, Color(0.62, 0.48, 0.3), 4)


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
		FlameFX.add(fl, Vector3(0, -0.004, 0), 0.062, 0.011, {"seed": 0.21 + c * 0.33})   # (the shared flame: flame_fx.gd)


# A baguette in a paper bag: kraft paper printed with the shop's name (sleeve.png), crumpled a little, open at one
# end where the loaf sticks out. E: the "Bread" slides out of its bag a little and back (prop_animator: "slide").
static func _baguette(k: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	k["sleeve"] = st
	var x0 := -0.58
	var x1 := 0.2
	var r := 0.078
	var nl := 14
	var na := 16
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var crumple := []
	for i in (nl + 1) * na:
		crumple.append(rng.randf_range(-1.0, 1.0))
	var pt := func(i: int, j: int) -> Vector3:
		var f := float(i) / nl
		var a := TAU * j / na
		var w := 1.0 + 0.04 * float(crumple[i * na + j % na]) * (0.4 + f)
		var rr := r * w * (0.55 + 0.45 * sqrt(minf(f * 6.0, 1.0)))   # (folded shut at the far end)
		return Vector3(lerpf(x0, x1, f), r * 0.86 + sin(a) * rr * 0.86, cos(a) * rr)
	for i in nl:
		for j in na:
			var a: Vector3 = pt.call(i, j)
			var b: Vector3 = pt.call(i + 1, j)
			var c: Vector3 = pt.call(i + 1, j + 1)
			var d: Vector3 = pt.call(i, j + 1)
			var uv := func(ii: int, jj: int) -> Vector2:
				return Vector2(float(ii) / nl * 0.98 + 0.01, 0.85 - float(jj) / na)
			var u0: Vector2 = uv.call(i, j)
			var u1: Vector2 = uv.call(i + 1, j)
			var u2: Vector2 = uv.call(i + 1, j + 1)
			var u3: Vector2 = uv.call(i, j + 1)
			var mid := Vector3((a.x + c.x) * 0.5, r * 0.86, 0)
			BG._uvt(st, a, b, c, u0, u1, u2, Color.WHITE, (a + c) * 0.5 - mid)
			BG._uvt(st, a, c, d, u0, u2, u3, Color.WHITE, (a + c) * 0.5 - mid)
	# the folded end, crimped shut
	var cl := _s(k, "food")
	var end := []
	for j in na + 1:
		end.append(pt.call(0, j % na))
	P.tube(cl, end, 0.006, _c(0.8, 0.66, 0.46, MATT), 5)
	# the loaf, its own part so it can slide
	var bread := _s(k, "Bread:food")
	k["@Bread:food"] = {"at": Transform3D(Basis(), Vector3(0.0, 0.0, 0.0))}
	BG.loaf(bread, Transform3D(Basis().scaled(Vector3(1.45, 1.6, 1.6)), Vector3(-0.04, 0.01, 0.0)), 2, 1.0, 2)


# A big country loaf on its bread board: a scored boule (the cuts opened on the crust), flour on top.
static func _loaf(k: Dictionary) -> void:
	var wood := _s(k, "wood")
	P.into(wood, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		P.slab(t, P.circle(0.33, 0.0, 0.0, 40), 0.0, 0.035, Color(0.7, 0.5, 0.3)))
	P.tube(wood, [Vector3(0.33, 0.018, 0), Vector3(0.42, 0.018, 0)], 0.016, Color(0.66, 0.46, 0.28), 8)
	BG.loaf(_s(k, "food"), Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3.ONE * 2.5), Vector3(0, 0.035, 0)), 1, 1.0, 0)


# A sheet pan of soft buns, egg-washed, a few seeds on each, fresh from the oven.
static func _buns(k: Dictionary) -> void:
	BG.sheet_pan(_s(k, "steel"), Vector3.ZERO, Vector2(0.7, 0.5), 0.0)
	var food := _s(k, "food")
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 4:
		for j in 3:
			var c := Vector3(-0.255 + i * 0.17, 0.004, -0.15 + j * 0.15)
			var bun := _c(0.78, 0.48, 0.2, CRUST)
			BG._egg(food, Transform3D.IDENTITY, c + Vector3(0, 0.05, 0), Vector3(0.072, 0.052, 0.066), bun.lightened(0.15), 5, 14, bun.darkened(0.08), 0.06, float(i * 3 + j), 0.75)
			for s in 7:
				var a := rng.randf() * TAU
				var rr := rng.randf() * 0.04
				var p := c + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
				var y := 0.05 + 0.052 * sqrt(maxf(0.0, 1.0 - pow(rr / 0.07, 2.0))) - 0.001
				BG._egg(food, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * rr + c.x, y + 0.004, sin(a) * rr + c.z)), Vector3.ZERO, Vector3(0.006, 0.0025, 0.0035), _c(0.97, 0.92, 0.8, MATT), 3, 5)


# A board of croissants, five of them, flaky and golden.
static func _croissants(k: Dictionary) -> void:
	var wood := _s(k, "wood")
	P.into(wood, Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		P.slab(t, P.round_rect(0.74, 0.48, 0.06, 4), 0.0, 0.03, Color(0.72, 0.52, 0.32)))
	var food := _s(k, "food")
	var spots := [[Vector3(-0.2, 0, -0.1), 0.2], [Vector3(0.05, 0, -0.12), -0.15], [Vector3(0.24, 0, -0.06), 0.4], [Vector3(-0.12, 0, 0.12), -0.3], [Vector3(0.14, 0, 0.12), 0.1]]
	for s: Array in spots:
		BG.croissant(food, Transform3D(Basis(Vector3.UP, float(s[1])).scaled(Vector3.ONE * 1.5), (s[0] as Vector3) + Vector3(0, 0.03, 0)))


# A tower of macarons on a china base: rings of every colour, a sugar rose on top.
static func _macarons(k: Dictionary) -> void:
	P.lathe(_s(k, "china"), [[0.0, 0.003, Color(0.95, 0.94, 0.92)], [0.2, 0.0], [0.245, 0.002], [0.262, 0.015], [0.252, 0.025], [0.0, 0.025]], Vector3.ZERO, 48)
	P.lathe(_s(k, "brass"), [[0.256, 0.003, BG.GOLD], [0.266, 0.012], [0.256, 0.0225]], Vector3.ZERO, 48)
	FW.macaron_tower(k)
	BG.rose(_s(k, "food"), Transform3D(Basis(), Vector3(0, 0.765, 0)), 0.05, BG._c(0.98, 0.78, 0.84, BG.ICING))


# A rolling pin (Ted, Dec 7: "We need a rolling pin prop!!"), oversized: a maple barrel on a steel axle, handles
# that turn on their own with a red band round each, lying on a sheet of dough rolled out on a floured patch.
# E: the "Pin" rolls across the dough and back, its barrel turning as it goes (prop_animator: "roll").
static func _rolling_pin(k: Dictionary) -> void:
	var r := 0.078
	var half := 0.33
	var food := _s(k, "food")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# the flour: a thin, ragged dusting where the dough was rolled, a few drifts of it on the dough too
	var flour := _c(0.93, 0.91, 0.86, MATT)
	P.into(food, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.62)), Vector3.ZERO), func(t: SurfaceTool) -> void:
		P.slab(t, P.circle(0.5, 0.07, 1.3, 40), 0.0, 0.002, flour))
	for i in 9:
		var a := rng.randf() * TAU
		var rr := 0.44 + rng.randf() * 0.1
		var at := Vector3(cos(a) * rr, 0.0, sin(a) * rr * 0.62)
		P.into(food, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, 1.0, 0.6)), at), func(t: SurfaceTool) -> void:
			P.slab(t, P.circle(0.025 + rng.randf() * 0.03, 0.15, rng.randf() * 6.0, 9), 0.0, 0.0015, flour))
	# the dough: a soft oval sheet, thicker at its rounded edge
	var dough := _c(0.9, 0.76, 0.52, ICING)
	P.into(food, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.66)), Vector3.ZERO), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.002, dough.darkened(0.06)], [0.39, 0.002], [0.395, 0.007, dough], [0.37, 0.014], [0.3, 0.016, dough.lightened(0.05)], [0.0, 0.016]], Vector3.ZERO, 28))
	for i in 7:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * 0.28
		var at := Vector3(cos(a) * rr, 0.016, sin(a) * rr * 0.66)
		P.into(food, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, 1.0, 0.55)), at), func(t: SurfaceTool) -> void:
			P.slab(t, P.circle(0.03 + rng.randf() * 0.04, 0.2, rng.randf() * 6.0, 10), 0.0, 0.001, flour))
	# the pin, its own parts so they can roll; built round its axle, lying across x
	var lie := Basis(Vector3.FORWARD, PI * 0.5)
	var on := Transform3D(Basis(), Vector3(0, 0.016 + r, 0))
	var maple := Color(0.86, 0.7, 0.48)
	var barrel := _s(k, "PinBarrel:wood")
	k["@PinBarrel:wood"] = {"at": on}
	P.into(barrel, Transform3D(lie, Vector3.ZERO), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -half, maple.darkened(0.12)], [r * 0.82, -half], [r * 0.97, -half + 0.012, maple.darkened(0.04)], [r, -half + 0.03, maple],
				[r, half - 0.03], [r * 0.97, half - 0.012, maple.darkened(0.04)], [r * 0.82, half, maple.darkened(0.12)], [0.0, half]], Vector3.ZERO, 22))
	var steel := _s(k, "PinAxle:steel")
	k["@PinAxle:steel"] = {"at": on}
	var wood := _s(k, "PinHandles:wood")
	k["@PinHandles:wood"] = {"at": on}
	var band := _s(k, "PinBands:enamel")
	k["@PinBands:enamel"] = {"at": on}
	for s: float in [-1.0, 1.0]:
		P.into(steel, Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI) * lie, Vector3(s * half, 0, 0)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, -0.002, Color(0.72, 0.73, 0.75)], [r * 0.34, -0.002], [r * 0.34, 0.012], [r * 0.14, 0.014], [r * 0.14, 0.03], [0.0, 0.03]], Vector3.ZERO, 12))
		var h0 := half + 0.03
		P.into(wood, Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI) * lie, Vector3(s * h0, 0, 0)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, 0.0, maple.darkened(0.08)], [r * 0.3, 0.0], [r * 0.36, 0.02, maple], [r * 0.44, 0.07], [r * 0.48, 0.15], [r * 0.46, 0.2],
					[r * 0.36, 0.215, maple.darkened(0.06)], [0.0, 0.22]], Vector3.ZERO, 14))
		P.into(band, Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI) * lie, Vector3(s * h0, 0, 0)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[r * 0.36, 0.019, Color(0.78, 0.12, 0.1)], [r * 0.385, 0.021], [r * 0.405, 0.05], [r * 0.38, 0.052], [r * 0.36, 0.019]], Vector3.ZERO, 14))
