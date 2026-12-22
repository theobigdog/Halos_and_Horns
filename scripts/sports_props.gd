# Sports things you can be (the Running List, Dec 21): a basketball that bounces on E, a beach ball that flies off wildly when
# anything knocks it, a bicycle and a tricycle. Made as the medieval props are (medieval_props.gd: Act_ nodes, "@" places, "!"
# hidden parts; tool_props.gd's header); the shapes are in sports_shapes.gd, the hoops (structures, not props) in hoops.gd.
# E: pose(id, acts, t) puts every Act_ node where it is t seconds in, and at the start and the end exactly as built.
#
# The balls are bigger than real ones on purpose: the size rule (prop_library.gd SMALL, tools/prop_targets.gd) wants 0.15 m2 to
# aim at, which a real 24 cm basketball is nowhere near. The beach ball is "bouncy" (PropLib.TYPES key, read by knock.gd): very
# light, it pops up and bounces on when shoved, and a shove sends it off a little to one side, the same on every screen.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")

const BASKETBALL_R := 0.19   # (a real one is 0.12)
const BEACHBALL_R := 0.29

# id: [label, size (measured: built_size()), E kind ("" none), its palette sections]
const SPECS := {
	"sport_basketball": ["Basketball", Vector3(0.38, 0.38, 0.38), "s_bounce", ["Playground", "Party"]],
	"sport_beachball": ["Beach ball", Vector3(0.58, 0.58, 0.58), "", ["Playground", "Party"]],
	"sport_bicycle": ["Bicycle", Vector3(1.755, 1.056, 0.619), "s_bell", ["Playground", "Street/Road"]],
	"sport_tricycle": ["Tricycle (child's)", Vector3(0.895, 0.74, 0.654), "s_honk", ["Playground", "Street/Road"]],
}
# How much of a fall's speed the beach ball keeps (knock.gd: "bouncy").
const BOUNCY := {"sport_beachball": 0.72}

static var _cache := {}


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
		var d := {"size": s, "label": SPECS[id][0], "cat": "Playground", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		if id == "sport_basketball" or id == "sport_beachball":   # round: a cylinder that rolls (as the snowball)
			d.erase("size")
			d["shape"] = "cylinder"
			d["radius"] = snappedf(s.x * 0.5, 0.001)
			d["height"] = s.y
			d["round"] = true
		else:
			d["shape"] = "box"
		if BOUNCY.has(id):
			d["bouncy"] = BOUNCY[id]
			d["mass"] = 0.3   # (the lightest there is: shoves move it furthest)
			d["hp"] = 40
		out[id] = d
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
	for part: String in c[2]:
		var n := Node3D.new()
		n.name = "Act_" + part
		n.transform = c[2][part][0]
		n.visible = not c[2][part][1]
		body.add_child(n)
		nodes[part] = n
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = "m_%s_%s" % [e[1], e[0]]
		mi.mesh = e[2]
		mi.material_override = FK.material(e[0])
		FK.dress(mi, e[0])
		(nodes[e[1]] as Node3D).add_child(mi)
	return root


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, hidden?]}, size
static func _put_together(id: String) -> Array:
	var k := {}
	load("res://scripts/sports_shapes.gd").build(id, k)
	var out := []
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] == "x":
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b.get_slice(":", 0), b.get_slice(":", 1) if ":" in b else "Body", mesh])
	var box := AABB()
	var first := true
	var at := {}
	for e: Array in out:
		var hidden: bool = k.has("!" + e[1])
		if e[1] != "Body":
			at[e[1]] = [_at(k, e[1]), hidden]
		if hidden:
			continue
		var xf := _at(k, e[1])
		for v in (e[2] as ArrayMesh).get_faces():
			box = AABB(xf * v, Vector3.ZERO) if first else box.expand(xf * v)
			first = false
	return [out, -Vector3(box.get_center().x, box.position.y, box.get_center().z), at, box.size]


