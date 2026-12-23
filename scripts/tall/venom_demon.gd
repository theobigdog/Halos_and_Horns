# The Venom Demon (demon; Dec 9, one of Ted's three extra demons so the teams are equal: "Add all of them"). His
# picture (tools/previews/concepts/dec9/poison.png, git-ignored) is the brief for the look and mood: a green winged
# lizard-demon dripping venom in a toxic swamp. Built ORIGINAL in our tall, stylized style, and kept clearly apart from
# the Infernal Dragon (a big crimson horned dragon) and the Zombie Demon (rotting green): a lean, wiry poison-frog /
# newt imp, goofy-spooky, never slimy-gross.
#   - a build of his own (mixable since Dec 17: Characters.TALL_FIGURE "man", so his head, upper and lower go with any man's; tried on the plain men's body), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms and legs, so every joint bends as theirs do) and moved through
#     venom_demon_head.gd's `bulk`: a narrow ribcage, a pinched waist, a slight hunch, stringy arms with knobbly
#     elbows, bony knees, long thin shins;
#   - glossy, wet-looking skin (the head file's shader): bright toxic green with black warning blotches, a yellow belly,
#     throat and inner limbs, ribs showing along his flanks;
#   - frog hands (three long splayed fingers and a thumb, each ending in a round sticky pad with a little black claw)
#     and newt feet (four long splayed toes on pads); leather wraps round his forearms;
#   - a newt's crest: a scalloped violet fin down his spine from between his wings to his tail, and on along the top of
#     the tail;
#   - a rope belt knotted at his hip, three glass vials of glowing venom hanging from it (worn at the hips, out of the
#     way of his throws), and a loincloth of swamp leaves over a ragged hide;
#   - a long newt tail (flattened side to side, the crest along its top, yellow underneath, its tip glowing with venom
#     and dripping), on four helper bones of its own (Sway: a slow sinuous swish, streaming back when he runs);
#   - leathery wings (demon_wings.gd's skeleton of a wing, its own materials): yellow-green membrane with glowing venom
#     veins, black spots, a violet trailing edge; the bones banded black and green (tagged for wing_motion.gd);
#   - his head, frill and crown (two short curling horns): venom_demon_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of him but his wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const VH = preload("res://scripts/tall/venom_demon_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "VenomDemon"
const LABEL := "Poison Arrow Demon"
const ROLE := "demon"
const CROWN := "horns_venom"
const CROWN_LABEL := "Poison Arrow horns"
const PALETTE := VH.PALETTE

const P_SKIN := VH.P_SKIN
const P_CLAW := VH.P_CLAW
const P_LEATHER := VH.P_LEATHER
const P_GLASS := VH.P_GLASS
const P_VENOM := VH.P_VENOM
const P_FRILL := VH.P_FRILL
const P_LEAF := VH.P_LEAF
const P_CORK := VH.P_CORK
const P_HIDE := VH.P_HIDE
const P_SPINE := VH.P_SPINE
const P_GLAND := VH.P_GLAND

const BELT_Y := 1.16

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := VH.material(skin_hex)
	match slot:
		"head":
			var mat := m
			if role in MOUTH_ROLES:
				# standing about his jaw drops now and then (scripts/mouth_rig.gd sets `mouth_open` on his own copy)
				mat = VH.own(m)
				MouthRig.mouth_material(sk, mat)
			VH.add(sk, mat)
		"upper":
			K.put(sk, "VenomDemon_Body", _upper_mesh(), m)
			K.put(sk, "VenomDemon_Gear", _gear_mesh(), m)
		"lower":
			K.put(sk, "VenomDemon_Legs", _lower_mesh(), m)
			K.put(sk, "VenomDemon_Loincloth", _loincloth_mesh(), m)
			K.put(sk, "VenomDemon_Tail", Sway.remapped(_tail_mesh(), sk, tail), m)
			if tail and sk.get_node_or_null("VenomDemonSway") == null:
				var s := Sway.new()
				s.name = "VenomDemonSway"
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return VH.hull()


static func worn_hull() -> PackedVector3Array:
	return VH.worn_hull()


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The bag's mesh with its first `count` points moved through VH.bulk (his build), skinned as they were where the
# figure put them; normals from the moved shape, rest normals in CUSTOM1 (VH.finish).
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = VH.bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return VH.finish(out)


# A rule that skins everything to the body's weights at one point (rigid on the skin there).
static func _at(p: Vector3) -> Callable:
	var w: Dictionary = M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


static func _const_w(w: Dictionary) -> Callable:
	return func(_p: Vector3) -> Dictionary: return w


# Points on him (after his build): the torso's surface `d` out at height y, angle a; the arm's.
static func torso_out(y: float, a: float, d: float) -> Vector3:
	return VH.bulk(M.torso_out(y, a, d, 0.0))


static func torso_nrm(y: float, a: float) -> Vector3:
	return (VH.bulk(M.torso_out(y, a, 0.02, 0.0)) - VH.bulk(M.torso_out(y, a, 0.0, 0.0))).normalized()


