# The Ferret Witch (demon; Dec 13, Ted: "she deserves a naughty witch too - maybe if a ferret skin worked on an existing
# demon body, some sort of ferret-weasel-looking demon"). An ORIGINAL anthropomorphic ferret witch, cheeky and a bit of a
# pest (she'd steal your socks and your spellbook), never scary.
#   - on the shared women's body (Characters.TALL_FIGURE "woman"): tall_figure.gd, F: its torso, arms, hands, legs and
#     feet, so every joint bends as theirs do and her pieces mix with the other women's;
#   - a mended witch's dress painted on the figure: a plum wool bodice laced up the front with mustard laces through brass
#     eyelets, a scoop neckline (her cream ferret bib in it) trimmed in mustard, a patch on her side; sleeves to the
#     elbow ending in ragged bell cuffs; sable fur on her forearms, little dark claws;
#   - a fluffy ruff of fur round her neck (cream at the front, sable behind);
#   - a two-tier skirt to the knee, both hems cut in ragged points: patched plum wool over a moss-green petticoat; a
#     worn leather belt with a brass buckle; a little iron cauldron charm hanging at her left hip, its green brew
#     bubbling (gently: the glow stays well under the bloom threshold, slower than 1 Hz);
#   - purple and black striped stockings, pointed black boots with curled toes and a mustard strap;
#   - a long fluffy ferret's tail darkening to its tip, a mustard bow round its root, out from under the belt's back
#     and swinging on the shared demon-tail chain (demon_tail.gd's Sway bones: no bones of her own);
#   - small bat wings, patched and stitched like her dress;
#   - her head and crown (a patched witch's hat with little horns through it): ferret_witch_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of her but her wings.
# Started from skunk_demon.gd (its tools); nothing is shared at run time but demon_tail.gd's bones.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const FH = preload("res://scripts/tall/ferret_witch_head.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")

const NAME := "FerretWitch"
const LABEL := "Ferret Witch"
const ROLE := "demon"
const CROWN := "horns_witch_hat"
const CROWN_LABEL := "Witch's hat"
const PALETTE := FH.PALETTE

const P_FUR := FH.P_FUR
const P_CLAW := FH.P_CLAW
const P_SKIRT := FH.P_SKIRT
const P_LEG := FH.P_LEG
const P_LOCK := FH.P_LOCK
const P_METAL := FH.P_METAL
const P_TAIL := FH.P_TAIL
const P_LEATHER := FH.P_LEATHER
const P_RIBBON := FH.P_RIBBON
const P_IRON := FH.P_IRON
const P_BREW := FH.P_BREW
const P_SLEEVE := FH.P_SLEEVE

const BELT_Y := 1.18

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	var m := FH.material(skin_hex)
	match slot:
		"head":
			FH.add(sk, m)
		"upper":
			K.put(sk, "FerretWitch_Body", _upper_mesh(), m)
		"lower":
			K.put(sk, "FerretWitch_Legs", _lower_mesh(), m)
			K.put(sk, "FerretWitch_Tail", _remapped(_tail_mesh(), sk, tail), m)
			K.hang(sk, "hips", "FerretWitch_Cauldron", _cauldron_mesh(), m)
			if tail and sk.get_node_or_null("DemonTailSway") == null:
				var s := DT.Sway.new()
				s.name = "DemonTailSway"
				s.pivots = tail_pivots()
				s.swish = 0.85
				s.stiff = 1.0
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return FH.hull()


static func worn_hull() -> PackedVector3Array:
	return FH.worn_hull()


# ---------------- small tools ----------------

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


# A soft triangle wave 0..1 (0 between points, 1 at a point).
static func _tooth(x: float) -> float:
	var t := 1.0 - absf(fposmod(x, 1.0) * 2.0 - 1.0)
	return t * t * (3.0 - 2.0 * t)


# ---------------- the upper body: torso, arms, hands, the ruff, the bell cuffs ----------------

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
	var m0: ArrayMesh = F.true_normals(b, b.commit(), true)
	# (the rest goes in a second bag: true_normals reads the first one's record)
	var b2 := K.Bag.new()
	b2.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_hand_claws(b2, side)
		_bell_cuff(b2, side)
	_neck_ruff(b2)
	var out := _join([m0, b2.commit()])
	_cache["upper"] = FH.finish(out)
	return _cache["upper"]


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


