# Gallows and stocks (Ted's holy/unholy buildings, set 3, Dec 13: "gallows and stocks"): the town square's old
# punishments, kept cartoon-goofy for a family game: nobody is in them, there is no noose (only a cut, frayed rope end
# wrapped round the beam) and a little hangman's bell. "building" kinds, NOT walk-in: solid structures whose collision
# is what you see. Front +z, origin the bottom middle. Three kinds so map-makers can place them apart:
#   gallows       a timber platform 1.45 m up on a skirt of boards (solid: nothing to crawl under), a stair of six
#                 risers up its front right (closed strings, a smooth ramp under the treads to walk on, handrails
#                 outside the treads), rails round the deck, a trapdoor drawn shut (two leaves set 13 mm down, strap
#                 hinges), two uprights and a crooked crossbeam with knee braces and iron straps, the frayed rope end,
#                 and a bell on the beam's overhang. No lever (it would look usable and do nothing).
#   stocks        a pillory for two on a stout post on a stone dais: a lower board and two hinged upper halves with
#                 head and hand holes, strap hinges at the ends, a hasp and an iron padlock in the middle, a capped post.
#   pillory_cage  a gibbet: a post on a stepped stone base with a braced arm, an empty iron cage (shut, no door to
#                 open) hanging from it on a chain.
# Looks (every kind):
#   0 Weathered    grey oak, black iron with rust, limestone, a bronze bell.
#   1 Hellish      charred timber with faint embers in its cracks, ember-hot iron, basalt, horned finials, a horned
#                  skull crest on the gallows, horns on the cage.
#   2 Repentance   whitewashed timber worn to the grain, gilt iron, marble, haloed gold finials, a halo plaque with wings.
#   3 Medieval     (Ted, Dec 17: "another option to match the medieval style of buildings ... with the same wood and
#                  stonework so it matches better") the village buildings' own materials: their dark old oak in the
#                  village lumber shader (refined_models.gd), their iron, their coursed limestone (refined_masonry.gd's
#                  stone, refined_village_b.gd's colour); the shapes are look 0's.
# Nothing usable-looking but the stair (it works); no baked props (Ted's Market rule).
# Flicker safety: no lights; the embers (char cracks under 0.2 linear, hot iron under 0.5) pulse at 0.2 Hz, the
# basalt's cracks are the fountains' at alpha 0.85, the skull's eyes holy_lights' "glow". No two faces of one facing
# lie within 3 mm where they overlap (checked over every triangle by a scratch tool): stacked parts differ in depth.
# Materials: its own timber (weathered / charred / whitewashed, the game's wood grain) and iron (black / ember) shaders;
# fountains.gd's stone, gold, bronze and bone; playground.gd's rope; holy_lights.gd's glow.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const FT = preload("res://scripts/fountains.gd")
const HL = preload("res://scripts/holy_lights.gd")
const WG = preload("res://scripts/wood_grain.gd")

const KINDS := {"gallows": "Gallows (empty, climbable)", "stocks": "Stocks for two (pillory)",
		"pillory_cage": "Gibbet cage on a post (empty)"}
const LOOKS := ["Weathered: grey oak, black iron", "Hellish: charred timber, ember iron, horns",
		"Repentance: whitewash and gold, halo", "Medieval: the village's dark oak, iron and stone"]

# Vertex colours, as seen. Char's alpha: 1 - how much its cracks glow. Ember iron's alpha: 1 - heat.
const OAK := Color(0.5, 0.46, 0.41)
const CHAR := Color(0.14, 0.115, 0.1, 0.6)
const WASH := Color(0.94, 0.93, 0.89)
const IRON := Color(0.22, 0.21, 0.21)
const EMBER := Color(0.22, 0.16, 0.14, 0.8)
const HOT := Color(0.3, 0.14, 0.09, 0.2)
const GOLD := Color(0.96, 0.77, 0.36)
const LIME := Color(0.8, 0.78, 0.73)
const BASALT := Color(0.25, 0.24, 0.23, 0.85)
const MARBLE := Color(0.96, 0.95, 0.93)
const BRONZE := Color(0.62, 0.43, 0.24)
const HORN := Color(0.2, 0.16, 0.14)
const EYE := Color(1.0, 0.3, 0.06)
const SOCKET := Color(0.06, 0.05, 0.05)
# Look 3's: the village oak darkened to read like refined_village_a's timbers, refined_village_b.gd's IRON, its LIME in courses (ROWS)
const V_OAK := Color(0.36, 0.27, 0.2)
const V_IRON := Color(0.2, 0.2, 0.21)
const V_STONE := Color(0.64, 0.63, 0.6, 0.75)
# bucket -> the village's own material (loaded when first used: refined_models.gd reaches back to this file)
const VILLAGE := ["vtimber", "viron", "vstone"]

# bucket -> material: own shaders [shader, mode], fountains' stone modes, the rest borrowed.
const OWN := {"timber": ["wood", 0], "char": ["wood", 1], "white": ["wood", 2], "iron": ["iron", 0], "ember": ["iron", 1]}
const FT_MODES := {"lime": 0, "marble": 1, "basalt": 2, "gold": 3, "bronze": 5, "bone": 7}
const GLOWING := ["char", "ember", "basalt", "glow"]

# The gallows' plan (metres)
const DY := 1.45        # the deck's top
const DX := 1.5         # the deck's half width
const DZ0 := -1.4       # the deck's back edge
const PITCH := 0.17     # deck boards (6 mm gaps)
const NB := 14
const TX := 0.55        # the trapdoor's half width; boards TB0..TB1 are cut for it
const TB0 := 2
const TB1 := 6
const UX := 1.15        # the uprights
const RISE := DY / 6.0  # six risers up to the deck
const RUN := 0.3
const SL := 0.345       # the stair's strings (middles)
const SR := 1.4
const RAIL_X := 1.4     # the deck rails' line

static var _built := {}
static var _mats := {}
static var _shaders := {}
static var _sizes := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(_kind := "") -> Array:
	return LOOKS


# A kind's box over every look.
static func size(kind := "gallows") -> Vector3:
	if not KINDS.has(kind):
		kind = "gallows"
	if not _sizes.has(kind):
		var sz := Vector3.ZERO
		for look in LOOKS.size():
			var s: Vector3 = _data(kind, look)["size"]
			sz = Vector3(maxf(sz.x, s.x), maxf(sz.y, s.y), maxf(sz.z, s.z))
		_sizes[kind] = sz
	return _sizes[kind]