static func arm_out(side: float, x: float, phi: float, d: float) -> Vector3:
	return VH.bulk(M.arm_point(side, x, phi, d))


# ---------------- the upper body: torso, arms, hands ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	M.torso(b, 48, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_SKIN)
		M.arm(b, side)
	var n := b.v.size()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		_hand(b, side)
	_crest(b)
	_glands(b)
	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 6)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLAW)
	b.round_tube(path, Vector3.UP, 6, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.95))


# A long thin finger (knobbly at the knuckles) ending in a round sticky pad, a little black claw hooking out over it.
static func _finger(b, pts: Array, r: float, pad: float) -> void:
	var path := K.spline(pts, 9)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
		return r * (1.0 - 0.22 * t) * (1.0 + 0.16 * g(t - 0.4, 0.07) + 0.12 * g(t - 0.72, 0.06)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	var c := last + dir * pad * 0.45
	b.group()
	b.paint(Color(0, 1, 0, 1), P_SKIN)   # (G: its underside his belly's orange, as under the tail)
	b.blob(c, 6, 12, func(d: Vector3) -> Vector3: return d * Vector3(pad * 1.05, pad * 0.55, pad * 1.05))
	var up := Vector3.UP
	_claw(b, [c + up * pad * 0.35, c + up * pad * 0.45 + dir * pad * 0.9, c + dir * pad * 1.5 - up * pad * 0.2], pad * 0.32)


static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(0.952, 1.068, t)
		var hw := lerpf(0.033, 0.05, smoothstep(0.0, 0.55, t)) - 0.008 * smoothstep(0.82, 1.0, t)
		var hh := lerpf(0.026, 0.017, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			ring.append(Vector3(x * side, y0 + sin(a) * hh - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	b.tube(rings, true)
	# a big frog's hand: three long fingers splaying wide, the middle longest, drooping at the ends onto fat pads
	for f in 3:
		var u := float(f) - 1.0
		var z := z0 + u * 0.03
		var len: float = [0.11, 0.13, 0.108][f]
		var spread := u * 0.062
		var pts := [Vector3(1.05 * side, y0 - 0.002, z), Vector3((1.05 + len * 0.4) * side, y0 - 0.004, z + spread * 0.4),
				Vector3((1.05 + len * 0.75) * side, y0 - 0.013, z + spread * 0.8), Vector3((1.05 + len) * side, y0 - 0.026, z + spread)]
		_finger(b, pts, 0.012, 0.0178)
	var thumb := [Vector3(0.978 * side, y0 - 0.006, z0 + 0.034), Vector3(1.02 * side, y0 - 0.013, z0 + 0.066),
			Vector3(1.064 * side, y0 - 0.022, z0 + 0.09)]
	_finger(b, thumb, 0.0122, 0.0152)


# A knobbly ridge down his spine from the nape to his tail's root: small spines leaning back, big and small by turns.
static func _crest(b) -> void:
	var cnt := 26
	for k in cnt:
		var u := float(k) / (cnt - 1)
		var y := lerpf(1.86, 1.2, u)
		var a := M.back_a(y, 0.0)
		var root := torso_out(y, a, -0.002)
		var nrm := torso_nrm(y, a)
		var dir := (nrm + Vector3(0.0, -0.45, 0.0)).normalized()
		var big := k % 2 == 0
		var hgt := (0.021 if big else 0.012) * lerpf(0.85, 1.0, sin(PI * clampf(u * 1.3, 0.0, 1.0)))
		var r := (0.0085 if big else 0.006)
		b.use(_at(root))
		b.group()
		b.paint(Color(0, 0, 0, 1), P_SPINE)
		var path := K.spline([root - dir * 0.005, root + dir * hgt * 0.5 + nrm * 0.002, root + dir * hgt], 4)
		b.round_tube(path, Vector3.RIGHT, 6, func(t: float) -> float: return r * pow(1.0 - t, 0.8) + 0.0005)
	b.use(M.rule())


# The venom glands: a row of glowing blisters down each side of his back (a newt's warts, his venom sacs), biggest
# under the shoulder blades, and a pair on the backs of his shoulders.
static func _glands(b) -> void:
	var spots := []
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var u := float(k) / 3.0
			var y := lerpf(1.6, 1.33, u)
			var x := (0.088 + 0.012 * sin(u * 3.0)) * side
			spots.append([y, M.back_a(y, x), lerpf(0.025, 0.016, u)])
		spots.append([1.79, M.back_a(1.79, 0.125 * side), 0.019])
	for e in spots:
		var a: float = e[1]
		var y: float = e[0]
		var r: float = e[2]
		var nrm := torso_nrm(y, a)
		var c := torso_out(y, a, -r * 0.35)
		b.use(_at(c))
		b.group()
		b.paint(Color(nrm.x * 0.5 + 0.5, nrm.y * 0.5 + 0.5, nrm.z * 0.5 + 0.5, 1.0), P_GLAND)
		b.blob(c, 7, 12, func(d: Vector3) -> Vector3: return d * r - nrm * (d.dot(nrm) * r * 0.25))
	# and on the tops of his shoulders, two each, where they show from the front
	for side: float in [-1.0, 1.0]:
		for e in [[0.2, -0.3, 0.026], [0.268, 0.25, 0.021]]:
			var x: float = e[0]
			var ph: float = e[1]
			var r: float = e[2]
			var nrm := (arm_out(side, x, ph, 0.02) - arm_out(side, x, ph, 0.0)).normalized()
			var c := arm_out(side, x, ph, -r * 0.35)
			b.use(_at(c))
			b.group()
			b.paint(Color(nrm.x * 0.5 + 0.5, nrm.y * 0.5 + 0.5, nrm.z * 0.5 + 0.5, 1.0), P_GLAND)
			b.blob(c, 7, 12, func(d: Vector3) -> Vector3: return d * r - nrm * (d.dot(nrm) * r * 0.25))
	b.use(M.rule())


# ---------------- gear: wraps on the forearms ----------------

static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# leather strips wound round the forearm from below the elbow to the wrist, a rolled lip at each end
		var br := []
		var xs := [0.78, 0.785, 0.8, 0.84, 0.88, 0.92, 0.95, 0.958]
		var ds := [0.002, 0.007, 0.008, 0.0075, 0.007, 0.007, 0.0065, 0.002]
		for k in xs.size():
			var ring := []
			for j in 20:
				ring.append(arm_out(side, xs[k], TAU * j / 20.0, ds[k]))
			br.append(ring)
		b.group()
		b.paint(Color(0, 0, 0, 1), P_LEATHER)
		b.tube(br, false)
		# a loose end of the strip hanging from under the wrist
		var root := arm_out(side, 0.93, PI, 0.008)
		b.use(_at(root))
		var pts := [root, root + Vector3(0.01 * side, -0.03, -0.004), root + Vector3(0.016 * side, -0.06, -0.012)]
		b.group()
		b.paint(Color(0, 0, 0, 1), P_LEATHER)
		b.sweep(K.spline(pts, 5), Vector3(0, 0, 1), 6, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a) * 0.009 * (1.0 - 0.15 * i / 5.0), sin(a) * 0.0018), true)
		b.use(M.rule())
	_cache["gear"] = VH.finish(b.commit())
	return _cache["gear"]


# ---------------- the lower body: legs, feet, belt, vials ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_SKIN)
		M.leg_tube(b, side, M.LEG_TOP, 0.11, 0.0, 20, true)
	var n := b.v.size()
	for side: float in [-1.0, 1.0]:
		_foot(b, side)
	_belt(b)
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


# A frog's hind foot: a slim heel, a long instep, five long toes splayed wide from the ball (the fourth longest), each
# on a round pad with a little black claw, webbed between them (the webs scalloped, violet-tinged).
static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	b.use(K.LEG_L if side > 0.0 else K.LEG_R)
	var path := K.spline([Vector3(x, 0.15, -0.062), Vector3(x, 0.09, -0.07), Vector3(x, 0.05, -0.04), Vector3(x, 0.034, 0.025),
			Vector3(x, 0.027, 0.08)], 12)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SKIN)
	b.sweep(path, Vector3.FORWARD, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 14.0
		var w := lerpf(0.03, 0.058, smoothstep(0.3, 1.0, t))
		var h := lerpf(0.032, 0.02, t)
		var heel := 0.01 * g(t - 0.35, 0.15) * maxf(-sin(a), 0.0)
		return Vector2(cos(a) * w, sin(a) * h - heel), true)
	var ball := Vector3(x, 0.025, 0.074)
	var toes := []
	for k in 5:
		var u := float(k) / 4.0 - 0.5          # -0.5 his inner toe .. 0.5 his outer
		var ang := u * 1.75
		var fwd := Vector3(sin(ang) * side, 0.0, cos(ang))
		var len: float = [0.088, 0.112, 0.135, 0.15, 0.112][k]
		var root := ball + Vector3(u * 0.064 * side, 0.0, -absf(u) * 0.014)
		var pts := [root, root + fwd * len * 0.4 + Vector3(0, 0.006, 0), root + fwd * len * 0.75 + Vector3(0, -0.002, 0),
				root + fwd * len + Vector3(0, -0.012, 0)]
		toes.append(K.spline(pts, 9))
		_finger(b, pts, 0.0112, 0.017)
	# the webs: a thin sheet between each pair of toes, out to about two thirds of them, dipping in between
	for k in 4:
		var pa: Array = toes[k]
		var pb: Array = toes[k + 1]
		for face: float in [1.0, -1.0]:
			var rows := []
			for i in 6:
				var t := float(i) / 5.0
				var row := []
				for j in 7:
					var s := float(j) / 6.0
					var reach := t * (0.7 - 0.32 * sin(PI * s))
					var qa := _along(pa, reach)
					var qb := _along(pb, reach)
					row.append(qa.lerp(qb, s) + Vector3(0, 0.0012 * face - 0.002 * sin(PI * s) * t, 0))
				rows.append(row)
			b.group()
			b.paint(Color(0.3, 0, 0, 1), P_SKIN)
			VH.grid_col(b, rows, [], func(_p: Vector3) -> Vector3: return Vector3(0, face, 0), false)


# The point `t` (0..1) along a spline's points.
static func _along(pts: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)


# The belt: a thick rope round his hips, knotted on his left hip with two ends hanging; three vials hang from it.
static func _rope(b, pts: Array, r: float, closed := false) -> void:
	var rings := []
	var u2 := []
	var along := 0.0
	var cnt := pts.size()
	var tot := cnt + (1 if closed else 0)
	for i in tot:
		var p: Vector3 = pts[i % cnt]
		var prev: Vector3 = pts[(i - 1 + cnt) % cnt] if (closed or i > 0) else p
		var nxt: Vector3 = pts[(i + 1) % cnt] if (closed or i < cnt - 1) else p
		var tg := (nxt - prev).normalized()
		var s1 := tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized()
		var s2 := tg.cross(s1).normalized()
		if i > 0:
			along += p.distance_to(pts[(i - 1) % cnt])
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			ring.append(p + (s1 * cos(a) + s2 * sin(a)) * r)
		rings.append(ring)
		u2.append(Vector2(along, 0.0))
	b.group()
	b.paint(Color(0, 0, 1, 1), P_LEATHER)
	b.tube(rings, not closed, u2)


static func _belt(b) -> void:
	b.use(M.rule())
	var pts := []
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(torso_out(BELT_Y + 0.006 * sin(a * 2.0 + 0.5), a, 0.011))
	_rope(b, pts, 0.0105, true)
	# the knot on his left hip, and its two ends
	var ka := 0.55
	var kn := torso_out(BELT_Y, ka, 0.02)
	var nrm := torso_nrm(BELT_Y, ka)
	b.use(_at(kn))
	b.group()
	b.paint(Color(0, 0, 1, 1), P_LEATHER)
	b.blob(kn, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.019, 0.016, 0.019))
	for e: float in [-1.0, 1.0]:
		var r0 := kn + Vector3(0, -0.01, 0) + nrm * 0.004
		var dirn := Vector3(e * 0.25, -1.0, 0.0).normalized()
		var tail := [r0, r0 + dirn * 0.05 + nrm * 0.008, r0 + dirn * 0.1 + nrm * 0.006 + Vector3(e * 0.006, 0, 0)]
		var path := K.spline(tail, 6)
		_rope(b, path, 0.0075)
		# the frayed end
		var endp: Vector3 = path[path.size() - 1]
		b.group()
		b.paint(Color(0, 0, 1, 1), P_LEATHER)
		b.round_tube([endp, endp + dirn * 0.012], dirn, 8, func(t: float) -> float: return 0.0085 + 0.002 * t)
	# the vials: one at the front of his left hip, one at the back of it, one at the front of his right
	var fills := [0.72, 0.55, 0.82]
	var spots := [0.18, -0.55, PI - 0.25]
	for k in 3:
		_vial(b, spots[k], fills[k], k)