# A ragged bell cuff ending each sleeve below the elbow: a short flare out from the arm, its hem cut in points (outer and
# inner faces; COLOR.g 1 the inner).
const CUFF_X0 := 0.585
const CUFF_X1 := 0.69

static func _bell_cuff(b, side: float) -> void:
	var n := 36
	var rows_n := 7
	var outer := []
	var inner := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5501 + int(side)
	var jit := []
	for j in n:
		jit.append(rng.randf_range(-0.25, 0.25))
	for i in rows_n + 1:
		var u := float(i) / rows_n
		var ro := []
		var ri := []
		for j in n:
			var phi := TAU * j / n
			var pts := _tooth(float(j) / n * 7.0 + 0.3 + float(jit[j]) * 0.3)
			var x1 := CUFF_X1 + 0.034 * pts
			var x := lerpf(CUFF_X0, x1, u)
			var d := 0.004 + 0.05 * pow(u, 1.4)
			var p := F.arm_point(side, x, phi, d)
			var c := F.arm_center(side, x)
			var rad := (p - c)
			rad.x = 0.0
			ro.append(p)
			ri.append(p - rad.normalized() * 0.0022)
		outer.append(ro)
		inner.append(ri)
	var out_fn := func(p: Vector3) -> Vector3:
		var c := F.arm_center(side, absf(p.x))
		var r := p - c
		r.x = 0.0
		return r
	b.group()
	b.paint(Color(1, 0, 0, 1), P_SLEEVE)
	FH.grid_col(b, outer, [], out_fn, true)
	b.group()
	b.paint(Color(1, 1, 0, 1), P_SLEEVE)
	FH.grid_col(b, inner, [], func(p: Vector3) -> Vector3: return -out_fn.call(p), true)


# A fluffy ruff round her neck: rows of plump locks of fur flaring out and down over her collarbones and
# shoulders, each row's between the one below's; it hides where her head's neck meets her body. (Dec 14: smaller, it read
# a bit big: the locks RUFF_K as long, a little narrower and flatter, flaring out less; it still covers the join)
const RUFF_K := 0.72

static func _neck_ruff(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6627
	for row in 2:
		var y := 1.922 + 0.03 * row
		var n := 24 - 4 * row
		for j in n:
			var a := TAU * (j + 0.5 * row) / n + rng.randf_range(-0.06, 0.06)
			var root := FH.neck_point(y, a, -0.004)
			var radial := Vector3(cos(a), 0.0, sin(a))
			var front := maxf(sin(a), 0.0)
			var dir := (radial * (0.7 + 0.08 * row) + Vector3(0, -0.66 + 0.12 * row, 0) + Vector3(0, 0, -0.1)).normalized()
			var nrm := (radial * 0.6 + Vector3(0, 0.8, 0)).normalized()
			var L := (0.08 - 0.018 * front) * (1.0 - 0.17 * row) * rng.randf_range(0.88, 1.08) * RUFF_K
			var tw := rng.randf_range(-0.012, 0.012) * RUFF_K
			var sd := Vector3(-sin(a), 0.0, cos(a))
			FH.lock(b, [root, root + dir * L * 0.45 + nrm * 0.009 + sd * tw, root + dir * L + nrm * 0.003 + sd * tw * 2.0],
					nrm, (0.034 - 0.003 * row) * 0.84, 0.0105, P_LOCK, 5, 6)


# ---------------- the lower body: legs, boots, the skirt, the belt ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_LEG)
		F.leg_tube(b, side, F.LEG_TOP, F.LEG_BOT, 0.0, 20, true)
		b.group()
		b.paint(Color(0, 0, 1, 1), P_LEG)
		F.foot(b, side, 0.007)
		_boot_cuff(b, side)
		_toe_curl(b, side)
	b.use(_skirt_weights)
	_tier(b, 0.66, 0.6, 0.0, 15.0, 0.06, 3101)
	_tier(b, 0.79, 0.5, 0.013, 9.0, 0.075, 3177)
	_belt(b)
	_buckle(b)
	_cache["lower"] = FH.finish(b.commit())
	return _cache["lower"]


# The boot's turned-down top: a soft roll round the ankle (COLOR.b 1: drawn as the boot).
static func _boot_cuff(b, side: float) -> void:
	var rings := []
	for i in 6:
		var u := float(i) / 5.0
		var y := lerpf(0.236, 0.196, u)
		var d := 0.004 + 0.006 * pow(sin(PI * u), 0.5)
		var ring := []
		for j in 20:
			ring.append(F.leg_point(side, y, TAU * j / 20.0, d))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 1, 1), P_LEG)
	b.tube(rings, false)


