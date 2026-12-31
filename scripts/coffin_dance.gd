# The decorated coffin's skeleton gets up and dances (Dec 26): E, and he lifts his head, sits up, stands, does a couple of
# steps, throws up his arms, and then the magic runs out: he falls in a heap, back onto his pillow, hands crossed as if nothing had
# happened. A press while he is up keeps him at it.
# He is graveyard_props.gd's own skeleton, bone by bone (its `sleeper`): while he dances the still mesh is hidden and the bones are
# shown, each with its corners where they lie in the coffin, so at rest a bone's transform is the identity and he looks the very same.
# A pose is a handful of numbers (LAID, KEYS, dance()): where his hips are and how his back, neck, hands and feet are held, all in a
# standing man's meters on the coffin's quilt. bones() turns it into a transform a bone (two bones and a joint each for arms and legs).
# Only looks: nothing here touches what one bumps into. prop_animator.gd runs it, on a disguise as on anything else that is pressed.
extends RefCounted

# (read when first asked for, not before the menu, where prop_anims.gd reads this file: it brings eight others along)
static var GP: GDScript:
	get:
		if GP == null:
			GP = load("res://scripts/graveyard_props.gd")
		return GP

const ID := "halloween/coffin_decorated"
const KIND := "c_dance"
const VERBS := {KIND: "wake the skeleton for a dance"}

# (first guesses, all of them: seconds)
const UP := 1.0            # on his feet
const BEAT := 0.34
const BEATS := 5           # ...and this many of them
const BOW := UP + BEAT * BEATS          # arms up: ta-da
const DROP := BOW + 0.5                # the magic runs out
const TIME := {KIND: DROP + 1.05}
const SPECS := {ID: ["Coffin decorated", "box", Vector3(1.44, 0.68, 2.18), false]}   # (only its height counts here: where a sound is)

const LOW := 0.118         # m: the quilt he stands on, in the coffin
const FLAT := [-0.844, -0.894]   # rad: how far his feet, which hang as he lies, turn up to stand flat
const SOLE := 0.077        # m from his ankle down to the floor

static var _rest := {}     # his pose as he lies there
static var _lies := Transform3D()   # standing -> as he lies, in the same meters
static var _at := Transform3D()     # those meters -> the coffin's
static var _back := Transform3D()   # the coffin's -> standing
static var _meshes := {}


static func has(id: String) -> bool:
	return id == ID


static func act(id: String) -> String:
	return KIND if id == ID else ""


# [when, sound, dB]: bones rattling as he sits up, a bar of a bone xylophone each half beat, ta-da, the heap, his skull last.
static func sounds(_kind: String) -> Array:
	var out := [[0.03, "d_click", -15.0], [0.36, "d_rattle", -13.0]]
	var tune := [0, 1, 3, 1, 2, 0, 4, 0, 1, 3]
	for i in tune.size():
		out.append([UP + BEAT * 0.5 * i, "d_bar_%d" % tune[i], -11.0 if i % 2 == 0 else -14.0])
	out.append_array([[BOW, "d_tada", -11.0], [DROP + 0.2, "d_heap", -10.0], [DROP + 0.68, "d_click", -11.0], [DROP + 0.9, "d_click", -16.0]])
	return out


# Where in it a press finds him (t: how far he is, 0: lying there): up and dancing he starts his steps over, on the same beat; falling
# he is caught; and if he already lies he sits up again.
static func again(t: float) -> float:
	if t <= 0.0 or t >= float(TIME[KIND]):
		return 0.0
	if t < UP:
		return t
	if t < BOW:
		return UP + fmod(t - UP, BEAT * 2.0)
	return UP if t < DROP + 0.38 else 0.45


# ---------------------------------------------------------------- his bones, as nodes

