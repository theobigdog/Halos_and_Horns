# A few extra props (Dec 3). Each one does something with E (prop_animator.gd):
#   honey_pot     a fat glazed honey pot with a honeycomb band, honey running down it, a dipper, a bow and a
#                 few flowers; on the lid sits the Queen, a round little bee in a gold crown. E: the lid lifts,
#                 the honey wells up, and the Queen takes a lap of honour round the pot ("royal").
#   server_rack   a rack of servers with blinking lights, its cables looped between the units, a beacon on top.
#                 E: a "packet storm" bursts out of it and swirls round it ("storm").
#   pteranodon_*  two pteranodons (pteranodons.gd draws them). E: a roar ("roar").
#   pokey_cactus  a saguaro in a terracotta pot with a smug, side-eyed little face and a flower on its crown.
#                 E: its right arm jabs forward and fires a spine out the front, with a "poke!" ("poke").
# Built like bakery_props.gd: buckets named "Part:material", one MeshInstance each, named Part + Material so the
# same on every copy; the animator finds moving parts by their names.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const Potting = preload("res://scripts/potting.gd")
const CP = preload("res://scripts/classic_props.gd")
const BP = preload("res://scripts/bakery_props.gd")
const Ptera = preload("res://scripts/pteranodons.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var B18: GDScript:   # (the server rack from behind: Dec 23)
	get:
		if B18 == null:
			B18 = load("res://scripts/finish2_b18.gd")
		return B18

const TYPES := {
	"honey_pot": {"shape": "cylinder", "radius": 0.4, "height": 1.04, "label": "Queen Bee's Honey Pot", "hp": 90, "speed": 6.0, "mass": 1.2},
	"server_rack": {"shape": "box", "size": Vector3(0.64, 2.0, 0.84), "label": "Drew's Relay", "hp": 160, "speed": 4.2, "mass": 3.2},
	"pteranodon_jessique": {"shape": "box", "size": Vector3(0.7, 1.17, 1.54), "label": "Jessique (pteranodon)", "hp": 120, "speed": 5.5, "mass": 1.6},
	"pteranodon_father_sky": {"shape": "box", "size": Vector3(0.96, 1.78, 2.06), "label": "Father Sky (pteranodon)", "hp": 170, "speed": 4.8, "mass": 2.6},
	"pokey_cactus": {"shape": "box", "size": Vector3(0.84, 1.56, 0.6), "label": "Pokey Cactus", "hp": 110, "speed": 5.4, "mass": 1.3},
}

static var _mats := {}
static var _cache := {}


static func has(type_name: String) -> bool:
	return TYPES.has(type_name)


static func make(type_name: String) -> Node3D:
	var root := Node3D.new()
	if not _cache.has(type_name):
		var k := {}
		match type_name:
			"honey_pot": _honey_pot(k)
			"server_rack": _rack(k)
			"pteranodon_jessique": Ptera.build(k, false)
			"pteranodon_father_sky": Ptera.build(k, true)
			"pokey_cactus": _cactus(k)
		var out := []
		var names: Array = k.keys()
		names.sort()
		for n: String in names:
			if n.begins_with("@"):
				continue
			var place: Transform3D = (k.get("@" + n, {}) as Dictionary).get("at", Transform3D.IDENTITY)
			out.append([n, B18.end(k[n]), place])
		_cache[type_name] = out
	for e: Array in _cache[type_name]:
		var n: String = e[0]
		var mi := MeshInstance3D.new()
		mi.name = n.get_slice(":", 0) + n.get_slice(":", 1).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = material(n.get_slice(":", 1))
		mi.transform = e[2]
		if B18.owns(n.get_slice(":", 1)):
			B18.dress(mi)
		root.add_child(mi)
	return root


static func _s(k: Dictionary, n: String, at := Transform3D.IDENTITY) -> SurfaceTool:
	if not k.has(n):
		k[n] = P.begin()
		if at != Transform3D.IDENTITY:
			k["@" + n] = {"at": at}
	return k[n]


static func material(n: String) -> Material:
	if B18.owns(n):
		return B18.material(n)
	if _mats.has(n):
		return _mats[n]
	var m: Material
	match n:
		"glaze": m = CP._vmat("glossy", 0.16)
		"fuzz":
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(FUZZ)
			var sm := ShaderMaterial.new()
			sm.shader = sh
			m = sm
		"wing":
			var w := StandardMaterial3D.new()
			w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			w.vertex_color_use_as_albedo = true
			w.albedo_color = Color(1, 1, 1, 0.4)
			w.roughness = 0.1
			w.rim_enabled = true
			w.rim = 0.6
			w.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = w
		"gold": m = CP._vmat("metal", 0.25, 0.5)
		"satin": m = CP._vmat("glossy", 0.3)
		"rack": m = CP._vmat("metal", 0.45, 0.35)
		"plastic": m = CP._vmat("glossy", 0.35)
		"led", "beacon":
			var sh2: Shader = load("res://scripts/shader_ahead.gd").of(LED)
			var sm2 := ShaderMaterial.new()
			sm2.shader = sh2
			sm2.set_shader_parameter("beacon", n == "beacon")
			m = sm2
		"cactus": m = CP._vmat("glossy", 0.5)
		"spine": m = CP._vmat("glossy", 0.35)
		"clay": m = CP._vmat("plaster", 0.9)
		"pot", "soil": m = Potting.material("clay" if n == "pot" else "soil")
		"skin", "crest", "eye", "beak", "membrane", "mane":
			m = Ptera.material(n)
		_: m = BP.material(n)   # (food, china, steel, wood, cloth...)
	_mats[n] = m
	return m


# The bee's fuzz: soft, light caught on the rim, a fine nap.
const FUZZ := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
float h(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	float nap = h(floor(lp * 900.0));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	c *= 0.82 + 0.3 * nap;
	c += c * rim * 0.8;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
"""

# Little lights: each its own blink by its vertex colour's alpha (a seed); `storm` makes them all go frantic.
# The beacon breathes instead of blinking.
const LED := """
shader_type spatial;
render_mode unshaded;
uniform float storm = 0.0;
uniform bool beacon = false;
float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
void fragment() {
	float seed = COLOR.a * 97.0;
	float rate = mix(0.4, 3.5, h(seed)) * (1.0 + storm * 9.0);
	float duty = mix(0.25, 0.85, h(seed + 3.1));
	float on = step(fract(TIME * rate + h(seed + 7.7)), duty);
	if (h(seed + 1.3) < 0.3 && storm < 0.5) { on = 1.0; }   // (some just stay lit)
	if (beacon) { on = 0.55 + 0.45 * sin(TIME * (2.0 + storm * 10.0)); }
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = c * mix(0.12, 1.0, on) * (1.0 + storm * 0.6);
}
"""


# ---------------------------------------------------------------- the Queen's honey pot

const HONEY := Color(0.96, 0.62, 0.08)
const GLAZE := Color(0.83, 0.5, 0.14)
const LID_Y := 0.62


static func _pot_r(y: float) -> float:   # (the pot's radius at a height: the profile below, smoothly)
	var prof := [[0.0, 0.2], [0.03, 0.24], [0.18, 0.31], [0.3, 0.33], [0.44, 0.31], [0.54, 0.25], [0.58, 0.2], [0.62, 0.2]]
	for i in prof.size() - 1:
		if y <= prof[i + 1][0]:
			var f: float = (y - prof[i][0]) / (prof[i + 1][0] - prof[i][0])
			return lerpf(prof[i][1], prof[i + 1][1], smoothstep(0.0, 1.0, f))
	return 0.2


static func _honey_pot(k: Dictionary) -> void:
	var glaze := _s(k, "Pot:glaze")
	var foot := Color(0.74, 0.5, 0.34)
	P.lathe(glaze, [[0.0, 0.0, foot], [0.2, 0.0], [0.24, 0.03, GLAZE], [0.31, 0.18], [0.33, 0.3], [0.31, 0.44], [0.25, 0.54], [0.2, 0.58, GLAZE.lightened(0.1)],
			[0.2, 0.615], [0.225, 0.625], [0.215, 0.64], [0.185, 0.635], [0.18, 0.6, GLAZE.darkened(0.4)], [0.0, 0.58]], Vector3.ZERO, 40)
	# a band of honeycomb round the belly: two rows of raised wax hexagons
	var wax := Color(0.98, 0.76, 0.22)
	var hexes := []
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		hexes.append(Vector2(cos(a), sin(a)) * 0.034)
	for row in 2:
		var y := 0.25 + row * 0.058
		var n := 22
		for i in n:
			var a := TAU * (i + 0.5 * row) / n
			var out := Vector3(cos(a), 0, sin(a))
			var tang := Vector3(-sin(a), 0, cos(a))
			var r := _pot_r(y)
			P.into(glaze, Transform3D(Basis(tang, out, Vector3.UP), out * (r - 0.006) + Vector3(0, y, 0)), func(t: SurfaceTool) -> void:
				P.slab(t, hexes, 0.0, 0.014, wax, Vector3.ZERO, wax.darkened(0.2)))
	# honey running down from the rim, each run ending in a bead
	var food := _s(k, "Pot:food")
	var gh := Color(HONEY.r, HONEY.g, HONEY.b, BP.GLOSS)
	for d: Array in [[0.3, 0.16], [1.3, 0.26], [2.2, 0.1], [3.4, 0.33], [4.5, 0.2], [5.5, 0.14]]:
		var a: float = d[0]
		var out := Vector3(cos(a), 0, sin(a))
		var pts := []
		for s in 7:
			var y := 0.63 - float(d[1]) * s / 6.0
			pts.append(out * (_pot_r(y) + 0.008 + 0.004 * s / 6.0) + Vector3(0, y, 0))
		P.tube(food, pts, 0.014, gh, 6)
		P.blob(food, pts[6] - Vector3(0, 0.022, 0) + out * 0.004, Vector3(0.02, 0.024, 0.02), gh, 0.0, 0.0, Color(-1, 0, 0), 5)
	# a pool of honey at the foot where the dipper leans
	P.lathe(food, [[0.0, 0.0, gh], [0.16, 0.0], [0.17, 0.006], [0.14, 0.012], [0.0, 0.014]], Vector3(0.3, 0.0, 0.26), 18, Vector2(1.0, 0.7))
	# the dipper, leaning on the pot, honey on its head
	var wood := _s(k, "Pot:wood")
	# (steep, resting on the belly just outside the honeycomb band: any shallower and it would pass through the pot)
	var da := atan2(0.26, 0.3)
	var head := Vector3(cos(da) * 0.389, 0.06, sin(da) * 0.389)
	var dir := Vector3(-0.12 * cos(da), 1.0, -0.12 * sin(da)).normalized()
	var dx := dir.cross(Vector3.BACK).normalized()
	var db := Basis(dx, dir, dx.cross(dir))
	P.into(wood, Transform3D(db, head), func(t: SurfaceTool) -> void:
		var prof := [[0.0, -0.06, Color(0.86, 0.66, 0.4)]]
		for g in 5:   # the grooved head
			var y := -0.05 + g * 0.022
			prof.append([0.04, y])
			prof.append([0.05, y + 0.011])
		prof.append([0.04, 0.062])
		prof.append([0.014, 0.08])
		prof.append([0.013, 0.66])
		prof.append([0.018, 0.68])
		prof.append([0.0, 0.7])
		P.lathe(t, prof, Vector3.ZERO, 12))
	P.into(food, Transform3D(db, head), func(t: SurfaceTool) -> void:
		P.blob(t, Vector3(0, -0.07, 0), Vector3(0.056, 0.07, 0.056), gh, 0.08, 1.0, Color(-1, 0, 0), 6))
	# the ribbon round the neck, and its bow
	var satin := _s(k, "Pot:satin")
	var rib := Color(0.92, 0.32, 0.45)
	# (its top edge tucked into the neck: it stood 3 mm off it, open, seen into from above: Dec 15 sweep)
	P.lathe(satin, [[0.202, 0.545, rib], [0.212, 0.548], [0.214, 0.584], [0.203, 0.588], [0.197, 0.59]], Vector3.ZERO, 32)
	var bow := Vector3(0.0, 0.566, 0.232)
	for sx: float in [-1.0, 1.0]:
		P.into(satin, Transform3D(Basis(Vector3.BACK, sx * 0.5), bow + Vector3(sx * 0.05, 0.01, 0.0)), func(t: SurfaceTool) -> void:
			P.blob(t, Vector3(0, -0.025, 0), Vector3(0.05, 0.03, 0.018), rib, 0.1, sx, Color(-1, 0, 0), 5))
		P.tube(satin, [bow, bow + Vector3(sx * 0.03, -0.08, 0.02), bow + Vector3(sx * 0.05, -0.16, 0.01)], 0.012, rib.darkened(0.08), 5)
	P.blob(satin, bow - Vector3(0, 0.02, -0.004), Vector3(0.02, 0.02, 0.016), rib.darkened(0.1), 0.0, 0.0, Color(-1, 0, 0), 5)
	# a little bunch of daisies and a tulip at the foot
	var flow := _s(k, "Pot:satin")
	for f: Array in [[Vector3(-0.3, 0, 0.24), 0], [Vector3(-0.38, 0, 0.1), 0], [Vector3(-0.22, 0, 0.34), 1], [Vector3(-0.42, 0, -0.06), 0]]:
		var at: Vector3 = f[0]
		var tall := 0.22 if f[1] == 0 else 0.3
		var top := at + Vector3(0.02, tall, 0.01)
		P.tube(flow, [at, at + Vector3(0.0, tall * 0.5, 0.0), top], 0.007, Color(0.32, 0.55, 0.2), 5)
		if f[1] == 0:
			for i in 10:
				var a := TAU * i / 10.0
				var o := Vector3(cos(a), 0.12, sin(a)).normalized()
				P.into(flow, Transform3D(Basis(), top + o * 0.03), func(t: SurfaceTool) -> void:
					P.blob(t, Vector3(0, -0.006, 0), Vector3(0.026 * absf(o.x) + 0.01, 0.006, 0.026 * absf(o.z) + 0.01), Color(0.98, 0.98, 0.96), 0.0, 0.0, Color(-1, 0, 0), 3))
			P.blob(flow, top - Vector3(0, 0.01, 0), Vector3(0.016, 0.012, 0.016), Color(0.98, 0.78, 0.16), 0.0, 0.0, Color(-1, 0, 0), 4)
		else:
			P.lathe(flow, [[0.0, 0.0, Color(0.95, 0.35, 0.5)], [0.03, 0.01], [0.038, 0.04], [0.032, 0.07], [0.026, 0.08], [0.024, 0.07, Color(0.95, 0.35, 0.5).darkened(0.25)], [0.0, 0.05]], top, 10)   # (its cup has an inside now: Dec 15)
			P.into(flow, Transform3D(Basis(Vector3.BACK, 0.3), at + Vector3(0, 0.05, 0)), func(t: SurfaceTool) -> void:
				P.blob(t, Vector3.ZERO, Vector3(0.02, 0.1, 0.008), Color(0.3, 0.55, 0.22), 0.0, 0.0, Color(-1, 0, 0), 4))
	# the lid, its own node (it lifts), with honey welling under it ("Well", scaled up by the animator)
	var lid_at := Transform3D(Basis(), Vector3(0, LID_Y, 0))
	var lid := _s(k, "Lid:glaze", lid_at)
	P.lathe(lid, [[0.0, 0.0, GLAZE.darkened(0.3)], [0.19, 0.0], [0.23, 0.01, GLAZE], [0.235, 0.025], [0.2, 0.05], [0.12, 0.085], [0.05, 0.095],
			[0.045, 0.115, GLAZE.lightened(0.12)], [0.06, 0.13], [0.055, 0.15], [0.0, 0.155]], Vector3.ZERO, 32)
	var well := _s(k, "Well:food", Transform3D(Basis(), Vector3(0, 0.59, 0)))
	P.lathe(well, [[0.0, 0.0, gh], [0.18, 0.0], [0.18, 0.02], [0.12, 0.035], [0.0, 0.04]], Vector3.ZERO, 24)
	_queen(k, Transform3D(Basis(), Vector3(0, LID_Y + 0.155, 0)))


# The Queen: a plump bee, round and fuzzy, big shiny eyes, a smile, little wings, and a gold crown with three gems.
# Her parts are "Queen*" (the animator flies them together) and "QueenWing*" (which flutter). Faces +z.
static func _queen(k: Dictionary, at: Transform3D) -> void:
	var fuzz := _s(k, "Queen:fuzz", at)
	var yellow := Color(0.99, 0.78, 0.12)
	var black := Color(0.1, 0.08, 0.07)
	# the abdomen: a striped egg behind, raised a little
	var prof := []
	var n := 10
	for i in n + 1:
		var t := PI * i / n
		var col := yellow if int(i / 2) % 2 == 0 else black
		prof.append([sin(t) * 0.085, 0.09 - cos(t) * 0.09, col])
	P.into(fuzz, Transform3D(Basis(Vector3.RIGHT, -1.25), Vector3(0, 0.07, -0.06)), func(t: SurfaceTool) -> void: P.lathe(t, prof, Vector3.ZERO, 14))
	# the thorax and the head
	P.blob(fuzz, Vector3(0, 0.035, 0.03), Vector3(0.07, 0.065, 0.07), yellow.darkened(0.05), 0.15, 2.0, Color(-1, 0, 0), 6)
	P.blob(fuzz, Vector3(0, 0.08, 0.1), Vector3(0.062, 0.058, 0.058), black, 0.05, 1.0, Color(-1, 0, 0), 6)
	P.blob(fuzz, Vector3(0, 0.054, -0.047), Vector3(0.02, 0.02, 0.03), black, 0.0, 0.0, Color(-1, 0, 0), 5)   # (the waist)
	var gloss := _s(k, "Queen:satin", at)
	for sx: float in [-1.0, 1.0]:
		P.blob(gloss, Vector3(sx * 0.03, 0.125, 0.145), Vector3(0.022, 0.028, 0.014), Color(0.06, 0.05, 0.08), 0.0, 0.0, Color(-1, 0, 0), 5)
		P.blob(gloss, Vector3(sx * 0.03 - 0.006, 0.152, 0.157), Vector3(0.006, 0.006, 0.004), Color(1, 1, 1), 0.0, 0.0, Color(-1, 0, 0), 3)
		P.blob(gloss, Vector3(sx * 0.048, 0.1, 0.15), Vector3(0.012, 0.007, 0.004), Color(0.98, 0.55, 0.6), 0.0, 0.0, Color(-1, 0, 0), 3)   # (cheeks)
		# antennae, a ball at each tip
		var base := Vector3(sx * 0.022, 0.16, 0.12)
		var tip := Vector3(sx * 0.06, 0.24, 0.17)
		P.tube(gloss, [base, base + Vector3(sx * 0.01, 0.05, 0.03), tip], 0.004, black, 4)
		P.blob(gloss, tip - Vector3(0, 0.01, 0), Vector3(0.011, 0.011, 0.011), black, 0.0, 0.0, Color(-1, 0, 0), 4)
		# legs, three a side: out of the thorax, standing on the lid's knob
		for l in 3:
			var z := 0.06 - l * 0.035
			P.tube(gloss, [Vector3(sx * 0.035, 0.065, z), Vector3(sx * 0.066, 0.042, z * 0.9), Vector3(sx * 0.042, -0.005, z * 0.8 - 0.02)], 0.006, black, 4)
	var smile := []
	for s in 7:
		var a := lerpf(-0.9, 0.9, s / 6.0)
		smile.append(Vector3(sin(a) * 0.022, 0.09 - cos(a) * 0.01, 0.152))
	P.tube(gloss, smile, 0.0035, Color(0.95, 0.45, 0.5), 4)
	# wings: two pairs, a fine vein round each
	var wing := _s(k, "QueenWing:wing", at)
	for sx: float in [-1.0, 1.0]:
		for pair in 2:
			var root := Vector3(sx * 0.03, 0.1, 0.03 - pair * 0.03)
			var span := 0.13 - pair * 0.04
			var pts := []
			for s in 14:
				var a := TAU * s / 14.0
				pts.append(Vector2(cos(a) * span * 0.5 + span * 0.5, sin(a) * span * 0.3))
			var wb := Basis(Vector3.UP, sx * (0.25 + pair * 0.5)) * Basis(Vector3.BACK, sx * 0.55)
			if sx < 0.0:
				wb = wb * Basis(Vector3.UP, PI)
			for s in 14:
				var p0: Vector2 = pts[s]
				var p1: Vector2 = pts[(s + 1) % 14]
				CP._tri(wing, root, root + wb * Vector3(p0.x, 0, p0.y), root + wb * Vector3(p1.x, 0, p1.y), Color(0.9, 0.96, 1.0, 0.45), wb * Vector3.UP)
	# the crown
	var gold := _s(k, "Queen:gold", at)
	var cr := Vector3(0, 0.13, 0.095)
	var tilt := Basis(Vector3.BACK, 0.18) * Basis(Vector3.RIGHT, -0.2)
	P.into(gold, Transform3D(tilt, cr), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.036, 0.0, Color(0.98, 0.78, 0.25)], [0.04, 0.004], [0.04, 0.02], [0.036, 0.024], [0.034, 0.02], [0.034, 0.004]], Vector3.ZERO, 16)
		for i in 5:
			var a := TAU * i / 5.0
			var o := Vector3(cos(a), 0, sin(a))
			CP._tri(t, o * 0.038 + Vector3(0, 0.02, 0) + Vector3(-o.z, 0, o.x) * 0.014, o * 0.038 + Vector3(0, 0.02, 0) - Vector3(-o.z, 0, o.x) * 0.014,
					o * 0.036 + Vector3(0, 0.052, 0), Color(0.98, 0.78, 0.25), o)
			CP._tri(t, o * 0.034 + Vector3(0, 0.02, 0) - Vector3(-o.z, 0, o.x) * 0.014, o * 0.034 + Vector3(0, 0.02, 0) + Vector3(-o.z, 0, o.x) * 0.014,
					o * 0.034 + Vector3(0, 0.052, 0), Color(0.9, 0.68, 0.2), -o)
			P.blob(t, o * 0.036 + Vector3(0, 0.054, 0), Vector3(0.006, 0.006, 0.006), Color(0.98, 0.82, 0.3), 0.0, 0.0, Color(-1, 0, 0), 3))
	var gems := _s(k, "Queen:satin", at)
	for g: Array in [[0.0, Color(0.85, 0.1, 0.2)], [-1.2, Color(0.2, 0.4, 0.95)], [1.2, Color(0.2, 0.75, 0.4)]]:
		var o := tilt * Vector3(sin(float(g[0]) * 0.5), 0, cos(float(g[0]) * 0.5)) * 0.041
		P.blob(gems, cr + o + tilt * Vector3(0, 0.006, 0), Vector3(0.007, 0.007, 0.005), g[1], 0.0, 0.0, Color(-1, 0, 0), 4)


# ---------------------------------------------------------------- Drew's Relay

const RACK := Vector3(0.62, 1.94, 0.8)


static func _rack(k: Dictionary) -> void:
	var body := _s(k, "RackFrame:g_shell")
	var frame := Color(0.1, 0.1, 0.11)
	var hw := RACK.x * 0.5
	var hd := RACK.z * 0.5
	# the cabinet: posts, top and bottom, side panels, little feet
	P.sb(body, Vector3(0, RACK.y - 0.03, 0), Vector3(RACK.x, 0.06, RACK.z), 0.01, frame)
	P.sb(body, Vector3(0, 0.08, 0), Vector3(RACK.x, 0.06, RACK.z), 0.01, frame)
	for sx: float in [-1.0, 1.0]:
		P.sb(body, Vector3(sx * (hw - 0.012), RACK.y * 0.5 + 0.04, 0), Vector3(0.024, RACK.y - 0.08, RACK.z - 0.02), 0.006, Color(0.14, 0.14, 0.15))
		for sz: float in [-1.0, 1.0]:
			P.sb(body, Vector3(sx * (hw - 0.03), RACK.y * 0.5, sz * (hd - 0.02)), Vector3(0.05, RACK.y, 0.04), 0.006, frame)
			P.lathe(body, [[0.0, 0.0, Color(0.2, 0.2, 0.2)], [0.025, 0.0], [0.03, 0.05], [0.0, 0.05]], Vector3(sx * (hw - 0.06), 0.0, sz * (hd - 0.06)), 8)
	# the units, top to bottom: [height, kind] (1 = a server with drive bays, 2 = a switch with ports and cables,
	# 3 = a storage shelf, 4 = the power unit)
	var units := [[0.09, 2], [0.09, 2], [0.18, 1], [0.13, 1], [0.13, 1], [0.27, 3], [0.18, 1], [0.13, 4], [0.09, 2]]
	var y := RACK.y - 0.08
	var plas := _s(k, "RackFront:g_shell")
	var led := _s(k, "Lights:led")
	var seed := 0
	var ports_y := []
	for u: Array in units:
		var h: float = u[0]
		y -= h + 0.012
		var c := Vector3(0, y + h * 0.5, hd - 0.03)
		var kind: int = u[1]
		var face := Color(0.2, 0.21, 0.23) if kind != 4 else Color(0.12, 0.12, 0.13)
		P.sb(body, c - Vector3(0, 0, 0.18), Vector3(RACK.x - 0.08, h, 0.4), 0.006, Color(0.16, 0.16, 0.17), Basis(), 1)
		P.sb(plas, c, Vector3(RACK.x - 0.06, h - 0.006, 0.03), 0.008, face)
		match kind:
			1:   # drive bays, a light on each, a status bar
				var bays := 6
				for i in bays:
					var bx := -0.2 + i * 0.065
					P.sb(plas, c + Vector3(bx, 0, 0.018), Vector3(0.055, h - 0.03, 0.01), 0.003, Color(0.32, 0.33, 0.36), Basis(), 1)
					_led(led, c + Vector3(bx + 0.018, h * 0.5 - 0.03, 0.026), [Color(0.3, 1.0, 0.45), Color(0.3, 0.75, 1.0)][i % 2], seed)
					seed += 1
				P.sb(plas, c + Vector3(0.245, 0, 0.018), Vector3(0.06, h - 0.03, 0.01), 0.003, Color(0.08, 0.08, 0.09), Basis(), 1)
				for i in 3:
					_led(led, c + Vector3(0.245, h * 0.3 - i * 0.03, 0.026), [Color(0.3, 1.0, 0.45), Color(1.0, 0.7, 0.2), Color(0.3, 0.75, 1.0)][i], seed)
					seed += 1
			2:   # a switch: two rows of ports, a light by each, cables out of some of them
				for r in 2:
					for i in 12:
						var px := -0.24 + i * 0.04
						var pc := c + Vector3(px, (r - 0.5) * 0.034, 0.018)
						P.sb(plas, pc, Vector3(0.026, 0.018, 0.008), 0.002, Color(0.05, 0.05, 0.06), Basis(), 1)
						_led(led, pc + Vector3(0.014, 0.012, 0.006), Color(0.3, 1.0, 0.45) if (i + r) % 3 else Color(1.0, 0.7, 0.2), seed)
						seed += 1
				ports_y.append(c)
			3:   # storage: rows of slim drives
				for r in 2:
					for i in 10:
						var dc := c + Vector3(-0.24 + i * 0.053, (r - 0.5) * 0.12, 0.018)
						P.sb(plas, dc, Vector3(0.046, 0.1, 0.012), 0.003, Color(0.28, 0.29, 0.31), Basis(), 1)
						_led(led, dc + Vector3(0, -0.04, 0.008), Color(0.3, 0.75, 1.0), seed)
						seed += 1
			4:   # the power unit: a big switch lit red, a meter, the name on a brass plate
				P.sb(plas, c + Vector3(-0.22, 0, 0.02), Vector3(0.05, 0.07, 0.016), 0.006, Color(0.75, 0.12, 0.1))
				_led(led, c + Vector3(-0.22, 0.02, 0.03), Color(1.0, 0.25, 0.2), 999)
				for i in 8:
					_led(led, c + Vector3(-0.14 + i * 0.018, 0.0, 0.022), Color(0.3, 1.0, 0.45) if i < 6 else Color(1.0, 0.7, 0.2), seed)
					seed += 1
				var brass := _s(k, "Rack:gold")
				P.sb(brass, c + Vector3(0.1, 0, 0.018), Vector3(0.3, 0.07, 0.006), 0.006, Color(0.85, 0.66, 0.3))
				var TF = load("res://scripts/town_fronts.gd")
				var ink := P.begin()
				TF._text_flat(ink, "DREW'S RELAY", c + Vector3(0.1, -0.012, 0.0225), 0.026, 0.27, Color(0.14, 0.1, 0.06), 0.3)
				var arr := ink.commit_to_arrays()
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
				P.grp(plas)
				for i in vs.size():
					plas.set_color(cs[i])
					plas.add_vertex(vs[i])
				P.grp0(plas)
	# patch cables: looping from the switches down the front to the servers, in bright colours
	var cab := _s(k, "RackFront:g_shell")
	var cols := [Color(0.95, 0.25, 0.3), Color(0.25, 0.55, 0.95), Color(0.98, 0.8, 0.2), Color(0.35, 0.85, 0.45), Color(0.8, 0.4, 0.9)]
	for i in 7:
		var c0: Vector3 = ports_y[i % ports_y.size()]
		var x0 := -0.24 + (i * 3 % 12) * 0.04
		var start := c0 + Vector3(x0, 0, 0.03)
		var end := Vector3(0.27 - i * 0.02, 0.4 + i * 0.12, hd + 0.0)
		var sag := Vector3((x0 + end.x) * 0.5 + 0.02 * (i % 3 - 1), minf(start.y, end.y) - 0.15 - i * 0.02, hd + 0.08)
		# (the sag a U 6 cm wide and every corner rounded: through a sharp V and the hairpin into the port the tube's
		# rings twisted and its faces turned inside out: Dec 15 sweep)
		var wide := Vector3(0.03 if end.x >= x0 else -0.03, 0.0, 0.0)
		P.tube(cab, P.soften([start, start + Vector3(0, -0.02, 0.05), sag - wide, sag + wide, end + Vector3(0, 0.03, 0.06), end + Vector3(0, 0.0, 0.03)], 0.1, 5), 0.006,
				cols[i % cols.size()], 5)
	load("res://scripts/finish2_b18_gear.gd").rack_back(k, RACK, units)   # (what you see from behind and at the sides: Dec 23)
	# the beacon on top: a little dome on a stub, and a stub antenna
	var beacon := _s(k, "Beacon:beacon")
	P.lathe(body, [[0.0, 0.0, Color(0.15, 0.15, 0.16)], [0.05, 0.0], [0.05, 0.03], [0.0, 0.035]], Vector3(-0.18, RACK.y, -0.2), 12)
	P.lathe(beacon, [[0.045, 0.0, Color(0.2, 0.75, 1.0, 0.5)], [0.044, 0.03], [0.03, 0.06], [0.0, 0.068]], Vector3(-0.18, RACK.y + 0.03, -0.2), 14)
	P.tube(body, [Vector3(0.2, RACK.y, -0.25), Vector3(0.2, RACK.y + 0.24, -0.25)], 0.006, Color(0.2, 0.2, 0.21), 5)
	P.blob(body, Vector3(0.2, RACK.y + 0.24, -0.25), Vector3(0.012, 0.012, 0.012), Color(0.85, 0.15, 0.15), 0.0, 0.0, Color(-1, 0, 0), 4)


static func _led(st: SurfaceTool, at: Vector3, col: Color, seed: int) -> void:
	var c := Color(col.r, col.g, col.b, fmod(float(seed) * 0.0731, 1.0))
	CP._quad(st, at + Vector3(-0.005, -0.004, 0), at + Vector3(0.005, -0.004, 0), at + Vector3(0.005, 0.004, 0), at + Vector3(-0.005, 0.004, 0), c, Vector3.BACK)


# ---------------------------------------------------------------- the Pokey Cactus

const CACTUS := Color(0.25, 0.44, 0.2)
const SPINE := Color(0.93, 0.88, 0.7)
const POKE_PIVOT := Vector3(0.12, 0.74, 0.0)   # where the jabbing arm leaves the stem


static func _cactus(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()   # (its own: the global one shifts seeded test layouts)
	rng.seed = 5150
	# the pot: thrown terracotta with a foot and a rolled rim, crumbly soil inside, a few pebbles (potting.gd, Dec 20)
	var pot := _s(k, "Body:pot")
	var tc := Color(0.76, 0.42, 0.27, 0.7)
	var rim := Color(0.79, 0.45, 0.3, 1.0)
	P.lathe(pot, [[0.0, 0.0, Color(0.55, 0.3, 0.2, 0.0)], [0.19, 0.0], [0.202, 0.008, tc], [0.206, 0.02], [0.203, 0.03], [0.208, 0.05], [0.225, 0.12], [0.245, 0.24],
			[0.257, 0.325], [0.259, 0.338], [0.268, 0.344, rim], [0.287, 0.35], [0.294, 0.36], [0.297, 0.385], [0.295, 0.405], [0.288, 0.416], [0.278, 0.42], [0.266, 0.417],
			[0.258, 0.405, Color(0.58, 0.32, 0.21, 0.5)], [0.255, 0.35], [0.0, 0.35]], Vector3.ZERO, 40)
	Potting.soil(_s(k, "Body:soil"), Vector3(0, 0.378, 0), 0.257, 0.012, Potting.SOIL, 9, 40, [[Vector2.ZERO, 0.142]])
	for i in 28:   # (the draws the old pebbles took: without them every spine would stand elsewhere)
		rng.randf()
	# the stem, a little fatter at the shoulder, domed on top
	var body := _s(k, "Body:cactus")
	var spines := _s(k, "Body:spine")
	var stem := []
	var radii := []
	for i in 21:
		var y := 0.34 + 1.02 * i / 20.0
		stem.append(Vector3(0.012 * sin(y * 2.6), y, 0.0))
		radii.append(0.142 + 0.012 * sin(PI * clampf((y - 0.34) / 0.9, 0.0, 1.0)))
	_ribbed(body, spines, stem, radii, 12, true, rng, 0.0)
	# the left arm: out from the stem, round the elbow and up
	var arm_l := _elbow(Vector3(-0.02, 0.9, 0.0), -1.0, 0.25, 0.3)
	_ribbed(body, spines, arm_l, _taper(arm_l.size(), 0.088, 0.08), 8, true, rng, 0.0)
	# the right arm: the one that pokes, built round its own pivot so the animator can swing it
	var poke_at := Transform3D(Basis(), POKE_PIVOT)
	var poke := _s(k, "Poke:cactus", poke_at)
	var poke_sp := _s(k, "Poke:spine", poke_at)
	var arm_r := []
	for p: Vector3 in _elbow(Vector3(0.0, 0.74, 0.0), 1.0, 0.22, 0.34):
		arm_r.append(p - POKE_PIVOT)
	_ribbed(poke, poke_sp, arm_r, _taper(arm_r.size(), 0.082, 0.075), 8, true, rng, 0.0)
	# the dart: a long spine standing on the poking arm's tip (the animator fires it)
	var tip: Vector3 = arm_r[arm_r.size() - 1] + POKE_PIVOT + Vector3(0, 0.075, 0)
	var dart := _s(k, "Dart:spine", Transform3D(Basis(), tip))
	_spike(dart, Vector3.ZERO, Vector3.UP, 0.17, 0.011, SPINE.lightened(0.05))
	# the face, on the front of the stem
	_cactus_face(k)
	# a saguaro flower on the crown: waxy white petals round a yellow heart
	var bloom := _s(k, "Body:clay")
	var crown := Vector3(stem[stem.size() - 1].x, 1.36 + 0.13, 0.0)
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(cos(a), 0.0, sin(a))
		P.into(bloom, Transform3D(Basis(out.cross(Vector3.UP), 0.5) , crown + out * 0.04), func(t: SurfaceTool) -> void:
			P.blob(t, Vector3.ZERO, Vector3(0.034, 0.012, 0.022), Color(0.98, 0.96, 0.9), 0.0, 0.0, Color(0.9, 0.88, 0.8), 5))
	P.blob(bloom, crown + Vector3(0, 0.004, 0), Vector3(0.022, 0.016, 0.022), Color(0.95, 0.78, 0.2), 0.3, 1.0, Color(0.98, 0.86, 0.3), 5)


# An arm's path: from `root` out sideways (side -1 left, +1 right) `reach`, round an elbow and up `rise`.
static func _elbow(root: Vector3, side: float, reach: float, rise: float) -> Array:
	var pts := []
	var r := 0.09
	for i in 5:   # (out, gently climbing)
		var f := float(i) / 4.0
		pts.append(root + Vector3(side * (reach - r) * f, 0.03 * f, 0.0))
	var c := root + Vector3(side * (reach - r), 0.03 + r, 0.0)
	for i in range(1, 6):   # (round the elbow)
		var a := PI * 0.5 * float(i) / 5.0
		pts.append(c + Vector3(side * sin(a) * r, -cos(a) * r, 0.0))
	var top: Vector3 = pts[pts.size() - 1]
	for i in range(1, 6):   # (and up)
		pts.append(top + Vector3(0, rise * float(i) / 5.0, 0))
	return pts


static func _taper(n: int, r0: float, r1: float) -> Array:
	var out := []
	for i in n:
		out.append(lerpf(r0, r1, float(i) / maxf(n - 1, 1)))
	return out


# A ribbed stem along `pts` (radius per point), `ribs` ribs, a domed end, spines in pairs on every rib's crest.
# Colours go per vertex (darker in the grooves, fresher near the top), so it shades as one smooth piece.
static func _ribbed(st: SurfaceTool, sp: SurfaceTool, pts: Array, radii: Array, ribs: int, dome: bool, rng: RandomNumberGenerator, _phase: float) -> void:
	var path := pts.duplicate()
	var rad := radii.duplicate()
	if dome:
		var last: Vector3 = path[path.size() - 1]
		var dir: Vector3 = (last - (path[path.size() - 2] as Vector3)).normalized()
		var r: float = rad[rad.size() - 1]
		for i in range(1, 6):
			var phi := PI * 0.5 * float(i) / 6.0
			path.append(last + dir * r * sin(phi) * 0.9)
			rad.append(r * cos(phi))
	var sides := ribs * 3
	var n := path.size()
	var tan := []
	for i in n:
		var a: Vector3 = path[maxi(i - 1, 0)]
		var b: Vector3 = path[mini(i + 1, n - 1)]
		tan.append((b - a).normalized())
	var nrm: Vector3 = (tan[0] as Vector3).cross(Vector3.BACK).normalized()
	if nrm.length() < 0.5:
		nrm = Vector3.RIGHT
	var rings := []
	var cols := []
	var y_top: float = (path[n - 1] as Vector3).y
	for i in n:
		var t: Vector3 = tan[i]
		if i > 0:
			var tp: Vector3 = tan[i - 1]
			var ax := tp.cross(t)
			if ax.length() > 0.00001:
				nrm = nrm.rotated(ax.normalized(), tp.angle_to(t))
		nrm = (nrm - t * nrm.dot(t)).normalized()
		var bin := t.cross(nrm)
		var ring := []
		var cring := []
		var fresh := clampf(1.0 - (y_top - (path[i] as Vector3).y) / 0.25, 0.0, 1.0)
		var woody := clampf(1.0 - ((path[i] as Vector3).y - 0.38) / 0.12, 0.0, 1.0)
		for j in sides:
			var a := TAU * j / sides
			var crest := cos(a * ribs)
			var rr: float = rad[i] * (1.0 + 0.085 * crest)
			ring.append((path[i] as Vector3) + (nrm * cos(a) + bin * sin(a)) * rr)
			var c := CACTUS.lerp(CACTUS.lightened(0.22), crest * 0.5 + 0.5).darkened(0.2 * (0.5 - crest * 0.5))
			c = c.lerp(Color(0.42, 0.6, 0.26), fresh * 0.5).lerp(Color(0.4, 0.36, 0.26), woody * 0.6)
			cring.append(c)
		rings.append(ring)
		cols.append(cring)
	for i in n - 1:
		for j in sides:
			var j1 := (j + 1) % sides
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j1]
			var c: Vector3 = rings[i + 1][j1]
			var d: Vector3 = rings[i + 1][j]
			var out := (a + c) * 0.5 - ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
			_tv(st, a, b, c, cols[i][j], cols[i][j1], cols[i + 1][j1], out)
			_tv(st, a, c, d, cols[i][j], cols[i + 1][j1], cols[i + 1][j], out)
	var tip: Vector3 = path[n - 1] + (tan[n - 1] as Vector3) * (rad[n - 1] as float) * 0.5
	for j in sides:
		var j1 := (j + 1) % sides
		var a: Vector3 = rings[n - 1][j]
		var b: Vector3 = rings[n - 1][j1]
		_tv(st, a, b, tip, cols[n - 1][j], cols[n - 1][j1], cols[n - 1][j], tan[n - 1])
	# spines: a pair on every rib's crest at every other ring (none on the part buried in the soil)
	for i in range(1, n - 1, 2):
		if (path[i] as Vector3).y < 0.42:
			continue
		for rb in ribs:
			var j := rb * 3
			var on: Vector3 = rings[i][j]
			var out: Vector3 = (on - (path[i] as Vector3)).normalized()
			for q in 2:
				var d := (out + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.5, 0.5))).normalized()
				_spike(sp, on - out * 0.002, d, rng.randf_range(0.022, 0.036), 0.0028, SPINE.darkened(rng.randf_range(0.0, 0.2)))


# A spine: a thin three-sided spike from `at` along `dir`.
static func _spike(st: SurfaceTool, at: Vector3, dir: Vector3, length: float, r: float, col: Color) -> void:
	var u := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := dir.cross(u)
	var tip := at + dir * length
	var base := []
	for i in 3:
		var a := TAU * i / 3.0
		base.append(at + (u * cos(a) + v * sin(a)) * r)
	for i in 3:
		var a: Vector3 = base[i]
		var b: Vector3 = base[(i + 1) % 3]
		CP._tri(st, a, b, tip, col, (a + b) * 0.5 - at)


# A triangle with a colour at each corner, facing `out`.
static func _tv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


# The face: two eyes looking sideways under heavy, half-shut lids, one brow cocked, a lopsided smirk.
static func _cactus_face(k: Dictionary) -> void:
	var face := _s(k, "Body:spine")   # (glossy: wet eyes)
	var dark := Color(0.08, 0.07, 0.06)
	var lid := CACTUS.lightened(0.1)
	for sx: float in [-1.0, 1.0]:
		var e := Vector3(sx * 0.052, 1.17, 0.136)
		P.blob(face, e - Vector3(0, 0.03, 0), Vector3(0.03, 0.03, 0.026), Color(0.97, 0.96, 0.92), 0.0, 0.0, Color(-1, 0, 0), 7)
		# the pupil, rolled toward the cactus's right: "oh, did that hurt?"
		P.blob(face, e + Vector3(0.012, -0.02, 0.023), Vector3(0.012, 0.013, 0.006), dark, 0.0, 0.0, Color(-1, 0, 0), 5)
		# the lid: a dome over the top of the eye, tipped forward so it comes down past the middle
		P.into(face, Transform3D(Basis(Vector3.RIGHT, 0.22), e), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.034, -0.002, lid], [0.033, 0.006], [0.026, 0.022], [0.014, 0.031], [0.0, 0.034]], Vector3.ZERO, 16))
		# the lid's dark edge
		var rim := []
		for i in 9:
			var a := PI * float(i) / 8.0
			rim.append(e + Basis(Vector3.RIGHT, 0.22) * Vector3(-cos(a) * 0.034, -0.002, sin(a) * 0.034))
		P.tube(face, rim, 0.0035, dark, 5)
	# brows: the left one level, the right one cocked up
	P.tube(face, [Vector3(-0.08, 1.222, 0.128), Vector3(-0.052, 1.226, 0.136), Vector3(-0.026, 1.222, 0.14)], 0.006, dark, 5)
	P.tube(face, [Vector3(0.026, 1.232, 0.14), Vector3(0.054, 1.246, 0.136), Vector3(0.082, 1.24, 0.126)], 0.006, dark, 5)
	# the smirk: flat on one side, curling up on the other, with a dimple
	var mouth := []
	for i in 9:
		var f := float(i) / 8.0
		var x := lerpf(-0.04, 0.05, f)
		var y := 1.075 + 0.028 * pow(f, 2.4)
		mouth.append(Vector3(x, y, sqrt(maxf(0.0, 0.152 * 0.152 - x * x)) - 0.002))
	P.tube(face, mouth, 0.0055, dark, 5)
	P.blob(face, Vector3(0.058, 1.1, 0.133), Vector3(0.006, 0.006, 0.004), dark, 0.0, 0.0, Color(-1, 0, 0), 4)
