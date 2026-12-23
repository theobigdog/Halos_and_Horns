# The Lantern Ghost (demon; Dec 9, Ted: "Add all of them", from his picture tools/previews/concepts/dec9/ghost.png: a
# hooded spectre with glowing eyes, chains, a lantern, wisps). An ORIGINAL design in our tall, stylized style, kept
# clearly apart from the Air Elemental (elemental_air.gd: an opaque dark-violet smoke wraith, muscled, ram's horns, smoke
# wound round whole legs and clawed feet): this one is cold cyan-white and SEE-THROUGH, all of its face is darkness, it
# is draped in worn cloth and iron, and from the knees down it is not there at all.
#   - a build of its own (mixable since Dec 17: Characters.TALL_FIGURE "man", so its head, upper and lower go with any man's; tried on the plain men's body), shaped on the tall men's
#     figure (tall_figure_m.gd, M: every joint bends as theirs do): ghost flesh you see through (lantern_ghost_head.gd's
#     SPECTRAL paint: a cold glow with mist drifting up in it, its edges bright, its ribs and breastbone glowing through
#     its chest), long bony fingers drawn to points;
#   - the hood and the face in its dark: lantern_ghost_head.gd;
#   - a ragged cowl over its shoulders, a band of glowing signs round it, its frayed edges glowing where the ghost seeps
#     through the tears (the same on every hem);
#   - a tattered shroud hanging from its hips in ten strips, each riding its own thigh (so a stride never pushes through
#     them), slit up the middle front and back; under them its legs thin away into mist from the knees down, and wisps
#     trail and curl off its shins;
#   - broken shackles on both wrists, a few links of chain still hanging off each (along the back of the hand: in its
#     idle the chain dangles past its fingers), and a chain slung round its hips, its broken end hanging at its right;
#   - a small iron lantern at its left hip, hung off the chain belt (it swings by gravity in the shader, HANG), a
#     ghost-flame flickering behind its glass and a little cold light from it;
#   - wisps of ghost-fire streaming back off its forearms;
#   - wings: demon_wings.gd's wing, its membrane torn ectoplasm (see-through, holes torn in it, its trailing edge
#     blowing away into wisps), the bones glowing ghost-white (tagged for wing_motion.gd by being demon_wings' mesh);
#   - it glides: its legs keep a little over half of the animation's swing (gown_modifier.gd), like something that
#     floats more than it walks; the run still reads.
# Model space at rest (tall_kit.gd), skinned by the Bag; one shader (the head file's) for all of it but its wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const LGH = preload("res://scripts/tall/lantern_ghost_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "LanternGhost"
const LABEL := "Lantern Ghost"
const ROLE := "demon"
const CROWN := "ghost_flames"
const CROWN_LABEL := "Ghost-flame horns"
const PALETTE := LGH.PALETTE

const P_FLESH := LGH.P_FLESH
const P_CLOTH := LGH.P_CLOTH
const P_IRON := LGH.P_IRON
const P_GLASS := LGH.P_GLASS
const P_WISP := LGH.P_WISP

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

# Sara, Dec 13: "All demons should have tails." A ghost's tail: a wisp of the same see-through ghost flesh seeping out through the cloak at the small of its
# back and streaming away behind it, blowing apart into mist toward its end (its spectral material's wisp).
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.18, -0.2), Vector3(0, 1.14, -0.32), Vector3(0.02, 1.04, -0.45), Vector3(0.06, 0.9, -0.56), Vector3(0.12, 0.78, -0.66), Vector3(0.2, 0.7, -0.74), Vector3(0.28, 0.68, -0.8), Vector3(0.34, 0.7, -0.84)],
	"r": [[0.0, 0.045], [0.5, 0.035], [1.0, 0.015]],
	"sides": 8,
	"n": 36,
	"part": LGH.P_WISP,
	"glow": 0.37,
	"tip": [""],
}


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := LGH.material(skin_hex)
	var sp := LGH.spectral(skin_hex)
	match slot:
		"head":
			var hm := m
			if role in MOUTH_ROLES:
				# (its own copy: the grin opens with its own mouth alone)
				hm = LGH.own(m)
				MouthRig.mouth_material(sk, hm)
			LGH.add(sk, hm)
		"upper":
			K.put(sk, "Ghost_Body", _upper_mesh(), sp)
			K.put(sk, "Ghost_ArmWisps", _arm_wisps_mesh(), sp)
			K.put(sk, "Ghost_Cowl", _cowl_mesh(), m)
			K.put(sk, "Ghost_Cloak", _cloak_mesh(), LGH.rag(skin_hex))
			K.put(sk, "Ghost_Shackles", _shackles_mesh(), m)
		"lower":
			DT.put(sk, "Ghost_Tail", DEMON_TAIL.merged({"mat": sp}), tail)
			K.put(sk, "Ghost_Legs", _legs_mesh(), sp)
			K.put(sk, "Ghost_LegWisps", _leg_wisps_mesh(), sp)
			K.put(sk, "Ghost_Shroud", _shroud_mesh(), LGH.rag(skin_hex))
			K.put(sk, "Ghost_Belt", _belt_mesh(), m)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.56, "upperleg.r": 0.56, "lowerleg.l": 0.6, "lowerleg.r": 0.6})
			gown.set("crouched", {"upperleg.l": 0.25, "upperleg.r": 0.25, "lowerleg.l": 0.35, "lowerleg.r": 0.35})
			sk.add_child(gown)
			var lf := _lamp_frame()
			var att := K.hang(sk, "hips", "Ghost_Lantern", _lantern_mesh(), LGH.hang_material(skin_hex, lf[0], lf[1], 0.9))
			var mi := att.get_child(0) as MeshInstance3D
			# (it swings in the shader, so its shadow would stay put: none)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var l := OmniLight3D.new()
			l.name = "LanternLight"
			l.light_color = Color(0.55, 0.92, 1.0)
			l.light_energy = 0.12
			l.omni_range = 0.4
			l.light_specular = 0.0
			l.light_volumetric_fog_energy = 0.0
			l.shadow_enabled = false
			l.position = lf[2]
			mi.add_child(l)


