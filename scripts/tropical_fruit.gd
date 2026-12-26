# Tropical fruit (Dec 23): watermelons whole, cut and sliced, pineapples, mangos, bananas yellow and green, alone and in
# bunches, coconuts green, brown, shelled and cut open, and a banana for size comparison. Life size, in tropical_shapes.gd.
#
# The small ones (SMALL) are too little to hide as (prop_library.gd's own rule and list): they are scenery, and the green
# coconut is what a palm drops (palms.gd). The big ones can be hidden as, and each does something on E, the way the medieval
# props do (tool_props.gd's header): pose(id, acts, t) puts every Act_ node where it is t seconds in, and at the start and
# the end exactly as built. The real prop and a disguise are both made here, so they look and move the same.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var Shapes: GDScript:
	get:
		if Shapes == null:
			Shapes = load("res://scripts/tropical_shapes.gd")
		return Shapes

# id: [label, size (measured: built_size()), E kind ("" none)]
const SPECS := {
	"fruit_watermelon": ["Watermelon", Vector3(0.533, 0.332, 0.328), "f_thump"],
	"fruit_watermelon_cut": ["Watermelon, cut up on a board", Vector3(0.728, 0.35, 0.4), "f_spit"],
	"fruit_watermelon_giant": ["Watermelon, prize winner", Vector3(1.281, 0.816, 0.887), "f_wobble"],
	"fruit_pineapple_big": ["Pineapple, giant", Vector3(0.619, 0.757, 0.616), "f_hula"],
	"fruit_bananas_yellow": ["Bunch of bananas, yellow", Vector3(0.33, 0.953, 0.332), "f_shimmy"],
	"fruit_bananas_green": ["Bunch of bananas, green", Vector3(0.329, 0.953, 0.333), "f_shimmy"],
	"fruit_coconut_pile": ["Pile of coconuts", Vector3(0.706, 0.572, 0.559), "f_clop"],
	"fruit_crate": ["Crate of tropical fruit", Vector3(0.773, 0.51, 0.543), "f_toss"],
	"fruit_bowl": ["Bowl of tropical fruit", Vector3(0.444, 0.397, 0.444), "f_carousel"],
	"fruit_banana_giant": ["A banana for size comparison (big things)", Vector3(1.022, 0.187, 0.437), "f_stand"],
	# too small to be a disguise: scenery (small_things.gd)
	"fruit_coconut_green": ["Coconut, green", Vector3(0.21, 0.28, 0.202), ""],
	"fruit_coconut_brown": ["Coconut, brown, in its husk", Vector3(0.208, 0.28, 0.208), ""],
	"fruit_coconut_shelled": ["Coconut, out of its husk", Vector3(0.139, 0.156, 0.135), ""],
	"fruit_coconut_half": ["Coconut, cut in half", Vector3(0.266, 0.119, 0.129), ""],
	"fruit_coconut_green_half": ["Coconut, green, cut in half", Vector3(0.444, 0.211, 0.203), ""],
	"fruit_watermelon_slice": ["Watermelon, a slice", Vector3(0.188, 0.159, 0.028), ""],
	"fruit_pineapple": ["Pineapple", Vector3(0.248, 0.299, 0.246), ""],
	"fruit_mango": ["Mango", Vector3(0.133, 0.073, 0.088), ""],
	"fruit_mango_cut": ["Mango, cut in cubes", Vector3(0.128, 0.034, 0.182), ""],
	"fruit_banana": ["Banana, yellow", Vector3(0.196, 0.035, 0.084), ""],
	"fruit_banana_green": ["Banana, green", Vector3(0.196, 0.035, 0.084), ""],
	"fruit_banana_hand": ["Bananas, a yellow hand", Vector3(0.216, 0.121, 0.215), ""],
	"fruit_banana_hand_green": ["Bananas, a green hand", Vector3(0.252, 0.114, 0.201), ""],
	"fruit_banana_scale": ["A banana for size comparison", Vector3(0.197, 0.036, 0.084), ""],
}
const SMALL := ["fruit_coconut_green", "fruit_coconut_brown", "fruit_coconut_shelled", "fruit_coconut_half", "fruit_coconut_green_half", "fruit_watermelon_slice", "fruit_pineapple",
		"fruit_mango", "fruit_mango_cut", "fruit_banana", "fruit_banana_green", "fruit_banana_hand", "fruit_banana_hand_green", "fruit_banana_scale"]
const ROUND := ["fruit_coconut_green", "fruit_coconut_brown", "fruit_coconut_shelled"]