# Lays the bones out beside the still skeleton in this coffin, hidden, the first time: {} if there is none.
static func wake(holder: Node3D) -> Dictionary:
	var still := holder.find_child("SkelBone", true, false) as MeshInstance3D
	var teeth := holder.find_child("SkelTooth", true, false) as MeshInstance3D
	if still == null or teeth == null:
		return {}
	if GP.sleeper.is_empty():   # (the coffin came off the disk: finished_pieces.gd)
		var once := Node3D.new()
		GP._coffin(once, ID)
		once.free()
	if GP.sleeper.is_empty():
		return {}
	_make()
	var acts := {"Body": still, "Teeth": teeth}
	var box := Node3D.new()
	box.name = "Dancer"
	box.visible = false
	still.get_parent().add_child(box)
	acts["Dancer"] = box
	for part: String in _meshes:
		var mi := MeshInstance3D.new()
		mi.name = part.capitalize().replace(" ", "")
		mi.mesh = _meshes[part]
		mi.set_meta("extra", true)
		mi.set_meta("no_collide", true)
		box.add_child(mi)
		acts[part] = mi
	return acts


# The same dress as the still one has at this moment (a coat of anything on the whole prop comes with it).
static func _dress(acts: Dictionary) -> void:
	for part: String in _meshes:
		var a: MeshInstance3D = acts[part]
		var b: MeshInstance3D = acts["Teeth" if part == "teeth" else "Body"]
		a.material_override = b.material_override
		a.material_overlay = b.material_overlay
		a.set_surface_override_material(0, b.get_surface_override_material(0))
		a.layers = b.layers
		a.cast_shadow = b.cast_shadow
		a.gi_mode = b.gi_mode
		a.transparency = b.transparency


static func _make() -> void:
	if not _meshes.is_empty():
		return
	var lies: Transform3D = GP.sleeper["lies"]
	for part: String in GP.sleeper["parts"]:
		var arr: Array = (GP.sleeper["parts"][part] as Array).duplicate()
		var v: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var n: PackedVector3Array = (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
		for i in v.size():
			v[i] = lies * v[i]
			n[i] = (lies.basis * n[i]).normalized()
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_meshes[part] = m
	var s := lies.basis.get_scale().x
	_at = Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(0, LOW, 0))
	_back = lies.affine_inverse()
	_lies = Transform3D(lies.basis.orthonormalized(), (lies.origin - _at.origin) / s)
	var q := _lies.basis.get_rotation_quaternion()
	_rest = {"hip": _lies * _hips(), "hq": q, "cq": Quaternion.IDENTITY, "nq": Quaternion.IDENTITY}
	for i in 2:
		_rest["ankle%d" % i] = _lies * (GP.ANKLE[i] as Vector3)
		_rest["fq%d" % i] = q
		_rest["knee%d" % i] = _lies.basis * _off(GP.HIP[i], GP.KNEE[i], GP.ANKLE[i])
		_rest["wrist%d" % i] = GP.WRIST[i]
		_rest["elbow%d" % i] = _off(GP.SHOULDER[i], GP.ELBOW[i], GP.WRIST[i])
		_rest["pq%d" % i] = Quaternion.IDENTITY


static func _hips() -> Vector3:
	return (GP.HIP[0] + GP.HIP[1]) * 0.5


# Which way a joint stands off the line between the two ends of its limb.
static func _off(a: Vector3, joint: Vector3, b: Vector3) -> Vector3:
	var d := (b - a).normalized()
	return ((joint - a) - d * (joint - a).dot(d)).normalized()


# prop_animator.gd: t seconds in. (On the way from where a second press found him: "from" and "since" on his own node.)
static func pose(_id: String, acts: Dictionary, t: float) -> void:
	var lying := t <= 0.0 or t >= float(TIME[KIND])
	var box: Node3D = acts["Dancer"]
	if not lying and not box.visible:
		_dress(acts)
	(acts["Body"] as Node3D).visible = lying
	(acts["Teeth"] as Node3D).visible = lying
	box.visible = not lying
	box.set_meta("t", 0.0 if lying else t)
	if lying:
		box.remove_meta("from")
		return
	var p := at(t)
	if box.has_meta("from"):
		var u := smoothstep(0.0, 0.3, t - float(box.get_meta("since")))
		if u < 1.0:
			p = _mix(box.get_meta("from"), p, u)
		else:
			box.remove_meta("from")
	box.set_meta("now", p)
	var b := bones(p)
	for part: String in b:
		(acts[part] as Node3D).transform = b[part]


# ---------------------------------------------------------------- a pose -> his bones