static func make(kind := "gallows", look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "gallows"
	look = clampi(look, 0, LOOKS.size() - 1)
	var d := _data(kind, look)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	root.set_meta("gallows_stocks", look)
	for e: Array in d["parts"]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.material_override = material(e[0])
		if e[0] in GLOWING:
			mi.set_meta("no_grime", true)
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	return root


# Every material these use (fx_warmup.gd can compile them before a round).
static func materials() -> Array:
	var out := []
	for b in OWN.keys() + FT_MODES.keys() + ["rope", "glow"] + VILLAGE:
		out.append(material(b))
	return out


static func material(bucket: String) -> Material:
	if FT_MODES.has(bucket):
		return FT.mat(FT_MODES[bucket])
	if bucket in ["char", "white", "vtimber"]:   # (Dec 24: finish2_b19_built.gd draws the other looks' woods)
		return load("res://scripts/finish2_b19_built.gd").wood(bucket)
	if bucket == "rope":
		return PG.mat("rope")
	if bucket == "glow":
		return HL.material("glow")
	match bucket:
		"vtimber": return load("res://scripts/refined_models.gd").lumber_mat()
		"viron": return load("res://scripts/refined_models.gd")._paint(Color.WHITE, 0.55, 0.55)
		"vstone": return load("res://scripts/refined_masonry.gd")._mat("stone")
	if not _mats.has(bucket):
		var e: Array = OWN.get(bucket, ["wood", 0])
		var m := ShaderMaterial.new()
		m.shader = _sh(e[0])
		m.set_shader_parameter("mode", e[1])
		_mats[bucket] = m
	return _mats[bucket]


static func _sh(key: String) -> Shader:
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of((TIMBER_SHADER if key == "wood" else IRON_SHADER).replace("#BUMP", PG._BUMP).replace("#GRAIN", WG.GLSL))
		_shaders[key] = s
	return _shaders[key]


static func _data(kind: String, look: int) -> Dictionary:
	var key := "%s|%d" % [kind, look]
	if not _built.has(key):
		_built[key] = _build(kind, look)
	return _built[key]


static func _pal(look: int) -> Dictionary:
	match look:
		3:
			return {"wood": "vtimber", "wc": V_OAK, "iron": "viron", "ic": V_IRON, "hot": V_IRON, "stone": "vstone", "sc": V_STONE,
					"rope": Color(0.6, 0.5, 0.36), "bell": "bronze", "bc": BRONZE}
		1:
			return {"wood": "char", "wc": CHAR, "iron": "ember", "ic": EMBER, "hot": HOT, "stone": "basalt", "sc": BASALT,
					"rope": Color(0.3, 0.22, 0.15), "bell": "ember", "bc": Color(0.24, 0.15, 0.12, 0.5)}
		2:
			return {"wood": "white", "wc": WASH, "iron": "gold", "ic": GOLD, "hot": GOLD, "stone": "marble", "sc": MARBLE,
					"rope": Color(0.93, 0.85, 0.66), "bell": "gold", "bc": GOLD}
	return {"wood": "timber", "wc": OAK, "iron": "iron", "ic": IRON, "hot": IRON, "stone": "lime", "sc": LIME,
			"rope": Color(0.66, 0.56, 0.4), "bell": "bronze", "bc": BRONZE}


static func _build(kind: String, look: int) -> Dictionary:
	var k: PG.Kit = PG.Kit.new() if look == 0 else load("res://scripts/finish2_b19_built.gd").WoodKit.new()
	var P := _pal(look)
	P["look"] = look
	var rng := RandomNumberGenerator.new()
	rng.seed = 51723 + look * 131 + KINDS.keys().find(kind) * 17
	P["rng"] = rng
	match kind:
		"stocks": _stocks(k, P)
		"pillory_cage": _cage(k, P)
		_: _gallows(k, P)
	var d: Dictionary = k.done()
	var box := AABB()
	var first := true
	for e: Array in d["parts"]:
		var bb: AABB = (e[1] as ArrayMesh).get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	var hx := maxf(absf(box.position.x), absf(box.end.x))
	var hz := maxf(absf(box.position.z), absf(box.end.z))
	return {"parts": d["parts"], "shapes": d["shapes"], "size": Vector3(hx * 2.0, box.end.y, hz * 2.0)}


# ---------------------------------------------------------------- the gallows

static func _gallows(k, P: Dictionary) -> void:
	var zf := DZ0 + NB * PITCH - 0.006   # the deck's front edge (0.974)
	var uz := DZ0 + (TB0 + TB1 + 1) * PITCH * 0.5 - 0.003   # the uprights and the trapdoor's middle
	# the body under the deck: stone pads, corner posts, a skirt of upright boards, one diagonal brace a face
	k.box_shape(Vector3(0, DY * 0.5, (DZ0 + zf) * 0.5), Vector3(DX * 2.0, DY, zf - DZ0))
	var cz := [DZ0 + 0.1, zf - 0.1]
	for sx: float in [-1.0, 1.0]:
		for z: float in cz:
			_blk(k, P["stone"], Vector3(sx * 1.4, 0.06, z), Vector3(0.3, 0.12, 0.3), _sc(P), Basis(), false, 0.02)
			_blk(k, P["wood"], Vector3(sx * 1.4, 0.1 + (DY - 0.16) * 0.5, z), Vector3(0.16, DY - 0.16, 0.16), _wc(P), Basis(), false)
	var sk_y0 := 0.02
	var sk_y1 := DY - 0.062
	for sx: float in [-1.0, 1.0]:   # the sides
		_skirt(k, P, Vector3(sx * 1.44, 0, 0), Vector3.BACK, cz[0] + 0.08, cz[1] - 0.08, sk_y0, sk_y1)
		_brace(k, P, Vector3(sx * 1.465, 0, 0), Vector3.BACK, cz[0] + 0.1, cz[1] - 0.1, sk_y0 + 0.1, sk_y1 - 0.1, sx > 0)
	_skirt(k, P, Vector3(0, 0, DZ0 + 0.06), Vector3.RIGHT, -1.32, 1.32, sk_y0, sk_y1)
	_brace(k, P, Vector3(0, 0, DZ0 + 0.035), Vector3.RIGHT, -1.3, 1.3, sk_y0 + 0.1, sk_y1 - 0.1, false)
	_skirt(k, P, Vector3(0, 0, zf - 0.06), Vector3.RIGHT, -1.32, 1.32, sk_y0, sk_y1)
	_brace(k, P, Vector3(0, 0, zf - 0.035), Vector3.RIGHT, -1.3, 0.24, sk_y0 + 0.1, sk_y1 - 0.1, true)
	# deck boards, cut round the trapdoor
	for i in NB:
		var z0 := DZ0 + i * PITCH
		var z1 := z0 + PITCH - 0.006
		var spans := [[-DX, -TX], [TX, DX]] if i >= TB0 and i <= TB1 else [[-DX, DX]]
		for sp: Array in spans:
			_blk(k, P["wood"], Vector3((sp[0] + sp[1]) * 0.5, DY - 0.03, (z0 + z1) * 0.5), Vector3(sp[1] - sp[0], 0.06, z1 - z0), _wc(P), Basis(), false, 0.008)
	# the trapdoor: two leaves of planks across the deck's, 13 mm down, strap hinges on their outer edges
	var tz0 := DZ0 + TB0 * PITCH + 0.008
	var tz1 := DZ0 + (TB1 + 1) * PITCH - 0.014
	var ty := DY - 0.013
	for sx: float in [-1.0, 1.0]:
		for j in 3:
			var x0 := 0.004 + j * 0.1793
			var x1 := x0 + 0.1743
			if j == 2:
				x1 = TX - 0.008
			_blk(k, P["wood"], Vector3(sx * (x0 + x1) * 0.5, ty - 0.025, (tz0 + tz1) * 0.5), Vector3(x1 - x0, 0.05, tz1 - tz0), _wc(P).darkened(0.05), Basis(), false, 0.008)
		for z: float in [tz0 + 0.16, tz1 - 0.16]:
			var c := Vector3(sx * (TX - 0.008 - 0.19), ty + 0.003, z)
			k.cbox(k.st(P["iron"]), c, Vector3(0.38, 0.01, 0.06), 0.003, P["ic"])
			for f: float in [0.06, 0.26]:
				_rivet(k, P, Vector3(sx * (TX - 0.008 - f), ty + 0.008, z), Vector3.UP, 0.011)
			k.bar(k.st(P["iron"]), Vector3(sx * TX, DY - 0.006, z - 0.045), Vector3(sx * TX, DY - 0.006, z + 0.045), 0.015, P["ic"], 10)
	# rails round the deck, open at the stair (front right)
	var back := DZ0 + 0.07
	var front := zf - 0.074
	var runs := [[Vector3(-RAIL_X, 0, back), Vector3(0, 0, back), Vector3(RAIL_X, 0, back)],
			[Vector3(-RAIL_X, 0, back), Vector3(-RAIL_X, 0, -0.22), Vector3(-RAIL_X, 0, front)],
			[Vector3(RAIL_X, 0, back), Vector3(RAIL_X, 0, -0.22), Vector3(RAIL_X, 0, front)],
			[Vector3(-RAIL_X, 0, front), Vector3(-0.53, 0, front), Vector3(SL, 0, front)]]
	var posts := {}
	for run: Array in runs:
		for p: Vector3 in run:
			posts[p] = true
		for j in run.size() - 1:
			_rail_pair(k, P, run[j], run[j + 1])
		var a: Vector3 = run[0]
		var b: Vector3 = run[run.size() - 1]
		var along := (b - a).normalized()
		k.box_shape((a + b) * 0.5 + Vector3(0, DY + 0.5, 0), Vector3(0.1, 1.0, a.distance_to(b) + 0.1), Basis(Vector3.UP.cross(along), Vector3.UP, along))
	for p: Vector3 in posts:
		_rail_post(k, P, p)
	_stair(k, P, zf, front)
	# the uprights, the crooked crossbeam, knee braces, iron straps
	var y_l := 4.0   # the beam's middle at x = -1.7 and 1.7: a cartoon tilt
	var y_r := 4.08
	var beam_y := func(x: float) -> float: return lerpf(y_l, y_r, (x + 1.7) / 3.4)
	for sx: float in [-1.0, 1.0]:
		var top := 4.35 if sx < 0 else 4.4
		_beam(k, P, Vector3(sx * UX, DY - 0.1, uz), Vector3(sx * UX, top, uz), 0.22, 0.22, false)
		k.box_shape(Vector3(sx * UX, (DY + top) * 0.5, uz), Vector3(0.22, top - DY, 0.22))
		_finial(k, P, Vector3(sx * UX, top, uz), 0.22)
		# knee brace from the post's inner face up under the beam
		var bx := sx * 0.5
		_beam(k, P, Vector3(sx * (UX - 0.06), 3.35, uz), Vector3(bx, float(beam_y.call(bx)) - 0.07, uz), 0.12, 0.1, true, Vector3.UP)
		# straps: up each post's front and back, along the beam's front and back beside it
		for f: float in [-1.0, 1.0]:
			var pz := uz + f * 0.114
			k.cbox(k.st(P["iron"]), Vector3(sx * UX, 3.98, pz), Vector3(0.08, 0.56, 0.012), 0.003, P["ic"])
			for y: float in [3.76, 3.98, 4.2]:
				_rivet(k, P, Vector3(sx * UX, y, pz + f * 0.006), Vector3.BACK * f, 0.014)
			var x0 := sx * (UX - 0.13)
			var x1 := sx * (UX - 0.52)
			var y0: float = beam_y.call(x0)
			var y1: float = beam_y.call(x1)
			var bz := uz + f * 0.105
			var d := (Vector3(x1, y1, bz) - Vector3(x0, y0, bz)).normalized()
			k.cbox(k.st(P["iron"]), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, bz), Vector3(0.39, 0.07, 0.014), 0.003, P["ic"],
					Basis(d, Vector3.BACK.cross(d).normalized(), Vector3.BACK))
			for t: float in [0.15, 0.5, 0.85]:
				var rp := Vector3(lerpf(x0, x1, t), lerpf(y0, y1, t), bz + f * 0.007)
				_rivet(k, P, rp, Vector3.BACK * f, 0.013)
	_beam(k, P, Vector3(-1.7, y_l, uz), Vector3(1.7, y_r, uz), 0.2, 0.24, true, Vector3.UP)
	# the frayed rope end wrapped round the beam's middle
	_rope_end(k, P, Vector3(0.35, float(beam_y.call(0.35)), uz), 0.1, 0.12)
	# the bell under the right overhang, and the crest on the beam's middle
	_bell(k, P, Vector3(1.53, float(beam_y.call(1.53)) - 0.12, uz))
	var crest := Vector3(0, float(beam_y.call(0.0)) + 0.12, uz)
	match int(P["look"]):
		1:
			var sc := 0.6
			FT._skull(k, Transform3D(Basis(), crest + Vector3(0, 0.31 * sc + 0.005, 0.02)), EYE, sc)
		2:
			_plaque(k, P, crest + Vector3(0, 0.2, 0), 0.4, true)
	# (no lever: lead, Dec 13: one that did nothing broke Ted's rule that nothing looks usable unless it works;
	# a map can stand a real power_lever_floor_medieval beside it. `_lever` is kept below, unused.)