static func hull() -> PackedVector3Array:
	return LGH.hull()


static func worn_hull() -> PackedVector3Array:
	return LGH.worn_hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return LGH.crown(hull_pts, LGH.spectral())


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A torus (a chain link, a ring): centre c, its axis n, radius R across, tube r; stretched `long` along `along`.
static func _link(b, c: Vector3, n: Vector3, along: Vector3, R: float, r: float, long := 1.0, segs := 8, sides := 4, open := 0.0) -> void:
	var u := along.normalized()
	var w := n.normalized().cross(u).normalized()
	var nn := u.cross(w).normalized()
	var rings := []
	var cnt := segs if open <= 0.0 else segs + 1
	for i in cnt:
		var a := TAU * float(i) / segs if open <= 0.0 else lerpf(open * 0.5, TAU - open * 0.5, float(i) / segs)
		var ctr := c + u * cos(a) * R * long + w * sin(a) * R
		var tng := (-u * sin(a) * long + w * cos(a)).normalized()
		var out := (u * cos(a) * long + w * sin(a)).normalized()
		var ring := []
		for j in sides:
			var t := TAU * (float(j) + 0.5) / sides
			ring.append(ctr + out * cos(t) * r + nn * sin(t) * r)
		rings.append(ring)
		var _unused := tng
	if open <= 0.0:
		rings.append(rings[0])
	b.group()
	b.tube(rings, open > 0.0)


# A chain along the points: links every `step`, turned flat and edge-on by turns.
static func _chain(b, pts: Array, step: float, R: float, r: float, up: Vector3, broken_end := false) -> void:
	var path := K.spline(pts, 60)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = acc[acc.size() - 1]
	var nlinks := maxi(int(total / step), 1)
	var k := 0
	for li in nlinks:
		var want := (float(li) + 0.5) * total / nlinks
		while k < path.size() - 2 and float(acc[k + 1]) < want:
			k += 1
		var f := (want - float(acc[k])) / maxf(float(acc[k + 1]) - float(acc[k]), 1e-6)
		var p: Vector3 = (path[k] as Vector3).lerp(path[k + 1], f)
		var tg: Vector3 = ((path[k + 1] as Vector3) - (path[k] as Vector3)).normalized()
		var side := up.cross(tg).normalized()
		var flat := up - tg * up.dot(tg)
		var n := flat.normalized() if li % 2 == 0 else side
		var open := 1.1 if broken_end and li == nlinks - 1 else 0.0
		b.paint(Color(0.6 + 0.35 * K.hash1(li * 3.7), 0, 0, 1), P_IRON)
		_link(b, p, n, tg, R, r, 1.45, 8, 4, open)


# ---------------- the upper body: torso, arms, hands (ghost flesh) ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FLESH)
	M.torso(b, 44, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FLESH)
		M.arm(b, side, -1.0, 20)
		_hand(b, side)
	_cache["upper"] = M.true_normals(b, b.commit())
	return _cache["upper"]


# A long, bony hand: a narrow palm, four long fingers knuckled and drawn out to points, the thumb forward.
static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.003
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.968, 1.072, t)
		var hw := lerpf(0.033, 0.037, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.024, 0.0145, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(Vector3(x * side, y0 + sin(a) * hh - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.07 * side, y0 - 0.003, z0), 5, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.011, 0.0135, 0.035))
	for f in 4:
		var z := z0 + lerpf(0.026, -0.026, f / 3.0)
		var len: float = [0.13, 0.145, 0.137, 0.112][f]
		var x0 := 1.066
		var spreadz := (z - z0) * 1.3
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.36) * side, y0 - 0.004, z0 + spreadz * 1.1),
				Vector3((x0 + len * 0.7) * side, y0 - 0.014, z0 + spreadz * 1.25), Vector3((x0 + len) * side, y0 - 0.034, z0 + spreadz * 1.35)]
		_finger(b, pts, 0.0078)
	_finger(b, [Vector3(0.99 * side, y0 - 0.006, z0 + 0.028), Vector3(1.03 * side, y0 - 0.014, z0 + 0.053),
			Vector3(1.075 * side, y0 - 0.026, z0 + 0.066)], 0.0095)


# A finger along the points: knuckled, drawn out to a point.
static func _finger(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 12)
	b.group()
	b.round_tube(path, Vector3.UP, 7, func(t: float) -> float:
		return r * (1.0 - 0.55 * pow(t, 1.4)) * (1.0 + 0.2 * g(t - 0.33, 0.06) + 0.15 * g(t - 0.66, 0.05)) * (1.0 - smoothstep(0.82, 1.0, t) * 0.85) + 0.0004)


# ---------------- wisps of ghost-fire off its forearms ----------------