# The boot's toe running on past her foot into a point that curls up and back: a witch's boot.
static func _toe_curl(b, side: float) -> void:
	var x := F.HIP_X * side
	var pts := [Vector3(x, 0.028, 0.168), Vector3(x, 0.03, 0.205), Vector3(x, 0.042, 0.238), Vector3(x, 0.066, 0.252),
			Vector3(x, 0.084, 0.24), Vector3(x, 0.086, 0.224)]
	var path := K.spline(pts, 14)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 1, 1), P_LEG)
	b.sweep(path, Vector3.UP, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 10.0
		var w := lerpf(0.026, 0.002, pow(t, 0.75))
		var hh := lerpf(0.02, 0.002, pow(t, 0.75))
		return Vector2(cos(a) * w, sin(a) * hh), true)


# The skirt (and what lies on it) rides her hips at the top, easing onto her thighs lower down (each side mostly its
# own thigh), so it goes with her legs in a run and a crouch.
static func _skirt_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.16, 0.96, p.y) * 0.92
	var s := 0.5 + 0.5 * clampf(p.x / 0.09, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


const SKIRT_TOP := BELT_Y - 0.008

# One tier of the skirt: wool from the belt flaring out to a hem cut in ragged points (front a little shorter), an
# outer and an inner face (COLOR.r 1 the outer tier, COLOR.g 1 the inner face; UV.y down it). Held clear of her hips,
# seat and thighs.
static func _tier(b, hem: float, flare: float, lift: float, teeth: float, depth: float, seed: int) -> void:
	var n := 64
	var rows := 10
	var top := []
	var c := Vector3.ZERO
	for j in n:
		var p := F.torso_out(SKIRT_TOP, TAU * j / n, 0.012 + lift * 0.4, 1.0)
		top.append(p)
		c += p / n
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var hems := []
	var ph := rng.randf()
	for j in n:
		var a := TAU * j / n
		var front := maxf(sin(a), 0.0)
		var tt := _tooth(float(j) / n * teeth + ph)
		hems.append(hem + 0.03 * front - depth * tt * rng.randf_range(0.7, 1.15) + 0.006 * sin(a * 3.0 + ph * 6.0))
	var outer := []
	var inner := []
	for i in rows + 1:
		var t := float(i) / rows
		var ro := []
		var ri := []
		for j in n:
			var a := TAU * j / n
			var y := lerpf(SKIRT_TOP, float(hems[j]), t)
			var rel: Vector3 = (top[j] as Vector3) - c
			rel.y = 0.0
			var dir := rel.normalized()
			var tf := clampf((SKIRT_TOP - y) / (SKIRT_TOP - hem), 0.0, 1.2)
			var r := rel.length() * (1.0 + flare * pow(tf, 0.8)) + lift * tf
			if y > F.CROTCH_Y + 0.01:
				var hug := F.torso_out(y, a, 0.014 + lift, 1.0) - Vector3(c.x, y, c.z)
				hug.y = 0.0
				r = maxf(r, hug.length())
			for side: float in [-1.0, 1.0]:
				if y < F.LEG_TOP and y > F.LEG_BOT:
					var lc := F.leg_center(side, y)
					var lr := F.leg_r(y) * 1.08 + 0.02
					var along := Vector3(lc.x - c.x, 0, lc.z - c.z).dot(dir)
					var perp := (Vector3(lc.x - c.x, 0, lc.z - c.z) - dir * along).length()
					if perp < lr:
						r = maxf(r, along + sqrt(lr * lr - perp * perp))
			# soft folds
			r += 0.012 * pow(tf, 1.3) * sin(11.0 * a + 1.3 * sin(3.0 * a))
			ro.append(Vector3(c.x, y, c.z) + dir * r)
			ri.append(Vector3(c.x, y, c.z) + dir * (r - 0.0025))
		outer.append(ro)
		inner.append(ri)
	var up := 1.0 if lift > 0.0 else 0.0
	b.group()
	b.paint(Color(up, 0, 0, 1), P_SKIRT)
	FH.grid_col(b, outer, [], func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), true)
	b.group()
	b.paint(Color(up, 1, 0, 1), P_SKIRT)
	FH.grid_col(b, inner, [], func(p: Vector3) -> Vector3: return -Vector3(p.x - c.x, 0.0, p.z - c.z), true)