static var _cache := {}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2] if SPECS.has(id) else ""


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		var d := {"size": s, "label": SPECS[id][0], "cat": "Food", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		if id in ROUND:   # round: a cylinder that rolls (as the shelled coconut)
			d.erase("size")
			d["shape"] = "cylinder"
			d["radius"] = snappedf(s.x * 0.5, 0.001)
			d["height"] = s.y
			d["round"] = true
		else:
			d["shape"] = "box"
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
		mi.material_override = Shapes.material(e[0])
		FK.dress(mi, e[0])
		(nodes[e[1]] as Node3D).add_child(mi)
	return root


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, hidden?]}, size
static func _put_together(id: String) -> Array:
	var k := {}
	Shapes.build(id, k)
	var out := []
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] != "@" and b[0] != "!":
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				var tag := b.get_slice(":", 1) if ":" in b else "Body"
				out.append([b.get_slice(":", 0), "Body" if tag == "Fibre" else tag, mesh])   # ("s_stalk:Fibre": how finish_street.gd names it)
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

const TIME := {"f_thump": 1.7, "f_spit": 1.8, "f_wobble": 1.5, "f_hula": 2.6, "f_shimmy": 2.2, "f_clop": 2.3, "f_toss": 1.8, "f_carousel": 2.8, "f_stand": 3.0}
const VERBS := {"f_thump": "rock and sound ripe", "f_spit": "spit seeds", "f_wobble": "wobble", "f_hula": "hula", "f_shimmy": "shimmy", "f_clop": "clip-clop",
		"f_toss": "juggle fruit", "f_carousel": "go round and round", "f_stand": "stand up and be measured"}
const CLOPS := [0.5, 0.72, 1.12, 1.34, 1.74]      # clip-clop, clip-clop, clip
const TOSS := [0.05, 0.3, 0.55, 0.8, 1.05]        # when each fruit leaves the crate (0.6 s in the air)
const SPITS := 8


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	var out := []
	match kind:
		"f_thump": return [[0.06, "f_melon", -5.0], [0.34, "f_melon", -8.0]]
		"f_spit":
			for i in SPITS:
				out.append([0.22 + 0.12 * i, "f_pip", -10.0 - 1.5 * (i % 3)])
		"f_wobble": return [[0.03, "f_melon", -1.0], [0.6, "f_melon", -11.0]]
		"f_hula": return [[0.15, "y_rustle", -9.0], [0.85, "y_rustle", -11.0], [1.55, "y_rustle", -10.0]]
		"f_shimmy": return [[0.08, "y_rustle", -9.0], [0.75, "y_rustle", -11.0], [1.4, "y_rustle", -12.0]]
		"f_clop":
			for i in CLOPS.size():
				out.append([CLOPS[i], "f_clop" if i % 2 == 0 else "f_clip", -5.0])
		"f_toss":
			for t: float in TOSS:
				out.append([t, "f_pip", -12.0])
				out.append([t + 0.6, "s_pat", -12.0])
		"f_carousel": return [[0.2, "y_rustle", -13.0], [1.3, "y_rustle", -14.0], [2.45, "s_pat", -15.0]]
		"f_stand": return [[0.1, "t_whish", -14.0], [2.62, "s_pat", -7.0]]
	return out


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