# {bone: how far it is from where it lies, in the coffin}
static func bones(p: Dictionary) -> Dictionary:
	var g := {}
	var hips: Transform3D = Transform3D(Basis(p["hq"]), p["hip"]) * Transform3D(Basis(), -_hips())
	var chest := hips * _about((GP.LOIN[0] + GP.LOIN[1]) * 0.5, p["cq"])
	var skull := chest * _about((GP.NECK[0] + GP.NECK[1]) * 0.5, p["nq"])
	g["hips"] = hips
	g["chest"] = chest
	g["skull"] = skull
	g["teeth"] = skull
	for i: int in GP.SPINE:
		var u: float = (i + 0.5) / GP.SPINE
		g["loin%d" % i] = _between(hips, chest, (GP.LOIN[0] as Vector3).lerp(GP.LOIN[1], u), u)
		g["neck%d" % i] = _between(chest, skull, (GP.NECK[0] as Vector3).lerp(GP.NECK[1], u), u)
	for i in 2:
		var leg := _limb(hips * (GP.HIP[i] as Vector3), p["ankle%d" % i], p["knee%d" % i], GP.HIP[i], GP.KNEE[i], GP.ANKLE[i])
		g["thigh%d" % i] = leg[0]
		g["shin%d" % i] = leg[1]
		g["foot%d" % i] = Transform3D(Basis(p["fq%d" % i]), leg[2]) * Transform3D(Basis(), -(GP.ANKLE[i] as Vector3))
		var arm := _limb(chest * (GP.SHOULDER[i] as Vector3), chest * (p["wrist%d" % i] as Vector3), chest.basis * (p["elbow%d" % i] as Vector3), GP.SHOULDER[i], GP.ELBOW[i], GP.WRIST[i])
		g["arm%d" % i] = arm[0]
		g["fore%d" % i] = arm[1]
		g["hand%d" % i] = arm[1] * _about(GP.WRIST[i], p["pq%d" % i])
	for part: String in g:
		g[part] = _at * (g[part] as Transform3D) * _back
	return g


static func _about(c: Vector3, q: Quaternion) -> Transform3D:
	var b := Basis(q)
	return Transform3D(b, c - b * c)


# A vertebra on its way from one end of the spine's bend to the other.
static func _between(a: Transform3D, b: Transform3D, c: Vector3, u: float) -> Transform3D:
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)
	return Transform3D(Basis(q), (a * c).lerp(b * c, u) - Basis(q) * c)


# Two bones from a to b, their joint toward `off`: [the first's transform, the second's, where the limb really ends]. a0, j0, b0: the
# same three as he was drawn.
static func _limb(a: Vector3, b: Vector3, off: Vector3, a0: Vector3, j0: Vector3, b0: Vector3) -> Array:
	var l1 := a0.distance_to(j0)
	var l2 := j0.distance_to(b0)
	var d := (b - a).normalized()
	var far := clampf(a.distance_to(b), absf(l1 - l2) + 0.02, l1 + l2 - 0.0004)
	var o := off - d * off.dot(d)
	o = o.normalized() if o.length() > 0.001 else d.cross(Vector3.RIGHT).normalized()
	var x := (l1 * l1 + far * far - l2 * l2) / (2.0 * far)
	var j := a + d * x + o * sqrt(maxf(l1 * l1 - x * x, 0.0))
	var e := a + d * far
	var n := d.cross(o)
	var n0 := (b0 - a0).normalized().cross(_off(a0, j0, b0))
	var out := []
	for s: Array in [[a, j, a0, j0], [j, e, j0, b0]]:
		var y := ((s[1] as Vector3) - (s[0] as Vector3)).normalized()
		var y0 := ((s[3] as Vector3) - (s[2] as Vector3)).normalized()
		var r := Basis(n, y, n.cross(y)) * Basis(n0, y0, n0.cross(y0)).transposed()
		out.append(Transform3D(r, (s[0] as Vector3) - r * (s[2] as Vector3)))
	out.append(e)
	return out


