# Chairs for the deck and the poolside, and toys for the pool (the Running List, Dec 24). Made as the garden's things are
# (yard_props.gd: Act_ nodes, "@" places, "!" hidden parts, "~" parts that bend); the shapes are in pool_chairs.gd and pool_toys.gd,
# the sounds in pool_sounds.gd. Every color of a thing is a prop of its own, in one row of Creative's palette (family()), so it
# scatters, copies and hides like any other.
# E: pose(id, acts, t) puts every Act_ node where it is t seconds in, and at the start and the end exactly as built.
# The ones that stay as they were left (TOGGLES; prop_anims.gd STATEFUL): toggle(id, acts, u), u from 1 (as built) to 0.
extends RefCounted

const SportsProps = preload("res://scripts/sports_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var Chairs: GDScript:
	get:
		if Chairs == null:
			Chairs = load("res://scripts/pool_chairs.gd")
		return Chairs
static var Toys: GDScript:
	get:
		if Toys == null:
			Toys = load("res://scripts/pool_toys.gd")
		return Toys

const SEATS := ["Furniture", "Playground"]
const TOYS := ["Playground", "Party"]

const DECK := Vector3(0.758, 0.915, 0.891)
const SLING := Vector3(0.64, 1.01, 1.278)
const LOUNGER := Vector3(0.737, 0.891, 1.918)
const LAWN := Vector3(0.631, 0.869, 0.659)
const DUCKY := Vector3(0.327, 0.431, 0.414)
const FLOAT := Vector3(1.34, 1.042, 1.56)
const RING := Vector3(0.98, 0.231, 0.98)
const MATTRESS := Vector3(0.712, 0.181, 1.85)
const NOODLES := Vector3(0.794, 1.501, 0.784)
# (folded flat, laid flat: the box one placed that way has; prop_library.gd with_state)
const FLAT := {"shut": Vector3(0.64, 0.1, 1.34)}
const LOW := {"shut": Vector3(0.737, 0.521, 1.918)}
# (blown up, they weigh next to nothing)
const AIR := {"mass": 0.5}
const BALL := {"shape": "cylinder", "radius": 0.29, "height": 0.58, "round": true, "bouncy": "beach", "mass": 0.3, "hp": 40}   # (as sports_props.gd's)
const HOOP := {"shape": "cylinder", "radius": 0.49, "height": 0.23, "mass": 0.5}

# id: [label, size (measured: built_size()), E kind, its palette sections, its family, whatever more its type says]
const SPECS := {
	"pool_deck_natural": ["Deck chair, wooden (cedar)", DECK, "p_slats", SEATS, "Deck chair, wooden", {}],
	"pool_deck_white": ["Deck chair, wooden (white)", DECK, "p_slats", SEATS, "Deck chair, wooden", {}],
	"pool_deck_turquoise": ["Deck chair, wooden (turquoise)", DECK, "p_slats", SEATS, "Deck chair, wooden", {}],
	"pool_deck_coral": ["Deck chair, wooden (coral)", DECK, "p_slats", SEATS, "Deck chair, wooden", {}],
	"pool_sling_red": ["Deck chair, canvas (red and white)", SLING, "p_fold", SEATS, "Deck chair, canvas", FLAT],
	"pool_sling_blue": ["Deck chair, canvas (navy and white)", SLING, "p_fold", SEATS, "Deck chair, canvas", FLAT],
	"pool_sling_sunset": ["Deck chair, canvas (sunset stripes)", SLING, "p_fold", SEATS, "Deck chair, canvas", FLAT],
	"pool_sling_green": ["Deck chair, canvas (green and cream)", SLING, "p_fold", SEATS, "Deck chair, canvas", FLAT],
	"pool_lounger_teak": ["Pool lounger (teak, white cushions)", LOUNGER, "p_lounge", SEATS, "Pool lounger", LOW],
	"pool_lounger_white": ["Pool lounger (white, turquoise cushions)", LOUNGER, "p_lounge", SEATS, "Pool lounger", LOW],
	"pool_lounger_sunny": ["Pool lounger (teak, yellow cushions)", LOUNGER, "p_lounge", SEATS, "Pool lounger", LOW],
	"pool_lawn_green": ["Lawn chair, webbed (green and white)", LAWN, "p_boing", SEATS, "Lawn chair, webbed", {}],
	"pool_lawn_orange": ["Lawn chair, webbed (orange and yellow)", LAWN, "p_boing", SEATS, "Lawn chair, webbed", {}],
	"pool_lawn_aqua": ["Lawn chair, webbed (aqua and pink)", LAWN, "p_boing", SEATS, "Lawn chair, webbed", {}],
	"pool_ducky_yellow": ["Rubber ducky", DUCKY, "p_squeak", TOYS, "Rubber ducky", {"mass": 0.6}],
	"pool_ducky_devil": ["Rubber ducky (little devil)", Vector3(0.327, 0.443, 0.446), "p_laugh", TOYS, "Rubber ducky", {"mass": 0.6}],
	"pool_ducky_angel": ["Rubber ducky (little angel)", Vector3(0.327, 0.442, 0.414), "p_squeak", TOYS, "Rubber ducky", {"mass": 0.6}],
	"pool_float_yellow": ["Ducky float", FLOAT, "p_bob", TOYS, "Ducky float", AIR],
	"pool_float_pink": ["Ducky float (pink, in sunglasses)", FLOAT, "p_bob", TOYS, "Ducky float", AIR],
	"pool_ring_candy": ["Swim ring (red and white)", RING, "p_wobble", TOYS, "Swim ring", HOOP],
	"pool_ring_donut": ["Swim ring (frosted donut)", Vector3(0.98, 0.253, 0.98), "p_wobble", TOYS, "Swim ring", HOOP],
	"pool_ring_wave": ["Swim ring (waves)", RING, "p_wobble", TOYS, "Swim ring", HOOP],
	"pool_ball_sunset": ["Beach ball (sunset)", Vector3(0.58, 0.58, 0.58), "p_bounce", TOYS, "Beach ball", BALL],
	"pool_ball_ocean": ["Beach ball (ocean)", Vector3(0.58, 0.58, 0.58), "p_bounce", TOYS, "Beach ball", BALL],
	"pool_mattress_blue": ["Air mattress (blue and white)", MATTRESS, "p_puff", TOYS, "Air mattress", AIR],
	"pool_mattress_rainbow": ["Air mattress (rainbow)", MATTRESS, "p_puff", TOYS, "Air mattress", AIR],
	"pool_mattress_lime": ["Air mattress (lime and pink)", MATTRESS, "p_puff", TOYS, "Air mattress", AIR],
	"pool_noodles": ["Pool noodles in a tub", NOODLES, "p_dance", TOYS, "", {}],
	"pool_lounger_leaves": ["Pool lounger (tropical leaves)", LOUNGER, "p_lounge", SEATS, "Pool lounger", LOW],
	"pool_lounger_lemons": ["Pool lounger (lemons)", LOUNGER, "p_lounge", SEATS, "Pool lounger", LOW],
}

static var _cache := {}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2]


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func family(id: String) -> String:
	return SPECS[id][4] if SPECS.has(id) else ""


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		var d := {"shape": "box", "size": s, "label": SPECS[id][0], "cat": SPECS[id][3][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		d.merge(SPECS[id][5], true)
		if d["shape"] == "cylinder":
			d.erase("size")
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
		mi.visible = (nodes[e[1]] as Node3D).visible   # (hidden till E: the mesh as well, for whoever measures meshes one by one; _show())
		if (e[1] as String).begins_with("Sparks"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(nodes[e[1]] as Node3D).add_child(mi)
	for part: String in c[4]:   # (what bends: a plain mesh at rest, another one while it moves)
		var mi := MeshInstance3D.new()
		mi.name = "Act_" + part
		mi.mesh = c[4][part][1][0]
		mi.material_override = FK.material(c[4][part][0])
		FK.dress(mi, c[4][part][0])
		mi.set_meta("stages", c[4][part][1])
		body.add_child(mi)
	return root


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, hidden?]}, size, what bends
static func _put_together(id: String) -> Array:
	var k := {}
	if family(id).contains("chair") or family(id) == "Pool lounger":
		Chairs.build(id, k)
	else:
		Toys.build(id, k)
	var out := []
	var bends := {}
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] == "~":
			bends[b.substr(1)] = k[b]
		if b[0] == "x":
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b.get_slice(":", 0), b.get_slice(":", 1) if ":" in b else "Body", mesh])
	var pts := PackedVector3Array()
	var at := {}
	for e: Array in out:
		var hidden: bool = k.has("!" + e[1])
		if e[1] != "Body":
			at[e[1]] = [_at(k, e[1]), hidden]
		if not hidden:
			pts.append_array(_at(k, e[1]) * (e[2] as ArrayMesh).get_faces())
	for part: String in bends:
		pts.append_array((bends[part][1][0] as ArrayMesh).get_faces())
	var box := AABB(pts[0], Vector3.ZERO)
	for v in pts:
		box = box.expand(v)
	return [out, -Vector3(box.get_center().x, box.position.y, box.get_center().z), at, box.size, bends]