static func _arm_wisps_mesh() -> ArrayMesh:
	if _cache.has("arm_wisps"):
		return _cache["arm_wisps"]
	var b := K.Bag.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 61207
	for side: float in [-1.0, 1.0]:
		var bones := ["lowerarm.l", "wrist.l"] if side > 0.0 else ["lowerarm.r", "wrist.r"]
		b.use(bones)
		for k in 3:
			var x := 0.7 + 0.085 * k + rng.randf_range(-0.02, 0.02)
			var phi := PI * 1.5 + rng.randf_range(-0.45, 0.35)
			var root := M.arm_point(side, x, phi, -0.006)
			var out := (root - M.arm_center(side, x)).normalized()
			var len := rng.randf_range(0.11, 0.16) * (1.0 - 0.15 * k)
			var pts := [root, root + out * 0.012 + Vector3(0.012 * side, 0.006, -0.012),
					root + out * 0.02 + Vector3(0.03 * side, 0.02, -len * 0.45), root + Vector3(0.05 * side, 0.045, -len * 0.8),
					root + Vector3(0.06 * side, 0.075, -len)]
			LGH.ribbon_free(b, pts, Vector3(0, 0, 1), 18, func(t: float) -> float: return 0.017 * (1.0 - 0.75 * t) * (0.6 + 0.4 * sin(PI * minf(t * 2.0, 1.0))) + 0.002,
					func(t: float) -> float: return 0.0035 * (1.0 - 0.6 * t) + 0.0008, func(t: float) -> float: return 1.2 * t * side,
					rng.randf())
	var m := b.commit()
	_cache["arm_wisps"] = m
	return m


# ---------------- the cowl: ragged, over its shoulders, round the hood's foot ----------------

const COWL_COLS := 112
const COWL_TATTERS := 14

# Its hem's line (before the tatters) round from its front (th 0) toward its left: [height, distance out from the
# middle].
static func _cowl_hem(th: float) -> Vector2:
	var side := pow(absf(sin(th)), 1.6)
	var front := maxf(cos(th), 0.0)
	var y := lerpf(lerpf(1.73, 1.69, front), 1.893, side)
	var body := _body_r(y, th) + 0.03 + 0.01 * front
	return Vector2(y, lerpf(body, 0.338, side))


# How far out from the middle (x 0, z -0.005) the torso is at height y, round th.
static func _body_r(y: float, th: float) -> float:
	var p := M.torso_point(clampf(y, M.CROTCH_Y, M.TOP_Y), PI * 0.5 - th, 0.0)
	return Vector2(p.x, p.z + 0.005).length()


