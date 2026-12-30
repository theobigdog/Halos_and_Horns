# Sports things you can be (the Running List, Dec 21): a basketball that bounces on E, a beach ball that flies off wildly when
# anything knocks it, a bicycle and a tricycle. Made as the medieval props are (medieval_props.gd: Act_ nodes, "@" places, "!"
# hidden parts; tool_props.gd's header); the shapes are in sports_shapes.gd, the hoops (structures, not props) in hoops.gd.
# E: pose(id, acts, t) puts every Act_ node where it is t seconds in, and at the start and the end exactly as built.
#
# The balls are bigger than real ones on purpose: the size rule (prop_library.gd SMALL, tools/prop_targets.gd) wants 0.15 m2 to
# aim at, which a real 24 cm basketball is nowhere near. All of them are "bouncy" (PropLib.TYPES key: which of bounce.gd's kinds): they bounce as
# the real ones do. The beach ball, very light, pops up when shoved and goes off a little to one side, the same on every screen.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")

const BASKETBALL_R := 0.19   # (a real one is 0.12)
const BEACHBALL_R := 0.29
const VOLLEY_R := 0.185      # (a real one is 0.105)

# id: [label, size (measured: built_size()), E kind ("" none), its palette sections]
const SPECS := {
	"sport_basketball": ["Basketball", Vector3(0.38, 0.38, 0.38), "s_bounce", ["Playground", "Party"]],
	"sport_volleyball": ["Volleyball (white)", Vector3(0.37, 0.37, 0.37), "s_float", ["Playground", "Party"]],   # (Dec 22)
	"sport_volleyball_color": ["Volleyball (white, blue and yellow)", Vector3(0.37, 0.37, 0.37), "s_float", ["Playground", "Party"]],
	"sport_beachball": ["Beach ball", Vector3(0.58, 0.58, 0.58), "", ["Playground", "Party"]],
	"sport_bicycle": ["Bicycle", Vector3(1.755, 1.056, 0.619), "s_bell", ["Playground", "Street/Road"]],
	"sport_tricycle": ["Tricycle (child's)", Vector3(0.895, 0.74, 0.654), "s_honk", ["Playground", "Street/Road"]],
	# (Dec 25: for the net courts: net_gear.gd)
	"sport_tennis_ball": ["Tennis ball (big)", Vector3(0.379, 0.381, 0.379), "s_bounce", ["Playground", "Party"]],
	"sport_pickleball": ["Pickleball (big)", Vector3(0.369, 0.372, 0.372), "s_bounce", ["Playground", "Party"]],
	"sport_shuttlecock": ["Shuttlecock (big)", Vector3(0.35, 0.453, 0.35), "s_shuttle", ["Playground", "Party"]],
	"sport_ball_basket": ["Basket of tennis balls", Vector3(0.434, 0.87, 0.381), "", ["Playground"]],
	"sport_ball_machine": ["Tennis ball machine", Vector3(0.568, 0.825, 0.681), "s_launch", ["Playground"]],
	"sport_racket_bag": ["Racket bag", Vector3(0.421, 0.33, 0.927), "", ["Playground"]],
	"sport_court_bench": ["Player's bench", Vector3(1.5, 0.866, 0.572), "", ["Playground", "Furniture"]],
	"sport_racket_tennis": ["Tennis racket and ball", Vector3(0.672, 0.069, 0.488), "", ["Playground"]],
	"sport_racket_badminton": ["Badminton racket and shuttlecock", Vector3(0.665, 0.07, 0.412), "", ["Playground"]],
	"sport_paddle_pickle": ["Pickleball paddle and ball", Vector3(0.415, 0.075, 0.358), "", ["Playground"]],
	"sport_paddle_pong": ["Table tennis bat and ball", Vector3(0.233, 0.041, 0.211), "", ["Playground", "Party"]],
	"sport_ball_can": ["Can of tennis balls", Vector3(0.227, 0.139, 0.143), "", ["Playground"]],
}
const Gear = preload("res://scripts/net_gear.gd")
const SMALL := Gear.SMALL   # (scenery, prop_library.gd SMALL)
const ROUND := ["sport_basketball", "sport_beachball", "sport_volleyball", "sport_volleyball_color", "sport_tennis_ball", "sport_pickleball"]
# How each bounces (bounce.gd KINDS), and of a light one its weight and its health. All first guesses.
const BOUNCY := {"sport_basketball": ["basketball"], "sport_tennis_ball": ["tennis"], "sport_pickleball": ["pickleball"],
	"sport_beachball": ["beach", 0.3, 40], "sport_volleyball": ["volleyball", 0.45, 50], "sport_volleyball_color": ["volleyball", 0.45, 50], "sport_shuttlecock": ["shuttlecock", 0.35, 45]}

