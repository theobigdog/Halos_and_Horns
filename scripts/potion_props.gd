# The Demon Store's potions as props (Ted, Dec 9, note S1: "remove all vials and bottles from the shelves... prepare
# some matching bottles and vials as props that we can place here ourselves... a couple jars and a couple large
# vials, maybe a rack of test tubes, all with adjustable colors when placing them... keep size in mind"). Big, so a
# seeker can find them (knee-high jars, vials a metre tall), in the shop's look: old greenish glass, iron, black and
# red sealing wax, scorched paper labels in the shop's own invented script, charred timber.
#   potion_jar_squat    a wide apothecary jar, a ground-glass stopper sealed down with red wax, twine at the neck
#   potion_jar_tall     a tall jar under an iron clamp lid (a bail wire over the top, a wax seal on the lid's edge)
#   potion_vial_large   a round-bottomed vial a metre tall in a three-legged iron stand, its cork dipped in black wax
#   potion_vial_hex     a six-sided vial on an iron foot, its cork dipped in black wax
#   potion_test_tubes   six tubes in a charred wooden rack with an iron handle. E: the brews run through a brief
#                       rainbow, a wave along the rack (PropAnims kind "rainbow")
#   potion_eye_jar      seven eyes in a murky brew under an iron lid, a tag tied to the lid's ring. E: they wake,
#                       dart about, bob, stare out the front all together, and settle (PropAnims kind "eyes")
# The brew takes a placed piece's "color" (Creative's Colour row): PropLib.with_color makes "<type>^rrggbb", its own
# type, and tint() swaps the brew's material. Left white, each keeps its own brews (the rack has six).
# Built like keepsake_props.gd: buckets named "Part:material", one MeshInstance each, named Part + Material so they
# are the same on every copy (the animator finds "Eye*" and "*Brew*" by name). A part named "Flat..." is drawn
# flat-shaded (the six-sided vial). The eyes are their own buckets, each built looking down its own +z and placed by
# its "@" transform, so the animator turns each about its own middle.
# Colours in the shaders are written as seen and turned to linear once at the end; a vertex COLOR arrives raw. The
# chosen colour goes to the shader as a Vector3 (never converted on the way). No instance uniforms, no particles.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const Grain = preload("res://scripts/board_grain.gd")

# id: [label, "cylinder" r h | "box" size, own brew colour]
const SPECS := {
	"potion_jar_squat": ["Apothecary jar (squat)", "cylinder", 0.28, 0.67],
	"potion_jar_tall": ["Apothecary jar (tall)", "cylinder", 0.2, 0.83],
	"potion_vial_large": ["Large vial in a stand", "cylinder", 0.23, 1.03],
	"potion_vial_hex": ["Large six-sided vial", "cylinder", 0.13, 0.9],
	"potion_test_tubes": ["Rack of test tubes", "box", Vector3(0.86, 0.68, 0.24)],
	"potion_eye_jar": ["Jar of eyes", "cylinder", 0.26, 0.76],
}

# Each one's own brew (what it shows left white), as seen.
const OWN := {
	"potion_jar_squat": Color(0.22, 0.85, 0.28),
	"potion_jar_tall": Color(0.82, 0.06, 0.05),
	"potion_vial_large": Color(0.6, 0.16, 0.96),
	"potion_vial_hex": Color(1.0, 0.48, 0.06),
	"potion_test_tubes": Color(0.85, 0.06, 0.08),
	"potion_eye_jar": Color(0.6, 0.66, 0.24),
}
const TUBE_BREWS := [Color(0.85, 0.06, 0.08), Color(1.0, 0.42, 0.05), Color(0.98, 0.84, 0.15), Color(0.35, 0.95, 0.12),
		Color(0.1, 0.72, 0.95), Color(0.62, 0.16, 0.98)]

const GLASS := Color(0.78, 0.86, 0.76, 1.0)        # old greenish glass (alpha 1 clear)
const GLASS_AMBER := Color(0.86, 0.66, 0.4, 1.0)
const FROST := Color(0.86, 0.88, 0.82, 0.5)         # ground glass (alpha 0.5)
const IRON := Color(0.1, 0.1, 0.115)                # (the Den's and the store's iron)
const WAX_RED := Color(0.5, 0.03, 0.035)
const WAX_BLACK := Color(0.06, 0.05, 0.06)
const CORK := Color(0.6, 0.43, 0.27)
const TWINE := Color(0.52, 0.42, 0.28)
const PAPER := Color(0.8, 0.71, 0.52)
const WOOD := Color(0.2, 0.12, 0.075)

static var _mats := {}
static var _cache := {}


static func has(type_name: String) -> bool:
	return SPECS.has(type_name)


# The palette's numbers for each (health, speed and weight from its size, on the model props' curve: first guesses).
static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var sp: Array = SPECS[id]
		var d := {"label": sp[0], "shape": sp[1], "cat": "Apothecary", "tint": true}
		var dims: Vector3
		if sp[1] == "box":
			d["size"] = sp[2]
			dims = sp[2]
		else:
			d["radius"] = sp[2]
			d["height"] = sp[3]
			dims = Vector3(sp[2] * 2.0, sp[3], sp[2] * 2.0)
		var k := pow(maxf(dims.x * dims.y * dims.z, 0.001), 1.0 / 3.0)
		d["hp"] = int(clampf(20.0 + 100.0 * k, 30.0, 220.0)) - 5   # (glass: a little more fragile)
		d["speed"] = snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1)
		d["mass"] = snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)
		out[id] = d
	return out


static func own_color(type_name: String) -> Color:
	return OWN.get(type_name, Color.WHITE)


static func make(type_name: String) -> Node3D:
	var root := Node3D.new()
	if not _cache.has(type_name):
		var k := {}
		match type_name:
			"potion_jar_squat": _jar_squat(k)
			"potion_jar_tall": _jar_tall(k)
			"potion_vial_large": _vial_large(k)
			"potion_vial_hex": _vial_hex(k)
			"potion_test_tubes": _test_tubes(k)
			"potion_eye_jar": _eye_jar(k)
		var out := []
		var names: Array = k.keys()
		names.sort()
		for n: String in names:
			if n.begins_with("@"):
				continue
			var place: Transform3D = (k.get("@" + n, {}) as Dictionary).get("at", Transform3D.IDENTITY)
			var mesh := CP._end(k[n], not n.begins_with("Flat"))
			out.append([n, Grain.lay(mesh) if n.get_slice(":", 1) == "wood" else mesh, place])
		_cache[type_name] = out
	for e: Array in _cache[type_name]:
		var n: String = e[0]
		var mi := MeshInstance3D.new()
		mi.name = n.get_slice(":", 0) + n.get_slice(":", 1).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = material(n.get_slice(":", 1))
		mi.transform = e[2]
		if n.get_slice(":", 1) == "glass":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (glass throws no solid shadow)
		root.add_child(mi)
	return root


