# Skeleton Rogue details: a hellish (and slightly hopeless) assassin.
# head, hooded: a glowing horned eye-sigil embroidered on the hood's brow, a stitched trim round the face opening
#       (dark cloth, ember thread), and a throwing knife driven into the back of the hood, the cloth torn and singed
#       round it (Ted loved the bare skull's knife and wanted it on the hood too).
# head, bare: the same sigil branded on the forehead, an ember crack down the back of the skull, and the throwing
#       knife stuck in it (a rival's, or his own: he won't say).
# upper: crossed bandoliers of stitched leather laid on the chest (and the back when the cape is off) with a buckle
#        on each and a studded iron boss where they cross, three throwing knives (faceted blades, wrapped grips,
#        guards, ember pommels) held in leather loops on one strap, studded bracers with a glowing seam, a horned
#        skull sigil on the cape.
# lower: a belt round the hips with a little skull buckle, a short loincloth flap with an ember rune, a chain
#        looping over the left hip to a padlock, a sheathed dagger strapped to the right thigh, spiked boot cuffs.
# Dec 2 (Ted: "ugly rectangles" sticking out, accessories floating in front of the body, "ugly cylinders" by the
# horns, white triangles through golden loops): everything is measured off the KayKit part it sits on (rays cast
# at the part's mesh in the bone's rest space, `_surface`). Sigils, stitches and cracks are strokes painted ON the
# hood / skull / cape a few mm proud; straps and belts follow the body's surface and are skinned with its own bone
# weights so they bend with it (`_built`); bands are sized round the limb. Gone: the horn-root stubs and their
# collars, the bone spikes through ringed tears on the hood's sides, the face on the back of the hood, the
# box "stitches" round the face, the floating scarf, the cape's burnt hem (the cape is one-sided: it hung in air).
# (Model units, each piece in its bone's rest space: +Z is the character's front, +X its left.)
extends RefCounted

const CH := "res://scripts/characters.gd"
const C_NAME := "Skeleton_Rogue"
# The jaw opens and closes standing about (Ted, Dec 6; scripts/mouth_rig.gd): its hinge (model space at rest) and
# widest turn (radians).
const MouthRig = preload("res://scripts/mouth_rig.gd")
const JAW_HINGE := Vector3(0.0, 1.43, -0.04)
const JAW_OPEN := 0.42

const LEATHER := Color(0.3, 0.17, 0.11)
const IRON := Color(0.45, 0.28, 0.18)      # rusted
const STEEL := Color(0.78, 0.78, 0.82)
const CHAR := Color(0.1, 0.07, 0.07)
const BONE := Color(0.92, 0.87, 0.74)
const RAG := Color(0.42, 0.08, 0.1)
const EMBER := Color(1.0, 0.24, 0.04)

static var _cache := {}


# ================================================================ head

static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	if role == "demon":
		MouthRig.kaykit_jaw(sk, att, JAW_HINGE, JAW_OPEN)
	_place(sk, att, _built("head", bare, func(b: Dictionary) -> void: _head_parts(b, bare)))


static func _head_parts(b: Dictionary, bare: bool) -> void:
	var glow := _bucket(b, "", "glow")
	var soot := _bucket(b, "", "soot")
	var skull := _surface(C_NAME, ["_Head"], "head")
	if bare:
		if skull == null:
			return
		# the sigil branded on the forehead
		var fr := _frame(skull, Vector3(0, 0.72, 2.0), Vector3.FORWARD)
		if not fr.is_empty():
			_sigil(glow, soot, fr, 0.85)
		# a crack down the back of the skull, forking (yaw, pitch round the skull's middle; yaw PI = straight back)
		var proj := {"tm": skull, "c": Vector3(0, 0.5, 0)}
		var main := _path([Vector2(PI - 0.12, 1.0), Vector2(PI + 0.1, 0.78), Vector2(PI - 0.08, 0.56), Vector2(PI + 0.12, 0.34),
				Vector2(PI - 0.02, 0.12), Vector2(PI + 0.08, -0.06)], 4, false)
		_stroke(soot, proj, main, 0.07, 1, 0.002, 0.0)
		_stroke(glow, proj, main, 0.036, 1, 0.004, 0.005)
		for f in [[Vector2(PI - 0.08, 0.56), Vector2(PI - 0.3, 0.5), Vector2(PI - 0.42, 0.58)],
				[Vector2(PI + 0.12, 0.34), Vector2(PI + 0.32, 0.3), Vector2(PI + 0.4, 0.18)]]:
			var fp := _path(f, 4, false)
			_stroke(soot, proj, fp, 0.04, 2, 0.002, 0.0)
			_stroke(glow, proj, fp, 0.02, 2, 0.004, 0.004)
		# the throwing knife stuck in the back of the head, up to its guard, a little ember crack round it
		var dd := Vector3(0.45, 0.4, -1.0).normalized()
		var at := _hit(skull, Vector3(0, 0.5, 0) + dd * 3.0, -dd)
		if not at.is_empty():
			var p: Vector3 = at[0]
			var out := ((at[1] as Vector3) + Vector3(0.1, 0.2, 0.0)).normalized()
			_knife(b, "", p + out * 0.083, -out, Vector3.UP.cross(out).normalized(), 0.13, 0.075)
			var v := (p - Vector3(0, 0.5, 0)).normalized()
			var c := Vector2(atan2(v.x, v.z), asin(clampf(v.y, -1.0, 1.0)))
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				var d := Vector2(cos(a), sin(a)) * 0.12
				var kink := Vector2(-d.y, d.x) * 0.25
				var fp := _path([c + d * 0.25, c + d * 0.6 + kink, c + d * 1.0], 2, false)
				_stroke(glow, proj, fp, 0.014, 2, 0.003, 0.003)
		return

	# ---- hooded ----
	var hood := _surface(C_NAME, [], "head", "head")
	if hood == null:
		return
	# the sigil embroidered on the hood's brow
	var brow := _frame(hood, Vector3(0, 0.8, 2.0), Vector3.FORWARD)
	if not brow.is_empty():
		_sigil(glow, soot, brow, 1.0)
	# a stitched trim round the face opening, sewn with ember thread: walk out from the face's middle until the
	# ray meets the hood's front, all the way round the arch, and lay the trim just outside that edge
	var front := {"tm": hood, "o": Vector3.ZERO, "u": Vector3.RIGHT, "v": Vector3.UP, "d": Vector3.FORWARD}
	var mid := Vector2(0, 0.14)
	var rim := []
	for i in 25:
		var a := lerpf(-1.3, 1.3, i / 24.0)
		var dir := Vector2(sin(a), cos(a))
		var r := 0.12
		while r < 0.7:
			var h := _land(front, mid + dir * r)
			if not h.is_empty() and (h[0] as Vector3).z > 0.05:
				rim.append(mid + dir * (r + 0.026))
				break
			r += 0.005
	if rim.size() > 4:
		var rows := _strap(_bucket(b, "", "trim"), front, _path(rim, 2, true), 0.042, 0, 0.005)
		if not rows.is_empty():
			_stitches(glow, rows, [0.0])
	# the throwing knife (as on the bare skull) driven in through the back of the hood, the cloth torn and
	# singed round it
	var dd := Vector3(0.45, 0.4, -1.0).normalized()
	var spot := _frame(hood, Vector3(0, 0.5, 0) + dd * 3.0, -dd)
	if not spot.is_empty():
		var p: Vector3 = spot["o"]
		var n: Vector3 = -(spot["d"] as Vector3)
		var out := (n + Vector3(0.1, 0.2, 0.0)).normalized()
		_knife(b, "", p + out * 0.08, -out, Vector3.UP.cross(out).normalized(), 0.15, 0.075)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var torn := []
		for k in 12:
			var t := TAU * k / 12.0
			torn.append(Vector2(cos(t), sin(t)) * (0.034 + (0.014 if k % 2 == 0 else 0.0) + rng.randf_range(-0.005, 0.005)))
		_blob(soot, spot, Vector2.ZERO, torn, 0.002, 0.002)
		var ring := []
		for k in 13:
			ring.append((torn[k % 12] as Vector2) * 1.15)
		_stroke(glow, spot, _path(ring, 3, true), 0.01, 0, 0.003, 0.002)
		for k in 3:
			var ang := TAU * k / 3.0 + 0.9
			var d := Vector2(cos(ang), sin(ang))
			var kink := Vector2(-d.y, d.x) * 0.012
			_stroke(glow, spot, _path([d * 0.055, d * 0.08 + kink, d * 0.11], 2, false), 0.008, 2, 0.003, 0.002)