# Turned by `b` round the point `at` (in the parent's space).
static func _about(at: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, at - b * at)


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
	var ease := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(T - 0.3, T, t))
	var size: Vector3 = SPECS[id][1]
	var body: Transform3D = rest.call("Body")
	match kind:
		"f_thump":   # rolls a little to and fro on its round belly
			var r := size.y * 0.5
			var a := 0.34 * sin(t * TAU * 1.5) * exp(-t * 1.5) * ease
			acts["Body"].transform = Transform3D(Basis(), Vector3(0, 0, r * a)) * _about(Vector3(0, r, 0), Basis(Vector3.RIGHT, a)) * body
		"f_wobble":   # a big one: squashes and stretches, its foot where it was
			var q := 0.11 * sin(t * 15.0) * exp(-t * 2.4) * ease
			acts["Body"].transform = Transform3D(Basis().scaled(Vector3(1.0 + q * 0.5, 1.0 - q, 1.0 + q * 0.5)), Vector3.ZERO) * body
		"f_spit":   # the front slice rocks, and pips fly off its point, straight out in front
			var s: Transform3D = rest.call("SliceA")
			acts["SliceA"].transform = s * _about(Vector3.ZERO, Basis())
			var foot := Vector3(0.13, 0.0245, 0.045)
			acts["SliceA"].transform = _about(foot, Basis(Vector3.RIGHT, 0.2 * sin(t * 26.0) * _hump(t, 0.12, 1.3))) * s
			acts["Half"].transform = _about(Vector3(-0.145, 0.03, 0.05), Basis(Vector3.RIGHT, -0.05 * _hump(t, 0.1, 0.9))) * (rest.call("Half") as Transform3D)
			for i in SPITS:
				var u := t - (0.22 + 0.12 * i)
				var from := Vector3(0.13, 0.15, 0.07)
				var v := Vector3((CP._h(i * 3.7) - 0.5) * 0.9, 1.05 + 0.5 * CP._h(i * 5.1), 1.0 + 0.55 * CP._h(i * 7.3))
				var p := from + v * u + Vector3.DOWN * 3.6 * u * u
				var n: Node3D = acts["Seed%d" % i]
				n.visible = u > 0.0 and p.y > 0.004
				if n.visible:
					n.transform = Transform3D(Basis(Vector3(1, 0.3, 0).normalized(), u * 17.0 + i), p)
		"f_hula":   # hips round and round, the crown the other way
			var a := TAU * 3.0 * t / T
			var ax := Vector3(cos(a), 0, sin(a))
			acts["Body"].transform = Transform3D(Basis(ax, 0.17 * ease), Vector3.ZERO) * body
			acts["Crown"].transform = (rest.call("Crown") as Transform3D) * Transform3D(Basis(ax, -0.36 * ease), Vector3.ZERO)
		"f_shimmy":   # its hands twist against each other
			for i in 4:
				acts["T%d" % i].transform = Transform3D(Basis(Vector3.UP, 0.42 * sin(t * TAU * 1.6 + PI * (i % 2)) * ease), Vector3.ZERO) * (rest.call("T%d" % i) as Transform3D)
		"f_clop":   # the two halves in front stand up off the ground, turn to each other and knock; the top nut hops along
			var up := smoothstep(0.02, 0.38, t) * (1.0 - smoothstep(1.88, 2.24, t))
			var gap := 1.0
			for c: float in CLOPS:
				gap = minf(gap, absf(t - c) / 0.11)
			gap = smoothstep(0.0, 1.0, gap)
			var h0: Transform3D = rest.call("Half0")
			var h1: Transform3D = rest.call("Half1")
			var mid := (h0.origin + h1.origin) * 0.5
			for i in 2:
				var h := h0 if i == 0 else h1
				var sd := -1.0 if i == 0 else 1.0
				var held := Transform3D(Basis(Vector3.BACK, PI * 0.5 * sd), Vector3(mid.x + sd * (0.001 + 0.055 * gap), 0.24, mid.z + 0.1))   # (hollow to hollow)
				acts["Half%d" % i].transform = Transform3D(Basis(h.basis.get_rotation_quaternion().slerp(held.basis.get_rotation_quaternion(), up)), h.origin.lerp(held.origin, up) + Vector3(0, 0.06 * _hump(up, 0.0, 1.0), 0))
			var hop := 0.0
			for c: float in [0.5, 1.12, 1.74]:
				hop = maxf(hop, _hump(t, c, c + 0.32))
			acts["Top"].transform = Transform3D(Basis(), Vector3(0, 0.075 * hop, 0)) * (rest.call("Top") as Transform3D)
		"f_toss":   # one after another they jump out, turn over once and drop back in
			for i in TOSS.size():
				var u := (t - float(TOSS[i])) / 0.6
				if u > 0.0 and u < 1.0:
					var c := acts["F%d" % i].get_child(0) as MeshInstance3D
					var m := c.mesh.get_aabb().get_center()
					acts["F%d" % i].transform = Transform3D(Basis(), Vector3(0, 1.5 * u * (1.0 - u), 0)) * _about(m, Basis(Vector3.RIGHT if i % 2 else Vector3.BACK, TAU * smoothstep(0.0, 1.0, u))) * (rest.call("F%d" % i) as Transform3D)
		"f_carousel":   # once round, rising and falling as a merry-go-round does
			acts["Fruit"].transform = Transform3D(Basis(), Vector3(0, 0.02 * absf(sin(t * TAU * 1.25)) * ease, 0)) * (rest.call("Fruit") as Transform3D) * Transform3D(Basis(Vector3.UP, TAU * smoothstep(0.05, T - 0.1, t)), Vector3.ZERO)
		"f_stand":   # up on its end, straight as it can, a look round, and down again
			var up := smoothstep(0.08, 0.7, t) * (1.0 - smoothstep(2.1, 2.64, t))
			var pivot := Vector3(-size.x * 0.5 + 0.05, 0.05, 0)
			var turn := 0.5 * sin((t - 0.8) * TAU / 1.2) * smoothstep(0.75, 0.9, t) * (1.0 - smoothstep(1.85, 2.0, t))
			var land := 0.05 * _hump(t, 2.64, 2.92)
			acts["Body"].transform = _about(pivot, Basis(Vector3.UP, turn) * Basis(Vector3.BACK, (PI * 0.5 - 0.1) * up + land)) * body