# A worn leather belt over the skirt's top.
static func _belt(b) -> void:
	var rings := []
	var n := 56
	for i in 5:
		var u := float(i) / 4.0
		var y := BELT_Y + lerpf(-0.017, 0.017, u)
		var d := 0.021 + 0.004 * pow(sin(PI * u), 0.4)
		var ring := []
		for j in n:
			ring.append(F.torso_out(y, TAU * j / n, d, 1.0))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_LEATHER)
	b.tube(rings, false)


# A brass buckle on the belt's front: a rounded square frame and its prong.
static func _buckle(b) -> void:
	var c := F.torso_out(BELT_Y, PI * 0.5, 0.028, 1.0)
	var loop := []
	for k in 29:
		var a := TAU * k / 28.0
		var q := Vector2(cos(a), sin(a))
		q = q.sign() * Vector2(pow(absf(q.x), 0.4), pow(absf(q.y), 0.4))
		loop.append(c + Vector3(q.x * 0.03, q.y * 0.024, 0.0))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	b.round_tube(loop, Vector3(0, 0, 1), 6, func(_t: float) -> float: return 0.0035, false)
	b.group()
	b.round_tube([c + Vector3(-0.026, 0, 0.002), c + Vector3(0.012, 0, 0.004)], Vector3.UP, 6, func(_t: float) -> float: return 0.0022)


# ---------------- the cauldron charm (rigid, on her hips) ----------------

const CAUL_A := 0.42        # round her from her left toward her front
const CAUL_R := 0.055

