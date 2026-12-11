# The Skunk Diva (demon; the squirrel angel / skunk demon pair, Dec 10: Ted's tribute "A squirrel angel and a matching
# skunk demon for mr squirrel tail and his wife"). A nod through theme only, never a likeness of anyone: an ORIGINAL
# anthropomorphic skunk demon, the angel's other half, cheeky and warm, playful-wicked rather than gross.
#   - a body of her own (Characters.TALL_FIGURE has no entry: only her own pieces mix with her), the tall women's figure
#     (tall_figure.gd, F: its torso, arms, hands, legs and feet, so every joint bends as theirs do), all in glossy
#     blue-black fur; the white stripe runs from her brow over her head and down her nape, splits into two down her back
#     that carry on up her tail (the shader's, skunk_demon_head.gd);
#   - a fluffy ruff round her neck, a sequinned halter top round her bust (painted; colour by skunk_demon_head.gd HALTER_OPT: Dec 11, was hot pink), a black satin belt on her hips
#     with a plum heart gem in a silver rim, a short two-tier tutu of black tulle with a plum glow and green sparkles;
#   - little dark claws on her fingers and her paws, fluffy tufts round her ankles, pink toe beans;
#   - DJ orange (the couple's nod): a terry wristband on her right wrist, a satin bow tied round the root of her tail;
#   - a HUGE plumed tail raised up behind her in a curl, two white bands up its back and a frosted white tip, on helper
#     bones of its own (Sway, last in Characters.HELPER_BONES: a slow sway, streaming back as she runs);
#   - a faint green haze drifting up off her tail (the stink, kept cute): a few camera-facing ribbons with a drifting
#     noise in their own shader (no particles);
#   - small bat-like demon wings (demon_wings.gd's, scaled down; glossy black membranes with a white band and a violet
#     glow through them: their own shader);
#   - her head and crown (small ivory horns): skunk_demon_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of her but her wings
# and the haze.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const SH = preload("res://scripts/tall/skunk_demon_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")

const NAME := "SkunkDemon"
const LABEL := "Skunk Diva"
const ROLE := "demon"
const CROWN := "horns_skunk"
const CROWN_LABEL := "Skunk Diva horns"
const PALETTE := SH.PALETTE

const P_FUR := SH.P_FUR
const P_CLAW := SH.P_CLAW
const P_TULLE := SH.P_TULLE
const P_BAND := SH.P_BAND
const P_GEM := SH.P_GEM
const P_LOCK := SH.P_LOCK
const P_METAL := SH.P_METAL
const P_TAIL := SH.P_TAIL
const P_SATIN := SH.P_SATIN

const BELT_Y := 1.18

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	var m := SH.material(skin_hex)
	match slot:
		"head":
			SH.add(sk, m)
		"upper":
			K.put(sk, "SkunkDemon_Body", _upper_mesh(), m)
		"lower":
			K.put(sk, "SkunkDemon_Legs", _lower_mesh(), m)
			K.put(sk, "SkunkDemon_Tail", Sway.remapped(_tail_mesh(), sk, tail), m)
			var haze := K.put(sk, "SkunkDemon_Haze", Sway.remapped(_haze_mesh(), sk, tail), haze_material())
			haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if tail and sk.get_node_or_null("SkunkDemonSway") == null:
				var s := Sway.new()
				s.name = "SkunkDemonSway"
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return SH.hull()


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _const_w(w: Dictionary) -> Callable:
	return func(_p: Vector3) -> Dictionary: return w


# A curved little claw along the points (P_CLAW, UV.y along it).
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 5)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLAW)
	b.round_tube(path, Vector3.UP, 6, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.92))


# Rings joined into a tube, each ring painted its own colour.
static func _tube_col(b, rings: Array, cols: Array, part: float) -> void:
	var n: int = rings[0].size()
	var cen := []
	for r in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p / n
		cen.append(c)
	var base: int = b.v.size()
	for i in rings.size():
		b.paint(cols[i], part)
		for j in n:
			b.add(rings[i][j], Vector2(float(j) / n, float(i) / maxf(rings.size() - 1, 1)))
	for i in rings.size() - 1:
		var mid: Vector3 = (cen[i] + cen[i + 1]) * 0.5
		for j in n:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			var o: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25 - mid
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)