static func _cowl_mesh() -> ArrayMesh:
	if _cache.has("cowl"):
		return _cache["cowl"]
	var b := K.Bag.new()
	b.use(M.rule())
	var rng := RandomNumberGenerator.new()
	rng.seed = 20481
	var tat := []
	for k in COWL_TATTERS:
		tat.append(rng.randf_range(0.022, 0.06))
	var rows := 18
	var grid := []
	var uv2s := []
	var cols_g := []
	for c in COWL_COLS:
		var th := TAU * float(c) / COWL_COLS
		var dth := Vector2(sin(th), cos(th))
		var k := int(c / (COWL_COLS / COWL_TATTERS))
		var f := fmod(float(c), float(COWL_COLS / COWL_TATTERS)) / float(COWL_COLS / COWL_TATTERS)
		var tri := 1.0 - absf(2.0 * f - 1.0)
		var side := pow(absf(sin(th)), 1.6)
		var drop := float(tat[k]) * pow(tri, 1.3) * lerpf(1.0, 0.45, side)
		var hem := _cowl_hem(th)
		var front := maxf(cos(th), 0.0)
		# no collar: its top is tucked just under the edge of the hood's bell and runs straight on from it (hood and
		# cowl one garment), the bell's own slope carried on out over the shoulders to the hem
		var hp: Array = []
		for e: float in [-0.53, -0.6]:
			var dd := Vector3(dth.x * sqrt(1.0 - e * e), e, dth.y * sqrt(1.0 - e * e))
			hp.append(LGH.HC + LGH._outer(dd, false))
		var h0: Vector3 = hp[1]
		var hdir := Vector3(h0.x - LGH.HC.x, 0.0, h0.z - LGH.HC.z).normalized()
		var P0 := h0 + hdir * 0.004 + Vector3(0.0, 0.006, 0.0)
		var T := (h0 - (hp[0] as Vector3)).normalized()
		var P3 := Vector3(dth.x * hem.y, hem.x - drop, dth.y * hem.y - 0.005)
		var span := P0.distance_to(P3)
		var C1 := P0 + T * span * 0.35
		var C2 := Vector3(P3.x, lerpf(P3.y, P0.y, 0.4 + 0.15 * (1.0 - side)), P3.z)
		# (past its baseline the tatter carries on down the same slope)
		var ring := []
		var urow := []
		var crow := []
		var pts := []
		for i in rows + 1:
			var u := float(i) / rows
			var a1 := P0.lerp(C1, u)
			var a2 := C1.lerp(C2, u)
			var a3 := C2.lerp(P3, u)
			var q3 := a1.lerp(a2, u).lerp(a2.lerp(a3, u), u)
			# never inside the body (the chest and back under it), with a little room
			var qr := Vector2(q3.x, q3.z + 0.005)
			var need := _body_r(q3.y, th) + 0.016
			if i > 0 and qr.length() < need:
				qr = Vector2(dth.x, dth.y) * need
				q3 = Vector3(qr.x, q3.y, qr.y - 0.005)
			pts.append(q3)
		# distances along it: from its very end (the tatter's tip) and from the hem's line
		var acc := [0.0]
		for i in range(1, pts.size()):
			acc.append(float(acc[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
		var total: float = acc[acc.size() - 1]
		var base_len := total - drop * 1.05
		for i in pts.size():
			ring.append(pts[i])
			urow.append(Vector2(th * 0.3, total - float(acc[i])))
			crow.append(base_len - float(acc[i]))
		grid.append(ring)
		uv2s.append(urow)
		cols_g.append(crow)
	# rows of the grid are the columns round; join them round (the last column to the first)
	b.group()
	var base: int = b.v.size()
	for c in COWL_COLS:
		for i in rows + 1:
			b.paint(Color(0, 0, 1, 1), P_CLOTH)
			b.add(grid[c][i], Vector2((uv2s[c][i] as Vector2).x, float(cols_g[c][i])), uv2s[c][i])
	for c in COWL_COLS:
		var c2 := (c + 1) % COWL_COLS
		for i in rows:
			var a := base + c * (rows + 1) + i
			var bb := base + c2 * (rows + 1) + i
			var cc := base + c2 * (rows + 1) + i + 1
			var dd := base + c * (rows + 1) + i + 1
			var th := TAU * (float(c) + 0.5) / COWL_COLS
			var o := Vector3(sin(th), 0.6, cos(th))
			b.tri(a, bb, cc, o)
			b.tri(a, cc, dd, o)
	var m := b.commit()
	_cache["cowl"] = m
	return m


# ---------------- the cloak: tattered, hung from behind its shoulders down its back, open in front ----------------

const CLOAK_W := 0.97        # its half spread round its back (radians either side of straight behind)
const CLOAK_RAGS := 8
const CLOAK_FADE := 0.5      # how far up from each rag's end it thins away into the glow (metres)

# Its top edge at u (-1 .. 1 across its back): tucked up under the cowl's hem all the way across (Dec 11, Ted: "close
# the hole in his cape, and just make the wings pop through, ethereally": it used to dip low between the wings' roots).
# The wings now come out THROUGH the cloth, which glows where they pass (lantern_ghost_head.gd, RAG: WING_HOLE).
static func _cloak_top(u: float) -> float:
	return 1.705 + 0.09 * u * u


# A point of the cloak at height y round th: off the back, then hanging free (never caving in at the small of the back),
# widening a little as it falls.
static func _cloak_pt(y: float, th: float, top_y: float) -> Vector3:
	var top_r := _body_r(top_y, th) + 0.045
	var r := _body_r(clampf(y, 1.1, M.TOP_Y), th) + 0.035
	r = maxf(r, top_r * (1.0 + 0.3 * maxf(top_y - y, 0.0)))
	var wob := 0.012 * sin(th * 9.0 + 0.8) * smoothstep(top_y, top_y - 0.5, y)
	r += wob
	return Vector3(sin(th) * r, y, cos(th) * r - 0.005)


# The trunk at the top, the rag's own side's thigh further down (as the shroud's strips).
static func _cloak_weights(p: Vector3, side: float) -> Dictionary:
	var t := smoothstep(1.1, 0.72, p.y) * 0.85
	var chest := smoothstep(1.5, 1.64, p.y)
	var hips := smoothstep(1.33, 1.2, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	var w := {}
	if t > 0.0:
		w["upperleg.l" if side > 0.0 else "upperleg.r"] = t
	for kv in [["chest", chest], ["spine", spine], ["hips", hips]]:
		var v: float = float(kv[1]) * (1.0 - t)
		if v > 0.0:
			w[kv[0]] = v
	return w


static func _cloak_mesh() -> ArrayMesh:
	if _cache.has("cloak"):
		return _cache["cloak"]
	var b := K.Bag.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 51137
	var cols := 7
	var rows := 26
	for k in CLOAK_RAGS:
		var u0 := -1.0 + 2.0 * k / CLOAK_RAGS
		var u1 := -1.0 + 2.0 * (k + 1) / CLOAK_RAGS
		var thc := PI + (u0 + u1) * 0.5 * CLOAK_W
		var side := 1.0 if sin(thc) > 0.0 else -1.0
		b.use(func(p: Vector3) -> Dictionary: return _cloak_weights(p, side))
		# rags of different lengths: below the knees, a few shorter; the longest fade out into the leg wisps
		var hem0 := rng.randf_range(0.34, 0.62) if rng.randf() < 0.75 else rng.randf_range(0.66, 0.8)
		var pl := [rng.randf_range(0.04, 0.13), rng.randf_range(0.03, 0.1)]
		var pc := [rng.randf_range(0.2, 0.35), rng.randf_range(0.65, 0.8)]
		var grid := []
		var uv2s := []
		for c in cols:
			var f := float(c) / (cols - 1)
			var tri := maxf(1.0 - absf(f - float(pc[0])) / 0.3, 0.0) * float(pl[0]) + maxf(1.0 - absf(f - float(pc[1])) / 0.28, 0.0) * float(pl[1])
			var hem := hem0 - tri
			var pts := []
			for i in rows + 1:
				var s := float(i) / rows
				# (a slit between rags, opening as they fall)
				var gap := 0.004 + 0.035 * s * s
				var u := lerpf(u0 + gap, u1 - gap, f)
				if k == 0 and c == 0:
					u = u0
				if k == CLOAK_RAGS - 1 and c == cols - 1:
					u = u1
				var top := _cloak_top(u)
				var y := lerpf(top, hem, s)
				pts.append(_cloak_pt(y, PI + u * CLOAK_W, top))
			var accs := [0.0]
			for i in range(1, pts.size()):
				accs.append(float(accs[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
			var total: float = accs[accs.size() - 1]
			var urow := []
			for i in pts.size():
				urow.append(Vector2(k * 0.31 + f * 0.09, total - float(accs[i])))
			grid.append(pts)
			uv2s.append(urow)
		b.group()
		b.paint(Color(0, CLOAK_FADE, 0, 1), P_CLOTH)
		var sb: int = b.v.size()
		for c in cols:
			for i in rows + 1:
				b.add(grid[c][i], Vector2(float(c) / (cols - 1), float(i) / rows), uv2s[c][i])
		var o := Vector3(sin(thc), 0.0, cos(thc))
		for c in cols - 1:
			for i in rows:
				var a := sb + c * (rows + 1) + i
				var bb := sb + (c + 1) * (rows + 1) + i
				var cc := sb + (c + 1) * (rows + 1) + i + 1
				var dd := sb + c * (rows + 1) + i + 1
				b.tri(a, bb, cc, o)
				b.tri(a, cc, dd, o)
	var m := b.commit()
	_cache["cloak"] = m
	return m


# ---------------- shackles: a broken iron cuff on each wrist, a few links still hanging off it ----------------

static func _shackles_mesh() -> ArrayMesh:
	if _cache.has("shackles"):
		return _cache["shackles"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		var sfx := ".l" if side > 0.0 else ".r"
		b.use(["lowerarm" + sfx, "wrist" + sfx])
		var x0 := 0.905
		var x1 := 0.958
		var rings := []
		var n := 18
		var xs := [x0, x0 + 0.004, x0 + 0.01, x1 - 0.01, x1 - 0.004, x1]
		var ds := [0.004, 0.011, 0.013, 0.013, 0.011, 0.004]
		for i in xs.size():
			var ring := []
			for j in n:
				var phi := TAU * j / n
				ring.append(M.arm_point(side, xs[i], phi, float(ds[i]) + 0.003))
			rings.append(ring)
		# the inner face, back the other way (a thick band)
		for i in range(xs.size() - 1, -1, -1):
			var ring := []
			for j in n:
				var phi := TAU * j / n
				ring.append(M.arm_point(side, xs[i], phi, 0.002))
			rings.append(ring)
		rings.append(rings[0])
		b.group()
		b.paint(Color(1.0, 0, 0, 1), P_IRON)
		b.tube(rings, false)
		# rivets round its middle
		for j in 6:
			var phi := TAU * (j + 0.25) / 6.0
			var rp := M.arm_point(side, (x0 + x1) * 0.5, phi, 0.016)
			b.group()
			b.paint(Color(1.0, 0, 0, 1), P_IRON)
			b.blob(rp, 3, 6, func(d: Vector3) -> Vector3: return d * 0.0042)
		# a ring under it at the back, and the chain from it along the back of the hand, its last link broken open
		var eye := M.arm_point(side, x1 - 0.012, PI * 1.25, 0.02)
		b.use(["wrist" + sfx, "hand" + sfx])
		b.paint(Color(1.0, 0, 0, 1), P_IRON)
		_link(b, eye, Vector3(side, 0, 0), Vector3(0, -0.6, -1.0), 0.0085, 0.0026, 1.0, 8, 4)
		var z0 := K.curve(M.ARM_ZS, 1.0)
		var pts := [eye + Vector3(0.01 * side, -0.006, -0.008), Vector3(1.0 * side, M.ARM_Y - 0.03, z0 - 0.052),
				Vector3(1.07 * side, M.ARM_Y - 0.042, z0 - 0.058), Vector3(1.14 * side, M.ARM_Y - 0.05, z0 - 0.05),
				Vector3(1.19 * side, M.ARM_Y - 0.052, z0 - 0.04)]
		_chain(b, pts, 0.027, 0.0105, 0.0029, Vector3(0, 0, 1), true)
	var m := b.commit()
	_cache["shackles"] = m
	return m


# ---------------- the lower body: legs thinning to mist (ghost flesh) ----------------

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FLESH)
		M.leg_tube(b, side, M.LEG_TOP, 0.24, 0.0, 18, true)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# Wisps off its shins: one winding down round the fading shin and curling away behind, one trailing back off the calf.
static func _leg_wisps_mesh() -> ArrayMesh:
	if _cache.has("leg_wisps"):
		return _cache["leg_wisps"]
	var b := K.Bag.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 44123
	for side: float in [-1.0, 1.0]:
		var sfx := ".l" if side > 0.0 else ".r"
		b.use(["lowerleg" + sfx, "foot" + sfx])
		# round the shin and away
		var pts := []
		var a0 := rng.randf_range(0.3, 0.8)
		for i in 7:
			var t := float(i) / 6.0
			var y := lerpf(0.56, 0.2, t)
			var a := a0 + 3.4 * t
			pts.append(M.leg_point(side, y, a, 0.004 + 0.05 * t * t) + Vector3(0, 0, -0.06 * t * t))
		pts.append((pts[6] as Vector3) + Vector3(0.02 * side, 0.02, -0.07))
		pts.append((pts[6] as Vector3) + Vector3(0.025 * side, 0.07, -0.11))
		LGH.ribbon_free(b, pts, Vector3(0, 0, 1), 30, func(t: float) -> float: return 0.026 * (1.0 - 0.7 * t) * (0.55 + 0.45 * sin(PI * minf(t * 1.6, 1.0))) + 0.002,
				func(t: float) -> float: return 0.004 * (1.0 - 0.6 * t) + 0.001, func(t: float) -> float: return 0.6 * t, rng.randf())
		# off the calf, back and down, curling up at its end
		var c0 := M.leg_point(side, 0.5, PI + 0.4 * side * 0.0 + 0.5, -0.004)
		var p2 := [c0, c0 + Vector3(0.005 * side, -0.04, -0.04), c0 + Vector3(0.01 * side, -0.12, -0.1), c0 + Vector3(0.015 * side, -0.2, -0.15),
				c0 + Vector3(0.02 * side, -0.22, -0.22), c0 + Vector3(0.02 * side, -0.17, -0.27)]
		LGH.ribbon_free(b, p2, Vector3(1, 0, 0), 26, func(t: float) -> float: return 0.03 * (1.0 - 0.75 * t) + 0.002,
				func(t: float) -> float: return 0.0045 * (1.0 - 0.6 * t) + 0.001, func(t: float) -> float: return -0.9 * t * side, rng.randf())
	var m := b.commit()
	_cache["leg_wisps"] = m
	return m


# ---------------- the shroud: a band round the hips, ten tattered strips hanging from it ----------------

const SHROUD_TOP := 1.3
const STRIP_TOP := 1.1
const STRIPS := 14
const STRIP_FADE := 0.34    # how far up from each strip's end it thins away into the glow (metres)

# The shroud's surface round th (from its front toward its left) at height y (its middle seam allowance `wob`).
static func _shroud_pt(y: float, th: float) -> Vector3:
	var y0 := maxf(y, STRIP_TOP)
	var p := M.torso_th(y0, th, 0.014, 1.0)
	if y >= STRIP_TOP:
		return p
	var t := smoothstep(STRIP_TOP, 0.45, y)
	var k := 1.0 + 0.34 * pow(t, 1.1)
	var folds := 1.0 + 0.035 * sin(th * 13.0 + 0.6) * t
	var c := Vector3(0.0, 0.0, -0.01)
	var q := Vector3(p.x * k * folds, y, c.z + (p.z - c.z) * k * folds)
	return q


static func _strip_weights(p: Vector3, side: float) -> Dictionary:
	var t := smoothstep(1.12, 0.8, p.y) * 0.92
	var w := {}
	var hips := smoothstep(1.33, 1.2, p.y)
	if t > 0.0:
		w["upperleg.l" if side > 0.0 else "upperleg.r"] = t
	w["hips"] = (1.0 - t) * maxf(hips, 0.001)
	if hips < 1.0:
		w["spine"] = (1.0 - t) * (1.0 - hips)
	return w


static func _shroud_mesh() -> ArrayMesh:
	if _cache.has("shroud"):
		return _cache["shroud"]
	var b := K.Bag.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	# the band: a closed ring from the waist to where the strips part (under the chain)
	b.use(M.skirt_rule())
	var band := []
	var n := 120
	var ys := [SHROUD_TOP, 1.25, 1.2, 1.15, STRIP_TOP]
	for y: float in ys:
		var ring := []
		for j in n:
			ring.append(_shroud_pt(y, TAU * j / n))
		band.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_CLOTH)
	var base: int = b.v.size()
	b.tube(band, false)
	for q in range(base, b.v.size()):
		b.uv2[q] = Vector2(0.0, -1.0)
	# the strips: each its own sheet, a little narrower than its share (a slit between, widening downward), its hem cut
	# into points; each rides its own side's thigh lower down
	var per := TAU / STRIPS
	var cols := 6
	var rows := 20
	for k in STRIPS:
		var thc := per * (k + 0.5)
		var side := 1.0 if sin(thc) > 0.0 else -1.0
		b.use(func(p: Vector3) -> Dictionary: return _strip_weights(p, side))
		# torn to all lengths: a few long ones fading out among the leg wisps, more short
		var hem0 := rng.randf_range(0.42, 0.62) if k % 3 == 1 else rng.randf_range(0.66, 0.9)
		var pts_len := [rng.randf_range(0.03, 0.11), rng.randf_range(0.02, 0.08)]
		var grid := []
		var uv2s := []
		for c in cols:
			var f := float(c) / (cols - 1)
			# the column's own hem: two points per strip (at a quarter and three quarters), notched between
			var tri := maxf(1.0 - absf(f - 0.27) / 0.27, 0.0) * float(pts_len[0]) + maxf(1.0 - absf(f - 0.75) / 0.25, 0.0) * float(pts_len[1])
			var hem := hem0 - tri
			var row := []
			var urow := []
			var pts := []
			for i in rows + 1:
				var s := float(i) / rows
				var y := lerpf(STRIP_TOP, hem, s)
				var gap := 0.01 + 0.13 * smoothstep(STRIP_TOP, hem0, y)
				var th := thc + (f - 0.5) * (per - gap)
				pts.append(_shroud_pt(y, th))
			var acc := 0.0
			var accs := [0.0]
			for i in range(1, pts.size()):
				acc += (pts[i] as Vector3).distance_to(pts[i - 1])
				accs.append(acc)
			for i in pts.size():
				row.append(pts[i])
				urow.append(Vector2(thc * 0.27 + f * 0.07, acc - float(accs[i])))
			grid.append(row)
			uv2s.append(urow)
		b.group()
		b.paint(Color(0, STRIP_FADE, 0, 1), P_CLOTH)
		var sb: int = b.v.size()
		for c in cols:
			for i in rows + 1:
				b.add(grid[c][i], Vector2(float(c) / (cols - 1), float(i) / rows), uv2s[c][i])
		for c in cols - 1:
			for i in rows:
				var a := sb + c * (rows + 1) + i
				var bb := sb + (c + 1) * (rows + 1) + i
				var cc := sb + (c + 1) * (rows + 1) + i + 1
				var dd := sb + c * (rows + 1) + i + 1
				var o := Vector3(sin(thc), 0.0, cos(thc))
				b.tri(a, bb, cc, o)
				b.tri(a, cc, dd, o)
	var m := b.commit()
	_cache["shroud"] = m
	return m


# ---------------- the chain slung round its hips, its broken end hanging at its right ----------------

static func _belt_y(th: float) -> float:
	return 1.212 + 0.052 * sin(th)


static func _belt_mesh() -> ArrayMesh:
	if _cache.has("belt"):
		return _cache["belt"]
	var b := K.Bag.new()
	b.use(M.skirt_rule())
	var pts := []
	var n := 48
	for j in n + 1:
		var th := TAU * j / n
		var y := _belt_y(th)
		pts.append(M.torso_th(y, th, 0.026, 1.0) + Vector3(0, 0, 0))
	_chain(b, pts, 0.028, 0.011, 0.0031, Vector3.UP)
	# the broken end, hanging off it at its right
	b.use(["hips"])
	var th := -1.72
	var top := M.torso_th(_belt_y(th), th, 0.03, 1.0)
	var od := Vector3(sin(th), 0.0, cos(th))
	var hang := [top, top + od * 0.012 + Vector3(0, -0.04, 0.0), top + od * 0.02 + Vector3(0, -0.09, 0.006), top + od * 0.022 + Vector3(0, -0.15, 0.012)]
	_chain(b, hang, 0.027, 0.0105, 0.003, Vector3(0, 0, 1), true)
	var m := b.commit()
	_cache["belt"] = m
	return m


# ---------------- the lantern at its left hip (rigid on the hips, HANG) ----------------

const LAMP_TH := 1.62          # round from its front toward its left
const LAMP_R := 0.036          # the lantern's body: its corners this far from its middle
const LAMP_H := 0.05           # its body's half height

# [pivot (a hook on the chain belt), outward, the lantern's middle]
static func _lamp_frame() -> Array:
	var od := Vector3(sin(LAMP_TH), 0.0, cos(LAMP_TH))
	var piv := M.torso_th(_belt_y(LAMP_TH) - 0.006, LAMP_TH, 0.042, 1.0)
	var yc := piv.y - 0.16
	var s := _shroud_pt(yc, LAMP_TH)
	return [piv, od, Vector3(s.x, yc, s.z) + od * (LAMP_R + 0.024)]


# A small hexagonal iron lantern: six glass panes between iron posts, a base, a pointed hood of a roof with a ring on
# top, a bail and a few links up to the hook on the chain belt; a ghost-flame behind the glass (the shader).
static func _lantern_mesh() -> ArrayMesh:
	if _cache.has("lantern"):
		return _cache["lantern"]
	var f := _lamp_frame()
	var piv: Vector3 = f[0]
	var od: Vector3 = f[1]
	var c: Vector3 = f[2]
	var tg := Vector3.UP.cross(od).normalized()
	var up := Vector3.UP
	var b := K.Bag.new()
	b.use(["hips"])
	var sides := 6
	var corner := func(k: float, r: float) -> Vector3:
		var a := TAU * k / sides
		return (od * cos(a) + tg * sin(a)) * r
	# the panes (each its own grid, UV 0..1 over it)
	var y0 := -LAMP_H
	var y1 := LAMP_H
	var rp := LAMP_R * 0.93
	for k in sides:
		var pa: Vector3 = corner.call(float(k), rp)
		var pb: Vector3 = corner.call(float(k + 1), rp)
		var nn := ((pa + pb) * 0.5).normalized()
		var rows := []
		for i in 3:
			var row := []
			var yy := lerpf(y0, y1, float(i) / 2.0)
			for j in 3:
				row.append(c + pa.lerp(pb, float(j) / 2.0) + up * yy)
			rows.append(row)
		b.group()
		b.paint(Color(0, 0, 0, 1), P_GLASS)
		b.grid(rows, func(_p: Vector3) -> Vector3: return nn, false)
	# the iron posts at the corners, a little proud
	for k in sides:
		var d: Vector3 = corner.call(float(k), LAMP_R)
		b.group()
		b.paint(Color(1.0, 0, 0, 1), P_IRON)
		b.round_tube([c + d + up * (y0 - 0.006), c + d + up * (y1 + 0.004)], od, 5, func(_t: float) -> float: return 0.0034, true)
	# the base, the roof (hexagonal, a pointed hood) and the ring on top
	_lathe(b, c, up, od, tg, [[0.0, y0 - 0.016], [LAMP_R * 0.75, y0 - 0.016], [LAMP_R * 1.12, y0 - 0.008], [LAMP_R * 1.12, y0 - 0.002],
			[LAMP_R * 0.98, y0]], sides)
	_lathe(b, c, up, od, tg, [[LAMP_R * 0.98, y1], [LAMP_R * 1.22, y1 + 0.004], [LAMP_R * 1.1, y1 + 0.011], [LAMP_R * 0.42, y1 + 0.036],
			[LAMP_R * 0.16, y1 + 0.05], [0.0, y1 + 0.052]], sides)
	var top := c + up * (y1 + 0.058)
	b.paint(Color(1.0, 0, 0, 1), P_IRON)
	_link(b, top, od, up, 0.008, 0.0024, 1.0, 10, 4)
	# a few links up to the hook on the belt
	var links := 4
	for k in links:
		var t := (float(k) + 0.5) / links
		var p := (top + up * 0.01).lerp(piv, t)
		b.paint(Color(0.9, 0, 0, 1), P_IRON)
		_link(b, p, od if k % 2 == 0 else tg, (piv - top).normalized(), 0.0075, 0.0022, 1.4, 8, 4)
	b.paint(Color(1.0, 0, 0, 1), P_IRON)
	_link(b, piv, tg, od, 0.009, 0.0026, 1.0, 10, 4)
	_cache["lantern"] = b.commit_rigid()
	return _cache["lantern"]


# A lathed shape round `up` from c (profile [radius, height] bottom to top), `n` sides turned to the panes' corners.
static func _lathe(b, c: Vector3, up: Vector3, od: Vector3, tg: Vector3, prof: Array, n: int) -> void:
	var rings := []
	for e in prof:
		var ring := []
		for k in n:
			var a := TAU * k / n
			ring.append(c + (od * cos(a) + tg * sin(a)) * float(e[0]) + up * float(e[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(1.0, 0, 0, 1), P_IRON)
	b.tube(rings, true)


# ---------------- wings: torn ectoplasm ----------------

const WING_ROOT := Vector3(0.1, 1.68, -0.15)
const WING_SCALE := 0.86

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	n.set_meta("fold", {"back": 0.07})   # (shut, wing_fold.gd: clear of his cloak)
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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing.add_child(mi)
	return n


static func wing_materials() -> Array:
	if _cache.has("wing_mats"):
		return _cache["wing_mats"]
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	var skin := K.material("lantern_ghost_wing", WING_SHADER, params)
	var bone := K.material("lantern_ghost_wing_bone", BONE_SHADER, params)
	_cache["wing_mats"] = [skin, bone]
	return _cache["wing_mats"]


# demon_wings.gd's membrane (UV.x along the fingers, 0 at the wrist; UV.y panel + across; COLOR.r how far from a bone):
# torn ectoplasm you see through, mist drifting out along it, holes torn in it with glowing edges, the trailing edge
# blowing away into wisps; brighter and thicker along the bones.
const WING_SHADER := "shader_type spatial;\nrender_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;\n" + """
uniform vec3 skin_col;
varying vec2 pv;
varying float thin;
""" + LGH.NOISE + """
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
void fragment() {
	vec3 sk = skin_col;
	vec3 core = mix(sk, vec3(1.0), 0.68);
	vec3 deep = sk * vec3(0.2, 0.42, 0.56);
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float mid = sin(3.1416 * across);
	// the trailing edge torn and blowing away into wisps (deepest between the finger tips), drifting
	float wisp = fbm2(vec2(across * 5.0 + panel * 3.7, pv.x * 2.2 - TIME * 0.45));
	float edge = 1.0 - mid * (0.08 + 0.34 * wisp) - pv.x;
	if (edge < 0.0) { discard; }
	// holes torn through it (none near the bones or the wrist), their edges glowing
	float hn = fbm2(vec2(pv.x * 5.5 + panel * 1.3, across * 3.5 + panel * 2.1));
	float hole = hn * smoothstep(0.03, 0.2, thin) * smoothstep(0.12, 0.3, pv.x);
	if (hole > 0.6) { discard; }
	float hr = smoothstep(0.5, 0.6, hole);
	float flow = fbm2(vec2(pv.x * 3.0 - TIME * 0.25, across * 3.0 + panel * 2.0));
	vec3 rimc = mix(sk, vec3(1.0), 0.35);
	vec3 c = mix(deep, sk, 0.2 + 0.5 * flow);
	float bone = 1.0 - smoothstep(0.0, 0.25, thin);
	float rim = 1.0 - smoothstep(0.0, 0.06, edge);
	c = mix(c, rimc, max(max(bone * 0.35, rim * 0.6), hr * 0.7));
	float fr = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float a = 0.26 + 0.22 * flow + 0.25 * bone + 0.35 * rim + 0.4 * hr + 0.15 * fr;
	float mo = motes(vec3(pv.x * 3.0, across, panel * 0.37), 20.0, 3.0);
	ALBEDO = lin(c);
	ROUGHNESS = 0.4;
	SPECULAR = 0.3;
	EMISSION = lin(sk) * (0.25 + 0.3 * flow) + lin(rimc) * (rim * 0.8 + hr * 1.0 + bone * 0.2) + lin(core) * mo * 1.5;
	ALPHA = clamp(a, 0.0, 0.96);
}
"""

# The wing's bones (demon_wings.gd: COLOR its shade, the claws pale): ghost-white, glowing softly.
const BONE_SHADER := "shader_type spatial;\nrender_mode diffuse_burley;\n" + """
uniform vec3 skin_col;
varying vec3 lp;
varying vec3 vcol;
""" + LGH.NOISE + """
void vertex() {
	lp = VERTEX;
	vcol = COLOR.rgb;
}
void fragment() {
	vec3 sk = skin_col;
	vec3 core = mix(sk, vec3(1.0), 0.72);
	bool claw = vcol.r > 0.4;
	float shade = clamp(vcol.r / 0.13, 0.5, 1.5);
	float m = fbm2(vec2(lp.x * 25.0 + lp.z * 13.0, lp.y * 25.0 - TIME * 0.4));
	vec3 c = mix(sk * 0.5, mix(sk, vec3(1.0), 0.3), 0.35 + 0.4 * m) * shade;
	if (claw) { c = core; }
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = lin(c);
	ROUGHNESS = 0.35;
	SPECULAR = 0.45;
	EMISSION = lin(sk) * (0.3 + 0.3 * m) + lin(core) * smoothstep(0.4, 1.0, fr) * 0.8;
	// (where it comes out through the cloak, near its root, it is all glow: it passes through the cloth like a ghost)
	float rootg = 1.0 - smoothstep(0.12, 0.34, length(lp));
	ALBEDO = mix(ALBEDO, lin(core), rootg * 0.6);
	EMISSION += lin(core) * rootg * (0.9 + 0.3 * sin(TIME * 2.0 + lp.x * 20.0));
}
"""