# The brew in a chosen colour (PropLib.make_visual, for a "<type>^rrggbb").
static func tint(node: Node, color: Color) -> void:
	for c in node.find_children("*Brew*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		mi.material_override = brew_material(String(mi.name).ends_with("Murk"), color)


static func _s(k: Dictionary, n: String, at := Transform3D.IDENTITY) -> SurfaceTool:
	if not k.has(n):
		k[n] = P.begin() if not n.ends_with(":label") else CP._begin()   # (labels carry their own UV and UV2)
		if at != Transform3D.IDENTITY:
			k["@" + n] = {"at": at}
	return k[n]


static func material(n: String) -> Material:
	if _mats.has(n):
		return _mats[n]
	var m: Material
	match n:
		"glass":
			m = _shader(GLASS_SHADER)
			m.render_priority = 1   # (after the brew inside it)
		"brew": m = brew_material(false, null)
		"murk": m = brew_material(true, null)
		"eye": m = _shader(EYE_SHADER)
		"label": m = _shader(LABEL_SHADER)
		"wax": m = CP._vmat("glossy", 0.3)
		"cork": m = CP._vmat("wood", 0.95)
		"iron": m = CP._vmat("metal", 0.5, 0.55)
		"wood": m = Grain.material(0.85)
		"twine": m = CP._vmat("cloth", 0.95)
		_: m = CP._vmat("plaster", 0.8)
	_mats[n] = m
	return m


static func _shader(code: String) -> ShaderMaterial:
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


static var _brews := {}
static var _brew_shaders := {}


# The brew: its own colours (color null) or a chosen one; murky (see-through, for the eyes) or not.
static func brew_material(murk: bool, color) -> ShaderMaterial:
	var key := "%s|%s" % [murk, (color as Color).to_html(false) if color != null else "own"]
	if _brews.has(key):
		return _brews[key]
	if not _brew_shaders.has(murk):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(BREW_SHADER if not murk else BREW_SHADER.replace("render_mode ", "render_mode blend_mix, depth_draw_opaque, ") \
				.replace("//MURK", "ALPHA = clamp(0.3 + 0.4 * fres + 0.12 * sw + 0.4 * speck, 0.0, 0.88); EMISSION *= 0.35;"))
		_brew_shaders[murk] = sh
	var sm := ShaderMaterial.new()
	sm.shader = _brew_shaders[murk]
	if color != null:
		var c: Color = color
		sm.set_shader_parameter("brew", Vector3(c.r, c.g, c.b))
		sm.set_shader_parameter("own", 0.0)
	sm.set_shader_parameter("murk", 1.0 if murk else 0.0)
	_brews[key] = sm
	return sm


# ---------------------------------------------------------------- shapes

# A profile [[r, y], ...] scaled by s, its first point coloured (P.lathe: the band takes the colour last given).
static func _prof(pts: Array, s: float, col: Color) -> Array:
	var out := []
	for i in pts.size():
		var p: Array = pts[i]
		if i == 0:
			out.append([p[0] * s, p[1] * s, col])
		else:
			out.append([p[0] * s, p[1] * s])
	return out


# The radius of a profile (unscaled, bottom to top) at height y.
static func _r_at(prof: Array, y: float) -> float:
	for i in range(1, prof.size()):
		var a: Array = prof[i - 1]
		var b: Array = prof[i]
		if y >= float(a[1]) and y <= float(b[1]) and float(b[1]) > float(a[1]):
			return lerpf(a[0], b[0], (y - float(a[1])) / (float(b[1]) - float(a[1])))
	return float(prof[prof.size() - 1][0])


# The liquid inside a glass profile: `wall` in from it, from `floor` up to `level` (a flat top), as a solid of
# revolution (scaled: the profile and the heights are unscaled).
static func _liquid(prof: Array, wall: float, bottom: float, level: float, s: float, col: Color) -> Array:
	var out := [[0.0, bottom * s, col]]
	var y := bottom
	var steps := 12
	for i in steps + 1:
		y = lerpf(bottom, level, float(i) / steps)
		out.append([maxf(_r_at(prof, y) - wall, 0.005) * s, y * s])
	out.append([0.0, level * s])
	return out


# A round-bottomed tube's profile: radius r, the bottom's lowest point at y0, straight up to y1.
static func _round_bottom(r: float, y0: float, y1: float, steps := 6) -> Array:
	var out := []
	var yc := y0 + r
	for i in steps + 1:
		var a := PI * 0.5 * i / steps
		out.append([r * sin(a), yc - r * cos(a)])
	out.append([r, y1])
	return out


# Wax runs down a round body from `y_top`: `n` drips round it (radius from the profile, unscaled), each a thin
# run and a bead at its foot.
static func _drips(st: SurfaceTool, prof: Array, s: float, y_top: float, n: int, seed: int, col: Color, lens := Vector2(0.03, 0.07), thick := 0.006) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in n:
		var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / n
		var len := rng.randf_range(lens.x, lens.y)
		var pts := []
		var radii := []
		for j in 5:
			var y := y_top - len * j / 4.0
			var r := _r_at(prof, y) + thick * 0.5
			pts.append(Vector3(cos(a) * r, y, sin(a) * r) * s)
			radii.append(thick * s * (1.0 - 0.25 * j / 4.0))
		CP._tube(st, pts, radii, col, 6)
		var foot: Vector3 = pts[4]
		P.blob(st, foot - Vector3(0, thick * 0.9 * s, 0), Vector3(thick * 1.3, thick, thick * 1.3) * s, col, 0.0, 0.0, Color(-1, 0, 0), 4)


# A wax seal pressed on a surface: a disc with a ring stamped in it, facing `out` at `at` (scaled already).
static func _seal(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color) -> void:
	var y := out.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var xf := Transform3D(Basis(x, y, x.cross(y)), at)
	var dark := col.darkened(0.35)
	P.into(st, xf, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.004, col], [r, -0.004], [r * 1.06, 0.004], [r * 0.9, r * 0.3], [r * 0.72, r * 0.26, dark],
				[r * 0.6, r * 0.24, col], [r * 0.32, r * 0.3], [r * 0.3, r * 0.26, dark], [0.0, r * 0.25]], Vector3.ZERO, 14))