# Upright skirt boards in a plane through `c`, along `along` from a to b (metres along it), y0..y1.
static func _skirt(k, P: Dictionary, c: Vector3, along: Vector3, a: float, b: float, y0: float, y1: float) -> void:
	var w := 0.19
	var n := int(ceil((b - a) / (w + 0.006)))
	var step := (b - a) / n
	var nrm := along.cross(Vector3.UP)
	var bas := Basis(along, Vector3.UP, nrm) if nrm.dot(Vector3.BACK) + nrm.dot(Vector3.RIGHT) >= 0.0 else Basis(-along, Vector3.UP, -nrm)
	for i in n:
		var m := a + step * (i + 0.5)
		var pc := c + along * m + Vector3.UP * (y0 + y1) * 0.5
		_blk(k, P["wood"], pc, Vector3(step - 0.006, y1 - y0, 0.03), _wc(P), bas, false, 0.008)


# One diagonal brace across a skirt face (proud of it by 2.5 cm), a..b along it, y0..y1, rising toward b (or a).
static func _brace(k, P: Dictionary, c: Vector3, along: Vector3, a: float, b: float, y0: float, y1: float, to_b: bool) -> void:
	var p0 := c + along * a + Vector3.UP * (y0 if to_b else y1)
	var p1 := c + along * b + Vector3.UP * (y1 if to_b else y0)
	var d := (p1 - p0).normalized()
	var nrm := along.cross(Vector3.UP).normalized()
	var bas := Basis(d, nrm.cross(d).normalized(), nrm)
	if bas.determinant() < 0.0:
		bas = Basis(d, -nrm.cross(d).normalized(), nrm)
	_blk(k, P["wood"], (p0 + p1) * 0.5, Vector3(p0.distance_to(p1), 0.14, 0.02), _wc(P), bas, false, 0.006)


# A deck rail post (on the deck, 1 m tall) and its cap.
static func _rail_post(k, P: Dictionary, p: Vector3) -> void:
	_blk(k, P["wood"], Vector3(p.x, DY + 0.49, p.z), Vector3(0.1, 1.02, 0.1), _wc(P), Basis(), false)
	_cap(k, P, Vector3(p.x, DY + 1.0, p.z), 0.1)