static func _at(k: Dictionary, part: String) -> Transform3D:
	var a = k.get("@" + part, Vector3.ZERO)
	return a if a is Transform3D else Transform3D(Basis(), a)


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- E

const TIME := {"p_slats": 3.0, "p_fold": 0.75, "p_lounge": 0.9, "p_boing": 1.7, "p_squeak": 2.1, "p_laugh": 2.7, "p_bob": 3.2, "p_wobble": 2.6, "p_bounce": 3.2, "p_puff": 3.4, "p_dance": 3.4}
const VERBS := {"p_slats": "play a tune on its slats", "p_fold": "fold or unfold", "p_lounge": "raise or lower its back", "p_boing": "bounce on its seat",
		"p_squeak": "squeak", "p_laugh": "laugh wickedly", "p_bob": "ride the waves", "p_wobble": "spin and wobble", "p_bounce": "bounce", "p_puff": "deflate and puff up", "p_dance": "dance"}
const TOGGLES := {"p_fold": ["open", "folded"], "p_lounge": ["back up", "flat"]}   # what they are called at 1 and at 0

# The deck chair is a marimba: the longest slat, in the middle, is the lowest, and up the scale the notes lie left and right of it by
# turns (pool_sounds.gd BARS), so two mallets that take turns never cross. Its tune, all our own: [slat (0 the leftmost), when it is
# struck, which mallet (0 the left one), dB]. It comes home on the last beat, low and high at once.
const BEAT := 0.16
const TUNE := [[2, 0.36, 0, -11.0], [5, 0.36 + BEAT, 1, -14.5], [1, 0.36 + BEAT * 2, 0, -13.5], [6, 0.36 + BEAT * 3, 1, -11.5],
		[0, 0.36 + BEAT * 5, 0, -13.5], [5, 0.36 + BEAT * 6, 1, -12.0], [1, 0.36 + BEAT * 7, 0, -14.5], [4, 0.36 + BEAT * 8, 1, -12.0],
		[3, 0.36 + BEAT * 9, 0, -13.0], [2, 0.36 + BEAT * 11, 0, -11.5], [6, 0.36 + BEAT * 11, 1, -14.0]]