# A paper label round a round body: radius r, from y0 to y1, `half` radians either side of `mid` (PI / 2 = +z).
# UV runs across (0..1) and up (0..1), UV2 is its size in metres, the colour's alpha which words are on it.
static func _band(st: SurfaceTool, r: float, y0: float, y1: float, half: float, seed: int, mid := PI * 0.5, paper := PAPER) -> void:
	var steps := maxi(4, int(half * 10.0))
	var w := r * half * 2.0
	var col := Color(paper.r, paper.g, paper.b, float(seed) / 255.0)
	for j in steps:
		var a0 := mid + half - 2.0 * half * j / steps      # (left to right seen from the front)
		var a1 := mid + half - 2.0 * half * (j + 1) / steps
		var u0 := float(j) / steps
		var u1 := float(j + 1) / steps
		var p00 := Vector3(cos(a0) * r, y0, sin(a0) * r)
		var p10 := Vector3(cos(a1) * r, y0, sin(a1) * r)
		var p11 := Vector3(cos(a1) * r, y1, sin(a1) * r)
		var p01 := Vector3(cos(a0) * r, y1, sin(a0) * r)
		var out := Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5))
		_uv_quad(st, [p00, p10, p11, p01], [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)], Vector2(w, y1 - y0), col, out)


# A flat label: centre c, `right` and `up` its directions (it faces right x up), w x h metres.
static func _flat_label(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, w: float, h: float, seed: int, paper := PAPER) -> void:
	var r := right.normalized() * w * 0.5
	var u := up.normalized() * h * 0.5
	var col := Color(paper.r, paper.g, paper.b, float(seed) / 255.0)
	_uv_quad(st, [c - r - u, c + r - u, c + r + u, c - r + u], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector2(w, h), col,
			right.cross(up))


# A paper tag written on both sides (seeds s0 front, s1 back), its two faces `t` apart and joined round the edge.
# (Two loose cards 0.8 mm apart showed one's back through the gap between them: Dec 15 sweep. The edge strips sit
# on the paper's very edge, where LABEL_SHADER tears it away, so they close the tag without being drawn.)
static func _tag(st: SurfaceTool, c: Vector3, up: Vector3, w: float, h: float, s0: int, s1: int, t := 0.0008) -> void:
	var n := Vector3.RIGHT.cross(up).normalized()
	_flat_label(st, c, Vector3.RIGHT, up, w, h, s0)
	_flat_label(st, c - n * t, Vector3.LEFT, up, w, h, s1)
	var r := Vector3.RIGHT * w * 0.5
	var u := up.normalized() * h * 0.5
	var col := Color(PAPER.r, PAPER.g, PAPER.b, float(s0) / 255.0)
	var cs := [c - r - u, c + r - u, c + r + u, c - r + u]
	var zero := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for i in 4:
		var a: Vector3 = cs[i]
		var b: Vector3 = cs[(i + 1) % 4]
		_uv_quad(st, [a, b, b - n * t, a - n * t], zero, Vector2(w, h), col, (a + b) * 0.5 - c)


static func _uv_quad(st: SurfaceTool, p: Array, uv: Array, size: Vector2, col: Color, out: Vector3) -> void:
	for tri in [[0, 1, 2], [0, 2, 3]]:
		var a: int = tri[0]
		var b: int = tri[1]
		var c: int = tri[2]
		if ((p[b] as Vector3) - p[a]).cross((p[c] as Vector3) - p[a]).dot(out) > 0.0:   # (Godot's front winds clockwise)
			var t := b
			b = c
			c = t
		for i in [a, b, c]:
			st.set_color(col)
			st.set_uv(uv[i])
			st.set_uv2(size)
			st.add_vertex(p[i])


# ---------------------------------------------------------------- the props

# A wide apothecary jar: a ground-glass stopper sealed down with red wax, twine round the neck, a scorched label.
static func _jar_squat(k: Dictionary) -> void:
	var s := 1.2
	var gp := [[0.0, 0.0], [0.19, 0.0], [0.207, 0.008], [0.218, 0.03], [0.226, 0.08], [0.228, 0.2], [0.221, 0.27], [0.192, 0.318],
			[0.142, 0.344], [0.104, 0.356], [0.1, 0.372], [0.1, 0.398], [0.114, 0.403], [0.117, 0.411], [0.1, 0.415], [0.0, 0.415]]
	P.lathe(_s(k, "Glass:glass"), _prof(gp, s, GLASS))
	P.lathe(_s(k, "Brew:brew"), _liquid(gp, 0.012, 0.026, 0.25, s, OWN["potion_jar_squat"]))
	# the stopper: a flange on the lip, a waist, a flattened knob
	P.lathe(_s(k, "Stopper:glass"), _prof([[0.0, 0.414], [0.097, 0.414], [0.097, 0.436], [0.074, 0.448], [0.045, 0.456], [0.05, 0.47],
			[0.076, 0.5], [0.081, 0.524], [0.068, 0.545], [0.035, 0.556], [0.0, 0.558]], s, FROST))
	var wax := _s(k, "Seal:wax")
	P.lathe(wax, _prof([[0.119, 0.397], [0.126, 0.405], [0.123, 0.432], [0.104, 0.446], [0.084, 0.452]], s, WAX_RED))
	_drips(wax, gp, s, 0.4, 6, 11, WAX_RED, Vector2(0.03, 0.065), 0.007)
	_seal(wax, Vector3(0.0, 0.424, 0.128) * s, Vector3.BACK, 0.036 * s, WAX_RED.lightened(0.05))
	# twine round the neck, its two ends hanging over the shoulder
	var tw := _s(k, "Twine:twine")
	P.into(tw, Transform3D(Basis(), Vector3(0, 0.384 * s, 0)), func(t: SurfaceTool) -> void: CP._ring(t, Vector3.ZERO, 0.104 * s, 0.006 * s, TWINE, 22, 5))
	for e: Array in [[0.35, 0.33], [0.75, 0.3]]:
		var a: float = PI * 0.5 + e[0] - 0.55
		var pts := []
		for j in 5:
			var y: float = lerpf(0.384, e[1], j / 4.0)
			var r := _r_at(gp, y) + 0.008
			pts.append(Vector3(cos(a + j * 0.04) * r, y, sin(a + j * 0.04) * r) * s)
		P.tube(tw, pts, 0.005 * s, TWINE, 5)
	_band(_s(k, "Label:label"), 0.2305 * s, 0.1 * s, 0.215 * s, 0.62, 3)