static func _cauldron_mesh() -> ArrayMesh:
	if _cache.has("cauldron"):
		return _cache["cauldron"]
	var b := K.Bag.new()
	b.use(["hips"])
	var top_pt := F.torso_out(BELT_Y - 0.012, CAUL_A, 0.024, 1.0)
	var c := F.torso_out(1.03, CAUL_A, 0.14, 1.0)
	c.y = 1.03
	var R := CAUL_R
	var segs := 22
	# the pot: a round-bellied bowl up to an in-turned rim (outside), then the inside down to the brew
	var prof := []
	for i in 10:
		var th := lerpf(0.12, PI * 0.66, float(i) / 9.0)
		prof.append(Vector2(R * sin(th), -R * 0.85 * cos(th)))
	var rim_y: float = (prof[prof.size() - 1] as Vector2).y
	var rim_r: float = (prof[prof.size() - 1] as Vector2).x
	var rows := []
	for q: Vector2 in prof:
		var row := []
		for j in segs:
			var a := TAU * j / segs
			row.append(c + Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
		rows.append(row)
	var bot := []
	for j in segs:
		bot.append(c + Vector3(0, -R * 0.85, 0))
	rows.insert(0, bot)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_IRON)
	FH.grid_col(b, rows, [], func(p: Vector3) -> Vector3: return p - c, true)
	# the rim: a rolled lip
	var lip := []
	for k in 7:
		var a2 := TAU * k / 6.0
		var row := []
		for j in segs:
			var a := TAU * j / segs
			var rr := rim_r + 0.0045 * cos(a2)
			row.append(c + Vector3(cos(a) * rr, rim_y + 0.0045 * sin(a2), sin(a) * rr))
		lip.append(row)
	b.group()
	b.paint(Color(0, 1, 0, 1), P_IRON)
	FH.grid_col(b, lip, [], func(p: Vector3) -> Vector3:
		var rad := Vector3(p.x - c.x, 0, p.z - c.z).normalized() * rim_r
		return p - (c + rad + Vector3(0, rim_y, 0)), true)
	# the inside, down to the brew, lit green from it
	var brew_y := rim_y - 0.007
	var inside := []
	for k in 2:
		var row := []
		var yy := lerpf(rim_y, brew_y - 0.002, float(k))
		for j in segs:
			var a := TAU * j / segs
			row.append(c + Vector3(cos(a) * (rim_r - 0.004), yy, sin(a) * (rim_r - 0.004)))
		inside.append(row)
	b.group()
	b.paint(Color(0, 1, 0, 1), P_IRON)
	FH.grid_col(b, inside, [], func(p: Vector3) -> Vector3: return -Vector3(p.x - c.x, 0, p.z - c.z), true)
	# the brew, and three bubbles on it
	var disc := []
	for k in 3:
		var row := []
		var rr := (rim_r - 0.0035) * float(k) / 2.0
		for j in segs:
			var a := TAU * j / segs
			row.append(c + Vector3(cos(a) * rr, brew_y + 0.002 * (1.0 - float(k) / 2.0), sin(a) * rr))
		disc.append(row)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_BREW)
	FH.grid_col(b, disc, [], func(_p: Vector3) -> Vector3: return Vector3.UP, true)
	for e in [[0.012, 0.3, 0.0055], [-0.01, 2.2, 0.0042], [0.004, 4.1, 0.0035]]:
		var bc := c + Vector3(cos(float(e[1])) * float(e[0]) * 1.6, brew_y + 0.001, sin(float(e[1])) * float(e[0]) * 1.6)
		var br: float = e[2]
		b.group()
		b.paint(Color(1, 0, 0, 1), P_BREW)
		FH.blob_fixed(b, bc, 5, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * br, maxf(d.y, -0.2) * br * 0.8, d.z * br))
	# three stubby feet
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var fc := c + Vector3(cos(a) * R * 0.55, -R * 0.8, sin(a) * R * 0.55)
		b.group()
		b.paint(Color(0, 0, 0, 1), P_IRON)
		FH.blob_fixed(b, fc, 5, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0075, d.y * 0.011, d.z * 0.0075))
	# the bail handle over it, and a cord up to the belt
	var out_dir := Vector3(cos(CAUL_A), 0, sin(CAUL_A)).normalized()
	var across := Vector3.UP.cross(out_dir).normalized()
	var arc := []
	for k in 13:
		var a := lerpf(0.0, PI, k / 12.0)
		arc.append(c + across * cos(a) * (rim_r + 0.004) + Vector3(0, rim_y + sin(a) * R * 0.75, 0))
	b.group()
	b.paint(Color(0, 0, 0, 1), P_IRON)
	b.round_tube(arc, out_dir, 6, func(_t: float) -> float: return 0.0024)
	var hp: Vector3 = arc[6]
	b.group()
	b.paint(Color(0, 0, 0, 1), P_LEATHER)
	b.round_tube(K.spline([hp, hp.lerp(top_pt, 0.5) + out_dir * 0.006, top_pt], 6), out_dir, 6, func(_t: float) -> float: return 0.0026)
	_cache["cauldron"] = FH.finish(b.commit_rigid())
	return _cache["cauldron"]


# ---------------- the tail (the shared demon-tail chain: demon_tail.gd's Sway bones) ----------------

# Out from the small of her back under the belt, back and down behind her in a long curve, the tip lifting up and out
# behind her knees: a ferret's long, fluffy tail. Skinned to the four bones of DT.Sway in a chain.
const TAIL_REL := [Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.01, -0.12), Vector3(0.01, -0.07, -0.26), Vector3(0.03, -0.17, -0.38),
		Vector3(0.05, -0.29, -0.47), Vector3(0.07, -0.38, -0.56), Vector3(0.085, -0.42, -0.66), Vector3(0.095, -0.4, -0.75),
		Vector3(0.1, -0.33, -0.81)]