# ---------------- the upper body: torso, arms, hands, the ruff, the wristband ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FUR)
	F.torso(b, 48, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FUR)
		F.arm(b, side, -1.0, 22)
		b.group()
		F.hand(b, side)
	var m0: ArrayMesh = F.true_normals(b, b.commit())
	# (the rest goes in a second bag: true_normals reads the first one's record)
	var b2 := K.Bag.new()
	b2.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_hand_claws(b2, side)
	_neck_ruff(b2)
	_wristband(b2, -1.0)
	var out := _join([m0, b2.commit()])
	_cache["upper"] = SH.finish(out)
	return _cache["upper"]


# Two meshes' arrays in one surface (same format: CUSTOM0, skin).
static func _join(meshes: Array) -> ArrayMesh:
	var keys := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]
	var acc := []
	acc.resize(Mesh.ARRAY_MAX)
	var custom := PackedFloat32Array()
	var idx := PackedInt32Array()
	var off := 0
	for m: ArrayMesh in meshes:
		var a := m.surface_get_arrays(0)
		for k: int in keys:
			if acc[k] == null:
				acc[k] = a[k].duplicate()
			else:
				acc[k].append_array(a[k])
		custom.append_array(a[Mesh.ARRAY_CUSTOM0])
		for i: int in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			idx.append(i + off)
		off += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	acc[Mesh.ARRAY_CUSTOM0] = custom
	acc[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, acc, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# A little dark claw off each finger tip and the thumb (F.hand's fingers: their ends).
static func _hand_claws(b, side: float) -> void:
	var z0 := K.curve(F.ARM_ZS, 1.0) + 0.004
	for f in 4:
		var z := z0 + lerpf(0.026, -0.025, f / 3.0)
		var len: float = [0.08, 0.09, 0.085, 0.068][f]
		var tip := Vector3((1.072 + len) * side, F.ARM_Y - 0.02, z)
		var dir := Vector3(0.55 * side, -0.83, 0.0).normalized()
		_claw(b, [tip - dir * 0.004, tip + dir * 0.004 + Vector3(0.002 * side, 0, 0), tip + dir * 0.01 - Vector3(0.002 * side, 0, 0)], 0.0036)
	var th := Vector3(1.062 * side, F.ARM_Y - 0.02, z0 + 0.06)
	var td := Vector3(0.45 * side, -0.55, 0.7).normalized()
	_claw(b, [th - td * 0.004, th + td * 0.004, th + td * 0.009 + Vector3(0, -0.002, 0)], 0.004)


# A fluffy ruff round her neck: three rows of plump locks of fur flaring out and down over her collarbones and
# shoulders, each row's between the one below's; it hides where her head's neck meets her body.
static func _neck_ruff(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	for row in 3:
		var y := 1.918 + 0.026 * row
		var n := 28 - 3 * row
		for j in n:
			var a := TAU * (j + 0.5 * row) / n + rng.randf_range(-0.06, 0.06)
			var root := SH.neck_point(y, a, -0.004)
			var radial := Vector3(cos(a), 0.0, sin(a))
			var front := maxf(sin(a), 0.0)
			var dir := (radial * (0.78 + 0.08 * row) + Vector3(0, -0.6 + 0.12 * row, 0) + Vector3(0, 0, -0.1)).normalized()
			var nrm := (radial * 0.6 + Vector3(0, 0.8, 0)).normalized()
			var L := (0.085 - 0.018 * front) * (1.0 - 0.17 * row) * rng.randf_range(0.88, 1.08)
			var tw := rng.randf_range(-0.012, 0.012)
			var side := Vector3(-sin(a), 0.0, cos(a))
			SH.lock(b, [root, root + dir * L * 0.45 + nrm * 0.012 + side * tw, root + dir * L + nrm * 0.004 + side * tw * 2.0],
					nrm, 0.03 - 0.003 * row, 0.011, P_LOCK, 6, 6)


# The DJ-orange terry wristband round her right wrist (side -1), its edges rolled.
static func _wristband(b, side: float) -> void:
	var rings := []
	var n := 22
	for i in 9:
		var u := float(i) / 8.0
		var x := lerpf(0.9, 0.952, u)
		var d := 0.0035 + 0.0045 * pow(sin(PI * u), 0.45)
		var ring := []
		for j in n:
			ring.append(F.arm_point(side, x, TAU * j / n, d))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_BAND)
	b.tube(rings, false)


# ---------------- the lower body: legs, paws, the belt and the tutu ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FUR)
		F.leg_tube(b, side, F.LEG_TOP, F.LEG_BOT, 0.0, 20, true)
		b.group()
		F.foot(b, side, 0.007)
		_paw_claws(b, side)
		_ankle_tufts(b, side)
	b.use(_skirt_weights)
	_tier(b, 0.93, 0.62, 0.0)
	_tier(b, 1.02, 0.5, 0.012)
	_belt(b)
	_buckle(b)
	_cache["lower"] = SH.finish(b.commit())
	return _cache["lower"]


static func _paw_claws(b, side: float) -> void:
	var x := F.HIP_X * side
	for k in 4:
		var dx := (float(k) - 1.5) * 0.0145
		var root := Vector3(x + dx, 0.022, 0.172 - 0.012 * absf(float(k) - 1.5))
		_claw(b, [root, root + Vector3(dx * 0.1, -0.004, 0.011), root + Vector3(dx * 0.15, -0.015, 0.016)], 0.0042)


# Fluffy tufts round each ankle, falling over the top of the paw.
static func _ankle_tufts(b, side: float) -> void:
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var y := 0.165 + 0.012 * (k % 2)
		var root := F.leg_point(side, y, a, -0.003)
		var c := F.leg_center(side, y)
		var radial := (root - c)
		radial.y = 0.0
		radial = radial.normalized()
		var dir := (radial * 0.75 + Vector3(0, -0.66, 0) + Vector3(0, 0, 0.12)).normalized()
		var L := 0.05 + 0.01 * (k % 3)
		SH.lock(b, [root, root + dir * L * 0.45 + radial * 0.006, root + dir * L], radial, 0.03, 0.009, P_LOCK, 7, 7)


# The tutu (and what lies on it) rides her hips at the top, easing onto her thighs lower down (each side mostly its
# own thigh), so it goes with her legs in a run and a crouch.
static func _skirt_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.16, 0.96, p.y) * 0.92
	var s := 0.5 + 0.5 * clampf(p.x / 0.09, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


const SKIRT_TOP := BELT_Y - 0.008
const FLOUNCE := 16.0

# One tier of the tutu: a ring of tulle from the belt flaring out to a wavy hem (front a little shorter), an outer and
# an inner face (COLOR.r 1 the upper tier, COLOR.g 1 the inner face; UV.y down it). Held clear of her hips and seat.
static func _tier(b, hem: float, flare: float, lift: float) -> void:
	var n := 72
	var rows := 10
	var top := []
	var c := Vector3.ZERO
	for j in n:
		var p := F.torso_out(SKIRT_TOP, TAU * j / n, 0.012 + lift * 0.4, 1.0)
		top.append(p)
		c += p / n
	var outer := []
	var inner := []
	for i in rows + 1:
		var t := float(i) / rows
		var ro := []
		var ri := []
		for j in n:
			var a := TAU * j / n
			var front := maxf(sin(a), 0.0)
			var y := lerpf(SKIRT_TOP, hem + 0.025 * front, t)
			var rel: Vector3 = (top[j] as Vector3) - c
			rel.y = 0.0
			var dir := rel.normalized()
			var r := rel.length() * (1.0 + flare * pow(t, 0.8)) + lift * t
			if y > F.CROTCH_Y + 0.01:
				var hug := F.torso_out(y, a, 0.014 + lift, 1.0) - Vector3(c.x, y, c.z)
				hug.y = 0.0
				r = maxf(r, hug.length())
			# the thighs under it (with room)
			for side: float in [-1.0, 1.0]:
				if y < F.LEG_TOP and y > F.LEG_BOT:
					var lc := F.leg_center(side, y)
					var lr := F.leg_r(y) * 1.08 + 0.02
					var along := Vector3(lc.x - c.x, 0, lc.z - c.z).dot(dir)
					var perp := (Vector3(lc.x - c.x, 0, lc.z - c.z) - dir * along).length()
					if perp < lr:
						r = maxf(r, along + sqrt(lr * lr - perp * perp))
			r += 0.014 * pow(t, 1.4) * sin(FLOUNCE * a)
			var p := Vector3(c.x, y, c.z) + dir * r
			ro.append(p)
			ri.append(Vector3(c.x, y, c.z) + dir * (r - 0.0025))
		outer.append(ro)
		inner.append(ri)
	var up := 1.0 if lift > 0.0 else 0.0
	b.group()
	b.paint(Color(up, 0, 0, 1), P_TULLE)
	SH.grid_col(b, outer, [], func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), true)
	b.group()
	b.paint(Color(up, 1, 0, 1), P_TULLE)
	SH.grid_col(b, inner, [], func(p: Vector3) -> Vector3: return -Vector3(p.x - c.x, 0.0, p.z - c.z), true)