# The rogue's brand, a horned eye: a ring, an almond eye with a slit pupil, two horns curling up off the ring
static func _sigil(glow: SurfaceTool, soot: SurfaceTool, fr: Dictionary, k: float) -> void:
	var ring := []
	for i in 25:
		var a := TAU * i / 24.0
		ring.append(Vector2(sin(a), cos(a)) * 0.075 * k)
	var lids := [_path([Vector2(-0.05, 0) * k, Vector2(0, 0.03) * k, Vector2(0.05, 0) * k], 5, true),
			_path([Vector2(-0.05, 0) * k, Vector2(0, -0.026) * k, Vector2(0.05, 0) * k], 5, true)]
	var horns := []
	for sd in [-1.0, 1.0]:
		horns.append(_path([Vector2(sd * 0.05, 0.058) * k, Vector2(sd * 0.085, 0.1) * k, Vector2(sd * 0.088, 0.15) * k,
				Vector2(sd * 0.062, 0.18) * k], 5, true))
	_stroke(soot, fr, ring, 0.04 * k, 0, 0.002, 0.0)
	for h in horns:
		_stroke(soot, fr, h, 0.05 * k, 2, 0.002, 0.0)
	_stroke(glow, fr, ring, 0.02 * k, 0, 0.004, 0.004)
	for l in lids:
		_stroke(glow, fr, l, 0.014 * k, 1, 0.004, 0.003)
	for h in horns:
		_stroke(glow, fr, h, 0.028 * k, 2, 0.004, 0.005)
	var slit := []
	for i in 10:
		var t := TAU * i / 10.0
		slit.append(Vector2(cos(t) * 0.008, sin(t) * 0.02) * k)
	_blob(glow, fr, Vector2.ZERO, slit, 0.005, 0.004)


# ================================================================ upper