const TAIL_SPLIT := [0.2, 0.43, 0.67]
const TAIL_R := [[0.0, 0.036], [0.08, 0.056], [0.25, 0.076], [0.5, 0.084], [0.75, 0.076], [0.9, 0.054], [0.97, 0.028], [1.0, 0.005]]
const TAIL_Y := 1.16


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
			w[DT.Sway.BONES[i][2]] = ws[i]
	return w


# A mesh with DT.Sway's stand-in bones swapped for its helper bones (or for the hips), keeping CUSTOM1 (the fur's rest
# normals; demon_tail.gd's own remap drops it).
static func _remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
	var key := "fw_sway" if have else "fw_plain"
	if mesh.has_meta(key):
		return mesh.get_meta(key)
	var swap := {}
	for e in DT.Sway.BONES:
		swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
	var arr := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	for i in bones.size():
		if swap.has(bones[i]):
			bones[i] = swap[bones[i]]
	arr[Mesh.ARRAY_BONES] = bones
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	mesh.set_meta(key, out)
	return out


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var sides := 26
	var rings := []
	var cols := []
	var ts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7313
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var r := K.curve(TAIL_R, t)
		var tg: Vector3 = fr[i][2]
		var ring := []
		var jit := rng.randf_range(-0.04, 0.04)
		for j in sides:
			var a := TAU * j / sides
			# soft tufts spiralling a little along it, their crests standing out (a fluffy outline)
			var x := float(j) / sides * 8.0 + t * 5.0
			var tooth := 1.0 - absf(fposmod(x, 1.0) * 2.0 - 1.0)
			var lobe := (0.3 * tooth * tooth - 0.09 + jit) * smoothstep(0.04, 0.2, t) * (1.0 - smoothstep(0.93, 1.0, t))
			var dir: Vector3 = (fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)
			ring.append((path[i] as Vector3) + dir * r * (1.0 + lobe))
		rings.append(ring)
		ts.append(t)
		# (each ring's colour: the fur's direction; how dark: toward the tip)
		cols.append(Color(tg.x * 0.5 + 0.5, tg.y * 0.5 + 0.5, tg.z * 0.5 + 0.5, smoothstep(0.45, 0.95, t)))
	var base: int = b.v.size()
	b.group()
	b.use(func(_p: Vector3) -> Dictionary: return {})
	_tube_col(b, rings, cols, P_TAIL)
	var wv := []
	for i in cnt:
		wv.append(_tail_weights(ts[i]))
	for i in cnt:
		b.use(_const_w(wv[i]))
		var ri: int = b.cur_rule
		for j in sides:
			b.wfn[base + i * sides + j] = ri
	# the tip: a fringe of dark locks out of its end
	for k in 8:
		var t := 0.92 + 0.012 * (k % 3)
		var i := int(t * (cnt - 1))
		var a := TAU * k / 8.0
		var tg: Vector3 = fr[i][2]
		var out: Vector3 = ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)).normalized()
		var root: Vector3 = (path[i] as Vector3) + out * K.curve(TAIL_R, t) * 0.5
		var dir := (tg * 0.85 + out * 0.5).normalized()
		var L := 0.06 + 0.015 * (k % 2)
		b.use(_const_w(_tail_weights(t)))
		FH.lock(b, [root, root + dir * L * 0.5 + out * 0.008, root + dir * L + out * 0.01], out, 0.032, 0.01, P_LOCK, 6, 6)
	_bow(b)
	_cache["tail"] = FH.finish(b.commit())
	return _cache["tail"]


# The mustard satin bow tied round the root of her tail: a band round it, a knot on its top, two loops and two tails.
const BOW_T := 0.11