# A slim black satin belt over the tutu's top.
static func _belt(b) -> void:
	var rings := []
	var n := 56
	for i in 5:
		var u := float(i) / 4.0
		var y := BELT_Y + lerpf(-0.014, 0.014, u)
		var d := 0.02 + 0.004 * pow(sin(PI * u), 0.4)
		var ring := []
		for j in n:
			ring.append(F.torso_out(y, TAU * j / n, d, 1.0))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_SATIN)
	b.tube(rings, false)


# The buckle: a plum heart gem, domed, in a silver rim, on the belt's front.
static func _buckle(b) -> void:
	var c := F.torso_out(BELT_Y, PI * 0.5, 0.024, 1.0)
	var outline := []
	for k in 40:
		var t := TAU * k / 40.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		outline.append(Vector2(x, y + 2.5) * 0.0011)
	var rows := []
	for e in [[1.0, 0.0], [1.0, 0.004], [0.8, 0.0065], [0.5, 0.0082], [0.15, 0.009]]:
		var row := []
		for q: Vector2 in outline:
			row.append(c + Vector3(q.x * float(e[0]), q.y * float(e[0]), float(e[1])))
		rows.append(row)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GEM)
	SH.grid_col(b, rows, [], func(p: Vector3) -> Vector3: return p - (c - Vector3(0, 0, 0.02)), true)
	var rim := []
	for q: Vector2 in outline:
		rim.append(c + Vector3(q.x * 1.07, q.y * 1.07, 0.0035))
	rim.append(rim[0])
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	b.round_tube(rim, Vector3(0, 0, 1), 6, func(_t: float) -> float: return 0.0022, false)