static func upper(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	_place(sk, att, _built("upper", bare, func(b: Dictionary) -> void: _upper_parts(b, bare)))


static func _upper_parts(b: Dictionary, bare: bool) -> void:
	var body := _surface(C_NAME, ["_Body"], "chest")
	var on := "@_Body"   # (skinned: see _built)
	var glow := _bucket(b, on, "glow")
	var leather := _bucket(b, on, "leather")
	var iron := _bucket(b, on, "iron")
	if body != null:
		# Crossed bandoliers, front (and back when the cape is off): stitched leather straps laid on the body (bridging
		# the torn hole in the tunic), a buckle on each, an iron boss where they cross
		var front := {"tm": body, "o": Vector3.ZERO, "u": Vector3.RIGHT, "v": Vector3.UP, "d": Vector3.FORWARD}
		var back := {"tm": body, "o": Vector3.ZERO, "u": Vector3.RIGHT, "v": Vector3.UP, "d": Vector3.BACK}
		var thread := _bucket(b, on, "thread")
		var knife_strap := []
		for f in ([front] if not bare else [front, back]):
			for sd in [-1.0, 1.0]:
				var path := _path([Vector2(0.21 * sd, 0.2), Vector2(0.0, -0.09), Vector2(-0.24 * sd, -0.42)], 8, true)
				var rows := _strap(leather, f, path, 0.075, 0, 0.014)
				if rows.is_empty():
					continue
				_stitches(thread, rows, [-0.7, 0.7])
				if f == front and sd > 0.0:
					knife_strap = rows
				# a buckle between the boss and the shoulder
				var top := _strap_top(rows)
				var bi := int(top.size() * 0.24)
				if bi + 2 < top.size():
					var along: Vector3 = ((top[bi + 2][0] as Vector3) - (top[bi][0] as Vector3)).normalized()
					_buckle(iron, top[bi + 1][0], top[bi + 1][1], along, 0.088, 0.034, 0.004)
			# the iron boss where they cross, an ember set in it (on top of the straps)
			var hc := _land(f, Vector2(0, -0.09))
			if not hc.is_empty():
				var n: Vector3 = hc[1]
				var c: Vector3 = hc[0]
				var tops := [c.dot(n)]
				if not knife_strap.is_empty():
					for t in _strap_top(knife_strap):
						if (t[0] as Vector3).distance_to(c) < 0.05:
							tops.append((t[0] as Vector3).dot(n))
				var xf := Transform3D(_basis_y(n), c + n * (tops.max() - c.dot(n) - 0.004))
				_lathe(iron, [Vector2(0.058, -0.004), Vector2(0.062, 0.006), Vector2(0.054, 0.016), Vector2(0.032, 0.022),
						Vector2(0.0, 0.022)], 14, xf)
				for k in 6:
					var ang := TAU * k / 6.0
					_lathe(iron, [Vector2(0.007, 0.0), Vector2(0.006, 0.006), Vector2(0.0, 0.008)], 6,
							Transform3D(xf.basis, xf * Vector3(cos(ang) * 0.044, 0.013, sin(ang) * 0.044)))
				_lathe(glow, [Vector2(0.024, 0.016), Vector2(0.018, 0.028), Vector2(0.0, 0.032)], 10, xf)
		# Three throwing knives sheathed along the strap to the left shoulder, below the boss, each held in two loops
		if not knife_strap.is_empty():
			var top := _strap_top(knife_strap)
			var arc := [0.0]
			for i in range(1, top.size()):
				arc.append(float(arc[-1]) + (top[i][0] as Vector3).distance_to(top[i - 1][0]))
			var total: float = arc[-1]
			var boss_s: float = arc[top.size() / 2]
			for k in 3:
				var s1 := total - 0.03 - k * 0.11
				var s0 := s1 - 0.104
				if s0 < boss_s + 0.065:
					break
				var pa := _along(top, arc, s0)
				var pb := _along(top, arc, s1)
				var n: Vector3 = ((pa[1] as Vector3) + (pb[1] as Vector3)).normalized()
				var axis: Vector3 = ((pb[0] as Vector3) - (pa[0] as Vector3)).normalized()
				# point up toward the shoulder (the strap runs shoulder to hip)
				axis = -axis
				var butt: Vector3 = (pb[0] as Vector3) + n * 0.008
				_knife(b, on, butt, axis, n, 0.062, 0.038)
				var side := axis.cross(n).normalized()
				for at in [butt + axis * 0.022, butt + axis * 0.075]:
					var loop := []
					var rr := []
					for i in 13:
						var t := PI * i / 12.0
						loop.append((at as Vector3) + side * cos(t) * 0.02 + n * (sin(t) * 0.014 - 0.006))
						rr.append(0.0045)
					var t0: Vector3 = ((loop[1] as Vector3) - (loop[0] as Vector3)).normalized()
					_tube(leather, loop, rr, 5, t0.cross(axis), 1.8)
	# Studded bracers with a glowing seam, sized round each forearm
	for s in ["l", "r"]:
		var bone_name: String = "lowerarm." + s
		var arm := _surface(C_NAME, ["_ArmLeft" if s == "l" else "_ArmRight"], bone_name)
		if arm == null:
			continue
		var y := 0.19
		var rads := _girth(arm, y, 12, 0.065)
		_band(_bucket(b, bone_name, "leather"), rads, y, 0.13, 0.018)
		var seam := []
		for r in rads:
			seam.append(float(r) + 0.016)
		_band(_bucket(b, bone_name, "glow"), seam, y, 0.018, 0.006)
		var studs := _bucket(b, bone_name, "char")
		for k in 3:
			var a := k * TAU / 3.0 + 0.5
			var i := int(round(a / TAU * 12.0)) % 12
			var d := Vector3(cos(a), 0, sin(a))
			for dy in [-0.04, 0.04]:
				var c := Vector3(0, y + dy, 0) + d * (float(rads[i]) + 0.012)
				_spike(studs, c, d, Vector3(0, 1, 0), 0.05, 0.022, 1.0, 6, 4)
	if bare:
		return
	# The cape: a horned skull sigil between the shoulders (no burnt hem: the KayKit cape is one-sided, and seen
	# from the side its lower edge vanishes and left the embers hanging in the air)
	var cape := _surface(C_NAME, [], "chest", "chest")
	if cape == null:
		return
	glow = _bucket(b, "", "glow")
	var soot := _bucket(b, "", "soot")
	var sig := _frame(cape, Vector3(0, -0.36, -2.0), Vector3.BACK)
	if not sig.is_empty():
		var k := 1.0
		var skull_l := _path([Vector2(-0.05, -0.075), Vector2(-0.075, 0.0), Vector2(-0.06, 0.06), Vector2(0, 0.088),
				Vector2(0.06, 0.06), Vector2(0.075, 0.0), Vector2(0.05, -0.075)], 4, true)
		var jaw := _path([Vector2(-0.05, -0.075), Vector2(-0.035, -0.11), Vector2(0.035, -0.11), Vector2(0.05, -0.075)], 4, true)
		var horns := []
		for sd in [-1.0, 1.0]:
			horns.append(_path([Vector2(sd * 0.055, 0.06), Vector2(sd * 0.11, 0.1), Vector2(sd * 0.125, 0.16),
					Vector2(sd * 0.1, 0.2)], 5, true))
		for p in [skull_l, jaw] + horns:
			_stroke(soot, sig, p, 0.05 * k, 2 if p in horns else 0, 0.002, 0.0)
		_stroke(glow, sig, skull_l, 0.022, 0, 0.004, 0.004)
		_stroke(glow, sig, jaw, 0.02, 0, 0.004, 0.004)
		for h in horns:
			_stroke(glow, sig, h, 0.03, 2, 0.004, 0.005)
		for sd in [-1.0, 1.0]:
			var eye := []
			for i in 10:
				var t := TAU * i / 10.0
				eye.append(Vector2(cos(t) * 0.022, sin(t) * 0.018).rotated(-0.35 * sd))
			_blob(glow, sig, Vector2(0.03 * sd, 0.005), eye, 0.005, 0.004)
		_stroke(glow, sig, _path([Vector2(-0.006, -0.04), Vector2(0, -0.028), Vector2(0.006, -0.04)], 3, false), 0.012, 1, 0.004, 0.003)
		for x in [-0.025, 0.0, 0.025]:
			_stroke(glow, sig, _path([Vector2(x, -0.07), Vector2(x, -0.1)], 3, false), 0.01, 1, 0.004, 0.003)


# A buckle on a strap at p (normal n), its long side across the strap: a rounded iron frame and a tongue
static func _buckle(st: SurfaceTool, p: Vector3, n: Vector3, along: Vector3, w: float, h: float, lift: float) -> void:
	var s := along.cross(n).normalized()
	var a := n.cross(s).normalized()
	var c := p + n * lift
	var loop := []
	var rr := []
	for i in 17:
		var t := TAU * i / 16.0
		var q := Vector2(cos(t), sin(t))
		q = Vector2(signf(q.x) * pow(absf(q.x), 0.45), signf(q.y) * pow(absf(q.y), 0.45))
		loop.append(c + s * q.x * w * 0.5 + a * q.y * h * 0.5)
		rr.append(0.007)
	_tube(st, loop, rr, 5, n)
	_tube(st, [c - a * h * 0.5, c, c + a * h * 0.45], [0.005, 0.005, 0.004], 5, n)


# ================================================================ lower

static func lower(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	_place(sk, att, _built("lower", bare, func(b: Dictionary) -> void: _lower_parts(b)))


static func _lower_parts(b: Dictionary) -> void:
	# (the hips belong to the upper body: measure on the Rogue's own, which every skeleton's matches closely)
	var hips := _surface(C_NAME, ["_Body", "_LegLeft", "_LegRight"], "hips")
	if hips == null:
		return
	var on := "@_Body"   # (skinned: see _built)
	var leather := _bucket(b, on, "leather")
	var iron := _bucket(b, on, "iron")
	var glow := _bucket(b, on, "glow")
	# Belt round the hips
	var by := 0.08
	var rads := _girth(hips, by, 24, 0.04)
	_band(leather, rads, by, 0.075, 0.02)
	var front_r: float = rads[6]   # (angle 90 degrees round from +x is the front, +z)
	# A little skull buckle
	_skull(b, on, Vector3(0, by, front_r + 0.03), 0.055)
	# A short loincloth flap under it with a horned-V ember rune
	var rag := _bucket(b, on, "rag")
	var faces := PackedVector3Array()
	_drape(rag, hips, 1.0, -0.1, 0.1, by - 0.03, 0.24, 13, faces)
	var cloth := TriangleMesh.new()
	if cloth.create_from_faces(faces):
		var rune := {"tm": cloth, "o": Vector3(0, by - 0.15, 0), "u": Vector3.RIGHT, "v": Vector3.UP, "d": Vector3.FORWARD}
		for sd in [-1.0, 1.0]:
			_stroke(glow, rune, _path([Vector2(sd * 0.045, 0.045), Vector2(sd * 0.02, -0.01), Vector2(0, -0.05)], 4, false),
					0.018, 0, 0.004, 0.003)
			_stroke(glow, rune, _path([Vector2(sd * 0.045, 0.045), Vector2(sd * 0.06, 0.07), Vector2(sd * 0.05, 0.09)], 4, true),
					0.016, 2, 0.004, 0.003)
	# A chain looping over the left hip from the belt, a padlock hanging at the bottom of the loop
	var links := []
	for i in 15:
		var t := float(i) / 14.0
		var ang := lerpf(0.45, -0.45, t)   # round the hip from front to back (radians off +x toward +z)
		var y := by - 0.035 - 0.065 * sin(PI * t)
		var d := Vector3(cos(ang), 0, sin(ang))
		var h := _hit(hips, Vector3(0, y, 0) + d * 1.5, -d)
		if h.is_empty():
			continue
		links.append([(h[0] as Vector3) + (h[1] as Vector3) * 0.014, h[1]])
	for i in links.size():
		var p: Vector3 = links[i][0]
		var n: Vector3 = links[i][1]
		var nxt: Vector3 = links[mini(i + 1, links.size() - 1)][0]
		var prv: Vector3 = links[maxi(i - 1, 0)][0]
		var along := (nxt - prv).normalized()
		var flat_n := n if i % 2 == 0 else along.cross(n).normalized()
		if i == links.size() / 2:
			_padlock(b, on, p, n, along)
		else:
			_link(iron, p, along, flat_n, 0.032, 0.018, 0.0055)
	# A sheathed dagger strapped to the outside of the right thigh (upperleg: local +Y runs down the leg)
	var thigh := _surface(C_NAME, ["_LegRight"], "upperleg.r")
	if thigh != null:
		var tl := _bucket(b, "upperleg.r", "leather")
		var line := []
		for k in 8:
			var yy := lerpf(0.08, 0.22, k / 7.0)
			var h := _hit(thigh, Vector3(-1.5, yy, 0.0), Vector3.RIGHT)
			if not h.is_empty():
				line.append([h[0], h[1], yy])
		if line.size() >= 4:
			var sheath := _bucket(b, "upperleg.r", "sheath")
			var pts := []
			var rr := []
			for k in line.size():
				var t := float(k) / (line.size() - 1)
				var r := 0.028 * (1.0 - 0.55 * pow(t, 1.5))
				pts.append((line[k][0] as Vector3) + (line[k][1] as Vector3) * (r * 0.5 + 0.003))
				rr.append(r)
			rr[-1] = 0.0
			_tube(sheath, pts, rr, 8, Vector3.FORWARD, 0.5)
			# the throat in iron
			var top: Vector3 = pts[0]
			var down: Vector3 = ((pts[1] as Vector3) - top).normalized()
			var n0: Vector3 = line[0][1]
			_tube(_bucket(b, "upperleg.r", "iron"), [top - down * 0.004, top + down * 0.018], [0.031, 0.031], 8, Vector3.FORWARD, 0.55)
			# hilt sticking up out of the sheath toward the hip
			_knife(b, "upperleg.r", top - down * 0.062, down, n0, 0.0, 0.055)
		# the strap round the thigh, over the sheath (outside of the right thigh is local -x: angle PI)
		var y := 0.16
		var tr := _girth(thigh, y, 14, 0.02)
		for k in tr.size():
			var off := absf(wrapf(TAU * k / tr.size() - PI, -PI, PI))
			if off < 0.6:
				tr[k] = float(tr[k]) + 0.024 * cos(off / 0.6 * PI / 2.0)
		_band(tl, tr, y, 0.035, 0.012)
	# Spiked boot cuffs (lowerleg: local +Y runs down the leg)
	for s in ["l", "r"]:
		var bone_name: String = "lowerleg." + s
		var leg := _surface(C_NAME, ["_LegLeft" if s == "l" else "_LegRight"], bone_name)
		if leg == null:
			continue
		var y := 0.075
		var lr := _girth(leg, y, 16, 0.03)
		# (skinned to the boot, so it sits round it however the ankle bends)
		var on_leg := "@%s:%s" % ["_LegLeft" if s == "l" else "_LegRight", bone_name]
		_band(_bucket(b, on_leg, "iron"), lr, y, 0.05, 0.02)
		var seam := []
		for r in lr:
			seam.append(float(r) + 0.018)
		_band(_bucket(b, on_leg, "glow"), seam, y, 0.012, 0.005)
		for k in 4:
			var a := k * TAU / 4.0 + PI / 4.0
			var i := int(round(a / TAU * 16.0)) % 16
			var d := Vector3(cos(a), 0, sin(a))
			_spike(_bucket(b, on_leg, "char"), Vector3(0, y, 0) + d * (float(lr[i]) + 0.012), d,
					Vector3(0, -1, 0), 0.06, 0.024, 1.0, 6, 5)


# A little skull (the belt buckle), facing +z, at c, s across: bone cranium and jaw, embers in the sockets
static func _skull(b: Dictionary, on: String, c: Vector3, s: float) -> void:
	var bone := _bucket(b, on, "bone")
	var glow := _bucket(b, on, "glow")
	var soot := _bucket(b, on, "soot")
	var xf := Transform3D(Basis.from_scale(Vector3(1.0, 0.95, 0.7)), c)
	var prof := []
	for i in 9:
		var a := -PI / 2 + PI * i / 8.0
		prof.append(Vector2(cos(a) * s * 0.5, sin(a) * s * 0.5))
	prof[0] = Vector2(0, -s * 0.5)
	_lathe(bone, prof, 12, xf)
	# the jaw: a smaller rounded block under the front
	var jxf := Transform3D(Basis.from_scale(Vector3(0.75, 0.55, 0.55)), c + Vector3(0, -s * 0.38, s * 0.1))
	_lathe(bone, prof, 10, jxf)
	# sockets and nose: dark hollows a hair proud of the bone, an ember in each eye
	for sd in [-1.0, 1.0]:
		var e := c + Vector3(sd * s * 0.2, s * 0.02, s * 0.31)
		_lathe(soot, [Vector2(s * 0.13, -0.001), Vector2(s * 0.11, s * 0.02), Vector2(0.0, s * 0.025)], 8,
				Transform3D(_basis_y(Vector3(sd * 0.3, 0.1, 1.0).normalized()), e))
		_lathe(glow, [Vector2(s * 0.065, 0.0), Vector2(s * 0.05, s * 0.04), Vector2(0.0, s * 0.05)], 8,
				Transform3D(_basis_y(Vector3(sd * 0.3, 0.1, 1.0).normalized()), e + Vector3(0, 0, s * 0.01)))
	_lathe(soot, [Vector2(s * 0.06, 0.0), Vector2(s * 0.03, s * 0.02), Vector2(0.0, s * 0.022)], 6,
			Transform3D(_basis_y(Vector3(0, -0.2, 1.0).normalized()), c + Vector3(0, -s * 0.14, s * 0.335)))
	# teeth
	for k in 4:
		var x := (k - 1.5) * s * 0.1
		var tp := c + Vector3(x, -s * 0.33, s * 0.3)
		_tube(bone, [tp + Vector3(0, s * 0.05, -0.004), tp, tp + Vector3(0, -s * 0.045, 0.002)], [s * 0.04, s * 0.045, 0.0], 5, Vector3.BACK)


# One chain link (an oval ring) at p, its long axis along `along`, lying flat to `n`
static func _link(st: SurfaceTool, p: Vector3, along: Vector3, n: Vector3, l: float, w: float, r: float) -> void:
	var s := n.cross(along).normalized()
	var a := s.cross(n).normalized()
	var pts := []
	var rr := []
	for i in 9:
		var t := TAU * i / 8.0
		pts.append(p + a * cos(t) * l * 0.5 + s * sin(t) * w * 0.5)
		rr.append(r)
	_tube(st, pts, rr, 4, n)


# A padlock hanging at p on the hip (normal n): a rounded iron body, a steel shackle, an ember keyhole
static func _padlock(b: Dictionary, on: String, p: Vector3, n: Vector3, along: Vector3) -> void:
	var down := Vector3.DOWN - n * Vector3.DOWN.dot(n)
	down = down.normalized()
	var s := n.cross(down).normalized()
	var body_c := p + down * 0.04 + n * 0.004
	var prof := [Vector2(0.0, -0.012), Vector2(0.036, -0.011), Vector2(0.04, -0.004), Vector2(0.04, 0.004),
			Vector2(0.036, 0.011), Vector2(0.0, 0.012)]
	_lathe(_bucket(b, on, "iron"), prof, 12, Transform3D(Basis(s * 0.9, n, -down * 1.1), body_c))
	var shackle := []
	var rr := []
	for i in 9:
		var t := PI * i / 8.0
		shackle.append(body_c - down * 0.03 + s * cos(t) * 0.022 - down * sin(t) * 0.028)
		rr.append(0.006)
	_tube(_bucket(b, on, "steel"), shackle, rr, 6, n)
	_lathe(_bucket(b, on, "glow"), [Vector2(0.007, 0.0), Vector2(0.005, 0.004), Vector2(0.0, 0.005)], 8,
			Transform3D(_basis_y(n), body_c + n * 0.012 + down * 0.006))


# A knife: butt at p, pointing along `axis`, its flat facing n; a blade bl long (0 = none showing: a sheathed
# one's hilt), grip gl long. Pommel bead glows.
static func _knife(b: Dictionary, bone: String, p: Vector3, axis: Vector3, n: Vector3, bl: float, gl: float) -> void:
	axis = axis.normalized()
	n = (n - axis * n.dot(axis)).normalized()
	var s := axis.cross(n).normalized()
	var bas := Basis(s, axis, n)
	_lathe(_bucket(b, bone, "glow"), [Vector2(0.0, -0.016), Vector2(0.012, -0.012), Vector2(0.014, -0.002), Vector2(0.008, 0.006),
			Vector2(0.0, 0.008)], 8, Transform3D(bas, p))
	# grip: leather wrap in ridges
	var prof := [Vector2(0.0, 0.004), Vector2(0.011, 0.004)]
	var nr := 3
	for i in nr:
		var y0 := 0.006 + (gl - 0.01) * float(i) / nr
		var y1 := 0.006 + (gl - 0.01) * (i + 0.5) / nr
		prof.append(Vector2(0.012, y0))
		prof.append(Vector2(0.0135, y1))
	prof.append(Vector2(0.012, gl - 0.004))
	prof.append(Vector2(0.0, gl - 0.004))
	_lathe(_bucket(b, bone, "leather"), prof, 6, Transform3D(bas, p))
	# guard: a little iron bar curving toward the blade
	var g := p + axis * gl
	var gp := []
	var gr := []
	for i in 7:
		var t := lerpf(-1.0, 1.0, i / 6.0)
		gp.append(g + s * t * 0.034 + axis * 0.008 * t * t)
		gr.append(0.0075 if absf(t) < 0.9 else 0.009)
	_tube(_bucket(b, bone, "iron"), gp, gr, 6, n)
	if bl <= 0.0:
		return
	# blade: a leaf; in section a flat middle with a bevel down to each edge (six facets), its edges
	# meeting at the point, a ricasso where it leaves the guard
	var st := _bucket(b, bone, "steel")
	var base := g + axis * 0.004
	var rings := []
	var steps := 7
	for i in steps + 1:
		var t := float(i) / steps
		var w := 0.016 * (1.0 + 0.32 * sin(PI * minf(t * 1.1, 1.0) * 0.85)) * (1.0 - pow(t, 2.4))
		if i == 0:
			w *= 0.8
		var th := 0.0042 * (1.0 - t * 0.75)
		var c := base + axis * bl * t
		rings.append([c + s * w, c + s * w * 0.55 + n * th, c - s * w * 0.55 + n * th, c - s * w,
				c - s * w * 0.55 - n * th, c + s * w * 0.55 - n * th, c])
	var tip := base + axis * bl
	for i in steps:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for k in 6:
			var k2 := (k + 1) % 6
			var o: Vector3 = ((r0[k] as Vector3) + (r0[k2] as Vector3)) * 0.5 - (r0[6] as Vector3)
			var u0 := Vector2(float(k) / 6.0, float(i) / steps)
			var u1 := Vector2(float(k) / 6.0, float(i + 1) / steps)
			if i == steps - 1:
				_tri(st, r0[k], r0[k2], tip, o, u0, u0, u1)
			else:
				_tri(st, r0[k], r0[k2], r1[k2], o, u0, u0, u1)
				_tri(st, r0[k], r1[k2], r1[k], o, u0, u1, u1)


# A ragged cloth flap draped from y = top down `drop`, from x0 to x1, on the front (face = 1) or back (-1):
# every point sits just off the hips / thighs where they bulge, and hangs straight where they don't. Colour red
# marks a scorched hem. Its triangles are also added to `faces` (to paint on it).
static func _drape(st: SurfaceTool, tm: TriangleMesh, face: float, x0: float, x1: float, top: float, drop: float, sd: int,
		faces: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var cols := 6
	var rows := 6
	var hem := []
	for i in cols + 1:
		var u := float(i) / cols
		hem.append(drop * (1.0 - 0.35 * absf(u - 0.5) * 2.0) * (0.88 + (rng.randf_range(0.0, 0.2) if i % 2 == 1 else 0.0)))
	var hang := 0.0
	for i in cols + 1:
		var h := _hit(tm, Vector3(lerpf(x0, x1, float(i) / cols), top, face * 2.0), Vector3(0, 0, -face))
		if not h.is_empty():
			hang = maxf(hang, (h[0] as Vector3).z * face)
	var grid := []
	for j in rows + 1:
		var row := []
		for i in cols + 1:
			var x := lerpf(x0, x1, float(i) / cols) * (1.0 - 0.15 * float(j) / rows)
			var y: float = top - float(hem[i]) * float(j) / rows
			var z := hang + 0.006 + 0.03 * float(j) / rows + 0.006 * sin(x * 60.0 + sd) * float(j) / rows
			var h := _hit(tm, Vector3(x, y, face * 2.0), Vector3(0, 0, -face))
			if not h.is_empty():
				z = maxf(z, (h[0] as Vector3).z * face + 0.012)
			row.append(Vector3(x, y, z * face))
		grid.append(row)
	for j in rows:
		var g0 := clampf((float(j) / rows - 0.6) / 0.4, 0.0, 1.0)
		var g1 := clampf((float(j + 1) / rows - 0.6) / 0.4, 0.0, 1.0)
		for i in cols:
			var a: Vector3 = grid[j][i]
			var b2: Vector3 = grid[j][i + 1]
			var c: Vector3 = grid[j + 1][i]
			var d: Vector3 = grid[j + 1][i + 1]
			var o := Vector3(0, 0, face)
			_tri(st, a, c, d, o, Vector2(a.x, a.y), Vector2(c.x, c.y), Vector2(d.x, d.y), Color(g0, 0, 0), Color(g1, 0, 0), Color(g1, 0, 0))
			_tri(st, a, d, b2, o, Vector2(a.x, a.y), Vector2(d.x, d.y), Vector2(b2.x, b2.y), Color(g0, 0, 0), Color(g1, 0, 0), Color(g0, 0, 0))
			faces.append_array(PackedVector3Array([a, c, d, a, d, b2]))


# ================================================================ toolkit
# (the same in skeleton_minion.gd)

# A part's surface (meshes named ...suffix, and anything hung on bone `hung`) in `bone`'s rest space, to cast
# rays at. Cached: the KayKit meshes never change.
static func _surface(c: String, suffixes: Array, bone: String, hung := "") -> TriangleMesh:
	var key := "srf|%s|%s|%s|%s" % [c, ",".join(suffixes), bone, hung]
	if _cache.has(key):
		return _cache[key]
	var CS = load(CH)
	var tm: TriangleMesh = null
	var src: Node = CS._source(c)
	var sk: Skeleton3D = CS._skeleton_of(src) if src else null
	if sk != null and sk.find_bone(bone) >= 0:
		var to_bone := sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse()
		var parts := []
		for p in CS._parts(c, suffixes):
			parts.append([p, to_bone * (p as Node3D).transform])
		if hung != "" and sk.find_bone(hung) >= 0:
			for m in CS._attached(c, hung):
				parts.append([m, to_bone * sk.get_bone_global_rest(sk.find_bone(hung)) * (m as Node3D).transform])
		var faces := PackedVector3Array()
		for pr in parts:
			var xf: Transform3D = pr[1]
			for v in (pr[0] as MeshInstance3D).mesh.get_faces():
				faces.append(xf * v)
		if not faces.is_empty():
			tm = TriangleMesh.new()
			tm.create_from_faces(faces)
	_cache[key] = tm
	return tm


# A ray at a surface: [point, outward normal], or [] if it misses
static func _hit(tm: TriangleMesh, from: Vector3, dir: Vector3) -> Array:
	if tm == null:
		return []
	var r := tm.intersect_ray(from, dir.normalized())
	if r.is_empty():
		return []
	var n: Vector3 = (r["normal"] as Vector3).normalized()
	if n.dot(dir) > 0.0:
		n = -n
	return [r["position"], n]


# A flat painting frame where a ray meets a surface: o on it, u to the viewer's right and v up as seen facing it,
# d into it (for _land)
static func _frame(tm: TriangleMesh, from: Vector3, dir: Vector3) -> Dictionary:
	var h := _hit(tm, from, dir)
	if h.is_empty():
		return {}
	var n: Vector3 = h[1]
	var u := Vector3.UP.cross(n)
	u = u.normalized() if u.length() > 0.01 else Vector3.RIGHT
	return {"tm": tm, "o": h[0], "u": u, "v": n.cross(u).normalized(), "d": -n}


# Where a design point lands. proj {"tm", "c"}: p is (yaw, pitch) round centre c, cast inward.
# proj {"tm", "o", "u", "v", "d"}: p is metres along u and v from o, cast along d from well outside.
static func _land(proj: Dictionary, p: Vector2) -> Array:
	if proj.has("c"):
		var dir := Vector3(sin(p.x) * cos(p.y), sin(p.y), cos(p.x) * cos(p.y))
		return _hit(proj["tm"], (proj["c"] as Vector3) + dir * 3.0, -dir)
	var d: Vector3 = proj["d"]
	var from: Vector3 = (proj["o"] as Vector3) + (proj["u"] as Vector3) * p.x + (proj["v"] as Vector3) * p.y - d * 2.0
	return _hit(proj["tm"], from, d)


# Points along a path through pts, `per` to each stretch: a smooth curve, or straight (jagged) stretches
static func _path(pts: Array, per: int, smooth: bool) -> Array:
	var out := []
	for i in pts.size() - 1:
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for k in per:
			var t := float(k) / per
			out.append(p1.cubic_interpolate(p2, p0, p3, t) if smooth else p1.lerp(p2, t))
	out.append(pts[-1])
	return out


# A stroke painted on a surface: a rounded bead w wide, `lift` proud of it plus `bead` higher along its middle,
# edges tucked just under the surface. taper 0 = even, 1 = to a point at both ends, 2 = to a point at the end.
# flat = a strap instead: `lift` thick with a flat top, every point across it set on the surface (it bends
# round the body). UV.x runs -0.5..0.5 across (the ember's rim), UV.y along in metres. It breaks where the
# surface jumps (a gap between ribs) or the ray misses.
static func _stroke(st: SurfaceTool, proj: Dictionary, path: Array, w: float, taper := 1, lift := 0.004, bead := 0.005, flat := false) -> void:
	var n := path.size()
	if flat and not proj.has("c"):
		_strap(st, proj, path, w, taper, lift)
		return
	var run := []
	var scale := 0.45 if proj.has("c") else 1.0   # (radians round a head to metres, roughly)
	for i in n:
		var h := _land(proj, path[i])
		var t := float(i) / maxf(n - 1, 1)
		if not h.is_empty() and not run.is_empty():
			var last: Array = run[-1]
			var ds: float = (path[i] as Vector2).distance_to(path[i - 1]) * scale
			if (last[0] as Vector3).distance_to(h[0]) > ds * 3.0 + 0.02 or (last[1] as Vector3).dot(h[1]) < 0.2:
				_stroke_run(st, proj, run, w, taper, lift, bead, flat)
				run = []
		if h.is_empty():
			_stroke_run(st, proj, run, w, taper, lift, bead, flat)
			run = []
			continue
		run.append([h[0], h[1], t])
	_stroke_run(st, proj, run, w, taper, lift, bead, flat)


# A strap laid along a path (a frame projection): never breaks; where the surface dips away under it (a hole,
# the gap between ribs) it spans straight across from the high points either side, as a strap would.
static func _strap(st: SurfaceTool, proj: Dictionary, path: Array, w: float, taper: int, thick: float) -> Array:
	var d: Vector3 = proj["d"]
	var od: float = (proj["o"] as Vector3).dot(d)
	var hits := []
	var depth := []
	for q in path:
		var h := _land(proj, q)
		hits.append(h)
		depth.append(INF if h.is_empty() else (h[0] as Vector3).dot(d))
	var reach := 7
	var run := []
	for i in path.size():
		if hits[i].is_empty():
			continue
		var lo_l := INF
		var lo_r := INF
		for j in range(maxi(i - reach, 0), i + 1):
			lo_l = minf(lo_l, depth[j])
		for j in range(i, mini(i + reach + 1, path.size())):
			lo_r = minf(lo_r, depth[j])
		var dd: float = minf(depth[i], maxf(lo_l, lo_r))
		var q: Vector2 = path[i]
		var base: Vector3 = (proj["o"] as Vector3) + (proj["u"] as Vector3) * q.x + (proj["v"] as Vector3) * q.y
		var nrm: Vector3 = hits[i][1]
		if dd < float(depth[i]) - 0.003:
			nrm = -d
		run.append([base + d * (dd - od), nrm, float(i) / maxf(path.size() - 1, 1)])
	return _stroke_run(st, proj, run, w, taper, thick, 0.0, true)


static func _taper(t: float, mode: int) -> float:
	match mode:
		1:
			return maxf(pow(sin(PI * t), 0.55), 0.06)
		2:
			return maxf(pow(1.0 - t, 0.6), 0.05) * minf(1.0, 0.55 + t * 6.0)
	return 1.0


static func _stroke_run(st: SurfaceTool, proj: Dictionary, run: Array, w: float, taper: int, lift: float, bead: float, flat: bool) -> Array:
	if run.size() < 2:
		return []
	var lat := [-1.0, -1.0, -0.5, 0.0, 0.5, 1.0, 1.0] if not flat else [-1.0, -1.0, -0.85, 0.0, 0.85, 1.0, 1.0]
	if not flat and w < 0.03:
		lat = [-1.0, -1.0, 0.0, 1.0, 1.0]   # (thin strokes: a plain ridge is enough)
	var rows := []
	var bases := []
	var dist := 0.0
	for i in run.size():
		var p: Vector3 = run[i][0]
		var nn: Vector3 = run[i][1]
		var nb: Vector3 = (run[maxi(i - 1, 0)][1] as Vector3) + nn * 2.0 + (run[mini(i + 1, run.size() - 1)][1] as Vector3)
		nn = nb.normalized()
		var tg: Vector3 = (run[mini(i + 1, run.size() - 1)][0] as Vector3) - (run[maxi(i - 1, 0)][0] as Vector3)
		var side := tg.cross(nn).normalized()
		if i > 0:
			dist += p.distance_to(run[i - 1][0])
		var ww := w * 0.5 * _taper(run[i][2], taper)
		var row := []
		for k in lat.size():
			var s: float = lat[k]
			var edge := k == 0 or k == lat.size() - 1
			var hgt := -0.004 if edge else (lift + bead * (1.0 - s * s) if not flat else lift * (0.75 if absf(s) > 0.99 else 1.0))
			var q := p + side * s * ww
			var qn := nn
			if flat:
				var hq := _hit(proj["tm"], q + nn * 0.12, -nn)
				if not hq.is_empty() and ((hq[0] as Vector3) - q).dot(nn) > -0.012 and (hq[0] as Vector3).distance_to(q) < 0.08:
					q = hq[0]
					qn = ((hq[1] as Vector3) + nn).normalized()
			row.append([q + qn * hgt, Vector2(s * 0.5, dist)])
		rows.append(row)
		bases.append(p - nn * 0.05)
	for i in rows.size() - 1:
		for k in lat.size() - 1:
			var a: Array = rows[i][k]
			var b: Array = rows[i][k + 1]
			var c: Array = rows[i + 1][k]
			var d: Array = rows[i + 1][k + 1]
			var o: Vector3 = ((a[0] as Vector3) + (d[0] as Vector3)) * 0.5 - (bases[i] as Vector3)
			_tri(st, a[0], b[0], d[0], o, a[1], b[1], d[1])
			_tri(st, a[0], d[0], c[0], o, a[1], d[1], c[1])
	return rows


# Running stitches along a strap's top (rows from _stroke_run, flat): a short raised dash every other stretch at
# each place across in `lat` (-0.85..0.85). UV.x runs across the dash (an ember thread's rim).
static func _stitches(st: SurfaceTool, rows: Array, lat: Array) -> void:
	for i in range(0, rows.size() - 1, 2):
		for L in lat:
			var ends := []
			for r in [rows[i], rows[i + 1]]:
				var x := (float(L) + 0.85) / 1.7 * 2.0   # 0..2 over the top points 2, 3, 4
				var k := 2 + mini(int(x), 1)
				var f := x - float(k - 2)
				ends.append((r[k][0] as Vector3).lerp(r[k + 1][0], f))
			var a: Vector3 = ends[0]
			var b: Vector3 = ends[1]
			var along := b - a
			var top: Vector3 = (rows[i][4][0] as Vector3) - (rows[i][2][0] as Vector3)
			var n := top.cross(along).normalized()
			if n.dot((rows[i][3][0] as Vector3) - (rows[i][0][0] as Vector3)) < 0.0:
				n = -n
			var sd := top.normalized() * 0.0028
			a += along * 0.15 + n * 0.0012
			b -= along * 0.15 - n * 0.0012
			_tri(st, a - sd, a + sd, b + sd + n * 0.0008, n, Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1))
			_tri(st, a - sd, b + sd + n * 0.0008, b - sd, n, Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1))


# A strap's top middle: [point, outward normal] per row
static func _strap_top(rows: Array) -> Array:
	var out := []
	for i in rows.size():
		var r: Array = rows[i]
		var nxt: Array = rows[mini(i + 1, rows.size() - 1)]
		var prv: Array = rows[maxi(i - 1, 0)]
		var across := (r[4][0] as Vector3) - (r[2][0] as Vector3)
		var along := (nxt[3][0] as Vector3) - (prv[3][0] as Vector3)
		var n := across.cross(along).normalized()
		if n.dot((r[3][0] as Vector3) - (r[0][0] as Vector3)) < 0.0:
			n = -n
		out.append([r[3][0], n])
	return out


# The point (and normal) s metres along a strap's top
static func _along(top: Array, arc: Array, s: float) -> Array:
	for i in range(1, top.size()):
		if float(arc[i]) >= s or i == top.size() - 1:
			var f := clampf((s - float(arc[i - 1])) / maxf(float(arc[i]) - float(arc[i - 1]), 0.0001), 0.0, 1.0)
			return [(top[i - 1][0] as Vector3).lerp(top[i][0], f), ((top[i - 1][1] as Vector3) + (top[i][1] as Vector3)).normalized()]
	return top[0]


# A filled shape painted on a surface round design point c: outline is points relative to c, in order round it.
# A low dome `lift` + `bead` proud in the middle, edge tucked under; UV.x 0 in the middle to 0.5 at the edge.
static func _blob(st: SurfaceTool, proj: Dictionary, c: Vector2, outline: Array, lift := 0.004, bead := 0.004) -> void:
	var ch := _land(proj, c)
	if ch.is_empty():
		return
	var cn: Vector3 = ch[1]
	var fr := [0.55, 1.0, 1.0]
	var hgt := [lift + bead * 0.7, lift, -0.004]
	var grid := []
	for r in fr.size():
		var row := []
		for k in outline.size():
			var h := _land(proj, c + (outline[k] as Vector2) * float(fr[r]))
			if h.is_empty():
				h = ch
			row.append([(h[0] as Vector3) + (h[1] as Vector3) * float(hgt[r]), Vector2(float(fr[r]) * 0.5, 0.0)])
		grid.append(row)
	var top: Vector3 = (ch[0] as Vector3) + cn * (lift + bead)
	var base: Vector3 = (ch[0] as Vector3) - cn * 0.05
	var m := outline.size()
	for k in m:
		var k2 := (k + 1) % m
		_tri(st, top, grid[0][k][0], grid[0][k2][0], cn, Vector2.ZERO, grid[0][k][1], grid[0][k2][1])
		for r in fr.size() - 1:
			var a: Array = grid[r][k]
			var b: Array = grid[r][k2]
			var cc: Array = grid[r + 1][k]
			var d: Array = grid[r + 1][k2]
			var o: Vector3 = ((a[0] as Vector3) + (d[0] as Vector3)) * 0.5 - base
			_tri(st, a[0], b[0], d[0], o, a[1], b[1], d[1])
			_tri(st, a[0], d[0], cc[0], o, a[1], d[1], cc[1])


# A curved spike rooted in a surface at p (normal nrm), raking toward `rake`: L long, r0 thick at the root,
# `flat` its side-to-side squash. UV.x round it, UV.y 0 at the root to 1 at the tip.
static func _spike(st: SurfaceTool, p: Vector3, nrm: Vector3, rake: Vector3, L: float, r0: float, flat := 1.0, sides := 8, segs := 8) -> void:
	var bend := rake - nrm * rake.dot(nrm)
	bend = bend.normalized() if bend.length() > 0.001 else Vector3.ZERO
	var root := p - nrm * 0.035
	var pts := []
	var rr := []
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(root + nrm * (L + 0.035) * t + bend * L * 0.45 * t * t)
		rr.append(r0 * (pow(1.0 - t, 0.9) + 0.3 * pow(1.0 - t, 6.0)))
	_tube(st, pts, rr, sides, bend if bend != Vector3.ZERO else Vector3.UP, flat)


# A tube along pts (Vector3) with radii (a 0 closes it to a point), `sides` round; up picks where UV.x = 0
# and which way `flat` squashes. UV.y runs v0..v1 along. The far end is capped.
static func _tube(st: SurfaceTool, pts: Array, radii: Array, sides: int, up: Vector3, flat := 1.0, v0 := 0.0, v1 := 1.0) -> void:
	var n := pts.size()
	var rings := []
	var x := Vector3.ZERO
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		if i == 0:
			x = up.cross(t)
			if x.length() < 0.01:
				x = t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.UP)
		x = (x - t * x.dot(t)).normalized()
		var y := t.cross(x)
		var ring := []
		for k in sides + 1:
			var a := TAU * k / sides
			ring.append((pts[i] as Vector3) + (x * cos(a) * flat + y * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in n - 1:
		var va := lerpf(v0, v1, float(i) / (n - 1))
		var vb := lerpf(v0, v1, float(i + 1) / (n - 1))
		for k in sides:
			var ua := float(k) / sides
			var ub := float(k + 1) / sides
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][k + 1]
			var c: Vector3 = rings[i + 1][k]
			var d: Vector3 = rings[i + 1][k + 1]
			var o := (a + d) * 0.5 - ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
			if float(radii[i + 1]) < 0.0001:
				_tri(st, a, b, c, o, Vector2(ua, va), Vector2(ub, va), Vector2((ua + ub) * 0.5, vb))
			else:
				_tri(st, a, b, d, o, Vector2(ua, va), Vector2(ub, va), Vector2(ub, vb))
				_tri(st, a, d, c, o, Vector2(ua, va), Vector2(ub, vb), Vector2(ua, vb))
	if float(radii[n - 1]) >= 0.0001:
		var e: Vector3 = pts[n - 1]
		var t: Vector3 = (e - (pts[n - 2] as Vector3)).normalized()
		for k in sides:
			_tri(st, rings[n - 1][k], rings[n - 1][k + 1], e + t * float(radii[n - 1]) * 0.4, t,
					Vector2(0.5, v1), Vector2(0.5, v1), Vector2(0.5, v1))


# A lathe round xf's Y axis: prof is (radius, height) points, bottom to top on the outside (it faces outward
# that way). UV.x = radius / widest * 0.5 (an ember's hot middle to its rim), UV.y = height.
static func _lathe(st: SurfaceTool, prof: Array, sides: int, xf: Transform3D) -> void:
	var rmax := 0.0001
	for q in prof:
		rmax = maxf(rmax, (q as Vector2).x)
	for j in prof.size() - 1:
		var q0: Vector2 = prof[j]
		var q1: Vector2 = prof[j + 1]
		var e := Vector2(q1.y - q0.y, -(q1.x - q0.x))
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var p00 := xf * (d0 * q0.x + Vector3(0, q0.y, 0))
			var p10 := xf * (d1 * q0.x + Vector3(0, q0.y, 0))
			var p01 := xf * (d0 * q1.x + Vector3(0, q1.y, 0))
			var p11 := xf * (d1 * q1.x + Vector3(0, q1.y, 0))
			var o := xf.basis * ((d0 + d1).normalized() * e.x + Vector3(0, e.y, 0))
			var u0 := Vector2(q0.x / rmax * 0.5, q0.y)
			var u1 := Vector2(q1.x / rmax * 0.5, q1.y)
			if q0.x > 0.00001:
				_tri(st, p00, p10, p11, o, u0, u0, u1)
			if q1.x > 0.00001:
				_tri(st, p00, p11, p01, o, u0, u1, u1)


# A basis whose Y is n
static func _basis_y(n: Vector3) -> Basis:
	var y := n.normalized()
	var x := Vector3.UP.cross(y) if absf(y.y) < 0.95 else Vector3.RIGHT.cross(y)
	x = x.normalized()
	return Basis(x, y, x.cross(y))


# How far a limb's surface is from the bone's axis (local Y) at height y (the most over y +- span), at n angles
static func _girth(tm: TriangleMesh, y: float, n: int, span := 0.03) -> Array:
	var out := []
	for k in n:
		var a := TAU * k / n
		var d := Vector3(cos(a), 0, sin(a))
		var best := 0.0
		for j in 5:
			var h := _hit(tm, Vector3(0, y + span * (j / 2.0 - 1.0), 0) + d * 1.5, -d)
			if not h.is_empty():
				best = maxf(best, Vector2((h[0] as Vector3).x, (h[0] as Vector3).z).length())
		out.append(best if best > 0.0 else 0.1)
	# a knee, a heel or a boot's flare reaching out in one direction would balloon the band out into a slanted
	# hoop: cap every reading at a little over the usual one, then smooth out what's left (never inside it)
	var sorted := out.duplicate()
	sorted.sort()
	var cap: float = float(sorted[n / 2]) * 1.22
	for k in n:
		out[k] = minf(out[k], cap)
	var sm := []
	for k in n:
		sm.append(maxf(out[k], (float(out[(k + n - 1) % n]) + float(out[(k + 1) % n])) * 0.5))
	return sm


# A band round a limb (bone axis Y) at height y, h tall and `thick` thick, following its girth rads, its inner
# face just inside the skin, rounded top and bottom edges. UV.x runs -0.5..0.5 up it (an ember seam's rim).
static func _band(st: SurfaceTool, rads: Array, y: float, h: float, thick: float) -> void:
	var n := rads.size()
	var prof := [Vector2(-0.006, -0.5), Vector2(0.5, -0.5), Vector2(0.85, -0.42), Vector2(1.0, -0.25),
			Vector2(1.0, 0.25), Vector2(0.85, 0.42), Vector2(0.5, 0.5), Vector2(-0.006, 0.5)]
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var r0: float = float(rads[k]) - 0.004
		var r1: float = float(rads[(k + 1) % n]) - 0.004
		for j in prof.size() - 1:
			var q0: Vector2 = prof[j]
			var q1: Vector2 = prof[j + 1]
			var p00 := d0 * (r0 + q0.x * thick) + Vector3(0, y + q0.y * h, 0)
			var p01 := d0 * (r0 + q1.x * thick) + Vector3(0, y + q1.y * h, 0)
			var p10 := d1 * (r1 + q0.x * thick) + Vector3(0, y + q0.y * h, 0)
			var p11 := d1 * (r1 + q1.x * thick) + Vector3(0, y + q1.y * h, 0)
			var e := Vector2(q1.y - q0.y, -(q1.x - q0.x)).normalized()
			var o := (d0 + d1).normalized() * e.x + Vector3(0, e.y, 0)
			var u0 := float(k) / n
			var u1 := float(k + 1) / n
			_tri(st, p00, p10, p11, o, Vector2(q0.y, u0), Vector2(q0.y, u1), Vector2(q1.y, u1))
			_tri(st, p00, p11, p01, o, Vector2(q0.y, u0), Vector2(q1.y, u1), Vector2(q1.y, u0))


# One triangle, wound to face `out` (Godot's front faces are clockwise)
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO,
		uc := Vector2.ZERO, ca := Color(0, 0, 0), cb := Color(0, 0, 0), cc := Color(0, 0, 0)) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
		var tc := cb
		cb = cc
		cc = tc
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cb)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)