const COMES := [0.04, 0.13]    # when each mallet pops out of the air
const GOES := [2.5, 2.58]      # and back into it
const POP := 0.17
const HELD := 0.73             # how steeply a mallet stands on the slat as it strikes (radians)
# The beach ball: [when it leaves the ground, how long it is up], slower than a heavy ball falls. Until the first of them somebody nobody can
# see presses it flat. And what is heard as it leaves the ground, and each time it lands (five bounces of one ball, a recording): [sound, dB].
const HOPS := [[0.3, 1.08], [1.38, 0.86], [2.24, 0.5], [2.74, 0.28]]
const HIGH := 0.9
const BOUNCES := [["ball_bounce_a", -5.0], ["ball_bounce_b", -5.0], ["ball_bounce_c", -9.0], ["ball_bounce_d", -13.0], ["ball_bounce_e", -14.0]]
const PUFFS := [1.55, 2.1, 2.65]   # (the mattress: when each breath goes in)
# The devil ducky has two laughs, by turns (Dec 29): [its sound, [[a quack's start, its end (seconds into the file, measured), how big], ...]].
# Which one is told by the number of the press, and by nothing else: every game knows that number, of a real one as of a disguise.
const LAUGH_AT := 0.06
const LAUGHS := [
	["p_laugh_b", [[0.05, 0.21, 0.45], [0.26, 0.40, 0.35], [0.49, 0.80, 1.0], [0.85, 1.18, 0.95], [1.19, 1.52, 1.0], [1.55, 1.91, 0.95], [1.93, 2.26, 0.9]]],
	["p_laugh_c", [[0.03, 0.46, 1.0], [0.56, 0.71, 0.65], [0.77, 0.93, 0.65], [1.01, 1.19, 0.7], [1.23, 1.41, 0.7], [1.50, 1.93, 0.95]]]]