# ---------------- the tail (its own bones: Sway) ----------------

# Out from the small of her back above the belt, back and up behind her, rising past her shoulders and curling over
# backward at the top, the tip turned down: a huge plume. Skinned to four bones in a chain (Sway).
const TAIL_REL := [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.03, -0.1), Vector3(0.0, 0.11, -0.22), Vector3(0.0, 0.26, -0.34),
		Vector3(0.01, 0.44, -0.4), Vector3(0.02, 0.62, -0.42), Vector3(0.025, 0.76, -0.47), Vector3(0.03, 0.84, -0.56),
		Vector3(0.03, 0.83, -0.66), Vector3(0.025, 0.76, -0.71)]
const TAIL_SPLIT := [0.18, 0.42, 0.68]
const TAIL_R := [[0.0, 0.036], [0.08, 0.05], [0.2, 0.082], [0.4, 0.112], [0.6, 0.124], [0.78, 0.112], [0.9, 0.08],
		[0.97, 0.04], [1.0, 0.006]]
const TAIL_Y := 1.25


static func tail_root() -> Vector3:
	return F.torso_out(TAIL_Y, -PI * 0.5, -0.01, 1.0)


static func _tail_path() -> Array:
	if not _cache.has("tail_path"):
		var r0 := tail_root()
		var pts := []
		for q: Vector3 in TAIL_REL:
			pts.append(r0 + q)
		_cache["tail_path"] = K.spline(pts, 40)
	return _cache["tail_path"]