# ---------------- building, caching, placing

# Material buckets drawn with hard facets (blades)
const FLAT := ["steel"]


static func _bucket(b: Dictionary, bone: String, mat: String) -> SurfaceTool:
	var key := bone + "|" + mat
	if not b.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if mat in FLAT:
			st.set_smooth_group(0xFFFFFFFF)
		b[key] = st
	return b[key]


# The slot's meshes, built once: [[bone ("" = the slot's own), material name, mesh, skin, transform], ...].
# A bucket whose bone is "@<part suffix>[:<bone>]" is skinned: built in the slot bone's rest space like the rest, then moved
# into that KayKit part's own mesh space and given the bone weights of the part's nearest vertex, so it bends
# with the body exactly as the body does (straps across chest and belly, a belt, a loincloth: on one rigid bone
# they sank into the belly or stood off it as the spine bent).
static func _built(slot: String, bare: bool, make: Callable) -> Array:
	var key := "mesh|%s|%s" % [slot, bare]
	if not _cache.has(key):
		var b := {}
		make.call(b)
		var out := []
		for k in b:
			var bone := (k as String).get_slice("|", 0)
			var st: SurfaceTool = b[k]
			st.generate_normals()
			var m := st.commit()
			if m.get_surface_count() == 0:
				continue
			if bone.begins_with("@"):
				# "@<part>" (built in the slot's bone space) or "@<part>:<bone>" (built in that bone's space)
				var spec := bone.substr(1)
				var space: String = spec.get_slice(":", 1) if spec.contains(":") else SLOT_BONES[slot]
				var sk_m := _skinned(m, spec.get_slice(":", 0), space)
				if not sk_m.is_empty():
					out.append([bone, (k as String).get_slice("|", 1), sk_m[0], sk_m[1], sk_m[2]])
				continue
			out.append([bone, (k as String).get_slice("|", 1), m, null, Transform3D.IDENTITY])
		_cache[key] = out
	return _cache[key]


