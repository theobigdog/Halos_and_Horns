# Clocks (Dec 26: "Please add some clock options, both wall mounted and free standing"): four to hang on a wall and five that stand.
# Their hands and pendulums go by the player's own clock (clock_hands.gd). The shapes are in clock_shapes.gd, the dials in one picture
# (tools/make_clock_dials.py), the sounds in clock_sounds.gd. Laid out as town_props.gd: Act_ nodes are what E moves, and a press ends as built.
# A wall clock's id has "mounted" in it, so it stays where it is hung (prop_library.gd hangs); its back is at z = -depth / 2.
# Every number here is a first guess.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const Hands = preload("res://scripts/clock_hands.gd")

const DIALS := "res://assets/textures/clocks/dials.png"

# id: [label, size (measured: built_size()), E kind, its palette sections]
const SPECS := {
	"clock_school_mounted": ["Wall clock (plain)", Vector3(0.5, 0.5, 0.07), "k_ring", ["Furniture", "Decorations"]],
	"clock_cuckoo_mounted": ["Cuckoo clock (wall)", Vector3(0.47, 0.852, 0.216), "k_cuckoo", ["Furniture", "Decorations"]],
	"clock_halo_mounted": ["Heavenly clock (wall)", Vector3(0.872, 0.621, 0.092), "k_halo", ["Furniture", "Decorations"]],
	"clock_horns_mounted": ["Hellish clock (wall)", Vector3(0.671, 0.818, 0.109), "k_doom", ["Furniture", "Decorations"]],
	"clock_grandfather": ["Grandfather clock", Vector3(0.499, 2.069, 0.301), "k_toll", ["Furniture", "Decorations"]],
	"clock_mantel": ["Mantel clock", Vector3(0.539, 0.37, 0.189), "k_ding", ["Furniture", "Decorations"]],
	"clock_castle": ["Castle clock (iron, on a stand)", Vector3(0.5, 1.604, 0.496), "k_strike", ["Furniture", "Decorations", "Castle"]],
	"clock_angel": ["Heavenly clock (on a pillar)", Vector3(0.716, 1.727, 0.42), "k_halo", ["Furniture", "Decorations"]],
	"clock_coffin": ["Hellish clock (a coffin)", Vector3(0.826, 2.08, 0.349), "k_doom", ["Furniture", "Decorations", "Graveyard"]],
}
const TIME := {"k_ring": 2.2, "k_cuckoo": 3.4, "k_halo": 3.0, "k_doom": 3.2, "k_toll": 3.4, "k_ding": 2.6, "k_strike": 2.8}
const VERBS := {"k_ring": "ring", "k_cuckoo": "let the cuckoo out", "k_halo": "chime", "k_doom": "toll", "k_toll": "strike the hour", "k_ding": "strike the hour", "k_strike": "strike the bell"}
const GLOW := {"k_halo": Color(1.0, 0.88, 0.58), "k_doom": Color(1.0, 0.36, 0.1)}   # (what lights up while it sounds)

static var _cache := {}
static var _mats := {}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2]


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": SPECS[id][3][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		_cache[id] = _put_together(id)
	var c: Array = _cache[id]
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	body.position = c[1]
	root.add_child(body)
	var nodes := {"Body": body}
	var parts: Array = c[2].keys()
	parts.sort()   # (Hands before Hands/Hour)
	for part: String in parts:
		var e: Array = c[2][part]
		var n: Node3D = Hands.new() if part == "Hands" else Node3D.new()
		n.name = part.get_slice("/", 1) if "/" in part else ("Hands" if part == "Hands" else "Act_" + part)
		n.transform = e[0]
		if e[1] != null:
			n.set_meta("swing", e[1])
		(nodes[part.get_slice("/", 0)] if "/" in part else body).add_child(n)
		nodes[part] = n
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = ("m_%s_%s" % [e[1], e[0]]).replace("/", "_")
		mi.mesh = e[2]
		mi.material_override = material(e[0])
		if e[0].begins_with("k_"):
			mi.set_meta("no_grime", true)
		else:
			FK.dress(mi, e[0])
		(nodes[e[1]] as Node3D).add_child(mi)
	if GLOW.has(act(id)):
		var l := OmniLight3D.new()
		l.name = "Act_Glow"
		l.light_color = GLOW[act(id)]
		l.light_energy = 0.0
		l.omni_range = 4.0
		l.position = (c[2]["Hands"][0] as Transform3D).origin + Vector3(0, 0, 0.35)
		l.visible = false
		body.add_child(l)
	return root


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, its swing]}, size
static func _put_together(id: String) -> Array:
	var k := {}
	load("res://scripts/clock_shapes.gd").build(id, k)
	var out := []
	var at := {}
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] == "@":   # "@Part": [where, swing or null]
			at[b.substr(1)] = k[b]
		else:
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b.get_slice(":", 0), b.get_slice(":", 1) if ":" in b else "Body", mesh])
	var box := AABB()
	var first := true
	for e: Array in out:
		if (e[1] as String).begins_with("Hands"):
			continue   # (they turn: always inside the rest)
		var xf: Transform3D = at[e[1]][0] if e[1] != "Body" else Transform3D()
		var b := xf * (e[2] as ArrayMesh).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return [out, -Vector3(box.get_center().x, box.position.y, box.get_center().z), at, box.size]


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- materials