# A round glass flask of glowing venom hung from the rope by a loop round its neck: its foot, belly, a narrow neck, a
# lip and a cork. UV2.y its height (0 the foot .. 1 the lip), UV2.x how full it is (the shader draws the venom).
static func _vial(b, a: float, fill: float, k: int) -> void:
	var top := torso_out(BELT_Y - 0.01, a, 0.024)
	var out := torso_nrm(BELT_Y - 0.01, a)
	out.y = 0.0
	out = out.normalized()
	b.use(_at(top))
	var hgt := 0.112 if k != 1 else 0.096
	var c := top + out * 0.02 + Vector3(0, -hgt - 0.004, 0)
	var tilt := (Vector3.UP + out * 0.12).normalized()
	var side := tilt.cross(out).normalized()
	var fwd := side.cross(tilt).normalized()
	var prof := [[0.0, 0.004], [0.04, 0.021], [0.14, 0.029], [0.32, 0.034], [0.5, 0.031], [0.64, 0.02], [0.72, 0.0105],
			[0.88, 0.0095], [0.94, 0.0118], [1.0, 0.0115]]
	var rings := []
	var u2 := []
	var rk := 1.22 if k != 1 else 1.05
	for e in prof:
		var t: float = e[0]
		var r: float = float(e[1]) * rk
		var ring := []
		for j in 14:
			var ang := TAU * j / 14.0
			ring.append(c + tilt * (t * hgt) + (side * cos(ang) + fwd * sin(ang)) * r)
		rings.append(ring)
		u2.append(Vector2(fill, t))
	b.group()
	b.paint(Color(0, 0, 0, 1), P_GLASS)
	b.tube(rings, true, u2)
	# the cork
	var cc := c + tilt * hgt
	b.group()
	b.paint(Color(0, 0, 0, 1), P_CORK)
	b.round_tube([cc - tilt * 0.008, cc + tilt * 0.012], fwd, 10, func(t: float) -> float: return 0.0095 * rk * (1.0 + 0.12 * t))
	# the loop round its neck, up to the rope
	var nk := c + tilt * (hgt * 0.8)
	var loop := []
	for i in 13:
		var ang := TAU * i / 12.0
		loop.append(nk + (side * cos(ang) + fwd * sin(ang)) * 0.0125 * rk)
	_rope(b, loop, 0.0032, false)
	_rope(b, [nk + fwd * 0.0125 * rk * -1.0, nk.lerp(top, 0.5) - out * 0.004, top], 0.0032)