static func _tail_at(t: float) -> Vector3:
	var path := _tail_path()
	var f := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(f), path.size() - 2)
	return (path[i] as Vector3).lerp(path[i + 1], f - i)


static func tail_pivots() -> Array:
	return [_tail_at(0.0), _tail_at(TAIL_SPLIT[0]), _tail_at(TAIL_SPLIT[1]), _tail_at(TAIL_SPLIT[2])]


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


# The way out from her (the tail's back and top: the white side).
static func _away(c: Vector3, tg: Vector3) -> Vector3:
	var a := c - Vector3(0.0, 0.9, 0.3)
	return (a - tg * a.dot(tg)).normalized()


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var sides := 30
	var rings := []
	var cols := []
	var ts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 41017
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var r := K.curve(TAIL_R, t)
		var tg: Vector3 = fr[i][2]
		var away := _away(path[i], tg)
		var ring := []
		var jit := rng.randf_range(-0.04, 0.04)
		for j in sides:
			var a := TAU * j / sides
			# plumes: soft ridges of fur spiralling a little along it, their crests standing out (a ragged outline)
			var x := float(j) / sides * 7.0 + t * 4.0
			var tooth := 1.0 - absf(fposmod(x, 1.0) * 2.0 - 1.0)
			var lobe := (0.26 * tooth * tooth - 0.08 + jit) * smoothstep(0.05, 0.25, t) * (1.0 - smoothstep(0.92, 1.0, t))
			var rr := r * (1.0 + lobe)
			var dir: Vector3 = (fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)
			ring.append((path[i] as Vector3) + dir * rr)
		rings.append(ring)
		ts.append(t)
		# (each ring's colour: the fur's direction; how white is per vertex below)
		cols.append(Color(tg.x * 0.5 + 0.5, tg.y * 0.5 + 0.5, tg.z * 0.5 + 0.5, 0.0))
	var base: int = b.v.size()
	b.group()
	b.use(func(_p: Vector3) -> Dictionary: return {})
	_tube_col(b, rings, cols, P_TAIL)
	for i in cnt:
		var t: float = ts[i]
		var tg: Vector3 = fr[i][2]
		var away := _away(path[i], tg)
		for j in sides:
			var dir: Vector3 = ((rings[i][j] as Vector3) - (path[i] as Vector3)).normalized()
			var sv := tg.cross(away).normalized()
			var white := smoothstep(0.15, 0.4, dir.dot(away)) * smoothstep(0.02, 0.1, t)
			# (two white bands up its back, carrying on her back's two stripes, a black line between them, the tip frosted)
			white *= 1.0 - (1.0 - smoothstep(0.16, 0.3, absf(dir.dot(sv)))) * (1.0 - smoothstep(0.7, 0.86, t))
			white = maxf(white, smoothstep(0.84, 0.96, t))
			var cc: Color = b.col[base + i * sides + j]
			cc.a = white
			b.col[base + i * sides + j] = cc
	var wv := []
	for i in cnt:
		wv.append(_tail_weights(ts[i]))
	for i in cnt:
		b.use(_const_w(wv[i]))
		var ri: int = b.cur_rule
		for j in sides:
			b.wfn[base + i * sides + j] = ri
	# the tip: a fringe of white locks spraying out of its end
	for k in 9:
		var t := 0.9 + 0.012 * (k % 3)
		var i := int(t * (cnt - 1))
		var a := TAU * k / 9.0
		var tg: Vector3 = fr[i][2]
		var out: Vector3 = ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)).normalized()
		var root: Vector3 = (path[i] as Vector3) + out * K.curve(TAIL_R, t) * 0.5
		var dir := (tg * 0.8 + out * 0.6).normalized()
		var L := 0.07 + 0.02 * (k % 2)
		b.use(_const_w(_tail_weights(t)))
		SH.lock(b, [root, root + dir * L * 0.5 + out * 0.01, root + dir * L + out * 0.012], out, 0.04, 0.012, P_LOCK, 7, 7)
	_bow(b)
	_cache["tail"] = SH.finish(b.commit())
	return _cache["tail"]