# A small post's cap: a chamfered cap (weathered), an iron cap and spike (hellish), a gold ball (repentance).
static func _cap(k, P: Dictionary, top: Vector3, w: float) -> void:
	match int(P["look"]):
		1:
			k.cbox(k.st(P["iron"]), top + Vector3(0, 0.01, 0), Vector3(w + 0.024, 0.03, w + 0.024), 0.006, P["ic"])
			FT._taper(k, k.st(P["iron"]), [top + Vector3(0, 0.024, 0), top + Vector3(0, 0.07, 0), top + Vector3(0, 0.13, 0)],
					[w * 0.28, w * 0.16, 0.0], P["hot"], 8)
		2:
			k.blob(k.st("gold"), top + Vector3(0, 0.045, 0), Vector3.ONE * w * 0.5, GOLD, 7, 12)
		_:
			k.cbox(k.st(P["wood"]), top + Vector3(0, 0.01, 0), Vector3(w + 0.03, 0.035, w + 0.03), 0.01, _wc(P))


# Top and middle rails between two deck posts (1 cm into each).
static func _rail_pair(k, P: Dictionary, a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	var a2 := a + d * 0.04
	var b2 := b - d * 0.04
	_beam(k, P, a2 + Vector3(0, DY + 0.93, 0), b2 + Vector3(0, DY + 0.93, 0), 0.06, 0.07, false)
	_beam(k, P, a2 + Vector3(0, DY + 0.48, 0), b2 + Vector3(0, DY + 0.48, 0), 0.04, 0.05, false)


# The stair up the front right: closed strings, treads and risers between them, a smooth ramp under the treads to walk
# on (as the angel school's), handrails over the strings meeting the deck's posts.
static func _stair(k, P: Dictionary, zf: float, post_z: float) -> void:
	var nose := func(i: int) -> float: return zf + (6 - i) * RUN   # step i's nosing (z), top i * RISE
	var line := func(z: float) -> float: return DY - (z - zf) * RISE / RUN
	var x0 := SL + 0.025
	var x1 := SR - 0.025
	for i in range(1, 6):
		var zn: float = nose.call(i)
		var yt := i * RISE
		_blk(k, P["wood"], Vector3((x0 + x1) * 0.5, yt - 0.025, zn - RUN * 0.5 - 0.015), Vector3(x1 - x0, 0.05, RUN + 0.07), _wc(P), Basis(), false, 0.01)
		var ry0 := (i - 1) * RISE
		_blk(k, P["wood"], Vector3((x0 + x1) * 0.5, (ry0 + yt - 0.05) * 0.5, zn - 0.035), Vector3(x1 - x0, yt - 0.05 - ry0, 0.03), _wc(P).darkened(0.08), Basis(), false, 0.006)
		k.box_shape(Vector3((x0 + x1) * 0.5, (yt - 0.03) * 0.5, zn - RUN * 0.5), Vector3(x1 - x0, yt - 0.03, RUN))   # (its front top edge on the ramp)
	# the ramp: its top through the nosings, from the first step's up to the deck's edge
	var p1 := Vector3((x0 + x1) * 0.5, 0.0, nose.call(1) + (RISE - 0.03) * RUN / RISE)   # (3 cm under the nosings, down to the ground: feet float at most 21 cm over a tread)
	var p2 := Vector3((x0 + x1) * 0.5, DY, zf)
	var d := (p2 - p1).normalized()
	var n := Vector3.RIGHT.cross(d)
	var T := 0.6
	k.box_shape((p1 + p2) * 0.5 - n * T * 0.5, Vector3(x1 - x0 + 0.1, T, p1.distance_to(p2)), Basis(Vector3.RIGHT, n, -d))
	# the strings: a sloped board each side, cut level at the ground and upright at both ends
	var zs0 := zf - 0.045
	var zs1: float = nose.call(1) + 0.05
	for sx: float in [SL, SR]:
		var outline := PackedVector2Array([Vector2(zs0, line.call(zs0) - 0.22), Vector2(zs0, line.call(zs0) + 0.12),
				Vector2(zs1, line.call(zs1) + 0.12), Vector2(zs1, 0.0)])
		var zg := zf + (DY - 0.22) * RUN / RISE   # where the string's underside meets the ground
		if zg < zs1:
			outline.insert(4, Vector2(zg, 0.0))
		else:
			outline[3] = Vector2(zs1, maxf(line.call(zs1) - 0.22, 0.0))
		var xf := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(sx, 0, 0))
		k.grain_on = true
		k.g_c = Vector3(sx, line.call((zs0 + zs1) * 0.5), (zs0 + zs1) * 0.5)
		k.g_l = d
		k.g_off = WG.offset_for(k.g_c)
		_slab(k, k.st(P["wood"]), xf, outline, 0.05, _wc(P))
		k.grain_on = false
		# its handrail: a post at the foot, a rail up to the deck's post
		var zb := zs1 - 0.12
		var yb: float = line.call(zb) + 0.1
		var rail_top := yb + 0.85
		_blk(k, P["wood"], Vector3(sx, (yb + rail_top) * 0.5, zb), Vector3(0.09, rail_top - yb + 0.04, 0.09), _wc(P), Basis(), false)
		_cap(k, P, Vector3(sx, rail_top + 0.02, zb), 0.09)
		var deck_post := Vector3(sx if sx < 1.0 else RAIL_X, DY + 0.93, post_z)
		_beam(k, P, Vector3(sx, rail_top - 0.05, zb - 0.04), deck_post + Vector3(0, 0, 0.04), 0.06, 0.07, false)
		var mid := Vector3(sx, (rail_top - 0.05 + deck_post.y) * 0.5 - 0.42, (zb + post_z) * 0.5)
		var rd := (deck_post - Vector3(sx, rail_top - 0.05, zb)).normalized()
		var rn := Vector3.RIGHT.cross(rd)
		k.box_shape(mid, Vector3(0.09, 0.95, deck_post.distance_to(Vector3(sx, rail_top, zb)) + 0.1), Basis(Vector3.RIGHT, rn, -rd))
		k.box_shape(Vector3(sx, (yb + rail_top) * 0.5, zb), Vector3(0.09, rail_top - yb, 0.09))


# The frayed end of a cut rope: three turns round the beam (half sizes hw across, hh up) at c, a short tail hanging
# from under it, its strands splayed where it was cut.
static func _rope_end(k, P: Dictionary, c: Vector3, hw: float, hh: float) -> void:
	var s: SurfaceTool = k.st("rope")
	var col: Color = P["rope"]
	var r := 0.026
	for t in 3:
		var x := c.x + (t - 1) * 0.056
		var pts := []
		for i in 16:
			var a := TAU * i / 16.0
			var v := Vector2(cos(a), sin(a))
			var q := Vector2(signf(v.x) * pow(absf(v.x), 0.45), signf(v.y) * pow(absf(v.y), 0.45))   # a rounded box
			pts.append(Vector3(x + (i - 8) * 0.0007, c.y + q.y * (hh + r * 0.9), c.z + q.x * (hw + r * 0.9)))
		k.tube(s, pts, r, col, 8, false, true)
	var y0 := c.y - hh - r * 1.6
	var tail := [Vector3(c.x + 0.056, y0 + 0.02, c.z), Vector3(c.x + 0.05, y0 - 0.1, c.z + 0.01), Vector3(c.x + 0.035, y0 - 0.25, c.z + 0.02),
			Vector3(c.x + 0.03, y0 - 0.36, c.z + 0.015)]
	k.tube(s, tail, r, col, 8, false)
	# a whipping band just above the cut, then the strands fanning out
	var end: Vector3 = tail[3]
	k.torus(s, end + Vector3(0, 0.035, 0), Vector3.UP, r, 0.008, col.darkened(0.25), 10, 5)
	var rng: RandomNumberGenerator = P["rng"]
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var o := Vector3(cos(a), 0, sin(a))
		var tip := end + o * (0.05 + rng.randf() * 0.025) + Vector3(0, -0.07 - rng.randf() * 0.05, 0)
		FT._taper(k, s, [end + o * r * 0.5 + Vector3(0, 0.01, 0), end + o * 0.03 + Vector3(0, -0.03, 0), tip], [0.012, 0.009, 0.0], col.lightened(0.06), 5)