const OF_COURTS := ["sport_tennis_ball", "sport_pickleball", "sport_shuttlecock", "sport_ball_basket", "sport_ball_machine", "sport_racket_bag", "sport_court_bench"] + Gear.SMALL   # (whose shapes are net_gear.gd's)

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
		if id in ROUND:   # round: a cylinder that rolls (as the snowball)
			d.erase("size")
			d["shape"] = "cylinder"
			d["radius"] = snappedf(s.x * 0.5, 0.001)
			d["height"] = s.y
			d["round"] = true
		else:
			d["shape"] = "box"
		if BOUNCY.has(id):
			d["bouncy"] = BOUNCY[id][0]
			if BOUNCY[id].size() > 1:
				d["mass"] = BOUNCY[id][1]   # (the beach ball's is the lightest there is: shoves move it furthest)
				d["hp"] = BOUNCY[id][2]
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
	if id in OF_COURTS:
		Gear.build(id, k)
	else:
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
# The volleyball: popped up off a pair of hands, it hangs in the air (it falls half as fast), and dies in three hops.
const FLOATS := [[0.08, 1.28], [1.36, 0.8], [2.16, 0.46], [2.62, 0.24]]
const HIGH := {"s_bounce": 0.75, "s_float": 1.05}   # how high the first one goes, m
const TIME := {"s_bounce": 2.35, "s_float": 3.05, "s_bell": 1.5, "s_honk": 1.8, "s_shuttle": 2.6, "s_launch": 1.9}
const VERBS := {"s_bounce": "bounce", "s_float": "float up and bounce", "s_bell": "ring its bell", "s_honk": "honk its horn", "s_shuttle": "fly up and tumble down", "s_launch": "shoot a ball"}


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	match kind:
		"s_bounce":
			var out := []
			for i in HOPS.size():
				var h: Array = HOPS[i]
				out.append([float(h[0]) + float(h[1]), "s_bounce", -6.0 - 4.0 * i])
			return out
		"s_float":
			var out := [[0.06, "s_pat", -7.0]]
			for i in FLOATS.size():
				var h: Array = FLOATS[i]
				out.append([float(h[0]) + float(h[1]), "s_pat", -9.0 - 4.0 * i])
			return out
		"s_bell": return [[0.12, "s_bell", -10.0], [0.5, "s_bell", -11.0]]
		"s_honk": return [[0.1, "s_honk", -9.0], [0.62, "s_honk", -10.0]]
		"s_shuttle": return [[0.06, "s_pat", -8.0], [2.22, "s_pat", -17.0]]
		"s_launch": return [[0.34, "s_pat", -5.0], [1.12, "s_bounce", -16.0]]
	return []


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


# Turned by `b` round the point `at` (in the parent's space).
static func _about(at: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, at - b * at)


# A ball in the middle of its bounce: `high` m up, squashed by `sq` of its height, turned over by `spin`. Up is up however it lies:
# once it had rolled it used to bounce along its own up, as much as 0.98 m into the floor (Dec 26). (Also pool_props.gd's.)
static func bounced(body: Node3D, rest: Transform3D, high: float, sq: float, r: float, spin: float) -> Transform3D:
	var lies := body.global_basis.orthonormalized() if body.is_inside_tree() else Basis()
	# (squashed against the floor: its foot stays put, so its middle drops)
	return Transform3D(lies.inverse() * Basis().scaled(Vector3(1.0 + sq * 0.5, 1.0 - sq, 1.0 + sq * 0.5)) * lies * Basis(Vector3.RIGHT, spin) * rest.basis,
			rest.origin + lies.inverse() * Vector3(0, high - r * sq, 0))