static func _at(k: Dictionary, part: String) -> Transform3D:
	var a = k.get("@" + part, Vector3.ZERO)
	return a if a is Transform3D else Transform3D(Basis(), a)


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- E

# The basketball's bounces: [when it leaves the ground, how long it is up]. Thrown up 0.75 m off the floor, it keeps 45% of
# each bounce's height (a ball that's pumped up), then sits.
const HOPS := [[0.06, 0.774], [0.834, 0.519], [1.353, 0.348], [1.701, 0.233], [1.934, 0.157]]
const TIME := {"s_bounce": 2.35, "s_bell": 1.5, "s_honk": 1.8}
const VERBS := {"s_bounce": "bounce", "s_bell": "ring its bell", "s_honk": "honk its horn"}


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	match kind:
		"s_bounce":
			var out := []
			for i in HOPS.size():
				var h: Array = HOPS[i]
				out.append([float(h[0]) + float(h[1]), "s_bounce", -6.0 - 4.0 * i])
			return out
		"s_bell": return [[0.12, "s_bell", -10.0], [0.5, "s_bell", -11.0]]
		"s_honk": return [[0.1, "s_honk", -9.0], [0.62, "s_honk", -10.0]]
	return []


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


# Turned by `b` round the point `at` (in the parent's space).
static func _about(at: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, at - b * at)


# How high the basketball is t seconds in, and how hard it is squashed (0..1) where it meets the floor.
static func ball_at(t: float) -> Vector2:
	var squash := 0.0
	for h: Array in HOPS:
		var t0: float = h[0]
		var d: float = h[1]
		squash = maxf(squash, (1.0 - clampf(absf(t - t0) / 0.05, 0.0, 1.0)) * d / 0.774)   # (each landing and take-off)
		squash = maxf(squash, (1.0 - clampf(absf(t - t0 - d) / 0.05, 0.0, 1.0)) * d / 0.774)
		if t > t0 and t < t0 + d:
			var u := (t - t0) / d
			return Vector2(4.0 * 0.75 * (d / 0.774) * (d / 0.774) * u * (1.0 - u), squash)
	return Vector2(0.0, squash)


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var kind := act(id)
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		nd.visible = nd.get_meta("shown", true)
	if not TIME.has(kind):
		return
	var T: float = TIME[kind]
	if t <= 0.0 or t >= T:
		return
	var rest := func(n: String) -> Transform3D: return (acts[n] as Node3D).get_meta("rest")
	var ease := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(T - 0.2, T, t))
	match kind:
		"s_bounce":   # up off the floor, four bounces, each lower, a squash at each, a little spin; then still
			var b: Transform3D = rest.call("Ball")
			var hs := ball_at(t)
			var sq := 0.16 * hs.y
			var spin := 2.4 * smoothstep(0.06, 2.1, t)
			var r := BASKETBALL_R
			# (squashed against the floor: its foot stays put, so its middle drops)
			acts["Ball"].transform = Transform3D(Basis().scaled(Vector3(1.0 + sq * 0.5, 1.0 - sq, 1.0 + sq * 0.5)) * b.basis * Basis(Vector3.RIGHT, spin), b.origin + Vector3(0, hs.x - r * sq, 0))
		"s_bell":   # the bars wag, the bell rings twice
			acts["Steer"].transform = rest.call("Steer") * Transform3D(Basis(Vector3.UP, 0.22 * sin(t * 7.5) * ease), Vector3.ZERO)
		"s_honk":   # the bulb squeezed twice; the front wheel rolls a little forward and back
			for at: float in [0.1, 0.62]:
				var s := 0.38 * _hump(t, at - 0.06, at + 0.16)
				if s > 0.0:
					acts["Bulb"].transform = rest.call("Bulb") * Transform3D(Basis().scaled(Vector3(1.0 + s * 0.45, 1.0 - s, 1.0 + s * 0.45)), Vector3.ZERO)
			acts["Front"].transform = rest.call("Front") * Transform3D(Basis(Vector3.BACK, -1.4 * sin(t * TAU / T) * ease), Vector3.ZERO)