# ---------------- the loincloth: swamp leaves over a ragged hide ----------------

# Hung from the rope, front and back (built where he is, after his build, held clear of his thighs). Skinned to his
# hips at the top, easing onto both thighs lower down, so they ride his legs in a run and a crouch (the hellhound's
# kilt's rule).
const TAB_TOP := BELT_Y - 0.008
static func _tab_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.1, 0.86, p.y)
	var s := 0.5 + 0.22 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


# The panel's surface (front or back) at (x, y): clear of his belly or seat and of both thighs; `lift` further out.
static func _panel_z(front: bool, x: float, y: float, lift: float) -> float:
	var sg := 1.0 if front else -1.0
	var a_mid := PI * 0.5 * sg
	var z := VH.bulk(M.torso_out(TAB_TOP, a_mid, 0.0, 0.0)).z + 0.02 * sg
	if y > M.CROTCH_Y + 0.01:
		var a := M.front_a(y, x) if front else M.back_a(y, x)
		var zs := VH.bulk(M.torso_out(y, a, 0.0, 0.0)).z + 0.016 * sg
		z = maxf(z * sg, zs * sg) * sg
	for side: float in [-1.0, 1.0]:
		var lp := VH.bulk(M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0 if front else PI, 0.0))
		z = maxf(z * sg, (lp.z + 0.05 * sg) * sg) * sg
	z -= sg * 0.5 * x * x
	return z + lift * sg