const SLOT_BONES := {"head": "head", "upper": "chest", "lower": "hips"}


# m (in `bone`'s rest space) as a skinned mesh riding on part `suffix` of this character: [mesh, skin, transform]
static func _skinned(m: ArrayMesh, suffix: String, bone: String) -> Array:
	var CS = load(CH)
	var src: Node = CS._source(C_NAME)
	var sk: Skeleton3D = CS._skeleton_of(src) if src else null
	var parts: Array = CS._parts(C_NAME, [suffix])
	if sk == null or parts.is_empty() or sk.find_bone(bone) < 0:
		return []
	var p: MeshInstance3D = parts[0]
	var xf := (sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse() * p.transform).affine_inverse()
	var src_arr := p.mesh.surface_get_arrays(0)
	var sv: PackedVector3Array = src_arr[Mesh.ARRAY_VERTEX]
	var sb: PackedInt32Array = src_arr[Mesh.ARRAY_BONES]
	var sw: PackedFloat32Array = src_arr[Mesh.ARRAY_WEIGHTS]
	if sv.is_empty() or sb.is_empty():
		return []
	var per := sb.size() / sv.size()
	var cell := 0.06
	var grid := {}
	for i in sv.size():
		var c := Vector3i((sv[i] / cell).floor())
		if not grid.has(c):
			grid[c] = []
		grid[c].append(i)
	var arr := m.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in verts.size():
		var v := xf * verts[i]
		verts[i] = v
		norms[i] = (xf.basis * norms[i]).normalized()
		var c := Vector3i((v / cell).floor())
		var best := -1
		var reach := 1
		while best < 0 and reach < 6:
			var bd := INF
			for dx in range(-reach, reach + 1):
				for dy in range(-reach, reach + 1):
					for dz in range(-reach, reach + 1):
						var cc := c + Vector3i(dx, dy, dz)
						if grid.has(cc):
							for j in grid[cc]:
								var d := v.distance_squared_to(sv[j])
								if d < bd:
									bd = d
									best = j
			reach += 1
		if best < 0:
			best = 0
		for k in per:
			bones.append(sb[best * per + k])
			weights.append(sw[best * per + k])
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return [out, p.skin, p.transform]