# A tall jar under an iron clamp lid: a bail wire over the top from a collar under the lip, a rubber ring, a wax
# seal on the lid's edge running down onto the shoulder, a tall label.
static func _jar_tall(k: Dictionary) -> void:
	var gp := [[0.0, 0.0], [0.15, 0.0], [0.162, 0.01], [0.168, 0.04], [0.17, 0.6], [0.165, 0.66], [0.145, 0.69], [0.128, 0.705],
			[0.126, 0.74], [0.135, 0.745], [0.135, 0.755], [0.12, 0.76], [0.0, 0.76]]
	P.lathe(_s(k, "Glass:glass"), _prof(gp, 1.0, GLASS_AMBER))
	P.lathe(_s(k, "Brew:brew"), _liquid(gp, 0.011, 0.022, 0.52, 1.0, OWN["potion_jar_tall"]))
	var wax := _s(k, "Seal:wax")
	# (the rubber ring, its inner edge carried down into the glass, and the lid shut underneath: both stood open,
	# seen into through the gap between them: Dec 15 sweep)
	P.lathe(wax, _prof([[0.128, 0.755], [0.137, 0.757], [0.137, 0.767], [0.12, 0.768], [0.117, 0.757]], 1.0, Color(0.22, 0.05, 0.04)))
	var iron := _s(k, "Iron:iron")
	P.lathe(iron, _prof([[0.0, 0.7655], [0.137, 0.765], [0.143, 0.768], [0.143, 0.79], [0.131, 0.8], [0.06, 0.805], [0.0, 0.806]], 1.0, IRON))
	P.into(iron, Transform3D(Basis(), Vector3(0, 0.723, 0)), func(t: SurfaceTool) -> void: CP._ring(t, Vector3.ZERO, 0.131, 0.007, IRON, 26, 5))
	# (up outside the lid's edge, then over its top: through the lid it would hold nothing down)
	var half := [Vector2(0.137, 0.723), Vector2(0.149, 0.74), Vector2(0.151, 0.77), Vector2(0.149, 0.795), Vector2(0.135, 0.812),
			Vector2(0.1, 0.82), Vector2(0.05, 0.824)]
	var bail := []
	for v: Vector2 in half:
		bail.append(Vector3(-v.x, v.y, 0.0))
	bail.append(Vector3(0.0, 0.825, 0.0))
	for j in range(half.size() - 1, -1, -1):
		bail.append(Vector3(half[j].x, half[j].y, 0.0))
	P.tube(iron, bail, 0.0055, IRON, 6)
	for sx: float in [-1.0, 1.0]:   # where the wire turns in the collar
		P.blob(iron, Vector3(sx * 0.138, 0.714, 0.0), Vector3(0.011, 0.009, 0.011), IRON, 0.0, 0.0, Color(-1, 0, 0), 4)
	_seal(wax, Vector3(0.0, 0.782, 0.147), Vector3.BACK, 0.032, WAX_RED)
	var run := [Vector3(0.004, 0.77, 0.146), Vector3(0.006, 0.745, 0.14), Vector3(0.002, 0.715, 0.15), Vector3(-0.003, 0.69, 0.155)]
	CP._tube(wax, run, [0.011, 0.009, 0.008, 0.006], WAX_RED, 6)
	P.blob(wax, Vector3(-0.003, 0.682, 0.155), Vector3(0.008, 0.007, 0.008), WAX_RED, 0.0, 0.0, Color(-1, 0, 0), 4)
	_band(_s(k, "Label:label"), 0.1715, 0.17, 0.47, 0.6, 7)


# A round-bottomed vial a metre tall in a three-legged iron stand (a ring holds it, a smaller one cradles its
# bottom), its cork dipped in black wax that ran, a paper tag on twine round the neck.
static func _vial_large(k: Dictionary) -> void:
	var R := 0.085
	var gp := _round_bottom(R, 0.12, 0.93)
	gp.append_array([[0.096, 0.945], [0.096, 0.954], [0.08, 0.955], [0.0, 0.955]])
	P.lathe(_s(k, "Glass:glass"), _prof(gp, 1.0, GLASS))
	var lq := _round_bottom(R - 0.008, 0.128, 0.72, 6)
	lq.append([0.0, 0.72])
	lq[0] = [0.0, 0.128, OWN["potion_vial_large"]]
	P.lathe(_s(k, "Brew:brew"), lq)
	P.lathe(_s(k, "Cork:cork"), _prof([[0.0, 0.94], [0.077, 0.94], [0.079, 0.955], [0.085, 0.995], [0.08, 1.008], [0.0, 1.011]], 1.0, CORK))
	var wax := _s(k, "Seal:wax")
	# (its lower edge turned in to the glass: it hung open 1.5 cm off the neck, seen into from below: Dec 15 sweep)
	P.lathe(wax, _prof([[0.081, 0.926], [0.1, 0.928], [0.103, 0.95], [0.099, 0.965], [0.092, 1.004], [0.087, 1.02], [0.055, 1.028], [0.0, 1.03]], 1.0, WAX_BLACK))
	_drips(wax, gp, 1.0, 0.93, 4, 23, WAX_BLACK, Vector2(0.04, 0.11), 0.008)
	# the stand
	var iron := _s(k, "Iron:iron")
	var ring_y := 0.48
	P.into(iron, Transform3D(Basis(), Vector3(0, ring_y, 0)), func(t: SurfaceTool) -> void: CP._ring(t, Vector3.ZERO, R + 0.011, 0.008, IRON, 26, 6))
	P.into(iron, Transform3D(Basis(), Vector3(0, 0.138, 0)), func(t: SurfaceTool) -> void: CP._ring(t, Vector3.ZERO, 0.058, 0.0065, IRON, 18, 5))
	for i in 3:
		var a := -PI * 0.5 + TAU * i / 3.0 + PI / 3.0
		var dir := Vector3(cos(a), 0, sin(a))
		var leg := []
		var radii := []
		for e: Array in [[0.205, 0.012], [0.19, 0.06], [0.155, 0.16], [0.118, 0.3], [R + 0.016, ring_y], [R + 0.02, 0.53], [0.125, 0.565], [0.14, 0.552]]:
			leg.append(dir * float(e[0]) + Vector3(0, e[1], 0))
		# (the hook over the ring rounded: its sharp bend twisted the tube's rings and turned faces inside out: Dec 15)
		leg = P.soften(leg, 0.02, 3)
		for p: Vector3 in leg:
			radii.append(lerpf(0.012, 0.007, p.y / 0.56))
		CP._tube(iron, leg, radii, IRON, 6)
		P.blob(iron, dir * 0.212, Vector3(0.026, 0.013, 0.026), IRON, 0.15, float(i), Color(-1, 0, 0), 4)   # (a foot)
		P.tube(iron, [dir * 0.163 + Vector3(0, 0.138, 0), dir * 0.063 + Vector3(0, 0.138, 0)], 0.006, IRON, 5)   # (the cradle's arm)
	# a paper tag on twine
	var tw := _s(k, "Twine:twine")
	P.into(tw, Transform3D(Basis(), Vector3(0, 0.9, 0)), func(t: SurfaceTool) -> void: CP._ring(t, Vector3.ZERO, R + 0.004, 0.004, TWINE, 20, 4))
	var tag_c := Vector3(0.03, 0.77, R + 0.028)
	P.tube(tw, [Vector3(0.012, 0.9, R + 0.004), Vector3(0.02, 0.86, R + 0.012), Vector3(0.028, 0.815, R + 0.024)], 0.003, TWINE, 4)
	var lab := _s(k, "Label:label")
	var up := Vector3(-0.15, 1.0, -0.12).normalized()
	_tag(lab, tag_c, up, 0.085, 0.085, 11, 12)