# A small bell hanging from a strap under the beam (top of the strap at `top`).
static func _bell(k, P: Dictionary, top: Vector3) -> void:
	var ir: SurfaceTool = k.st(P["iron"])
	k.cbox(ir, top + Vector3(0, -0.05, 0), Vector3(0.035, 0.12, 0.05), 0.006, P["ic"])
	k.torus(ir, top + Vector3(0, -0.13, 0), Vector3.BACK, 0.032, 0.01, P["ic"], 12, 5)
	var at := top + Vector3(0, -0.43, 0)
	var bc: Color = P["bc"]
	k.lathe(k.st(P["bell"]), [[0.0, 0.235, bc], [0.055, 0.225], [0.068, 0.16], [0.088, 0.08], [0.118, 0.012], [0.125, 0.0, null, true],
			[0.137, 0.0, null, true], [0.131, 0.03, null, true], [0.1, 0.09], [0.085, 0.17], [0.078, 0.23], [0.055, 0.27], [0.0, 0.282]], 18, at)
	k.blob(k.st(P["bell"]), at + Vector3(0, 0.29, 0), Vector3(0.03, 0.02, 0.03), bc, 4, 8)
	k.bar(ir, at + Vector3(0, 0.23, 0), at + Vector3(0, 0.06, 0), 0.008, P["ic"], 6)
	k.blob(ir, at + Vector3(0, 0.04, 0), Vector3.ONE * 0.03, P["ic"], 5, 8)


# The lever: a block on the deck with iron cheeks, the lever leaning forward, a wooden grip.
static func _lever(k, P: Dictionary, at: Vector3) -> void:
	_blk(k, P["wood"], at + Vector3(0, 0.08, 0), Vector3(0.22, 0.16, 0.36), _wc(P), Basis(), true)
	for sx: float in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.RIGHT * -sx), at + Vector3(sx * 0.116, 0, 0))
		if xf.basis.determinant() < 0.0:
			xf.basis = Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT * -sx)
		var outline := PackedVector2Array()
		outline.append(Vector2(-0.15, 0.03))
		outline.append(Vector2(0.15, 0.03))
		for i in 7:
			var a := PI * 0.15 + PI * 0.7 * i / 6.0
			outline.append(Vector2(cos(a) * 0.2, 0.08 + sin(a) * 0.2))
		outline.reverse()
		_slab(k, k.st(P["iron"]), xf, outline, 0.012, P["ic"])
	var pivot := at + Vector3(0, 0.12, -0.02)
	k.bar(k.st(P["iron"]), pivot + Vector3(-0.14, 0, 0), pivot + Vector3(0.14, 0, 0), 0.02, P["ic"], 10)
	var tip := pivot + Vector3(0, 0.78, 0.26)
	k.bar(k.st(P["iron"]), pivot, tip, 0.022, P["ic"], 10)
	var dir := (tip - pivot).normalized()
	k.bar(k.st(P["wood"]), tip - dir * 0.02, tip + dir * 0.16, 0.034, _wc(P), 12)
	k.blob(k.st(P["iron"]), tip + dir * 0.18, Vector3.ONE * 0.04, P["hot"], 6, 10)
	var mid := (pivot + tip) * 0.5
	k.box_shape(mid, Vector3(0.07, 0.07, pivot.distance_to(tip) + 0.2), Basis(Vector3.RIGHT, dir.cross(Vector3.RIGHT), dir).orthonormalized())


# ---------------------------------------------------------------- the stocks

static func _stocks(k, P: Dictionary) -> void:
	var sy := 1.45   # the joint between the boards
	var bz := 0.086  # the boards' middle (10 cm thick, in front of the post)
	_blk(k, P["stone"], Vector3(0, 0.1, 0), Vector3(1.9, 0.2, 1.1), _sc(P), Basis(), true, 0.03)
	_blk(k, P["stone"], Vector3(0, 0.24, -0.06), Vector3(0.5, 0.08, 0.5), _sc(P).darkened(0.04), Basis(), true, 0.02)
	_beam(k, P, Vector3(0, 0.22, -0.06), Vector3(0, 2.25, -0.06), 0.2, 0.2, true)
	_finial(k, P, Vector3(0, 2.25, -0.06), 0.2)
	# the boards: one lower, two upper halves meeting over the post, with head and hand holes on the joint
	var holes := [[-0.87, 0.062], [-0.55, 0.125], [-0.23, 0.062], [0.23, 0.062], [0.55, 0.125], [0.87, 0.062]]
	var low := PackedVector2Array([Vector2(-1.15, sy - 0.25), Vector2(1.15, sy - 0.25), Vector2(1.15, sy - 0.003)])
	for h in range(holes.size() - 1, -1, -1):
		var cx: float = holes[h][0]
		var r: float = holes[h][1]
		for i in 13:
			var a := -PI * i / 12.0
			low.append(Vector2(cx + cos(a) * r, sy - 0.003 + sin(a) * r))
	low.append(Vector2(-1.15, sy - 0.003))
	var xf := Transform3D(Basis(), Vector3(0, 0, bz))
	_wood_slab(k, P, xf, low, 0.1, Vector3(0, sy - 0.12, bz))
	for sx: float in [-1.0, 1.0]:
		var up := PackedVector2Array([Vector2(0.004, sy + 0.003)])
		for h: Array in holes.slice(3):   # (out from the middle; mirrored for the left half)
			var cx: float = h[0]
			var r: float = h[1]
			for i in 13:
				var a := PI - PI * i / 12.0
				up.append(Vector2(cx + cos(a) * r, sy + 0.003 + sin(a) * r))
		up.append_array([Vector2(1.15, sy + 0.003), Vector2(1.15, sy + 0.25), Vector2(0.004, sy + 0.25)])
		if sx < 0.0:
			for i in up.size():
				up[i] = Vector2(-up[i].x, up[i].y)
		_wood_slab(k, P, xf, up, 0.1, Vector3(sx * 0.57, sy + 0.12, bz))
		# a strap hinge over each outer end, its knuckle on the joint
		var hx := sx * 1.04
		k.cbox(k.st(P["iron"]), Vector3(hx, sy, bz + 0.054), Vector3(0.07, 0.42, 0.012), 0.003, P["ic"])
		k.bar(k.st(P["iron"]), Vector3(hx - 0.045, sy, bz + 0.066), Vector3(hx + 0.045, sy, bz + 0.066), 0.017, P["ic"], 10)
		for y: float in [sy - 0.16, sy - 0.07, sy + 0.07, sy + 0.16]:
			_rivet(k, P, Vector3(hx, y, bz + 0.06), Vector3.BACK, 0.013)
		# bolts through the lower board into the post
		_rivet(k, P, Vector3(sx * 0.06, sy - 0.17, bz + 0.05), Vector3.BACK, 0.02)
	k.box_shape(Vector3(0, sy, bz), Vector3(2.3, 0.5, 0.1))
	# the hasp over the middle, the staple and the padlock hanging from it
	var ir: SurfaceTool = k.st(P["iron"])
	k.cbox(ir, Vector3(0, sy + 0.08, bz + 0.057), Vector3(0.1, 0.2, 0.014), 0.004, P["ic"])
	for x: float in [-0.03, 0.03]:
		_rivet(k, P, Vector3(x, sy + 0.15, bz + 0.064), Vector3.BACK, 0.012)
	k.torus(ir, Vector3(0, sy - 0.02, bz + 0.075), Vector3.RIGHT, 0.022, 0.007, P["ic"], 12, 5)
	var lock: String = "gold" if P["look"] == 2 else P["iron"]
	var lc: Color = GOLD if P["look"] == 2 else P["hot"]
	var lp := Vector3(0, sy - 0.12, bz + 0.075)
	var sh := []
	for i in 11:
		var a := PI * i / 10.0
		sh.append(lp + Vector3(cos(a) * 0.032, 0.05 + sin(a) * 0.05, 0))
	k.tube(k.st(lock), sh, 0.009, lc, 8)
	k.cbox(k.st(lock), lp, Vector3(0.1, 0.1, 0.04), 0.012, lc)
	k.blob(k.st(lock), lp + Vector3(0, -0.05, 0), Vector3(0.05, 0.02, 0.02), lc, 4, 10)
	k.blob(k.st(P["iron"] if P["look"] != 1 else "bone"), lp + Vector3(0, -0.005, 0.021), Vector3(0.009, 0.016, 0.004), SOCKET, 4, 8)
	if P["look"] == 2:
		_plaque(k, P, Vector3(0, 1.98, 0.06), 0.34, false)