# The DJ-orange satin bow tied round the root of her tail: a band round it, a knot on its top, two loops and two tails.
const BOW_T := 0.1

static func _bow(b) -> void:
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var i := int(BOW_T * (cnt - 1))
	var c: Vector3 = path[i]
	var tg: Vector3 = fr[i][2]
	var away := _away(c, tg)
	var side := tg.cross(away).normalized()
	var r := K.curve(TAIL_R, BOW_T) * 1.18 + 0.006
	b.use(_const_w(_tail_weights(BOW_T)))
	b.group()
	b.paint(Color(1, 0, 0, 1), P_BAND)
	# the band: a short tube of satin round the tail, rounded at its edges
	var band := []
	for k in 5:
		var u := float(k) / 4.0
		var cc := c + tg * lerpf(-0.009, 0.009, u)
		var rr := r + 0.0018 * pow(sin(PI * u), 0.5)
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			ring.append(cc + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * rr)
		band.append(ring)
	b.tube(band, false)
	var knot := c + away * (r + 0.006)
	b.blob(knot, 6, 10, func(d: Vector3) -> Vector3:
		return side * d.dot(side) * 0.009 + tg * d.dot(tg) * 0.01 + away * d.dot(away) * 0.007)
	for s: float in [-1.0, 1.0]:
		var sd := side * s
		# a loop standing up off the knot (its plane across the tail, the ribbon's width along it)
		var loop := [knot, knot + sd * 0.026 + away * 0.026, knot + sd * 0.052 + away * 0.022, knot + sd * 0.056 + away * 0.002,
				knot + sd * 0.03 - away * 0.004, knot]
		_ribbon(b, K.spline(loop, 4), tg, 0.017, true)
		var tail_end := [knot, knot + sd * 0.016 - tg * 0.035 + away * 0.002, knot + sd * 0.03 - tg * 0.07 - away * 0.004]
		_ribbon(b, K.spline(tail_end, 4), away, 0.014, false)


# A flat ribbon along the points, `w` wide: its face up `up` (or, wide_up, its width along `up`).
static func _ribbon(b, pts: Array, up: Vector3, w: float, wide_up: bool) -> void:
	b.sweep(pts, up, 6, func(_i: int, j: int) -> Vector2:
		var q: Vector2 = [Vector2(-0.5, 0.0), Vector2(-0.35, 0.5), Vector2(0.35, 0.5), Vector2(0.5, 0.0), Vector2(0.35, -0.5), Vector2(-0.35, -0.5)][j]
		if wide_up:
			return Vector2(q.y * 0.0024, q.x * w)
		return Vector2(q.x * w, q.y * 0.0024), false)


# ---------------- the stink haze ----------------

# Faint green wisps drifting up off the upper half of her tail: ribbons up their own axis, turned in the vertex shader
# to face the camera about it (UV2.x how far across, signed; UV.y root to top; COLOR.rgb the axis, COLOR.a a seed).
static func _haze_mesh() -> ArrayMesh:
	if _cache.has("haze"):
		return _cache["haze"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var spots := [[0.48, 2.6, 0.32, 0.1], [0.58, 0.6, 0.36, 0.12], [0.66, 3.9, 0.3, 0.11], [0.74, 1.7, 0.42, 0.14],
			[0.82, 5.0, 0.36, 0.12], [0.9, 2.9, 0.44, 0.15], [0.97, 0.3, 0.34, 0.12]]
	var seed := 0.07
	for e in spots:
		var t: float = e[0]
		var i := int(t * (cnt - 1))
		var a: float = e[1]
		var out: Vector3 = ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)).normalized()
		var root: Vector3 = (path[i] as Vector3) + out * K.curve(TAIL_R, t) * 0.4
		var axis := (Vector3.UP + out * 0.35 + Vector3(0, 0, -0.25)).normalized()
		var L: float = e[2]
		var W: float = e[3]
		b.use(_const_w(_tail_weights(t)))
		b.paint(Color(axis.x * 0.5 + 0.5, axis.y * 0.5 + 0.5, axis.z * 0.5 + 0.5, seed), 0.0)
		var base: int = b.v.size()
		var n := 7
		for k in n:
			var v := float(k) / (n - 1)
			var p := root + axis * L * v
			var w := W * (0.45 + 0.75 * v)
			b.add(p, Vector2(0.0, v), Vector2(-w * 0.5, L))
			b.add(p, Vector2(1.0, v), Vector2(w * 0.5, L))
		for k in n - 1:
			var q := base + k * 2
			b.idx.append_array([q, q + 1, q + 3, q, q + 3, q + 2])
		seed += 0.13
	_cache["haze"] = b.commit()
	return _cache["haze"]