const TURNS := {"p_laugh": 2}      # (what does another thing at every other press: power_links.gd next_press)


static func laugh(n: int) -> Array:
	return LAUGHS[posmod(n - 1, LAUGHS.size())]


# [when, sound (prop_anim_sounds.gd), dB]. (`n`: the how-manieth press it is, for what has TURNS)
static func sounds(kind: String, n := 1) -> Array:
	var out := []
	match kind:
		"p_slats":
			for hit: Array in TUNE:
				out.append([hit[1], "p_bar_%d" % int(hit[0]), hit[3]])
		"p_boing": out = [[0.1, "p_boing", -9.0], [0.62, "p_boing", -17.0]]
		"p_squeak": out = [[0.06, "duck_squeak_a", -9.0], [0.72, "duck_squeak_b", -9.0], [1.25, "splash_a", -17.0]]
		"p_laugh": out = [[LAUGH_AT, laugh(n)[0], -7.0]]
		"p_bob": out = [[0.06, "p_squeak_big", -7.0], [0.72, "p_squeak_big2", -11.0], [1.25, "p_slosh", -17.0], [2.1, "p_slosh", -20.0]]   # (Dec 29: a duck too, so it squeaks, only bigger)
		"p_wobble": out = [[0.05, "ball_rub_a", -9.0], [0.8, "ball_rub_c", -10.0], [1.45, "ball_rub_b", -9.0], [1.8, "ball_rub_b", -12.0], [2.05, "ball_bounce_d", -9.0], [2.28, "ball_bounce_e", -11.0]]
		"p_bounce":
			out = [[0.0, "ball_rub_b", -12.0], [HOPS[0][0], BOUNCES[0][0], BOUNCES[0][1]]]   # (pressed flat, let go...)
			for i in HOPS.size():   # (...and one for each time it comes down)
				out.append([float(HOPS[i][0]) + float(HOPS[i][1]), BOUNCES[i + 1][0], BOUNCES[i + 1][1]])
		"p_puff":
			out = [[0.08, "ball_rub_a", -10.0], [0.62, "ball_rub_c", -9.0]]
			for t: float in PUFFS:   # (its skin as a breath goes in, and the breath thumping about inside)
				out.append_array([[t - 0.08, "ball_rub_b", -9.0], [t + 0.2, "ball_bounce_e", -9.0]])
		"p_dance": out = [[0.1, "p_noodle", -14.0], [0.95, "p_noodle", -15.0], [1.8, "p_noodle", -16.0], [2.6, "p_noodle", -19.0]]
	return out


# The same for a toggle, `opening` or not.
static func toggle_sounds(kind: String, opening: bool) -> Array:
	match kind:
		"p_fold": return [[0.0, "y_creak", -18.0], [0.35, "y_rustle", -15.0], [0.9, "y_latch", -11.0]] if opening else [[0.0, "y_latch", -14.0], [0.78, "p_flop", -7.0]]
		"p_lounge": return [[0.02, "t_ratchet", -14.0], [0.94, "y_latch", -14.0]] if opening else [[0.0, "y_latch", -15.0], [0.9, "p_flop", -15.0]]
	return []


# How far a toggle has come, x (0..1) of the way through its time: a chair that is let go falls faster and faster.
static func ease_of(kind: String, opening: bool, x: float) -> float:
	if kind == "p_fold" and not opening:
		return pow(minf(x / 0.82, 1.0), 2.0)
	return smoothstep(0.0, 1.0, x)


static func toggle(id: String, acts: Dictionary, u: float) -> void:
	if u >= 1.0:
		_home(acts)
		return
	match act(id):
		"p_fold":
			var at: Dictionary = Chairs.sling_places(u)
			for n: String in at:
				acts[n].transform = at[n]
			var mi: MeshInstance3D = acts["Canvas"]
			var st: Array = mi.get_meta("stages")
			var m: ArrayMesh = st[1] if u <= 0.0 else st[2]
			if mi.mesh != m:
				mi.mesh = m
			if m == st[2]:
				var w: PackedFloat32Array = Chairs.sling_weights(u)
				for i in w.size():
					mi.set_blend_shape_value(i, w[i])
		"p_lounge":
			var at: Dictionary = Chairs.lounger_places(u)
			for n: String in at:
				acts[n].transform = at[n]