static func _mix(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var out := {}
	for k: String in b:
		if b[k] is Quaternion:
			out[k] = (a[k] as Quaternion).slerp(b[k], u)
		else:
			out[k] = (a[k] as Vector3).lerp(b[k], u)
	return out


# ---------------------------------------------------------------- the poses

static func _q(x: float, y := 0.0, z := 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(x, y, z))


# One he strikes: hips where, turned how (rad: forward, round, sideways), back and head bent how on top of that, and for each side, his
# left first: ankle (where, on the quilt), toes up (rad), knee toward, wrist (in his chest's standing meters), elbow toward, hand turned.
static func _p(hip: Vector3, hq: Quaternion, cq: Quaternion, nq: Quaternion, ankles: Array, toes: Array, knees: Array, wrists: Array, elbows: Array, hands: Array) -> Dictionary:
	var out := {"hip": hip, "hq": hq, "cq": cq, "nq": nq}
	for i in 2:
		out["ankle%d" % i] = (ankles[i] as Vector3) + Vector3(0, SOLE, 0)
		out["fq%d" % i] = _q(FLAT[i] - float(toes[i]), 0.25 * (1.0 - 2.0 * i))
		out["knee%d" % i] = (knees[i] as Vector3).normalized()
		out["wrist%d" % i] = wrists[i]
		out["elbow%d" % i] = (elbows[i] as Vector3).normalized()
		out["pq%d" % i] = hands[i]
	return out


const STAND := 0.2    # m: where along the coffin he stands

# [when, how he goes there: "io" gently, "in" falling, "out" landing, the pose]: from lying to standing, and from ta-da back.
static func _up() -> Array:
	var look := _rest.duplicate()   # only his head: who goes there?
	look["nq"] = _q(0.5)
	var look2 := look.duplicate()
	look2["nq"] = _q(0.42, 0.55)
	var fwd := [Vector3(0.17, 1.42, 0.46), Vector3(-0.17, 1.42, 0.46)]
	var dn := [Vector3(0.3, -1, 0), Vector3(-0.3, -1, 0)]
	var flop := [_q(0.0), _q(0.0)]
	var sit := _p(Vector3(0, 0.125, -0.05), _q(-0.12), _q(0.12), _q(-0.42, -0.3), [Vector3(0.15, 0, 0.44), Vector3(-0.15, 0, 0.44)], [0.1, 0.1], [Vector3(0.25, 1, 0), Vector3(-0.25, 1, 0)], fwd, dn, flop)
	var squat := _p(Vector3(0, 0.42, 0.14), _q(0.35), _q(0.3), _q(-0.8), [Vector3(0.15, 0, 0.27), Vector3(-0.15, 0, 0.27)], [0.0, 0.0], [Vector3(0.35, 0, 1), Vector3(-0.35, 0, 1)], fwd, dn, flop)
	return [[0.0, "io", _rest], [0.16, "out", look], [0.3, "io", look2], [0.56, "io", sit], [0.76, "io", squat], [UP, "out", dance(0.0)]]


static func _down() -> Array:
	var out3 := [Vector3(0.6, 0, 1), Vector3(-0.6, 0, 1)]
	var dn := [Vector3(0.6, -0.2, -1), Vector3(-0.6, -0.2, -1)]
	var limp := [_q(0.0), _q(0.0)]
	# his head and arms go first...
	var sag := _p(Vector3(0.01, 0.8, STAND - 0.03), _q(0.0), _q(0.25), _q(0.45, 0.0, 0.2), [Vector3(0.16, 0, STAND), Vector3(-0.17, 0, STAND)], [0.0, 0.0], out3, [Vector3(0.27, 0.95, 0.06), Vector3(-0.27, 0.95, 0.06)], dn, limp)
	# ...down he sits, legs anyhow, arms flying up...
	var plop := _p(Vector3(-0.02, 0.13, -0.04), _q(-0.35), _q(0.2), _q(0.15, 0.0, -0.3), [Vector3(0.19, 0.0, 0.6), Vector3(-0.2, 0.0, 0.52)], [0.5, 0.4], [Vector3(0.8, 1, 0), Vector3(-0.8, 1, 0)], [Vector3(0.4, 1.5, 0.3), Vector3(-0.42, 1.46, 0.3)], dn, limp)
	# ...and over backward: flat, his feet kicking up, his skull bouncing on the pillow
	var flat := _rest.duplicate()
	flat["wrist0"] = Vector3(0.34, 1.32, 0.14)
	flat["wrist1"] = Vector3(-0.34, 1.34, 0.12)
	flat["ankle0"] = (_rest["ankle0"] as Vector3) + Vector3(0.0, 0.16, -0.06)
	flat["ankle1"] = (_rest["ankle1"] as Vector3) + Vector3(0.0, 0.1, -0.04)
	var hop := _rest.duplicate()
	hop["nq"] = _q(0.3)
	hop["hip"] = (_rest["hip"] as Vector3) + Vector3(0, 0.03, 0)
	hop["wrist0"] = Vector3(0.12, 1.3, 0.24)
	hop["wrist1"] = Vector3(-0.12, 1.33, 0.26)
	return [[BOW, "out", dance(BEATS)], [BOW + 0.24, "io", _tada(0.0)], [DROP, "io", _tada(1.0)], [DROP + 0.24, "in", sag], [DROP + 0.44, "in", plop], [DROP + 0.68, "in", flat],
			[DROP + 0.8, "out", hop], [DROP + 0.92, "in", _rest], [DROP + 1.05, "io", _rest]]


static func _tada(u: float) -> Dictionary:
	var shake := 0.35 * sin(u * TAU * 2.5)
	return _p(Vector3(-0.03, 0.87 + 0.01 * u, STAND), _q(0.0, 0.0, 0.05), _q(-0.12, 0.0, -0.05), _q(-0.55, 0.0, 0.18), [Vector3(0.24, 0.14, STAND + 0.26), Vector3(-0.08, 0, STAND - 0.02)], [0.7, 0.0], [Vector3(0.5, 0, 1), Vector3(-0.2, 0, 1)],
			[Vector3(0.5, 1.83, 0.08), Vector3(-0.5, 1.83, 0.08)], [Vector3(1, -0.4, -0.1), Vector3(-1, -0.4, -0.1)], [_q(0.0, shake, 0.0), _q(0.0, shake, 0.0)])


# His dance, u beats in: first he sways from side to side, arms going like a windmill's; then down on bent knees that knock together
# and apart, his hands flying from one to the other.
static func dance(u: float) -> Dictionary:
	var s := sin(PI * u)          # from side to side, two beats there and back
	var b := cos(TAU * u)         # down and up on every beat
	var sway := _p(Vector3(0.095 * s, 0.82 + 0.028 * b, STAND), _q(0.04, 0.16 * s, -0.24 * s), _q(0.06, -0.34 * s, 0.4 * s), _q(-0.42, 0.3 * s, -0.55 * s),
			[Vector3(0.15, 0.09 * maxf(0.0, -s), STAND), Vector3(-0.15, 0.09 * maxf(0.0, s), STAND)], [-0.35 * maxf(0.0, -s), -0.35 * maxf(0.0, s)],
			[Vector3(0.55, 0, 1), Vector3(-0.55, 0, 1)],
			[Vector3(0.45, 1.36 + 0.3 * s, 0.2), Vector3(-0.45, 1.36 - 0.3 * s, 0.2)], [Vector3(0.5, -1, -0.3), Vector3(-0.5, -1, -0.3)], [_q(0.5 * s, 0, 0), _q(-0.5 * s, 0, 0)])
	var w := smoothstep(2.05, 3.0, u)
	if w <= 0.0:
		return sway
	var k := cos(TAU * u)         # knees apart (1) and together (-1), once a beat
	var x := 0.5 + 0.5 * k
	var knock := _p(Vector3(0, 0.6 - 0.02 * k, STAND - 0.09), _q(0.42), _q(0.34, 0.0, 0.1 * s), _q(-0.95, 0.0, 0.3 * s), [Vector3(0.17, 0, STAND), Vector3(-0.17, 0, STAND)], [0.0, 0.0],
			[Vector3(lerpf(-0.62, 0.95, x), 0, 1), Vector3(-lerpf(-0.62, 0.95, x), 0, 1)], [Vector3.ZERO, Vector3.ZERO], [Vector3(1, 0.2, -0.3), Vector3(-1, 0.2, -0.3)], [_q(-0.5), _q(-0.5)])
	for i in 2:   # (his hands on his knees, crossed while they are together)
		var g := _knees(knock)
		var own: Vector3 = g[1][i]
		var other: Vector3 = g[1][1 - i]
		var on := own.lerp(other, (1.0 - x)) + Vector3(0, 0.07, 0.05 + 0.03 * i)
		knock["wrist%d" % i] = (g[0] as Transform3D).affine_inverse() * on
	return _mix(sway, knock, w)


static func _knees(p: Dictionary) -> Array:
	var hips: Transform3D = Transform3D(Basis(p["hq"]), p["hip"]) * Transform3D(Basis(), -_hips())
	var out := []
	for i in 2:
		var leg := _limb(hips * (GP.HIP[i] as Vector3), p["ankle%d" % i], p["knee%d" % i], GP.HIP[i], GP.KNEE[i], GP.ANKLE[i])
		out.append((leg[0] as Transform3D) * (GP.KNEE[i] as Vector3))
	return [hips * _about((GP.LOIN[0] + GP.LOIN[1]) * 0.5, p["cq"]), out]


# His pose t seconds in.
static func at(t: float) -> Dictionary:
	if t > UP and t < BOW:
		return dance((t - UP) / BEAT)
	var keys := _up() if t <= UP else _down()
	for i in range(1, keys.size()):
		if t <= float(keys[i][0]):
			var u := inverse_lerp(keys[i - 1][0], keys[i][0], t)
			match keys[i][1]:
				"in": u = u * u
				"out": u = 1.0 - (1.0 - u) * (1.0 - u)
				_: u = smoothstep(0.0, 1.0, u)
			return _mix(keys[i - 1][2], keys[i][2], u)
	return _rest


# ---------------------------------------------------------------- his sounds (prop_anim_sounds.gd asks for them)

const ALL := ["d_click", "d_rattle", "d_bar_0", "d_bar_1", "d_bar_2", "d_bar_3", "d_bar_4", "d_tada", "d_heap"]
const BARS := [440.0, 523.25, 587.33, 659.26, 392.0]


static func make(rng: RandomNumberGenerator, name: String) -> PackedFloat32Array:
	var S: GDScript = load("res://scripts/prop_anim_sounds.gd")
	match name:
		"d_click":
			var b: PackedFloat32Array = S._new(0.3)
			_bone(b, 0.0, 720.0, 0.8, 55.0)
			_bone(b, 0.07, 860.0, 0.4, 60.0)
			return b
		"d_rattle", "d_heap":   # a xylophone's worth of odd bones, settling
			var heap := name == "d_heap"
			var b: PackedFloat32Array = S._new(1.0 if heap else 0.55)
			var n := 26 if heap else 11
			for i in n:
				var u := float(i) / n
				_bone(b, (0.75 * u * u if heap else 0.4 * u) + 0.015 * rng.randf(), rng.randf_range(330.0, 1250.0), (0.7 - 0.45 * u) * rng.randf_range(0.5, 1.0), rng.randf_range(32.0, 60.0))
			if heap:
				S._tick(b, 0.2, 180.0, 2.4, 26.0, rng)
			return b
		"d_tada":
			var b: PackedFloat32Array = S._new(0.9)
			for i in 3:
				_bone(b, 0.055 * i, [440.0, 659.26, 880.0][i], 0.6, 7.0)
			return b
	var bar: PackedFloat32Array = S._new(0.45)
	_bone(bar, 0.0, BARS[int(name.get_slice("_", 2))], 0.9, 13.0)
	return bar


# One bone struck: a short dry note, the overtone of a bar on it, and the knock itself.
static func _bone(b: PackedFloat32Array, at_s: float, hz: float, loud: float, decay: float) -> void:
	var R := float(load("res://scripts/prop_anim_sounds.gd").RATE)
	var i0 := int(at_s * R)
	for j in int(R * minf(6.0 / decay, 0.8)):
		if i0 + j >= b.size():
			break
		var t := j / R
		b[i0 + j] += (sin(TAU * hz * t) + 0.38 * sin(TAU * hz * 3.93 * t) * exp(-t * decay * 2.0) + 0.3 * sin(TAU * hz * 9.2 * t) * exp(-t * 300.0)) * minf(t / 0.0015, 1.0) * exp(-t * decay) * loud * 0.5