# ---------------------------------------------------------------- the gibbet cage

static func _cage(k, P: Dictionary) -> void:
	var px := -0.62   # the post
	var cx := 0.72    # the cage
	_blk(k, P["stone"], Vector3(px, 0.11, 0), Vector3(0.9, 0.22, 0.9), _sc(P), Basis(), true, 0.03)
	_blk(k, P["stone"], Vector3(px, 0.3, 0), Vector3(0.58, 0.18, 0.58), _sc(P).darkened(0.04), Basis(), true, 0.025)
	_beam(k, P, Vector3(px, 0.37, 0), Vector3(px, 4.0, 0), 0.24, 0.24, true)
	_finial(k, P, Vector3(px, 4.0, 0), 0.24)
	var arm_y := 3.62
	_beam(k, P, Vector3(px - 0.08, arm_y, 0), Vector3(cx + 0.24, arm_y + 0.02, 0), 0.16, 0.2, true, Vector3.UP)
	_beam(k, P, Vector3(px + 0.1, 2.9, 0), Vector3(px + 0.75, arm_y - 0.09, 0), 0.11, 0.1, true, Vector3.UP)
	for f: float in [-1.0, 1.0]:   # straps over the joint
		k.cbox(k.st(P["iron"]), Vector3(px + 0.3, arm_y + 0.004, f * 0.086), Vector3(0.6, 0.08, 0.012), 0.003, P["ic"])
		k.cbox(k.st(P["iron"]), Vector3(px, arm_y - 0.17, f * 0.126), Vector3(0.08, 0.5, 0.012), 0.003, P["ic"])
		for x: float in [0.08, 0.3, 0.52]:
			_rivet(k, P, Vector3(px + x, arm_y + 0.004, f * 0.093), Vector3.BACK * f, 0.013)
		for y: float in [-0.36, -0.17]:
			_rivet(k, P, Vector3(px, arm_y + y, f * 0.133), Vector3.BACK * f, 0.013)
	if P["look"] == 2:
		_plaque(k, P, Vector3(px, 2.35, 0.13), 0.34, false)
	# the eye bolt under the arm's end and the chain down to the cage
	var ir: SurfaceTool = k.st(P["iron"])
	var eye_y := arm_y - 0.1 + 0.02 * (cx - px + 0.08) / (cx + 0.32 - px)
	k.torus(ir, Vector3(cx, eye_y - 0.05, 0), Vector3.BACK, 0.04, 0.012, P["ic"], 12, 5)
	var cy0 := 0.55          # the cage's floor
	var top := cy0 + 1.75
	var hang := top + 0.14
	HL._chain(k, ir, Vector3(cx, eye_y - 0.12, 0), Vector3(cx, hang + 0.05, 0), 0.04, 0.011, P["ic"])
	k.box_shape(Vector3(cx, (eye_y + hang) * 0.5, 0), Vector3(0.07, eye_y - hang, 0.07))
	# the cage: a bellied basket of bars on a floor plate, three bands, a dome to a hanger ring
	var prof := [[0.0, 0.27], [0.12, 0.33], [0.45, 0.37], [0.85, 0.36], [1.2, 0.33], [1.45, 0.26], [1.6, 0.16], [1.72, 0.05]]
	var bars := 12
	var bar_c: Color = P["ic"]
	for j in bars:
		var a := TAU * (j + 0.5) / bars
		var pts := []
		for p: Array in prof:
			pts.append(Vector3(cx + cos(a) * float(p[1]), cy0 + float(p[0]), sin(a) * float(p[1])))
		k.tube(ir, pts, 0.013, bar_c, 7)
	for p: Array in [[0.12, 0.33], [0.85, 0.36], [1.45, 0.26]]:
		var r: float = p[1]
		var y: float = cy0 + float(p[0])
		k.lathe(ir, [[r + 0.012, y - 0.022, P["ic"]], [r + 0.012, y + 0.022, null, true], [r - 0.006, y + 0.022, null, true],
				[r - 0.006, y - 0.022, null, true], [r + 0.012, y - 0.022, null, true]], 32, Vector3(cx, 0, 0))
	k.lathe(ir, [[0.0, cy0 - 0.03, P["ic"]], [0.3, cy0 - 0.03, null, true], [0.3, cy0 + 0.0, null, true], [0.0, cy0 + 0.0, null, true]], 28, Vector3(cx, 0, 0))
	k.blob(ir, Vector3(cx, top, 0), Vector3(0.07, 0.05, 0.07), P["hot"], 6, 10)
	k.torus(ir, Vector3(cx, hang, 0), Vector3.BACK, 0.05, 0.013, P["ic"], 12, 5)
	k.cyl_shape(Vector3(cx, cy0 + 0.86, 0), 0.38, 1.8)
	# a padlock on the middle band, at the front (the cage stays shut)
	var lp := Vector3(cx, cy0 + 0.76, 0.37)
	var lock: String = "gold" if P["look"] == 2 else P["iron"]
	var lc: Color = GOLD if P["look"] == 2 else P["hot"]
	var sh := []
	for i in 11:
		var a := PI * i / 10.0
		sh.append(lp + Vector3(cos(a) * 0.028, 0.045 + sin(a) * 0.045, 0))
	k.tube(k.st(lock), sh, 0.008, lc, 8)
	k.cbox(k.st(lock), lp + Vector3(0, 0, 0.01), Vector3(0.085, 0.085, 0.035), 0.01, lc)
	match int(P["look"]):
		1:   # horns on the cage's dome
			for sx: float in [-1.0, 1.0]:
				var b := Vector3(cx + sx * 0.12, cy0 + 1.6, 0)
				FT._taper(k, k.st("bone"), [b, b + Vector3(sx * 0.12, 0.05, 0), b + Vector3(sx * 0.22, 0.17, -0.02),
						b + Vector3(sx * 0.22, 0.31, 0.02), b + Vector3(sx * 0.16, 0.38, 0.07)], [0.045, 0.04, 0.03, 0.017, 0.0], HORN, 9)
		2:   # a halo floating over it
			k.torus(k.st("gold"), Vector3(cx, top + 0.36, 0), Vector3.UP, 0.2, 0.018, GOLD, 32, 6)