static func _home(acts: Dictionary) -> void:
	for n: String in acts:
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		_show(nd, nd.get_meta("shown", true))
		if nd.has_meta("stages") and (nd as MeshInstance3D).mesh != nd.get_meta("stages")[0]:
			(nd as MeshInstance3D).mesh = nd.get_meta("stages")[0]


# Shown or not, and the meshes of a part that hides at rest with it.
static func _show(nd: Node3D, on: bool) -> void:
	nd.visible = on
	if not nd.get_meta("shown", true):
		for c in nd.get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).visible = on


# How far slat i leans forward t seconds in: it shivers off the boards behind it each time it is struck.
static func nod(i: int, t: float) -> float:
	var a := 0.0
	for n: Array in TUNE:
		var on := t - float(n[1])
		if int(n[0]) == i and on > 0.0:
			a += 0.12 * exp(-on * 6.5) * pow(sin(on * 28.0), 2.0)
	return a


# How a mallet is held as it strikes: where the end of its handle is, across, up and out from the back, and how far it leans inward.
static func _grip(hit: Array) -> Vector4:
	var on: Vector3 = Chairs.back_place().affine_inverse() * (Chairs.slat_place(hit[0]) * Vector3(0, Chairs.STRIKE, Chairs.FACE + Chairs.YARN))
	var side := -1.0 if int(hit[2]) == 0 else 1.0
	var over := side * maxf(side * on.x * 0.42 + 0.05, 0.05) - on.x
	var flat: float = Chairs.STICK * cos(HELD)
	return Vector4(on.x + over, on.y - sqrt(flat * flat - over * over), on.z + Chairs.STICK * sin(HELD), asin(over / flat))


# The left (0) or right (1) mallet, t seconds in: [where it is, the middle of its head at the origin and its handle along y; how big,
# 0 when it isn't there; how bright its sparks are]. It bounces off a slat at once, crosses over to its next one up in the air, and
# comes down on it on the beat.
static func mallet_at(hand: int, t: float) -> Array:
	var last := []
	var next := []
	for n: Array in TUNE:
		if int(n[2]) == hand:
			if float(n[1]) <= t:
				last = n
			elif next.is_empty():
				next = n
	var hold := _grip(last if next.is_empty() else next)
	var lift := 0.0
	if last.is_empty():
		var x := clampf((t - float(next[1])) / 0.13 + 1.0, 0.0, 1.0)
		lift = (0.5 + 0.03 * sin(t * 11.0)) * (1.0 - pow(x, 2.2))
	elif next.is_empty():
		lift = 0.52 * (1.0 - pow(1.0 - clampf((t - float(last[1])) / 0.2, 0.0, 1.0), 4.0))
	else:
		var gap := float(next[1]) - float(last[1])
		var x := (t - float(last[1])) / gap
		hold = _grip(last).lerp(hold, smoothstep(0.12, 0.88, x))
		lift = minf(0.3 + 0.5 * gap, 0.52) * (1.0 - pow(2.0 * x - 1.0, 4.0))
	var down := HELD - lift
	var to := Vector3(sin(hold.w) * cos(down), -cos(hold.w) * cos(down), sin(down))   # (from its head along the handle)
	var a := (t - float(COMES[hand])) / POP
	var b := (t - float(GOES[hand])) / POP
	var big := 0.0
	if a > 0.0 and b < 1.0:
		big = 1.0 + 2.6 * pow(minf(a, 1.0) - 1.0, 3.0) + 1.6 * pow(minf(a, 1.0) - 1.0, 2.0)
		if b > 0.0:
			big = 1.0 - 2.6 * pow(b, 3.0) + 1.6 * pow(b, 2.0)
	var place: Transform3D = Chairs.back_place()
	var y := place.basis * to
	var x := y.cross(place.basis.z).normalized()
	var mid: Vector3 = place * (Vector3(hold.x, hold.y, hold.z) - to * Chairs.STICK * 0.5)   # (it grows and shrinks round its own middle)
	var spark := _hump(t, float(COMES[hand]), float(COMES[hand]) + 0.36) + _hump(t, float(GOES[hand]), float(GOES[hand]) + 0.36)
	return [Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * maxf(big, 0.001)), mid - y * Chairs.STICK * 0.5 * maxf(big, 0.001)), maxf(big, 0.0), spark]


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