# A six-sided vial on an iron foot: flat facets, a collar under the lip, black wax over the cork, a label on the
# front facet.
static func _vial_hex(k: Dictionary) -> void:
	var gp := [[0.0, 0.0], [0.105, 0.0], [0.115, 0.012], [0.115, 0.6], [0.1, 0.64], [0.05, 0.69], [0.04, 0.7], [0.04, 0.8],
			[0.05, 0.805], [0.05, 0.82], [0.037, 0.823], [0.0, 0.823]]
	P.lathe(_s(k, "FlatGlass:glass"), _prof(gp, 1.0, GLASS), Vector3.ZERO, 6)
	P.lathe(_s(k, "FlatBrew:brew"), _liquid(gp, 0.01, 0.018, 0.47, 1.0, OWN["potion_vial_hex"]), Vector3.ZERO, 6)
	P.lathe(_s(k, "Cork:cork"), _prof([[0.0, 0.79], [0.032, 0.79], [0.034, 0.823], [0.04, 0.868], [0.036, 0.878], [0.0, 0.88]], 1.0, CORK))
	var wax := _s(k, "Seal:wax")
	P.lathe(wax, _prof([[0.053, 0.798], [0.055, 0.83], [0.046, 0.872], [0.041, 0.892], [0.0, 0.897]], 1.0, WAX_BLACK))
	_drips(wax, gp, 1.0, 0.8, 3, 31, WAX_BLACK, Vector2(0.02, 0.05), 0.007)
	var iron := _s(k, "FlatIron:iron")
	P.lathe(iron, _prof([[0.0, 0.0], [0.127, 0.0], [0.127, 0.03], [0.119, 0.036], [0.112, 0.036]], 1.0, IRON), Vector3.ZERO, 6)
	var ri := _s(k, "Iron:iron")
	P.into(ri, Transform3D(Basis(), Vector3(0, 0.712, 0)), func(t: SurfaceTool) -> void: CP._ring(t, Vector3.ZERO, 0.044, 0.006, IRON, 16, 5))
	for j in 6:   # a rivet on each face of the foot
		var a := TAU * (j + 0.5) / 6.0
		P.blob(ri, Vector3(cos(a), 0, sin(a)) * 0.112 + Vector3(0, 0.011, 0), Vector3(0.008, 0.008, 0.008), IRON.lightened(0.1), 0.0, 0.0, Color(-1, 0, 0), 3)
	var face := 0.115 * cos(PI / 6.0) + 0.0015
	_flat_label(_s(k, "Label:label"), Vector3(0.0, 0.32, face), Vector3.RIGHT, Vector3.UP, 0.092, 0.3, 17)


# Six tubes in a charred wooden rack with an iron handle and iron straps; each tube corked, two sealed in wax, each
# its own brew (or shades of the one chosen). E runs a rainbow along them (the brew's vertex alpha says which tube).
static func _test_tubes(k: Dictionary) -> void:
	var wood := _s(k, "Rack:wood")
	P.hbox(wood, Vector3(0, 0.03, 0), Vector3(0.86, 0.06, 0.24), WOOD)
	for sx: float in [-1.0, 1.0]:
		P.hbox(wood, Vector3(sx * 0.4, 0.231, 0), Vector3(0.06, 0.342, 0.2), WOOD.lightened(0.04))
		P.hbox(wood, Vector3(sx * 0.4, 0.412, 0), Vector3(0.072, 0.02, 0.212), WOOD.darkened(0.1))
	# the top board: rails front and back with blocks between the holes
	for z: float in [-0.07, 0.07]:
		P.hbox(wood, Vector3(0, 0.3, z), Vector3(0.74, 0.035, 0.05), WOOD.lightened(0.02))
	var xs := []
	for i in 6:
		xs.append(-0.3 + i * 0.12)
	for i in 7:
		var x0: float = -0.37 if i == 0 else float(xs[i - 1]) + 0.044
		var x1: float = 0.37 if i == 6 else float(xs[i]) - 0.044
		P.hbox(wood, Vector3((x0 + x1) * 0.5, 0.3, 0), Vector3(x1 - x0, 0.034, 0.088), WOOD.lightened(0.02))
	# the iron: a handle over the tubes, straps up the posts' fronts with rivets
	var iron := _s(k, "Iron:iron")
	var hp := []
	for j in 11:
		var u := j / 10.0
		var x := lerpf(-0.4, 0.4, u)
		hp.append(Vector3(x, 0.415 + 0.255 * pow(sin(PI * u), 0.55), 0.0))
	P.tube(iron, hp, 0.012, IRON, 7)
	for sx: float in [-1.0, 1.0]:
		P.hbox(iron, Vector3(sx * 0.4, 0.22, 0.1025), Vector3(0.036, 0.3, 0.005), IRON)
		for y: float in [0.1, 0.22, 0.34]:
			P.blob(iron, Vector3(sx * 0.4, y - 0.006, 0.105), Vector3(0.007, 0.006, 0.006), IRON.lightened(0.12), 0.0, 0.0, Color(-1, 0, 0), 3)
	# the tubes
	var glass := _s(k, "Glass:glass")
	var brew := _s(k, "Brew:brew")
	var cork := _s(k, "Cork:cork")
	var wax := _s(k, "Seal:wax")
	var levels := [0.4, 0.46, 0.37, 0.43, 0.48, 0.39]   # (all showing over the rack's top board, 0.32)
	var R := 0.04
	for i in 6:
		var at := Vector3(xs[i], 0.0, 0.0)
		var gp := _round_bottom(R, 0.062, 0.53)
		gp.append_array([[0.046, 0.54], [0.046, 0.549], [0.038, 0.551], [0.0, 0.551]])
		var gpc: Array = _prof(gp, 1.0, GLASS)
		P.lathe(glass, gpc, at, 16)
		var c: Color = TUBE_BREWS[i]
		var lq := _round_bottom(R - 0.006, 0.068, levels[i], 6)
		lq.append([0.0, levels[i]])
		lq[0] = [0.0, 0.068, Color(c.r, c.g, c.b, (i + 1) / 8.0)]
		P.lathe(brew, lq, at, 14)
		P.lathe(cork, _prof([[0.0, 0.52], [0.035, 0.52], [0.036, 0.551], [0.041, 0.583], [0.037, 0.59], [0.0, 0.592]], 1.0, CORK.darkened(0.05 * (i % 3))), at, 12)
		if i in [1, 4]:
			P.lathe(wax, _prof([[0.049, 0.536], [0.05, 0.552], [0.046, 0.585], [0.04, 0.598], [0.0, 0.601]], 1.0, WAX_RED), at, 12)
	_flat_label(_s(k, "Label:label"), Vector3(0, 0.03, 0.1215), Vector3.RIGHT, Vector3.UP, 0.34, 0.044, 23)