static func _bow(b) -> void:
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var i := int(BOW_T * (cnt - 1))
	var c: Vector3 = path[i]
	var tg: Vector3 = fr[i][2]
	var away := (Vector3.UP - tg * Vector3.UP.dot(tg)).normalized()   # (its top: the knot sits up on it)
	var side := tg.cross(away).normalized()
	var r := K.curve(TAIL_R, BOW_T) * 1.12 + 0.006
	b.use(_const_w(_tail_weights(BOW_T)))
	b.group()
	b.paint(Color(1, 0, 0, 1), P_RIBBON)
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


# ---------------- her crown: the witch's hat with horns through it ----------------

# Any demon can wear it: built for her head (FH.hat_mesh, model space at rest) and fitted to whatever head the hull
# describes (scaled to its width, seated on its top), as the Skunk Diva's horns are.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "WitchHat"
	var mi := MeshInstance3D.new()
	mi.name = "Hat"
	mi.mesh = FH.hat_mesh()
	mi.material_override = FH.material()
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
	var k := clampf(hs / hs0, 0.6, 2.0) if hs0 > 0.0 and hs > 0.0 else 1.0
	var off := Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), off) * K.space("head")
	n.add_child(mi)
	return n


# ---------------- wings: small bat wings, patched like her dress ----------------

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
	var skin := K.material("ferret_wing", WING_SHADER, {
		"skin_col": Color("#4a2266"), "edge_col": Color("#140c1a"), "vein_col": Color("#24152e"),
		"patch_a": Color("#c9972e"), "patch_b": Color("#5e7a34"), "stitch_col": Color("#eedc9a"), "through_col": Color("#b04cff")})
	var bone := StandardMaterial3D.new()
	bone.vertex_color_use_as_albedo = true
	bone.vertex_color_is_srgb = true
	bone.albedo_color = Color(0.36, 0.28, 0.3)
	bone.roughness = 0.5
	bone.metallic_specular = 0.5
	_cache["wing_mats"] = [skin, bone]
	return _cache["wing_mats"]


# demon_wings.gd's membrane (UV.x along the fingers, 0 at the wrist; UV.y panel + across; COLOR.r how far from a
# bone): dusky plum skin, fine veins, two patches sewn on with big cross stitches, a violet glow where light comes
# through.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec3 skin_col; uniform vec3 edge_col; uniform vec3 vein_col; uniform vec3 patch_a; uniform vec3 patch_b;
uniform vec3 stitch_col; uniform vec3 through_col;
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
	// two patches: one on the second panel, one on the third, a little crooked, stitched round
	float pm = 0.0;
	vec3 pc = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		float pn = k == 0 ? 1.0 : 2.0;
		vec2 cen = k == 0 ? vec2(0.45, 0.5) : vec2(0.68, 0.42);
		vec2 hs = k == 0 ? vec2(0.1, 0.18) : vec2(0.08, 0.15);
		vec2 d = vec2(pv.x, across) - cen;
		float rot = k == 0 ? 0.15 : -0.2;
		d = mat2(vec2(cos(rot), sin(rot)), vec2(-sin(rot), cos(rot))) * d;
		vec2 a = abs(d) - hs;
		float inside = (1.0 - smoothstep(-0.004, 0.0, max(a.x, a.y))) * step(abs(panel - pn), 0.5);
		if (inside > 0.0) {
			vec3 col = k == 0 ? patch_a : patch_b;
			float chk = mod(step(0.5, fract(d.x * 40.0)) + step(0.5, fract(d.y * 22.0)), 2.0);
			col *= 0.85 + 0.1 * chk + 0.1 * n2(d * 90.0);
			float edge = -max(a.x / hs.x, a.y / hs.y);
			float run = abs(a.x / hs.x) < abs(a.y / hs.y) ? d.x * 3.0 : d.y;
			float st = (1.0 - smoothstep(0.03, 0.07, abs(edge - 0.1))) * step(0.4, fract(run * 30.0));
			col = mix(col, stitch_col, st);
			pc = col;
			pm = inside;
		}
	}
	c = mix(c, pc, pm * smoothstep(0.0, 0.15, thin));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.55 + 0.15 * mott + 0.2 * pm;
	SPECULAR = 0.3;
	BACKLIGHT = pow(through_col, vec3(2.2)) * thin * (1.0 - vein * 0.8) * (1.0 - pm) * 0.4;
}
"""