# How high the ball is t seconds in, and how hard it is squashed (0..1) where it meets the floor.
static func ball_at(t: float, kind := "s_bounce") -> Vector2:
	var hops: Array = FLOATS if kind == "s_float" else HOPS
	var most: float = hops[0][1]
	var squash := 0.0
	for h: Array in hops:
		var t0: float = h[0]
		var d: float = h[1]
		squash = maxf(squash, (1.0 - clampf(absf(t - t0) / 0.05, 0.0, 1.0)) * d / most)   # (each landing and take-off)
		squash = maxf(squash, (1.0 - clampf(absf(t - t0 - d) / 0.05, 0.0, 1.0)) * d / most)
		if t > t0 and t < t0 + d:
			var u := (t - t0) / d
			return Vector2(4.0 * float(HIGH[kind]) * (d / most) * (d / most) * u * (1.0 - u), squash)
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
		"s_bounce", "s_float":   # up off the floor, bounces, each lower, a squash at each, one slow turn over; then still
			var b: Transform3D = rest.call("Ball")
			var hs := ball_at(t, kind)
			var soft := kind == "s_float"
			var sq := (0.1 if soft else 0.16) * hs.y
			var spin := TAU * smoothstep(0.06, T - 0.25, t)   # (a whole turn: it ends lying just as it lay)
			var r := VOLLEY_R if soft else float({"sport_tennis_ball": Gear.TENNIS_R, "sport_pickleball": Gear.PICKLE_R}.get(id, BASKETBALL_R))
			acts["Ball"].transform = bounced(acts["Body"], b, hs.x, sq, r, spin)
		"s_shuttle":   # hit up off the floor cork first, over at the top, down it floats as they do, a last tumble and it stands again
			var b: Transform3D = rest.call("Ball")
			var up := clampf((t - 0.06) / 0.5, 0.0, 1.0)
			var down := clampf((t - 0.56) / 1.66, 0.0, 1.0)
			var y := 1.25 * (1.0 - (1.0 - up) * (1.0 - up)) * (1.0 - (0.35 * down * down + 0.65 * down))
			y += 0.07 * _hump(t, 2.22, 2.46)
			var over := PI * smoothstep(0.45, 0.95, t) + PI * smoothstep(1.85, 2.46, t)
			var wag := 0.22 * sin(t * 9.0) * smoothstep(0.7, 1.0, t) * (1.0 - smoothstep(1.7, 2.1, t))
			acts["Ball"].transform = Transform3D(Basis(Vector3.RIGHT, over) * Basis(Vector3.BACK, wag) * Basis(Vector3.UP, TAU * 2.0 * smoothstep(0.06, 2.46, t)) * b.basis, b.origin + Vector3(0, y, 0))
		"s_launch":   # a shudder, a kick back, and a ball out of the barrel: a long low hop, and it is gone
			var shake := (1.0 - smoothstep(0.3, 0.36, t)) * smoothstep(0.0, 0.1, t)
			var kick := _hump(t, 0.32, 0.5)
			acts["Body"].transform = rest.call("Body") * Transform3D(Basis(Vector3.RIGHT, -0.03 * kick), Vector3(0.004 * sin(t * 90.0) * shake, 0.0, -0.02 * kick))
			var ball: Node3D = acts["Shot"]
			ball.visible = t > 0.33 and t < 1.7
			if ball.visible:
				var from: Transform3D = rest.call("Shot")
				var u := t - 0.33
				var hop := 0.79   # (s till it lands, from where the barrel is; then a lower one)
				var y := from.origin.y + 2.0 * u - 4.9 * u * u * 0.62
				var v := u - hop
				if v > 0.0:
					y = 0.045 + 1.6 * v - 4.9 * v * v * 0.62
				var small := 1.0 - smoothstep(1.4, 1.7, t)
				ball.transform = Transform3D(Basis(Vector3.RIGHT, u * 14.0).scaled(Vector3.ONE * maxf(small, 0.01)), Vector3(from.origin.x, maxf(y, 0.045), from.origin.z + u * 3.4))
		"s_bell":   # the bars wag, the bell rings twice
			acts["Steer"].transform = rest.call("Steer") * Transform3D(Basis(Vector3.UP, 0.22 * sin(t * 7.5) * ease), Vector3.ZERO)
		"s_honk":   # the bulb squeezed twice; the front wheel rolls a little forward and back
			for at: float in [0.1, 0.62]:
				var s := 0.38 * _hump(t, at - 0.06, at + 0.16)
				if s > 0.0:
					acts["Bulb"].transform = rest.call("Bulb") * Transform3D(Basis().scaled(Vector3(1.0 + s * 0.45, 1.0 - s, 1.0 + s * 0.45)), Vector3.ZERO)
			acts["Front"].transform = rest.call("Front") * Transform3D(Basis(Vector3.BACK, -1.4 * sin(t * TAU / T) * ease), Vector3.ZERO)