# Seven eyes in a murky brew (see-through, so they show), under an iron screw lid with a ring, a tag on the ring.
# Each eye is its own part, built looking down +z with its optic nerve trailing behind, turned to its resting gaze
# by its "@" transform: [where, radius, iris colour, slit pupil, yaw, pitch].
const EYES := [
	[Vector3(0.0, 0.1, 0.1), 0.07, Color(0.85, 0.1, 0.06), false, 0.2, -0.1],
	[Vector3(-0.12, 0.096, -0.05), 0.068, Color(0.95, 0.62, 0.08), true, -0.6, 0.15],
	[Vector3(0.13, 0.11, -0.04), 0.065, Color(0.45, 0.95, 0.15), true, 0.9, 0.0],
	[Vector3(-0.07, 0.25, 0.08), 0.066, Color(0.45, 0.75, 0.95), false, -0.25, 0.3],
	[Vector3(0.1, 0.27, 0.07), 0.06, Color(0.95, 0.78, 0.2), true, 0.5, -0.2],
	[Vector3(0.0, 0.24, -0.11), 0.07, Color(0.62, 0.22, 0.9), false, 0.05, 0.1],
	[Vector3(0.02, 0.4, 0.03), 0.058, Color(0.5, 0.3, 0.15), false, -1.0, -0.4],
]


static func _eye_jar(k: Dictionary) -> void:
	var gp := [[0.0, 0.0], [0.225, 0.0], [0.24, 0.012], [0.248, 0.04], [0.25, 0.48], [0.244, 0.53], [0.225, 0.565], [0.205, 0.58],
			[0.202, 0.6], [0.21, 0.604], [0.21, 0.618], [0.2, 0.62], [0.0, 0.62]]
	P.lathe(_s(k, "Glass:glass"), _prof(gp, 1.0, GLASS))
	P.lathe(_s(k, "Brew:murk"), _liquid(gp, 0.012, 0.02, 0.5, 1.0, OWN["potion_eye_jar"]))
	# the lid: knurled round its side, a ring on top on a little boss
	var iron := _s(k, "Iron:iron")
	P.grp(iron)
	CP._lathe(iron, [[0.212, 0.598], [0.219, 0.604], [0.219, 0.646], [0.212, 0.653], [0.15, 0.657], [0.0, 0.659]], 80, CP._flat(IRON),
			Vector3.ZERO, func(i: int, a: float) -> float: return 1.0 + (0.012 if (i == 1 or i == 2) and int(floor(a / TAU * 40.0)) % 2 == 0 else 0.0))
	P.grp0(iron)
	P.blob(iron, Vector3(0, 0.654, 0), Vector3(0.024, 0.012, 0.024), IRON, 0.0, 0.0, Color(-1, 0, 0), 4)
	P.into(iron, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.713, 0)), func(t: SurfaceTool) -> void: CP._ring(t, Vector3.ZERO, 0.046, 0.009, IRON, 20, 6))
	# a tag tied to the ring, hanging over the front of the lid
	var tw := _s(k, "Twine:twine")
	P.tube(tw, [Vector3(0.0, 0.672, 0.006), Vector3(0.008, 0.668, 0.12), Vector3(0.015, 0.664, 0.2), Vector3(0.022, 0.648, 0.226), Vector3(0.03, 0.6, 0.242)], 0.0032, TWINE, 4)
	var lab := _s(k, "Label:label")
	var up := Vector3(0.0, 1.0, -0.22).normalized()
	var tag_c := Vector3(0.035, 0.555, 0.252)
	_tag(lab, tag_c, up, 0.1, 0.08, 29, 30)
	# the eyes
	for i in EYES.size():
		var e: Array = EYES[i]
		var r: float = e[1]
		var ic: Color = e[2]
		var dir := Basis(Vector3.UP, e[4]) * Basis(Vector3.RIGHT, -float(e[5])) * Vector3.BACK
		var n := "Eye%d:eye" % i
		var st := _s(k, n, Transform3D(Basis.looking_at(-dir, Vector3.UP), e[0]))
		var ball := []
		for j in 11:
			var a := PI * j / 10.0
			ball.append([r * sin(a), -r * cos(a)])
		ball[0] = [0.0, -r, Color(ic.r, ic.g, ic.b, 0.75 if e[3] else 1.0)]
		P.lathe(st, ball, Vector3.ZERO, 14)
		var nerve := Color(0.78, 0.42, 0.4, 0.25)
		var kk := r / 0.065
		CP._tube(st, [Vector3(0, 0, -r * 0.8), Vector3(0.008, -0.012, -r - 0.03) * Vector3(kk, kk, 1.0), Vector3(0.022, -0.035, -r - 0.07) * Vector3(kk, kk, 1.0),
				Vector3(0.04, -0.055, -r - 0.095) * Vector3(kk, kk, 1.0)], [0.017 * kk, 0.012 * kk, 0.008 * kk, 0.003], nerve, 6)


# ---------------------------------------------------------------- shaders

const NOISE := """
float hu3(ivec3 c) {
	uint h = (uint(c.x + 4096) * 73856093u) ^ (uint(c.y + 4096) * 19349663u) ^ (uint(c.z + 4096) * 83492791u);
	h = (h ^ (h >> 13u)) * 1274126177u;
	h ^= (h >> 16u);
	return float(h & 65535u) / 65535.0;
}
float vn3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hu3(i), hu3(i + ivec3(1, 0, 0)), f.x), mix(hu3(i + ivec3(0, 1, 0)), hu3(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hu3(i + ivec3(0, 0, 1)), hu3(i + ivec3(1, 0, 1)), f.x), mix(hu3(i + ivec3(0, 1, 1)), hu3(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
"""

# Old glass. Vertex colour: its tint as seen; alpha 1 clear, 0.5 ground (frosted) glass. Indoors a mirror-like surface
# has nothing to show, so the room's light is faked from the reflected view (as the chapel's gilt does): a soft glow
# from above and one bright window, which is what reads as glass; fingermarks and a little dust at the foot.
# (blend_mix, not premultiplied: the map's fog treats it like anything else)
const GLASS_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
""" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 tint = COLOR.rgb;
	float frost = 1.0 - step(0.75, COLOR.a);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	// two tall windows off to one side: on a round body they make the long upright streaks that read as glass
	float az = atan(rv.x, rv.z);
	float el = asin(clamp(rv.y, -1.0, 1.0));
	float tall = smoothstep(-0.05, 0.08, el) * (1.0 - smoothstep(0.6, 0.75, el));
	float win = (1.0 - smoothstep(0.05, 0.1, abs(az + 0.75))) * tall + (1.0 - smoothstep(0.015, 0.035, abs(az + 0.52))) * tall * 0.7;
	float sky = smoothstep(0.55, 1.0, rv.y) * 0.35;
	float hl = clamp(win + sky, 0.0, 1.0);
	float smudge = smoothstep(0.58, 0.82, vn3(lp * 22.0)) * 0.6 + (1.0 - smoothstep(0.0, 0.05, lp.y)) * 0.3;
	vec3 col = mix(tint * 0.45, vec3(0.95, 0.92, 0.85), hl);
	col = mix(col, vec3(0.62, 0.6, 0.54), smudge * 0.4 + frost * 0.5);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = vec3(1.0, 0.95, 0.85) * win * 0.3;
	ALPHA = clamp(0.08 + 0.6 * fres + 0.8 * hl + 0.18 * smudge + 0.6 * frost, 0.0, 0.92);
	ROUGHNESS = mix(0.04, 0.45, max(smudge * 0.6, frost));
	SPECULAR = 0.65;
}
"""