static func _place(sk: Skeleton3D, att: BoneAttachment3D, parts: Array) -> void:
	var atts := {"": att}
	for p in parts:
		var bone: String = p[0]
		var mi := MeshInstance3D.new()
		mi.name = C_NAME + "_" + p[1]
		mi.mesh = p[2]
		mi.material_override = _material(p[1])
		if p[1] in ["glow", "soot", "patch"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if bone.begins_with("@"):
			mi.name += "_skinned"
			mi.skin = p[3]
			mi.transform = p[4]
			sk.add_child(mi)
			mi.skeleton = NodePath("..")
			continue
		if not atts.has(bone):
			var a := BoneAttachment3D.new()
			a.bone_name = bone
			sk.add_child(a)
			atts[bone] = a
		(atts[bone] as Node).add_child(mi)


# How many triangles each slot's extras cost (for the report / budget checks)
static func triangles(slot: String, bare: bool) -> int:
	var n := 0
	for p in _cache.get("mesh|%s|%s" % [slot, bare], []):
		var m: ArrayMesh = p[2]
		for s in m.get_surface_count():
			n += m.surface_get_array_len(s) / 3
	return n


# ---------------- materials

static func _material(name: String) -> Material:
	var key := "mat|" + name
	if _cache.has(key):
		return _cache[key]
	var m: ShaderMaterial
	match name:
		"glow":
			m = _shader_mat("glow", GLOW_SHADER)
			m.set_shader_parameter("col", Vector3(EMBER.r, EMBER.g, EMBER.b))
			m.set_shader_parameter("energy", 2.4)
		"char":
			m = _hell(Color(0.03, 0.02, 0.02), Color(0.12, 0.05, 0.04), Color(1.0, 0.18, 0.03), 3.0, 0.35, 0.4, 0.7, 0.0, 0.0)
		"bone":
			m = _solid(BONE, 0.65, 0.0, 3.0)
		"iron":
			m = _solid(IRON, 0.5, 0.55, 0.0)
		"steel":
			m = _solid(STEEL, 0.3, 0.45, 5.0)
		"leather":
			m = _solid(LEATHER, 0.8, 0.0, 1.0)
		"sheath":
			m = _solid(CHAR * 1.6, 0.6, 0.0, 1.0)
		"soot":
			m = _solid(CHAR, 0.95, 0.0, 4.0, true)
		"patch":
			m = _solid(Color(0.08, 0.05, 0.05), 0.9, 0.0, 2.0)
		"trim":
			m = _solid(Color(0.2, 0.06, 0.07), 0.85, 0.0, 1.0)
		"thread":
			m = _solid(Color(0.78, 0.66, 0.48), 0.8, 0.0, 2.0)
		_:   # rag
			m = _solid(RAG, 0.92, 0.0, 2.0)
			m.set_shader_parameter("glow", 2.0)
	_cache[key] = m
	return m


static func _shader_mat(key: String, code: String) -> ShaderMaterial:
	var sk := "shader|" + key
	if not _cache.has(sk):
		var sh := Shader.new()
		sh.code = code.replace("//EMBER", load("res://scripts/skin_details/ember_glsl.gd").GLSL)
		_cache[sk] = sh
	var m := ShaderMaterial.new()
	m.shader = _cache[sk]
	return m


static func _hell(base: Color, crest: Color, tip: Color, rings: float, heat: float, cracks: float, gloss: float, streaks: float, sway: float) -> ShaderMaterial:
	var m := _shader_mat("hell", HELL_SHADER)
	m.set_shader_parameter("base_col", Vector3(base.r, base.g, base.b))
	m.set_shader_parameter("crest_col", Vector3(crest.r, crest.g, crest.b))
	m.set_shader_parameter("tip_col", Vector3(tip.r, tip.g, tip.b))
	m.set_shader_parameter("rings", rings)
	m.set_shader_parameter("heat_amount", heat)
	m.set_shader_parameter("crack_glow", cracks)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("streaks", streaks)
	m.set_shader_parameter("sway", sway)
	return m


# kind: 0 forged metal, 1 leather, 2 cloth, 3 bone, 4 soot, 5 polished steel
# (one_sided: for paint on a surface that is itself one-sided, like the cape: seen through its back it vanishes too)
static func _solid(c: Color, rough: float, metal: float, kind: float, one_sided := false) -> ShaderMaterial:
	var m := _shader_mat("solid1", SOLID_SHADER.replace("render_mode cull_disabled;", "")) if one_sided else _shader_mat("solid", SOLID_SHADER)
	m.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("glow_col", Vector3(EMBER.r, EMBER.g, EMBER.b))
	return m


# Painted strokes: the shared ember (hot core, dark rim across the stroke's width, fire moving along it)
const GLOW_SHADER := """
shader_type spatial;
uniform vec3 col = vec3(1.0, 0.3, 0.05);
uniform float energy = 2.4;
varying vec3 sp;
//EMBER
void vertex() { sp = vec3(UV.x, 0.0, UV.y * 4.0); }
void fragment() {
	vec3 e = ember(col, sp, NORMAL, VIEW);
	ALBEDO = e * 0.3;
	EMISSION = e * energy;
	ROUGHNESS = 0.5;
}
"""

# Spikes: horn_crowns.gd's horn shader (dark keratin, growth rings, cracks, heat toward the tip, glowing streaks
# spiralling up), plus a swish for a tail. UV.x round, UV.y root (0) to tip (1).
const HELL_SHADER := """
shader_type spatial;
uniform vec3 base_col;
uniform vec3 crest_col;
uniform vec3 tip_col;
uniform float rings = 9.0;
uniform float heat_amount = 1.0;
uniform float crack_glow = 0.5;
uniform float gloss = 0.5;
uniform float streaks = 0.0;
uniform float sway = 0.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	if (sway > 0.0) {
		float t = UV.y;
		VERTEX.x += sin(TIME * 2.6 + t * 4.0) * t * t * sway;
		VERTEX.y += sin(TIME * 1.7 + t * 3.0) * t * t * sway * 0.35;
	}
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float u = UV.y;
	float ring = rings > 0.0 ? 0.5 + 0.5 * cos(6.28318 * u * rings) : 0.5;
	float ridge = pow(ring, 6.0);
	float groove = smoothstep(0.3, 0.0, ring) * step(0.5, rings);
	float g = n3(lp * 60.0);
	float g2 = n3(lp * 180.0);
	float fine = 0.5 + 0.5 * sin(u * 70.0 + g * 5.0);
	vec3 col = mix(base_col * 0.7, base_col * 1.3, g);
	col = mix(col, crest_col, ridge * 0.7 * (1.0 - smoothstep(0.75, 0.95, u)));
	col *= (1.0 - groove * 0.5) * (0.84 + 0.16 * fine) * (0.75 + 0.25 * g2);
	float crack = 1.0 - smoothstep(0.0, 0.05, abs(n3(lp * vec3(28.0, 90.0, 28.0) + vec3(0.0, u * 6.0, 0.0)) - 0.5));
	crack *= smoothstep(0.45, 0.6, n3(lp * 18.0 + 3.0)) * crack_glow;
	col *= 1.0 - crack * 0.7;
	float tipw = smoothstep(0.55, 1.0, u);
	col = mix(col, tip_col * (heat_amount > 0.0 ? 0.3 : 1.0), tipw * 0.85);
	float flick = 0.85 + 0.15 * sin(TIME * 3.0 + u * 12.0) * sin(TIME * 1.7 + 2.0);
	float glow = heat_amount * (pow(tipw, 3.0) * 2.0 + groove * tipw) + crack * (0.4 + heat_amount) * 1.4;
	if (streaks > 0.0) {
		float sv = fract(UV.x * 3.0 - u * streaks + 0.06 * sin(u * 40.0 + g * 6.0));
		float streak = 1.0 - smoothstep(0.0, 0.08, abs(sv - 0.5));
		streak *= 0.35 + 0.65 * smoothstep(0.0, 0.7, u);
		col = mix(col, tip_col * 0.35, streak * 0.8);
		glow += streak * 1.8;
	}
	ALBEDO = col;
	EMISSION = tip_col * glow * flick;
	ROUGHNESS = mix(0.9, 0.35, gloss * (0.5 + 0.5 * ridge));
	SPECULAR = 0.25 + 0.3 * gloss;
	float height = fine * 0.001 - groove * 0.003 - crack * 0.004 + g2 * 0.0015;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""

# Iron, leather, cloth, bone, soot, steel: a colour with its own fine detail and relief. Colour red in the mesh
# = a smouldering edge (dark scorch, then embers).
const SOLID_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 col = vec3(0.5);
uniform float rough = 0.7;
uniform float metal = 0.0;
uniform float kind = 0.0;
uniform vec3 glow_col = vec3(1.0, 0.22, 0.03);
uniform float glow = 0.0;
varying vec3 lp;
varying float gl;
//EMBER
void vertex() { lp = VERTEX; gl = COLOR.r; }
void fragment() {
	float n1 = em_n(lp * 38.0);
	float n2 = em_n(lp * 150.0);
	vec3 c = pow(max(col, vec3(0.0)), vec3(2.2));
	float h = 0.0;
	float r = rough;
	if (kind < 0.5) {
		float pit = smoothstep(0.62, 0.75, n2);
		float rust = smoothstep(0.45, 0.8, em_n(lp * 14.0 + 7.0));
		c = mix(c * (0.8 + 0.4 * n1), pow(vec3(0.42, 0.2, 0.09), vec3(2.2)), rust * 0.6) * (1.0 - pit * 0.45);
		h = n1 * 0.003 - pit * 0.003;
		r = mix(rough, 0.92, rust);
	} else if (kind < 1.5) {
		c *= 0.82 + 0.3 * n1;
		h = n2 * 0.002 + n1 * 0.002;
	} else if (kind < 2.5) {
		float wv = sin(UV.x * 520.0) * sin(UV.y * 520.0);
		c *= 0.8 + 0.3 * n1 + 0.08 * wv;
		h = wv * 0.001 + n1 * 0.002;
	} else if (kind < 3.5) {
		c *= 0.9 + 0.15 * n1;
		h = n1 * 0.002 - smoothstep(0.7, 0.8, n2) * 0.003;
	} else if (kind < 4.5) {
		c *= 0.6 + 0.7 * n2;
		h = n2 * 0.002;
	} else {
		float brush = em_n(vec3(UV.x * 40.0, UV.y * 400.0, 0.0));
		c *= 0.88 + 0.12 * brush;
		r = rough + 0.1 * brush;
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = metal;
	if (gl > 0.001 && glow > 0.0) {
		float burn = gl + (n1 - 0.5) * 0.35;
		vec3 e = ember(glow_col, vec3(0.5 - 0.5 * clamp(burn, 0.0, 1.0), 0.0, lp.x * 3.0 + lp.y * 2.0), NORMAL, VIEW);
		ALBEDO = mix(c, c * 0.12, smoothstep(0.05, 0.5, burn));
		EMISSION = e * glow * smoothstep(0.45, 0.85, burn);
	}
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""