# ---------------------------------------------------------------- shared parts

# A big post's top: a pyramid cap (weathered), an iron cap with two horns (hellish), a gold ball under a halo.
static func _finial(k, P: Dictionary, top: Vector3, w: float) -> void:
	match int(P["look"]):
		1:
			k.cbox(k.st(P["iron"]), top + Vector3(0, 0.02, 0), Vector3(w + 0.03, 0.05, w + 0.03), 0.008, P["ic"])
			for sx: float in [-1.0, 1.0]:
				var b := top + Vector3(sx * w * 0.25, 0.04, 0)
				var s := w / 0.22
				FT._taper(k, k.st("bone"), [b, b + Vector3(sx * 0.1, 0.06, 0) * s, b + Vector3(sx * 0.18, 0.18, -0.02) * s,
						b + Vector3(sx * 0.19, 0.31, 0.01) * s, b + Vector3(sx * 0.14, 0.4, 0.06) * s],
						[0.05 * s, 0.045 * s, 0.034 * s, 0.02 * s, 0.0], HORN, 9)
		2:
			k.cbox(k.st("white"), top + Vector3(0, 0.02, 0), Vector3(w + 0.03, 0.05, w + 0.03), 0.01, WASH)
			k.lathe(k.st("gold"), [[0.0, 0.0, GOLD], [w * 0.3, 0.0, null, true], [w * 0.18, 0.05], [w * 0.12, 0.09], [0.0, 0.09]], 16, top + Vector3(0, 0.045, 0))
			k.blob(k.st("gold"), top + Vector3(0, 0.2, 0), Vector3.ONE * w * 0.36, GOLD, 8, 14)
			k.torus(k.st("gold"), top + Vector3(0, 0.42, 0), Vector3.UP, w * 0.6, 0.014, GOLD, 28, 6)
		_:
			k.lathe(k.st(P["wood"]), [[0.0, -0.01, _wc(P)], [w * 0.72, -0.01, null, true], [w * 0.72, 0.04, null, true], [0.0, 0.2, null, true]], 4, top,
					Callable(), Basis(Vector3.UP, PI * 0.25))
			k.blob(k.st(P["iron"]), top + Vector3(0, 0.205, 0), Vector3.ONE * 0.03, P["ic"], 5, 8)


# The repentance halo plaque: a white board in a gilt frame, a gilt halo round a star, little wings either side.
# `stand`: it stands on what is under it (two gilt feet) rather than hanging on a face.
static func _plaque(k, P: Dictionary, c: Vector3, w: float, stand: bool) -> void:
	var h := w * 0.75
	k.cbox(k.st("gold"), c + Vector3(0, 0, -0.012), Vector3(w + 0.04, h + 0.04, 0.04), 0.008, GOLD)
	k.cbox(k.st("marble"), c, Vector3(w, h, 0.05), 0.008, MARBLE)
	var g: SurfaceTool = k.st("gold")
	var f := c + Vector3(0, 0.0, 0.03)
	k.torus(g, f, Vector3.BACK, w * 0.24, 0.011, GOLD, 28, 6)
	HL._star(k, g, f + Vector3(0, 0, 0.004), Vector3.RIGHT, Vector3.UP, w * 0.16, GOLD)
	for sx: float in [-1.0, 1.0]:
		HL._wing(k, g, c + Vector3(sx * (w * 0.5 + 0.01), h * 0.1, 0.0), Vector3(sx, 0.35, 0), Vector3.UP, w * 0.55, GOLD)
	if stand:
		for sx: float in [-1.0, 1.0]:
			k.cbox(g, c + Vector3(sx * w * 0.3, -h * 0.5 - 0.035, 0), Vector3(0.05, 0.07, 0.07), 0.01, GOLD)
	k.box_shape(c, Vector3(w + 0.04, h + 0.04, 0.06))


# A rivet head: a flattened dome on a face (out = which way it looks).
static func _rivet(k, P: Dictionary, at: Vector3, out: Vector3, r: float) -> void:
	var o := out.normalized()
	var s := Vector3(r, r, r) - o.abs() * r * 0.45
	k.blob(k.st(P["iron"]), at, s, P["hot"], 4, 7)


# A timber from a to b, w wide (sideways) and h deep (toward `up`), drawn with its grain along it; collision unless told.
static func _beam(k, P: Dictionary, a: Vector3, b: Vector3, w: float, h: float, solid := true, up := Vector3.UP) -> void:
	var d := b - a
	var z := d.normalized()
	var y := up - z * up.dot(z)
	if y.length() < 0.01:
		y = Vector3.BACK - z * Vector3.BACK.dot(z)
	y = y.normalized()
	var x := y.cross(z)
	var bas := Basis(x, y, z)
	k.board(k.st(P["wood"]), (a + b) * 0.5, Vector3(w, h, d.length()), _wc(P), bas, 0.012)
	if solid:
		k.box_shape((a + b) * 0.5, Vector3(w, h, d.length()), bas)


# A chamfered block (wood buckets get grain), with collision unless told.
static func _blk(k, bucket: String, c: Vector3, sz: Vector3, col: Color, bas := Basis(), solid := true, ch := 0.012) -> void:
	if bucket in ["timber", "char", "white", "vtimber"]:
		k.board(k.st(bucket), c, sz, col, bas, ch)
	else:
		k.cbox(k.st(bucket), c, sz, ch, col, bas)
	if solid:
		k.box_shape(c, sz, bas.orthonormalized())


# A wooden slab cut to an outline, grain along its local x.
static func _wood_slab(k, P: Dictionary, xf: Transform3D, outline: PackedVector2Array, depth: float, mid: Vector3) -> void:
	k.grain_on = true
	k.g_c = mid
	k.g_l = xf.basis.x.normalized()
	k.g_off = WG.offset_for(mid)
	_slab(k, k.st(P["wood"]), xf, outline, depth, _wc(P))
	k.grain_on = false