# The brew: swirling, glowing a little, bubbles rising up its sides, its surface paler. COLOR: its own colour as seen
# (used when own = 1), alpha which tube of a set it is (0 for a lone one). A chosen colour comes in `brew` (shaded a
# little from tube to tube). `rainbow` 0..1 runs the colours through a rainbow and back (the rack's E).
const BREW_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 brew = vec3(0.5, 0.5, 0.5);
uniform float own = 1.0;
uniform float rainbow = -1.0;
uniform float murk = 0.0;
varying vec3 lp;
varying vec3 ln;
""" + NOISE + """
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float idx = COLOR.a;
	vec3 base = mix(brew * (0.84 + 0.3 * fract(idx * 7.31)), COLOR.rgb, own);
	if (rainbow >= 0.0) {
		float env = smoothstep(0.0, 0.12, rainbow) * (1.0 - smoothstep(0.78, 1.0, rainbow));
		vec3 rb = mix(hue(rainbow * 2.2 - idx * 1.3 - lp.y * 1.8), vec3(1.0), 0.1);
		base = mix(base, rb, env);
	}
	float t = TIME;
	float sw = vn3(vec3(lp.x * 9.0, lp.y * 12.0 - t * 0.25, lp.z * 9.0)) * 0.6 + vn3(lp * 26.0 + vec3(0.0, -t * 0.6, 0.0)) * 0.4;
	// deeper where it is looked through the thick of it, lighter at the edges, the swirl showing through
	float thick = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 col = base * (0.42 + 0.85 * sw) * mix(1.15, 0.62, thick * thick);
	// bubbles rising up the sides (cells round the axis and up, one bubble in some of them)
	float ang = atan(lp.x, lp.z);
	vec2 bq = vec2(ang * 5.0, lp.y * 30.0 - t * 1.2 + idx * 7.0);
	ivec2 bc = ivec2(floor(bq));
	vec2 bo = vec2(hu3(ivec3(bc, 3)), hu3(ivec3(bc, 5))) - 0.5;
	float bub = (1.0 - smoothstep(0.05, 0.11, length(fract(bq) - 0.5 - bo * 0.5))) * step(0.86, hu3(ivec3(bc, int(idx * 16.0))));
	float top = smoothstep(0.85, 0.95, ln.y);
	col = mix(col, base * 0.75 + 0.18, top * 0.6);
	col += vec3(0.9) * bub * 0.18 * (1.0 - top);
	float speck = murk * step(0.82, vn3(lp * 70.0 + vec3(0.0, t * 0.03, 0.0))) * 0.6;
	col = mix(col, col * 0.3, speck);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2)) * 0.75;
	EMISSION = pow(clamp(base, 0.0, 1.0), vec3(2.2)) * (0.08 + 0.4 * sw * sw) * mix(1.0, 0.6, thick) + vec3(bub) * 0.08;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	//MURK
}
"""

# An eyeball looking down its own +z. Vertex colour: the iris as seen; alpha 1 a round pupil, 0.75 a slit, under 0.4
# the optic nerve trailing behind it (raw, pink). Red veins creep in from the back; the iris glows a little.
const EYE_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
""" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 col;
	float rough = 0.12;
	float spec = 0.75;
	vec3 emit = vec3(0.0);
	if (COLOR.a < 0.4) {
		col = COLOR.rgb * (0.75 + 0.35 * vn3(lp * 400.0));
		rough = 0.4;
		spec = 0.35;
	} else {
		vec3 d = normalize(lp);
		float vein = (1.0 - smoothstep(0.0, 0.05, abs(vn3(d * 7.0) - 0.5))) * (1.0 - smoothstep(-0.3, 0.7, d.z));
		vein = max(vein, (1.0 - smoothstep(0.0, 0.03, abs(vn3(d * 15.0 + 4.0) - 0.5))) * (1.0 - smoothstep(-0.1, 0.55, d.z)) * 0.7);
		col = vec3(0.93, 0.89, 0.8) * (0.92 + 0.1 * vn3(d * 20.0));
		col = mix(col, vec3(0.82, 0.52, 0.46), smoothstep(0.1, -0.8, d.z) * 0.6);
		col = mix(col, vec3(0.6, 0.05, 0.04), vein * 0.85);
		if (d.z > 0.0) {
			vec2 q = d.xy;
			float r = length(q);
			float iris = 1.0 - smoothstep(0.47, 0.5, r);
			float ang = atan(q.y, q.x);
			float fib = vn3(vec3(cos(ang) * 9.0, sin(ang) * 9.0, r * 14.0));
			vec3 ic = COLOR.rgb * (0.55 + 0.75 * fib) * mix(0.4, 1.15, smoothstep(0.5, 0.28, r));
			col = mix(col, ic, iris);
			float pd = COLOR.a < 0.9 ? length(q * vec2(3.4, 0.62)) : length(q);
			float pupil = 1.0 - smoothstep(0.17, 0.19, pd);
			col = mix(col, vec3(0.012), pupil);
			emit = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2)) * iris * (1.0 - pupil) * 0.35;
		}
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""