static func material(bucket: String) -> Material:
	if not bucket.begins_with("k_"):
		return FK.material(bucket)
	if not _mats.has(bucket):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIALS)
		m.roughness = 0.42
		m.metallic_specular = 0.4
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if bucket == "k_ember":   # (its numbers burn; the black round them has next to nothing to give)
			m.emission_enabled = true
			m.emission_texture = load(DIALS)
			m.emission = Color.WHITE
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_energy_multiplier = 0.8
		_mats[bucket] = m
	return _mats[bucket]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return [material("k_dial"), material("k_ember")]


# ---------------------------------------------------------------- E

const STROKES := {"k_toll": [0.25, 1.35], "k_ding": [0.25, 0.8, 1.35], "k_strike": [0.35, 0.95, 1.55], "k_halo": [0.2, 0.45, 0.7, 1.2], "k_doom": [0.3, 1.5]}
const CALLS := [0.35, 1.2, 2.05]   # (the cuckoo's)


# [when, sound (clock_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	match kind:
		"k_ring": return [[0.1, "k_ring", -12.0]]
		"k_cuckoo": return [[0.02, "k_door", -14.0], [CALLS[0], "k_cuckoo", -9.0], [CALLS[1], "k_cuckoo", -9.5], [CALLS[2], "k_cuckoo", -10.0], [3.1, "k_door", -14.0]]
	var out := [[0.0, "k_run", -17.0]]
	for i in (STROKES[kind] as Array).size():
		out.append([STROKES[kind][i], {"k_toll": "k_bong", "k_ding": "k_ding", "k_strike": "k_clank", "k_halo": "k_bar_%d" % i, "k_doom": "k_doom"}[kind], -8.0 - 0.8 * i])
	return out


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var kind := act(id)
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
	var T: float = TIME[kind]
	var on := t > 0.0 and t < T
	var body: Node3D = acts["Body"]
	var rest: Transform3D = body.get_meta("rest")
	var hands := body.get_node("Hands")
	hands.whirl = smoothstep(0.0, T - 0.3, t) * (-1.0 if kind == "k_doom" else 1.0) if on and kind != "k_cuckoo" and kind != "k_ring" else 0.0
	if acts.has("Glow"):
		var l: OmniLight3D = acts["Glow"]
		l.light_energy = 1.1 * _hump(t, 0.1, T) if on else 0.0
		l.visible = l.light_energy > 0.01
	if not on:
		return
	match kind:
		"k_ring":   # it buzzes on its nail
			var e := smoothstep(0.1, 0.16, t) * (1.0 - smoothstep(1.3, 1.6, t))
			body.transform = rest * Transform3D(Basis(Vector3.BACK, 0.02 * e * sin(t * 88.0)), Vector3(0.002 * e * sin(t * 71.0), 0.0, 0.0))
		"k_cuckoo":   # the doors fly open, out it comes, a bow to each call, and in again
			var open := smoothstep(0.02, 0.16, t) * (1.0 - smoothstep(3.0, 3.16, t))
			for s: String in ["DoorL", "DoorR"]:
				var r: Transform3D = (acts[s] as Node3D).get_meta("rest")
				acts[s].transform = r * Transform3D(Basis(Vector3.UP, (-1.0 if s == "DoorL" else 1.0) * 2.1 * open), Vector3.ZERO)
			var out := smoothstep(0.12, 0.32, t) * (1.0 - smoothstep(2.8, 3.02, t))
			var bow := 0.0
			for c: float in CALLS:
				bow += _hump(t, c - 0.05, c + 0.6)
			var b: Transform3D = (acts["Bird"] as Node3D).get_meta("rest")
			acts["Bird"].transform = Transform3D(b.basis * Basis(Vector3.RIGHT, 0.35 * bow), b.origin + Vector3(0, 0, 0.075 * out))
		"k_strike":   # the hammer falls on the bell
			var h: Transform3D = (acts["Hammer"] as Node3D).get_meta("rest")
			var back := 0.0
			for s: float in STROKES[kind]:
				back += smoothstep(s - 0.3, s - 0.06, t) * (1.0 - smoothstep(s - 0.05, s, t))
			acts["Hammer"].transform = h * Transform3D(Basis(Vector3.BACK, -0.55 * back), Vector3.ZERO)
		"k_doom":   # it shudders at each stroke
			var e := 0.0
			for s: float in STROKES[kind]:
				e += smoothstep(s, s + 0.02, t) * exp(-maxf(t - s, 0.0) * 5.0)
			body.transform = rest * Transform3D(Basis(Vector3.BACK, 0.012 * e * sin(t * 60.0)), Vector3.ZERO)