static func _loincloth_mesh() -> ArrayMesh:
	if _cache.has("loin"):
		return _cache["loin"]
	var b := K.Bag.new()
	b.use(_tab_weights)
	for front: bool in [true, false]:
		var sg := 1.0 if front else -1.0
		var y1 := 0.83 if front else 0.86
		# the hide: a ragged panel (two faces, closed at the hem)
		var rows := []
		var uvs := []
		var nr := 16
		var nc := 10
		for i in nr + 1:
			var t := float(i) / nr
			var fp := []
			var bp := []
			var fu := []
			var bu := []
			for j in nc + 1:
				var u := float(j) / nc * 2.0 - 1.0
				var y := lerpf(TAB_TOP, y1 - 0.04 * (1.0 - absf(u)), t)
				var x := u * lerpf(0.115, 0.095, t)
				var z := _panel_z(front, x, y, 0.0)
				fp.append(Vector3(x, y, z))
				bp.append(Vector3(x, y, z - 0.008 * sg))
				fu.append(Vector2(float(j) / nc, t))
				bu.append(Vector2(float(j) / nc, t))
			bp.reverse()
			bu.reverse()
			rows.append(fp + bp)
			uvs.append(fu + bu)
		b.group()
		b.paint(Color(0, 0, 0, 1), P_HIDE)
		VH.grid_col(b, rows, [], func(p: Vector3) -> Vector3: return Vector3(0, 0, sg) if absf(p.x) < 0.09 else Vector3(signf(p.x), 0, sg * 0.5), true, uvs)
		# the leaves over it: long pointed swamp leaves hanging from the rope, overlapping, a little splayed
		var leaves := [[-0.075, 0.26, -0.12, 0.2], [-0.04, 0.32, -0.05, 0.75], [0.0, 0.3, 0.02, 0.35], [0.04, 0.33, 0.06, 0.9],
				[0.078, 0.25, 0.13, 0.5]]
		var li := 0
		for e in leaves:
			var x0: float = e[0] * (1.0 if front else -1.0)
			var L: float = e[1] * (1.0 if front else 0.92)
			var tilt: float = e[2] * (1.0 if front else -1.0)
			var lift := 0.007 + 0.003 * float(li % 2)
			_leaf(b, front, x0, L, tilt, lift, e[3])
			li += 1
	_cache["loin"] = VH.finish(b.commit())
	return _cache["loin"]