# A scorched paper label in the shop's own script (invented: eyes, spirals, rings and dots, joined by a
# flowing line underneath; nothing straight, nothing from any real alphabet or rune row), and on a wide or tall label
# a sigil (the shop's mark: a horned eye weeping three tears). UV across and up, UV2 its size in metres, COLOR the paper as seen and its
# alpha a seed (which words).
const LABEL_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
float hu(ivec2 c) {
	uint h = (uint(c.x + 8192) * 73856093u) ^ (uint(c.y + 8192) * 19349663u);
	h = (h ^ (h >> 13u)) * 1274126177u;
	h ^= (h >> 16u);
	return float(h & 65535u) / 65535.0;
}
float vn(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hu(i), hu(i + ivec2(1, 0)), f.x), mix(hu(i + ivec2(0, 1)), hu(i + ivec2(1, 1)), f.x), f.y);
}
// a stroke round centre c, radius r, open over `gap` radians about the angle a0
float arc(vec2 p, vec2 c, float r, float a0, float gap) {
	vec2 d = p - c;
	float da = abs(mod(atan(d.y, d.x) - a0 + PI, TAU) - PI);
	if (da < gap * 0.5) {
		vec2 e1 = c + r * vec2(cos(a0 + gap * 0.5), sin(a0 + gap * 0.5));
		vec2 e2 = c + r * vec2(cos(a0 - gap * 0.5), sin(a0 - gap * 0.5));
		return min(length(p - e1), length(p - e2));
	}
	return abs(length(d) - r);
}
// an inward spiral from radius `r` in `turns` turns
float spiral(vec2 p, float r, float turns) {
	float a = r / (turns * TAU);
	float th = atan(p.y, p.x);
	if (th < 0.0) {
		th += TAU;
	}
	float rr = length(p);
	float best = 1e3;
	for (int k = 0; k < 3; k++) {
		float t = th + TAU * float(k);
		if (t <= turns * TAU) {
			best = min(best, abs(rr - a * t));
		}
	}
	return best;
}
// The shop's script: each sign is one of four shapes, turned and mirrored by its seed: a lidded eye (an almond with
// a dot in it), a spiral, a ring in a circle of five dots, three rings round a dot. Round and curling, never a stave, and
// none of them a letter of any alphabet.
float glyph(vec2 p, int s) {
	float h1 = hu(ivec2(s, 1));
	float h2 = hu(ivec2(s, 2));
	float h3 = hu(ivec2(s, 3));
	int kind = int(h1 * 4.0);
	float a = (floor(h2 * 4.0) - 1.5) * 0.35;
	p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	if (h3 > 0.5) {
		p.x = -p.x;
	}
	float d;
	if (kind == 0) {
		float o = 0.17;
		float R = 0.3;
		d = abs(max(length(p - vec2(0.0, -o)) - R, length(p - vec2(0.0, o)) - R));
		d = min(d, max(length(p) - 0.06, 0.0));
		d = min(d, arc(p, vec2(0.0, -0.05), 0.33, PI * 0.5, 4.4));   // (a brow over it)
	} else if (kind == 1) {
		d = spiral(p, 0.3, 2.2);
	} else if (kind == 2) {
		d = abs(length(p) - 0.085);   // (a ring in a circle of five dots)
		for (int k = 0; k < 5; k++) {
			float b = PI * 0.5 + TAU * float(k) / 5.0;
			d = min(d, max(length(p - 0.25 * vec2(cos(b), sin(b))) - 0.045, 0.0));
		}
	} else {
		d = 1e3;   // (three rings round a dot)
		for (int k = 0; k < 3; k++) {
			float b = PI * 0.5 + TAU * float(k) / 3.0;
			d = min(d, abs(length(p - 0.17 * vec2(cos(b), sin(b))) - 0.105));
		}
		d = min(d, max(length(p) - 0.035, 0.0));
	}
	return d;
}
// the shop's mark: a wide eye with a slit pupil, a horn curling up and out from each corner, three tears under it
float sigil(vec2 p) {
	float d = abs(max(length(p - vec2(0.0, -0.2)) - 0.33, length(p - vec2(0.0, 0.2)) - 0.33));
	d = min(d, max(length(p * vec2(2.6, 1.0)) - 0.11, 0.0) / 2.0);
	vec2 q = vec2(abs(p.x), p.y);
	d = min(d, arc(q, vec2(0.26, 0.22), 0.22, 2.86, 3.71));
	for (int k = 0; k < 3; k++) {
		d = min(d, max(length(p - vec2((float(k) - 1.0) * 0.14, -0.3 - (k == 1 ? 0.06 : 0.0))) - 0.035, 0.0));
	}
	return d;
}
void fragment() {
	vec2 sz = UV2;
	vec2 m = UV * sz;
	int seed = int(COLOR.a * 255.0 + 0.5);
	float edge = min(min(m.x, sz.x - m.x), min(m.y, sz.y - m.y));
	float rag = edge - 0.002 * vn(m * 260.0) - 0.001;
	if (rag < 0.0) {
		discard;
	}
	vec3 paper = COLOR.rgb * (0.86 + 0.2 * vn(m * 40.0 + float(seed)));
	paper *= 1.0 - 0.28 * smoothstep(0.6, 0.85, vn(m * 16.0 + 3.0 + float(seed)));
	paper = mix(paper * 0.35, paper, smoothstep(0.0, 0.008, rag));
	vec3 ink = hu(ivec2(seed, 9)) > 0.6 ? vec3(0.45, 0.04, 0.03) : vec3(0.09, 0.05, 0.04);
	float ink_w = 0.0;
	float mg = min(sz.x, sz.y) * 0.1;
	float fr = abs(edge - mg * 0.55);
	ink_w = max(ink_w, 1.0 - smoothstep(0.0006, 0.0011, fr));
	bool tall = sz.y > sz.x * 1.2;
	float L = tall ? sz.x * 0.3 : min(sz.y * 0.42, 0.05);
	float rh = L * 1.35;
	float rows = tall ? max(1.0, floor((sz.y - 2.0 * mg) / rh)) : 1.0;
	float ytop = sz.y * 0.5 + rows * rh * 0.5;
	float rf = (ytop - m.y) / rh;
	if (rf >= 0.0 && rf < rows) {
		float ri = floor(rf);
		float yc = ytop - (ri + 0.5) * rh;
		float x0 = mg * 1.3;
		float x1 = sz.x - mg * 1.3;
		bool wide = !tall && sz.x > sz.y * 2.2;
		if ((tall && ri == 0.0) || (wide && m.x < x0 + L * 1.4)) {
			vec2 c = tall ? vec2(sz.x * 0.5, yc) : vec2(x0 + L * 0.7, yc);
			ink_w = max(ink_w, 1.0 - smoothstep(0.035, 0.06, sigil((m - c) / L)));
		} else {
			if (wide) {
				x0 += L * 1.4;
			}
			float cw = L * 0.74;
			float n = floor((x1 - x0) / cw);
			float xs = x0 + (x1 - x0 - n * cw) * 0.5;
			float gx = (m.x - xs) / cw;
			if (gx >= 0.0 && gx < n) {
				vec2 q = vec2((fract(gx) - 0.5) * cw, m.y - yc) / L;
				ink_w = max(ink_w, 1.0 - smoothstep(0.035, 0.06, glyph(q, seed * 31 + int(ri) * 7 + int(floor(gx)))));
				float wave = yc - 0.36 * L + 0.045 * L * sin(m.x / L * 5.0 + float(seed));
				ink_w = max(ink_w, (1.0 - smoothstep(0.02 * L, 0.035 * L, abs(m.y - wave))));
			}
		}
	}
	vec3 col = mix(paper, ink, ink_w * 0.92);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
"""