# An outline (local x, y) pushed `depth` through local z, both faces and the sides (a new smoothing group where the
# outline turns more than ~37 degrees).
static func _slab(k, s: SurfaceTool, xf: Transform3D, outline: PackedVector2Array, depth: float, col: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(outline)
	if idx.is_empty():
		push_error("gallows_stocks: an outline didn't triangulate")
		return
	var n := outline.size()
	var area := 0.0
	for i in n:
		area += outline[i].x * outline[(i + 1) % n].y - outline[(i + 1) % n].x * outline[i].y
	var orient := 1.0 if area > 0.0 else -1.0
	var hz := depth * 0.5
	var fz := xf.basis.z.normalized()
	for side: float in [1.0, -1.0]:
		k.grp(s)
		for t in range(0, idx.size(), 3):
			var a: Vector2 = outline[idx[t]]
			var b: Vector2 = outline[idx[t + 1]]
			var c: Vector2 = outline[idx[t + 2]]
			k.tri(s, xf * Vector3(a.x, a.y, hz * side), xf * Vector3(b.x, b.y, hz * side), xf * Vector3(c.x, c.y, hz * side), col, fz * side)
	var prev := Vector2.ZERO
	for i in n:
		var p0: Vector2 = outline[i]
		var p1: Vector2 = outline[(i + 1) % n]
		var e := p1 - p0
		if e.length() < 0.00001:
			continue
		var dir := e.normalized()
		if prev == Vector2.ZERO or prev.dot(dir) < 0.8:
			k.grp(s)
		prev = dir
		var nrm := Vector2(e.y, -e.x).normalized() * orient
		var out := xf.basis * Vector3(nrm.x, nrm.y, 0.0)
		k.quad(s, xf * Vector3(p0.x, p0.y, hz), xf * Vector3(p1.x, p1.y, hz), xf * Vector3(p1.x, p1.y, -hz), xf * Vector3(p0.x, p0.y, -hz), col, out)


# A timber colour, each board a little different (its own fixed-seed numbers).
static func _wc(P: Dictionary) -> Color:
	var c: Color = P["wc"]
	var r: RandomNumberGenerator = P["rng"]
	var f := r.randf_range(-0.07, 0.07)
	return Color(clampf(c.r * (1.0 + f), 0.0, 1.0), clampf(c.g * (1.0 + f), 0.0, 1.0), clampf(c.b * (1.0 + f * 1.2), 0.0, 1.0), c.a)


static func _sc(P: Dictionary) -> Color:
	return P["sc"]


# ---------------------------------------------------------------- shaders

# Timber (UV: metres along and across the grain, from the kit's boards). Colours come in as seen, turned linear once.
#   0 weathered: the game's wood grain, aged, a little silvered on top.
#   1 charred: alligatored char, its cracks faintly ember-lit where the vertex alpha says (1 - glow; at most ~0.16
#     linear, breathing at 0.2 Hz).
#   2 whitewashed: lime wash over the grain, worn through to grey wood in patches and along the edges of the grain.
const TIMBER_SHADER := """
shader_type spatial;
uniform int mode = 0;
varying vec3 lp;
varying vec3 ln;
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
#BUMP
#GRAIN
float gs_h(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float gs_n(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(gs_h(i), gs_h(i + vec3(1.0, 0.0, 0.0)), f.x), mix(gs_h(i + vec3(0.0, 1.0, 0.0)), gs_h(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(gs_h(i + vec3(0.0, 0.0, 1.0)), gs_h(i + vec3(1.0, 0.0, 1.0)), f.x), mix(gs_h(i + vec3(0.0, 1.0, 1.0)), gs_h(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	vec3 g = wood_grain(UV, 0.85);
	float n = gs_n(lp * 3.0);
	vec3 col;
	float rough = g.z;
	float hgt = g.y;
	vec3 emit = vec3(0.0);
	if (mode == 1) {
		vec2 u = UV;
		float c1 = abs(gs_n(vec3(u.x * 3.0, u.y * 14.0, 0.5)) - 0.5);
		float c2 = abs(gs_n(vec3(u.x * 6.0, u.y * 6.0, 7.5)) - 0.5);
		float crack = 1.0 - smoothstep(0.0, 0.016, min(c1 * 1.3, c2));
		float lump = gs_n(vec3(u.x * 9.0, u.y * 30.0, 3.0));
		col = base * (0.55 + 0.7 * lump) * (1.0 - crack * 0.85);
		rough = 0.93;
		hgt = lump * 0.003 - crack * 0.004;
		float glow = clamp(1.0 - COLOR.a, 0.0, 1.0);
		float breathe = 0.8 + 0.2 * sin(TIME * 1.26 + lp.x * 1.7 + lp.y * 2.3);
		emit = pow(vec3(1.0, 0.32, 0.07), vec3(2.2)) * crack * glow * 0.4 * breathe;
	} else if (mode == 2) {
		float wear = smoothstep(0.71, 0.77, gs_n(lp * 2.5) * 0.6 + gs_n(lp * 9.0) * 0.4 + (1.0 - g.x) * 0.15);
		vec3 wood = pow(vec3(0.64, 0.6, 0.54), vec3(2.2)) * g.x;
		vec3 paint = base * (0.9 + 0.1 * g.x) * (0.96 + 0.05 * n);
		col = mix(paint, wood, wear);
		rough = mix(0.82, g.z, wear);
		hgt = g.y * mix(0.5, 1.0, wear) + (1.0 - wear) * 0.0006;
	} else {
		col = base * g.x * (0.9 + 0.2 * n);
		col = mix(col, vec3(dot(col, vec3(0.33))) * 1.08, smoothstep(0.3, 0.9, ln.y) * 0.3);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	EMISSION = emit;
	vec3 nn = NORMAL;
	bump(hgt, nn, VERTEX);
	NORMAL = nn;
}
"""

# Iron. 0 black: hammered dark iron with rust in patches. 1 ember: dark iron hot toward red-orange where the vertex alpha
# is low (1 - heat), at most ~0.5 linear, breathing at 0.2 Hz.
const IRON_SHADER := """
shader_type spatial;
uniform int mode = 0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
}
#BUMP
float gs_h(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float gs_n(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(gs_h(i), gs_h(i + vec3(1.0, 0.0, 0.0)), f.x), mix(gs_h(i + vec3(0.0, 1.0, 0.0)), gs_h(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(gs_h(i + vec3(0.0, 0.0, 1.0)), gs_h(i + vec3(1.0, 0.0, 1.0)), f.x), mix(gs_h(i + vec3(0.0, 1.0, 1.0)), gs_h(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float n = gs_n(lp * 7.0) * 0.6 + gs_n(lp * 23.0) * 0.4;
	float rust = smoothstep(0.6, 0.76, gs_n(lp * 4.0 + 2.0) * 0.65 + gs_n(lp * 17.0) * 0.35) * (mode == 0 ? 1.0 : 0.35);
	vec3 col = base * (0.72 + 0.5 * n);
	col = mix(col, pow(vec3(0.42, 0.23, 0.13), vec3(2.2)), rust * 0.75);
	vec3 emit = vec3(0.0);
	if (mode == 1) {
		float heat = clamp(1.0 - COLOR.a, 0.0, 1.0) * (0.6 + 0.4 * gs_n(lp * 9.0));
		col = mix(col, pow(vec3(0.33, 0.07, 0.03), vec3(2.2)), heat * 0.7);
		float breathe = 0.85 + 0.15 * sin(TIME * 1.26 + lp.y * 3.0 + lp.x);
		emit = pow(vec3(1.0, 0.3, 0.06), vec3(2.2)) * heat * 0.5 * breathe;
	}
	ALBEDO = col;
	METALLIC = 0.4 * (1.0 - rust);
	ROUGHNESS = 0.42 + 0.25 * n + 0.3 * rust;
	EMISSION = emit;
	vec3 nn = NORMAL;
	bump(n * 0.0012 + rust * 0.0008, nn, VERTEX);
	NORMAL = nn;
}
"""