# One leaf: a long blade from the rope down (widest a third of the way, a point at the end), lying on the panel `lift`
# out from it, a thin lens (two faces meeting at its edge). UV.x across (0.5 the midrib), UV.y down it.
static func _leaf(b, front: bool, x0: float, L: float, tilt: float, lift: float, hue: float) -> void:
	var sg := 1.0 if front else -1.0
	var nr := 10
	var nc := 6
	for face: float in [1.0, -1.0]:
		var rows := []
		var uvs := []
		for i in nr + 1:
			var t := float(i) / nr
			var row := []
			var ur := []
			var W := 0.03 * pow(sin(PI * minf(t * 1.4 + 0.12, 1.0)), 0.6) * pow(1.0 - t, 0.35) + 0.0008
			for j in nc + 1:
				var u := float(j) / nc * 2.0 - 1.0
				var y := TAB_TOP + 0.004 - L * t
				var x := x0 + tilt * L * t + u * W
				var bow := 0.004 * (1.0 - u * u)
				var z := _panel_z(front, x, y, lift + bow * face * 0.5 + 0.0012 * face + 0.004 * t)
				row.append(Vector3(x, y, z))
				ur.append(Vector2(float(j) / nc, t))
			rows.append(row)
			uvs.append(ur)
		b.group()
		b.paint(Color(hue, 0, 0, 1), P_LEAF)
		var cols := []
		for i in nr + 1:
			var cr := []
			for j in nc + 1:
				cr.append(Color(hue, 0, 0, 1))
			cols.append(cr)
		VH.grid_col(b, rows, cols, func(_p: Vector3) -> Vector3: return Vector3(0, 0, sg * face), false, uvs)


# ---------------- the tail (its own bones: Sway) ----------------

# Out from the small of his back over the rope, down behind him and sweeping out to his left, the tip curling up off
# the floor: a newt's, flattened side to side, the crest along its top (violet), yellow underneath, the last of it
# glowing with venom and dripping. Skinned to four bones in a chain (Sway).
const TAIL := [Vector3(0.0, 1.2, -0.1), Vector3(0.0, 1.13, -0.22), Vector3(0.0, 1.02, -0.36), Vector3(0.03, 0.88, -0.5),
		Vector3(0.08, 0.75, -0.62), Vector3(0.16, 0.67, -0.72), Vector3(0.27, 0.65, -0.79), Vector3(0.36, 0.7, -0.8),
		Vector3(0.41, 0.8, -0.75), Vector3(0.41, 0.89, -0.68)]
const TAIL_SPLIT := [0.2, 0.44, 0.68]


static func _tail_path() -> Array:
	if not _cache.has("tail_path"):
		_cache["tail_path"] = K.spline(TAIL, 60)
	return _cache["tail_path"]


# The helper bones' pivots: the tail's path at its root and at each split (read by Sway on its first frame).
static func tail_pivots() -> Array:
	var path := _tail_path()
	var out := [path[0]]
	for s in TAIL_SPLIT:
		out.append(path[int(round(float(s) * (path.size() - 1)))])
	return out


static func _tail_weights(t: float) -> Dictionary:
	var w := {}
	var ks := []
	for s in TAIL_SPLIT:
		ks.append(smoothstep(float(s) - 0.07, float(s) + 0.07, t))
	var ws := [1.0 - ks[0], ks[0] - ks[1], ks[1] - ks[2], ks[2]]
	for i in 4:
		if ws[i] > 0.001:
			w[Sway.BONES[i][2]] = ws[i]
	return w


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3.UP)
	var sides := 26
	var base: int = b.v.size()
	b.use(func(_p: Vector3) -> Dictionary: return {})
	b.group()
	for i in cnt:
		var t := float(i) / (cnt - 1)
		# thick at the root, flattened side to side, tapering to a point
		var w := K.curve([[0.0, 0.05], [0.12, 0.045], [0.4, 0.032], [0.7, 0.022], [0.9, 0.012], [1.0, 0.002]], t)
		var hh := w * lerpf(1.05, 1.45, smoothstep(0.05, 0.4, t))
		var fin := 0.032 * smoothstep(0.06, 0.25, t) * (1.0 - smoothstep(0.8, 1.0, t)) * (0.75 + 0.25 * sin(t * 40.0))
		var vfin := 0.012 * smoothstep(0.35, 0.55, t) * (1.0 - smoothstep(0.82, 0.97, t))
		for j in sides:
			var a := TAU * j / sides
			var ca := cos(a)
			var sa := sin(a)
			var y := sa * hh
			var share := 0.0
			if sa > 0.0:
				var k := exp(-pow(ca / 0.12, 2.0))
				y += fin * k
				share = smoothstep(0.45, 0.15, absf(ca)) * smoothstep(0.004, 0.012, fin)
			else:
				y -= vfin * exp(-pow(ca / 0.12, 2.0))
			var tip := smoothstep(0.86, 0.97, t)
			b.paint(Color(share, 1.0, tip, 1.0), P_SKIN)
			b.add((path[i] as Vector3) + (fr[i][0] as Vector3) * ca * w + (fr[i][1] as Vector3) * y,
					Vector2(float(j) / sides, t), Vector2(t, float(j) / sides))
	for i in cnt - 1:
		for j in sides:
			var j2 := (j + 1) % sides
			var a := base + i * sides + j
			var bb := base + i * sides + j2
			var c := base + (i + 1) * sides + j2
			var d := base + (i + 1) * sides + j
			var mid: Vector3 = ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
			var o: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25 - mid
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)
	# the root's cap (inside him) is left open; the point closes itself
	for i in cnt:
		b.use(_const_w(_tail_weights(float(i) / (cnt - 1))))
		var ri: int = b.cur_rule
		for j in sides:
			b.wfn[base + i * sides + j] = ri
	# a drop of venom hanging from the tip
	var tip: Vector3 = path[cnt - 1]
	b.use(_const_w(_tail_weights(1.0)))
	VH.drip(b, tip + Vector3(0, -0.002, 0), 0.03, 0.0055, 0.1)
	_cache["tail"] = VH.finish(b.commit())
	return _cache["tail"]