static func haze_material() -> ShaderMaterial:
	return K.material("skunk_haze", HAZE_SHADER, {"green_col": Color("#9ad84a"), "pale_col": Color("#e2f5a8")})


const HAZE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
uniform vec3 green_col;
uniform vec3 pale_col;
uniform float strength = 0.45;
varying vec2 uvv;
varying float seed;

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

void vertex() {
	uvv = UV;
	seed = COLOR.a * 61.0;
	vec3 axis = normalize(COLOR.rgb * 2.0 - 1.0);
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 across = cross(axis, cam - VERTEX);
	if (dot(across, across) < 1e-8) { across = vec3(1.0, 0.0, 0.0); }
	across = normalize(across);
	float v = UV.y;
	float w = sin(TIME * 0.9 + seed + v * 2.5) * 0.6 + sin(TIME * 1.7 + seed * 1.3 + v * 4.0) * 0.4;
	VERTEX += across * (UV2.x + w * 0.12 * UV2.y * v * v);
}

void fragment() {
	float v = uvv.y;
	float u = uvv.x * 2.0 - 1.0;
	float t = TIME * 0.45;
	// curling wisps rising: two octaves of noise scrolling up, bent sideways by a third
	float bend = (n2(vec2(v * 2.0 + seed, t * 0.7)) - 0.5) * 0.8;
	float a = n2(vec2((u + bend) * 1.6 + seed, v * 3.0 - t * 1.6));
	float b = n2(vec2((u - bend) * 3.3 - seed * 0.7, v * 6.0 - t * 2.6));
	float d = 0.65 * a + 0.35 * b;
	float env = (1.0 - u * u) * smoothstep(0.0, 0.2, v) * (1.0 - smoothstep(0.55, 1.0, v));
	// puffs come and go
	float puff = 0.55 + 0.45 * sin(TIME * 0.6 + seed * 2.3);
	float al = smoothstep(0.42, 0.85, d * env + 0.25 * env) * strength * puff;
	if (al < 0.004) { discard; }
	vec3 c = mix(green_col, pale_col, smoothstep(0.5, 0.9, d));
	ALBEDO = pow(c, vec3(2.2));
	ALPHA = al;
}
"""


# What sways: the tail, on four helper bones in a chain off her hips (each at rest exactly on the hips, so without Sway
# the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a slow
# sway side to side that runs up the plume (each bone a beat behind the one below), a damped spring pushed by her
# motion (it streams back as she runs, swings on as she stops), held up off her back when she bends forward.
# (hellhound.gd's Sway, for a tail held up.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, side range (radians), pitch range (+ forward),
	#  stiffness, damping, sway amplitude, phase lag]
	const BONES := [
		["skunk.tail0", "hips", "kneeIK.l", Vector2(-0.3, 0.3), Vector2(-0.6, 0.25), 34.0, 5.0, 0.05, 0.0],
		["skunk.tail1", "skunk.tail0", "kneeIK.r", Vector2(-0.35, 0.35), Vector2(-0.4, 0.2), 26.0, 4.0, 0.07, 0.7],
		["skunk.tail2", "skunk.tail1", "elbowIK.l", Vector2(-0.4, 0.4), Vector2(-0.4, 0.25), 20.0, 3.2, 0.09, 1.4],
		["skunk.tail3", "skunk.tail2", "elbowIK.r", Vector2(-0.45, 0.45), Vector2(-0.45, 0.35), 16.0, 2.8, 0.11, 2.1],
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
			# (after the crouch and anything else that bends her: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			var piv: Array = load("res://scripts/tall/skunk_demon.gd").tail_pivots()
			for i in BONES.size():
				var e: Array = BONES[i]
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					_b.clear()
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
		# (the hips' pitch: bent forward the plume leans back, so it stays off her back and head)
		var bend := clampf(-(turn * Vector3.UP).z, -1.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			var sw := float(e[7]) * (1.0 - 0.4 * run) * (sin(_t * 1.5 + _ph - float(e[8])) + 0.35 * sin(_t * 0.61 + _ph * 1.7 - float(e[8])))
			var pitch := -(0.32 if i == 0 else 0.12) * run - (0.55 if i == 0 else 0.0) * maxf(bend, 0.0)
			pitch += 0.03 * sin(_t * 0.9 + _ph - float(e[8]))
			var push := Vector2(al.x * 0.01, -al.z * 0.008) * (1.0 + i * 0.4)
			var lo := Vector2((e[3] as Vector2).x, (e[4] as Vector2).x)
			var hi := Vector2((e[3] as Vector2).y, (e[4] as Vector2).y)
			var aim := (Vector2(sw, pitch) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[5]) * (aim - th) - float(e[6]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var b := Basis(Vector3.BACK, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - b * piv)
			sk.set_bone_pose_rotation(bi, b.get_rotation_quaternion())
		_known = true


# ---------------- her crown: small ivory horns ----------------

# Any demon can wear them: built for her head and fitted to whatever head the hull describes (scaled to its width,
# set on its top), as the Hellhound's are.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SkunkDivaHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = SH.horn_mesh()
	mi.material_override = SH.material()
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


# ---------------- wings: small, glossy black ----------------

const WING_ROOT := Vector3(0.085, 1.7, -0.13)
const WING_SCALE := 0.56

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
	var skin := K.material("skunk_wing", WING_SHADER, {
		"skin_col": Color("#1a1420"), "edge_col": Color("#08060a"), "vein_col": Color("#2c1838"),
		"white_col": Color("#e6e4de"), "through_col": Color("#9a4cff")})
	var bone := StandardMaterial3D.new()
	bone.vertex_color_use_as_albedo = true
	bone.vertex_color_is_srgb = true
	bone.albedo_color = Color(0.3, 0.28, 0.34)
	bone.roughness = 0.35
	bone.metallic_specular = 0.6
	_cache["wing_mats"] = [skin, bone]
	return _cache["wing_mats"]


# demon_wings.gd's membrane (UV.x along the fingers, 0 at the wrist; UV.y panel + across; COLOR.r how far from a
# bone): glossy black-violet skin, fine veins, a white band along the trailing edge (her stripe), a violet glow where
# light comes through.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec3 skin_col; uniform vec3 edge_col; uniform vec3 vein_col; uniform vec3 white_col; uniform vec3 through_col;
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
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.06 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.02, 0.15, pv.x) * smoothstep(0.0, 0.12, thin);
	float mott = n2(vec2(pv.x * 18.0, across * 14.0 + panel * 7.0));
	vec3 c = skin_col * (0.8 + 0.3 * mott);
	c = mix(c, edge_col, (1.0 - smoothstep(0.0, 0.35, thin)) * 0.7);
	c = mix(c, vein_col, vein * 0.6);
	// the white band near the trailing edge, a little ragged like fur
	float wb = smoothstep(0.8, 0.84, pv.x + 0.02 * n2(vec2(across * 20.0 + panel * 5.0, 2.0))) * (1.0 - smoothstep(0.9, 0.93, pv.x));
	c = mix(c, white_col, wb * smoothstep(0.0, 0.15, thin));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.3 + 0.15 * mott;
	SPECULAR = 0.6;
	BACKLIGHT = pow(through_col, vec3(2.2)) * thin * (1.0 - vein * 0.8) * (1.0 - wb) * 0.45;
}
"""