# What bends, bent: how much of each of its shapes.
static func _bend(nd: Node3D, w: Array) -> void:
	var mi := nd as MeshInstance3D
	var m: ArrayMesh = mi.get_meta("stages")[2]
	if mi.mesh != m:
		mi.mesh = m
	for i in w.size():
		mi.set_blend_shape_value(i, w[i])


# How high a hopping ball is t seconds in, and how hard it is squashed (0..1) where it meets the floor.
static func ball_at(t: float) -> Vector2:
	var most: float = HOPS[0][1]
	var squash := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(float(HOPS[0][0]) - 0.04, float(HOPS[0][0]) + 0.05, t))
	for h: Array in HOPS:
		var t0: float = h[0]
		var d: float = h[1]
		squash = maxf(squash, (1.0 - clampf(absf(t - t0) / 0.07, 0.0, 1.0)) * d / most)
		squash = maxf(squash, (1.0 - clampf(absf(t - t0 - d) / 0.07, 0.0, 1.0)) * d / most)
		if t > t0 and t < t0 + d:
			var u := (t - t0) / d
			return Vector2(4.0 * HIGH * (d / most) * (d / most) * u * (1.0 - u), squash)
	return Vector2(0.0, squash)


# How full of air the mattress is: it sinks, its skin rubbing, then three breaths bring it back, each a little too much.
static func air_at(t: float) -> float:
	var a := lerpf(1.0, 0.3, smoothstep(0.08, 1.2, t))
	for i in PUFFS.size():
		var x := clampf((t - float(PUFFS[i])) / 0.42, 0.0, 1.0)
		a += (0.7 / 3.0) * (smoothstep(0.0, 0.55, x) + 0.45 * sin(PI * x) * (1.0 - x))
	return a


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var kind := act(id)
	_home(acts)
	var T: float = TIME[kind]
	if t <= 0.0 or t >= T:
		return
	var body: Transform3D = (acts["Body"] as Node3D).get_meta("rest")
	var ease := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(T - 0.35, T, t))
	match kind:
		"p_slats":
			for i in 7:
				var nd: Node3D = acts["Slat%d" % i]
				nd.transform = (nd.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, nod(i, t) * (1.0 - smoothstep(T - 0.3, T, t))), Vector3.ZERO)
			for i in 2:
				var m := mallet_at(i, t)
				var nd: Node3D = acts["MalletL" if i == 0 else "MalletR"]
				var sp: Node3D = acts["SparksL" if i == 0 else "SparksR"]
				var where: Transform3D = m[0]
				_show(nd, m[1] > 0.0)
				nd.transform = where
				_show(sp, m[2] > 0.01)
				var mid := where * Vector3(0, Chairs.STICK * 0.5, 0)
				var turned := where.basis.orthonormalized() * Basis(Vector3.UP, t * 5.0).scaled(Vector3.ONE * maxf(m[2] * 1.15, 0.001))
				sp.transform = Transform3D(turned, mid - turned * Vector3(0, Chairs.STICK * 0.5, 0))
		"p_boing":   # (somebody nobody can see drops into it)
			var d := smoothstep(0.02, 0.14, t) * exp(-maxf(t - 0.14, 0.0) * 3.2) * cos(maxf(t - 0.14, 0.0) * 21.0) * (1.0 - smoothstep(T - 0.3, T, t))
			_bend(acts["Web"], [clampf(d, -0.8, 1.0)])
			var hop := 0.045 * _hump(t, 0.27, 0.5) + 0.018 * _hump(t, 0.57, 0.74)
			acts["Body"].transform = Transform3D(Basis(Vector3.BACK, 0.05 * sin((t - 0.27) * 14.0) * _hump(t, 0.27, 0.74)), Vector3(0, hop, 0)) * body
		"p_squeak":
			# squeezed flat, let go: it shoots up a little too tall, hops, and bobs from side to side as if there were water under it
			var sq := _hump(t, 0.0, 0.34) * 0.34 - _hump(t, 0.3, 0.52) * 0.14 + _hump(t, 0.70, 0.90) * 0.17 - _hump(t, 0.89, 1.04) * 0.05
			var hop := 0.13 * _hump(t, 0.34, 0.62)
			var on := smoothstep(0.92, 1.14, t) * (1.0 - smoothstep(1.55, T, t))
			var roll := 0.17 * sin((t - 0.92) * 10.5) * on
			var pitch := 0.09 * sin((t - 0.92) * 13.0 + 0.8) * on
			acts["Body"].transform = Transform3D(Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, pitch) * Basis().scaled(Vector3(1.0 + sq * 0.42, 1.0 - sq, 1.0 + sq * 0.42)),
					Vector3(0, hop + 0.09 * absf(roll) + 0.12 * absf(pitch), 0)) * body
		"p_laugh":   # (its head thrown back, and every quack goes right through it: up it jerks, and shudders)
			var quacks: Array = laugh(acts["Body"].get_meta("n", 1))[1]
			var from: float = LAUGH_AT + float(quacks[0][0])
			var to: float = LAUGH_AT + float(quacks[-1][1])
			var up := 0.0
			var shake := 0.0
			for q: Array in quacks:
				var x := clampf((t - LAUGH_AT - float(q[0])) / (float(q[1]) - float(q[0])), 0.0, 1.0)
				up += float(q[2]) * sin(PI * pow(x, 0.6))
				shake += float(q[2]) * sin(PI * x) * sin((t - LAUGH_AT - float(q[0])) * 58.0)
			var back := 0.15 * smoothstep(from, from + 0.3, t) * (1.0 - smoothstep(to, to + 0.3, t)) + 0.13 * up
			var roll := 0.075 * shake
			acts["Body"].transform = Transform3D(Basis(Vector3.RIGHT, -back) * Basis(Vector3.BACK, roll) * Basis().scaled(Vector3(1.0 - 0.035 * up, 1.0 + 0.08 * up, 1.0 - 0.035 * up)),
					Vector3(0, 0.03 * up + 0.12 * back + 0.09 * absf(roll), 0)) * body
		"p_bob":   # (over the waves: its nose goes up each one and down behind it)
			var pitch := 0.15 * sin(t * 4.4) * ease
			var roll := 0.1 * sin(t * 3.1 + 0.6) * ease
			var up := (0.13 + 0.09 * sin(t * 4.4 - 1.2)) * ease
			acts["Body"].transform = Transform3D(Basis(Vector3.UP, 0.12 * sin(t * 2.0) * ease) * Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, roll), Vector3(0, up + 0.55 * absf(pitch) * 0.6 + 0.3 * absf(roll), 0)) * body
		"p_wobble":   # (tipped up on its edge, round and round, lower and faster, as a coin comes to rest)
			var up := smoothstep(0.0, 0.45, t)
			var left := clampf((T - 0.12 - t) / (T - 0.57), 0.0, 1.0)
			var tilt := 0.62 * up * pow(left, 0.62)
			var way := 5.2 * t + 9.0 * (1.0 - pow(left, 0.55))
			var axis := Vector3(cos(way), 0, sin(way))
			var b := Basis(axis, tilt)
			var r := 0.485
			# (its low edge stays on the ground, and stays put: a point of the rim, rolled round)
			acts["Body"].transform = Transform3D(b, Vector3(0, sin(tilt) * r - 0.125 * (1.0 - cos(tilt)) * 0.0, 0)) * body
		"p_bounce":
			var hs := ball_at(t)
			var s := 0.2 * hs.y
			var ball: Transform3D = (acts["Ball"] as Node3D).get_meta("rest")
			acts["Ball"].transform = SportsProps.bounced(acts["Body"], ball, hs.x, s, 0.29, TAU * smoothstep(HOPS[0][0], T - 0.3, t))
		"p_puff":
			var a := air_at(t)
			a = lerpf(a, 1.0, smoothstep(T - 0.3, T, t))
			acts["Body"].transform = Transform3D(Basis(Vector3.UP, 0.03 * sin(t * 40.0) * _hump(t, 0.1, 1.15)).scaled(Vector3.ONE) * Basis().scaled(Vector3(1.0 + 0.035 * (1.0 - a), a, 1.0 + 0.02 * (1.0 - a))), Vector3.ZERO) * body
		"p_dance":
			var w := 7.4 * t
			_bend(acts["Noodles"], [cos(w) * ease, sin(w) * ease])
			acts["Body"].transform = Transform3D(Basis(Vector3.UP, 0.16 * sin(w * 0.5) * ease), Vector3(0, 0.03 * absf(sin(w)) * ease, 0)) * body