# What swishes: the tail, on four helper bones in a chain off his hips (each at rest exactly on the hips, so without
# Sway the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a
# slow sinuous swish that runs down the tail (each bone a beat behind the one above, like a newt's), a damped spring
# pushed by his motion (it trails as he sets off, streams back and up as he runs, swings on as he stops). (The
# hellhound's Sway, slower and more sinuous.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, (pivot: from tail_pivots()), yaw range, pitch range,
	#  stiffness, damping, swish amplitude (radians), phase lag]
	const BONES := [
		["venom.tail0", "hips", "kneeIK.l", Vector3.ZERO, Vector2(-0.35, 0.35), Vector2(-0.2, 0.6), 34.0, 5.0, 0.1, 0.0],
		["venom.tail1", "venom.tail0", "kneeIK.r", Vector3.ZERO, Vector2(-0.5, 0.5), Vector2(-0.3, 0.55), 26.0, 3.8, 0.16, 1.1],
		["venom.tail2", "venom.tail1", "elbowIK.l", Vector3.ZERO, Vector2(-0.55, 0.55), Vector2(-0.35, 0.5), 20.0, 3.0, 0.22, 2.2],
		["venom.tail3", "venom.tail2", "elbowIK.r", Vector3.ZERO, Vector2(-0.6, 0.6), Vector2(-0.4, 0.5), 16.0, 2.6, 0.28, 3.3],
	]

	var _b := []
	var _th := []
	var _om := []
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the tail then follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if arr[Mesh.ARRAY_CUSTOM1] != null:
			fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		mesh.set_meta(key, out)
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			# (after the crouch and anything else that bends him: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			var piv: Array = load("res://scripts/tall/venom_demon.gd").tail_pivots()
			for i in BONES.size():
				var e: Array = BONES[i]
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (piv[i] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var g := sk.global_transform
		var gb := g.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		var at := g * hp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(g.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		# (the hips' pitch: bent forward in a crouch the tail lifts so it stays off the floor)
		var bend := clampf(-(turn * Vector3.UP).z, -1.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.5 + _ph - float(e[9])) + 0.3 * sin(_t * 0.61 + _ph * 1.7 - float(e[9])))
			var lift := (0.4 if i == 0 else 0.18) * run + (0.5 if i == 0 else 0.0) * maxf(bend, 0.0)
			var push := Vector2(-al.x * 0.012, al.z * 0.01) * (1.0 + i * 0.4)
			var lo := Vector2((e[4] as Vector2).x, (e[5] as Vector2).x)
			var hi := Vector2((e[4] as Vector2).y, (e[5] as Vector2).y)
			var aim := (Vector2(sw, lift) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[6]) * (aim - th) - float(e[7]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var bs := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - bs * piv)
			sk.set_bone_pose_rotation(bi, bs.get_rotation_quaternion())
		_known = true


# ---------------- his crown: two short curling horns ----------------

# Any demon can wear them: built for his head and fitted to whatever head the hull describes (scaled to its width,
# set on its top), as the hellhound's are.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "VenomHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = VH.horn_mesh()
	mi.material_override = VH.material()
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


# ---------------- wings ----------------

const WING_ROOT := Vector3(0.09, 1.7, -0.115)
const WING_SCALE := 0.68

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func wing_materials() -> Array:
	if _cache.has("wing_mats"):
		return _cache["wing_mats"]
	var pal := {"skin_col": Color("#a9c93c"), "skin_dark_col": Color("#4a6a14"), "edge_col": Color("#8a46e0"),
			"rim_col": Color("#140a1c"), "spot_col": Color("#10140a"), "venom_col": Color(PALETTE["venom"]),
			"venom_deep_col": Color(PALETTE["venom_deep"]), "through_col": Color("#c8ff4a")}
	var skin := K.material("venom_wing", WING_SHADER, pal)
	var bone := K.material("venom_wing_bone", WING_BONE_SHADER, {"skin_col": Color(PALETTE["skin"]),
			"band_col": Color("#10140a"), "belly_col": Color(PALETTE["belly"]), "claw_col": Color(PALETTE["claw"])})
	_cache["wing_mats"] = [skin, bone]
	return _cache["wing_mats"]


# demon_wings.gd's membrane (UV.x along the fingers, 0 at the wrist; UV.y panel + across; COLOR.r how far from a
# bone): yellow-green and thin, olive at the bones, black warning spots, venom veins glowing out along the fingers, a
# violet band along the trailing edge with a black rim, venom running down to the edge here and there, a hole or two
# eaten through with glowing rims; the light glows green through it.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 edge_col; uniform vec3 rim_col; uniform vec3 spot_col;
uniform vec3 venom_col; uniform vec3 venom_deep_col; uniform vec3 through_col;
varying vec2 pv;
varying float thin;
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p) {
	ivec2 c = ivec2(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u));
	return float(h & 16777215u) / 16777215.0;
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
vec2 cell2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float best = 8.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 gg = vec2(float(x), float(y));
			vec2 o = vec2(h2(i + gg), h2(i + gg + vec2(17.0, 5.0)));
			vec2 r = gg + 0.15 + 0.7 * o - f;
			float d = dot(r, r);
			if (d < best) { best = d; id = h2(i + gg + vec2(3.0, 29.0)); }
		}
	}
	return vec2(sqrt(best), id);
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float mid = sin(3.1416 * across);
	// a hole or two eaten through the middle of a panel, its rim glowing
	float hole = n2(vec2(pv.x * 4.0 + panel * 4.3, across * 3.5 + panel * 2.1)) * mid * smoothstep(0.3, 0.5, pv.x) * smoothstep(0.85, 0.7, pv.x);
	float hedge = 0.66 - hole;
	if (hedge < 0.0) { discard; }
	float hrim = 1.0 - smoothstep(0.0, 0.05, hedge);
	// veins out along the fingers, branching
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.06 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.02, 0.15, pv.x) * smoothstep(0.0, 0.12, thin);
	float mott = n2(vec2(pv.x * 18.0, across * 14.0 + panel * 7.0));
	vec3 c = skin_col * (0.8 + 0.3 * mott);
	// (the inner panel, against his flank, a shade darker: folded flat in a run it would glare)
	c = mix(c, skin_dark_col, (panel > 2.5 ? 0.35 : 0.0) + (1.0 - (panel > 2.5 ? 0.35 : 0.0)) * (1.0 - smoothstep(0.0, 0.4, thin)) * 0.8);
	// black spots on the stretch
	vec2 sc = cell2(vec2(pv.x * 7.0, (across + panel) * 3.2));
	float sp = step(0.45, sc.y) * (1.0 - smoothstep(0.22, 0.3, sc.x)) * smoothstep(0.1, 0.3, thin) * smoothstep(0.85, 0.7, pv.x);
	c = mix(c, spot_col, sp * 0.9);
	// the trailing edge: violet, then a black rim
	float edge = smoothstep(0.88, 0.95, pv.x) * (panel > 2.5 ? 0.6 : 1.0);
	c = mix(c, edge_col, edge);
	c = mix(c, rim_col, smoothstep(0.95, 0.99, pv.x));
	// venom running down to the edge from a few places
	float run = (1.0 - smoothstep(0.0, 0.035, abs(fract(across * 3.0 + panel * 0.37) - 0.5) - 0.01)) * step(0.55, h2(vec2(floor(across * 3.0 + panel * 0.37), panel + 7.0)));
	run *= smoothstep(0.55, 0.8, pv.x) * smoothstep(0.0, 0.2, thin);
	float pulse = 0.7 + 0.3 * sin(TIME * 2.0 - pv.x * 6.0 + panel);
	c = mix(c, venom_deep_col, max(vein, run) * 0.6);
	c = mix(c, venom_deep_col * 0.6, hrim);
	ALBEDO = lin(c);
	ROUGHNESS = 0.38;
	SPECULAR = 0.55;
	CLEARCOAT = 0.4;
	CLEARCOAT_ROUGHNESS = 0.2;
	BACKLIGHT = lin(through_col) * thin * (1.0 - edge * 0.6) * (1.0 - sp * 0.9) * 0.3;
	EMISSION = lin(venom_col) * (vein * 0.55 + run * 0.9 + hrim * 1.2) * pulse;
}
"""

# The wing's bones (demon_wings.gd's: COLOR the mesh's own shading, pale on the claws): glossy green banded black like
# a poison frog's legs, yellow underneath; the claws black-violet.
const WING_BONE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 skin_col; uniform vec3 band_col; uniform vec3 belly_col; uniform vec3 claw_col;
varying vec3 lp;
varying vec4 vc;
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
void fragment() {
	vec3 c;
	if (vc.r > 0.4) {
		c = claw_col;
	} else {
		float shade = clamp(0.75 + 1.5 * (vc.r - 0.13), 0.5, 1.3);
		c = mix(belly_col, skin_col, smoothstep(0.6, 1.0, shade));
		float d = length(lp) * 9.0;
		float band = smoothstep(0.62, 0.7, fract(d)) * smoothstep(0.98, 0.9, fract(d));
		float fw = fwidth(d);
		band = mix(band, 0.25, smoothstep(0.3, 0.8, fw));
		c = mix(c, band_col, band * 0.9);
		c *= shade;
	}
	ALBEDO = lin(c);
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.15;
}
"""
