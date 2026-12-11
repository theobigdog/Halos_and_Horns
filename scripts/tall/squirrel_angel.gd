# The Squirrel Angel (angel; the Squirrel Angel / Skunk Demon pair, Dec 10: Ted's "A squirrel angel and a matching
# skunk demon for mr squirrel tail and his wife"). A tribute to a friend who DJs, by theme and props only: an
# ORIGINAL anthropomorphic red squirrel, never anyone's likeness.
#   - a body of his own (Characters.TALL_FIGURE has no entry: only his own pieces mix with him), the tall men's figure
#     (tall_figure_m.gd, M: its torso, arms and legs, so every joint bends as theirs do) in russet fur with a cream
#     front from throat to crotch, paler insides to the arms and legs, darker hands and feet;
#   - furry hands with small dark claws; long squirrel feet, four toes, little claws;
#   - DJ headphones round his neck (black band, Dutch-orange cups, silver rims);
#   - a Dutch-orange sash for a belt with a gold acorn buckle and a knot at his left hip, its ends hanging; a short
#     white kilt, an orange stripe over a gold hem;
#   - a huge fluffy tail: out of the small of his back, down and up behind him in a tall S, the tip curling back,
#     tufted all over (locks round a lobed shell), on helper bones of its own (Sway: a lazy sway, a flick now and
#     then, streaming back as he runs, held off his back as he crouches);
#   - feathered wings (the Knight's feathers, cream with russet-gold tips);
#   - his head, glasses and crown (a gold halo wreathed in oak leaves with acorns): squirrel_angel_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of him but the
# lenses, the wings and the crown.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const SH = preload("res://scripts/tall/squirrel_angel_head.gd")
const HH = preload("res://scripts/tall/hellhound_head.gd")
const Knight = preload("res://scripts/tall/knight.gd")

const NAME := "SquirrelAngel"
const LABEL := "DJ Sqrltail_"
const ROLE := "angel"
const CROWN := "acorn_halo"
const CROWN_LABEL := "Acorn halo"
const PALETTE := SH.PALETTE

const BELT_Y := 1.165

static var _cache := {}

# Dec 11 (Ted: "since she has a top, should we give Squirrel anything more to wear? I'm ok with it as-is, but seeing an
# option or two might be nice"): OPTIONS, off unless set. "" = as shipped (bare-chested); "vest" = an open black DJ
# vest with gold edging; "shirt" = an open short-sleeved bowling shirt, white with Dutch-orange panels and gold trim.
# Nothing sets it in the game: to ship one, set it here (and regenerate the piece hashes and Wardrobe pictures).
static var OPT := ""


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := SH.material(skin_hex)
	match slot:
		"head":
			SH.add(sk, m)
		"upper":
			K.put(sk, "SquirrelAngel_Body", _upper_mesh(), m)
			K.put(sk, "SquirrelAngel_Gear", _gear_mesh(), m)
			if OPT != "":
				K.put(sk, "SquirrelAngel_Top", _top_mesh(OPT), m)
		"lower":
			K.put(sk, "SquirrelAngel_Legs", _lower_mesh(), m)
			K.put(sk, "SquirrelAngel_Kilt", _kilt_mesh(), m)
			K.put(sk, "SquirrelAngel_Tail", Sway.remapped(_tail_mesh(), sk, tail), m)
			if tail and sk.get_node_or_null("SquirrelAngelSway") == null:
				var s := Sway.new()
				s.name = "SquirrelAngelSway"
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return SH.hull()


# ---------------- the optional tops (OPT; unregistered, off) ----------------

const TOP_D := 0.011         # how far the cloth stands off his fur
const TOP_Y0 := 1.178        # its hem, tucked under the sash

# The vest's top edge at th (0 his front, PI his back): a V down the front, over the shoulders, an armhole at the side.
static func _vest_top(th: float) -> float:
	var x := absf(M.torso_th(1.8, th, 0.0, 0.0).x)
	var front := th < PI * 0.5
	var t := 1.9
	if front and x < 0.075:
		t = lerpf(1.47, 1.9, smoothstep(0.012, 0.075, x))
	return lerpf(t, 1.6, smoothstep(0.112, 0.15, x))


# The open front's half angle at y for the shirt (the collar open wider toward the top).
static func _shirt_open(y: float) -> float:
	return lerpf(0.07, 0.36, smoothstep(1.5, 1.88, y))


# One side's panel (side 1 his left) between th_a and th_b (shares of the way from the open edge to his back), two
# layers (the inside a hair under), UV.y `v` for the kilt cloth's stripe and hem.
static func _panel(b, side: float, kind: String, ua: float, ub: float, v: float, cols: int) -> void:
	var rows_n := 16
	for layer in 2:
		var d := TOP_D - 0.0025 * layer
		var rows := []
		var uvs := []
		for i in rows_n + 1:
			var row := []
			var urow := []
			for j in cols + 1:
				var u := lerpf(ua, ub, float(j) / cols)
				var th0 := 0.12 if kind == "vest" else 0.0
				var th := lerpf(th0, PI, u)
				var y: float
				if kind == "vest":
					y = lerpf(TOP_Y0, _vest_top(th), float(i) / rows_n)
				else:
					y = lerpf(TOP_Y0, 1.905, float(i) / rows_n)
					th = lerpf(_shirt_open(y), PI, u)
				row.append(M.torso_th(y, th * side, d, 0.0))
				urow.append(Vector2(0.25, v))
			rows.append(row)
			uvs.append(urow)
		var sg := 1.0 if layer == 0 else -1.0
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z) * sg, false, uvs)


static func _top_mesh(kind: String) -> ArrayMesh:
	var key := "top_" + kind
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		if kind == "vest":
			b.group()
			b.paint(Color(0, 0, 0, 1), SH.P_DARK)
			_panel(b, side, kind, 0.0, 1.0, 0.5, 22)
			# gold edging up the open front and round the V
			var edge := []
			for i in 25:
				edge.append(M.torso_th(lerpf(TOP_Y0 + 0.01, 1.47, i / 24.0), 0.12 * side, TOP_D + 0.002, 0.0))
			for j in range(1, 13):
				var th := lerpf(0.12, 0.5, j / 12.0)
				var x := absf(M.torso_th(1.8, th, 0.0, 0.0).x)
				if x > 0.075:
					break
				edge.append(M.torso_th(_vest_top(th) - 0.004, th * side, TOP_D + 0.002, 0.0))
			b.group()
			b.paint(Color(0, 0, 0, 1), SH.P_GOLD)
			b.round_tube(edge, Vector3.FORWARD, 6, func(_t: float) -> float: return 0.0032, true)
		else:
			# white with a gold placket and a Dutch-orange panel down each front
			b.group()
			b.paint(Color(0, 0, 0, 1), SH.P_CLOTH)
			_panel(b, side, kind, 0.0, 0.025, 0.95, 3)
			_panel(b, side, kind, 0.025, 0.085, 0.5, 3)
			_panel(b, side, kind, 0.085, 0.16, 0.83, 4)
			_panel(b, side, kind, 0.16, 1.0, 0.5, 20)
			# short sleeves, an orange stripe over a gold hem at the cuff (the tube's own UV.y runs root to cuff)
			b.group()
			M.arm_tube(b, side, M.ARM_X0, 0.42, 0.012, 16, false)
	_cache[key] = HH.finish(b.commit())
	return _cache[key]


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _at(p: Vector3) -> Callable:
	var w: Dictionary = M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


static func _const_w(w: Dictionary) -> Callable:
	return func(_p: Vector3) -> Dictionary: return w


static func torso_out(y: float, a: float, d: float) -> Vector3:
	return M.torso_out(y, a, d, 0.0)


static func torso_nrm(y: float, a: float) -> Vector3:
	return (M.torso_out(y, a, 0.02, 0.0) - M.torso_out(y, a, 0.0, 0.0)).normalized()


# A strap along points on him ([point, its outward normal] each): a flat band `w` wide and `t` thick, edges rounded.
# UV.x round its section, UV2.x metres along it. closed: the last point joins the first.
static func _strap(b, pts: Array, w: float, t: float, part: float, closed := false) -> void:
	var rings := []
	var u2 := []
	var along := 0.0
	var cnt := pts.size()
	for i in cnt + (1 if closed else 0):
		var e: Array = pts[i % cnt]
		var p: Vector3 = e[0]
		var nrm: Vector3 = e[1]
		var prev: Vector3 = pts[(i - 1 + cnt) % cnt][0] if (closed or i > 0) else p
		var nxt: Vector3 = pts[(i + 1) % cnt][0] if (closed or i < cnt - 1) else p
		var tg := (nxt - prev).normalized()
		var across := tg.cross(nrm).normalized()
		var up := across.cross(tg).normalized()
		if up.dot(nrm) < 0.0:
			up = -up
		if i > 0:
			along += p.distance_to(pts[(i - 1) % cnt][0])
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			var ca := cos(a)
			var sa := sin(a)
			var sx := signf(ca) * pow(absf(ca), 0.35)
			var sy := signf(sa) * pow(absf(sa), 0.35)
			ring.append(p + across * sx * w * 0.5 + up * (t * 0.5 + sy * t * 0.5))
		rings.append(ring)
		u2.append(Vector2(along, 0.0))
	b.group()
	b.paint(Color(0, 0, 0, 1), part)
	b.tube(rings, not closed, u2)


# A lathe round axis `ax` from `c`: [[radius, height along ax]] rings, capped.
static func _lathe(b, c: Vector3, ax: Vector3, prof: Array, segs: int, part: float) -> void:
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u).normalized()
	var rings := []
	for e in prof:
		var ring := []
		for j in segs:
			var a := TAU * j / segs
			ring.append(c + ax * float(e[1]) + (u * cos(a) + v * sin(a)) * maxf(float(e[0]), 0.0005))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), part)
	b.tube(rings, true)


# ---------------- the upper body: torso, arms, hands ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_FUR)
	M.torso(b, 48, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), SH.P_FUR)
		M.arm(b, side)
	for side: float in [-1.0, 1.0]:
		_hand(b, side)
	_cache["upper"] = HH.finish(b.commit())
	return _cache["upper"]


static func _claw(b, pts: Array, r: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), SH.P_CLAW)
	b.round_tube(K.spline(pts, 6), Vector3.UP, 6, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.95))


static func _finger(b, pts: Array, r: float, claw_len: float) -> void:
	var path := K.spline(pts, 8)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_FUR)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
		return r * (1.0 - 0.22 * t) * (1.0 + 0.1 * g(t - 0.45, 0.08) + 0.08 * g(t - 0.78, 0.07)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 0.7, last + dir * claw_len * 0.55 + Vector3.DOWN * claw_len * 0.1,
			last + dir * claw_len * 0.85 + Vector3.DOWN * claw_len * 0.5], r * 0.7)


# A furry hand: a slim palm, four long fingers a little curled, a thumb forward, each with a small dark claw.
static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.962, 1.072, t)
		var hw := lerpf(0.041, 0.043, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.029, 0.017, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, y0 + up * hh - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_FUR)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.067 * side, y0 - 0.004, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.013, 0.016, 0.04))
	for f in 4:
		var z := z0 + lerpf(0.03, -0.03, f / 3.0)
		var len: float = [0.088, 0.098, 0.093, 0.076][f]
		var x0 := 1.062
		var spread := (z - z0) * 1.2
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.42) * side, y0 - 0.005, z0 + spread),
				Vector3((x0 + len * 0.78) * side, y0 - 0.015, z0 + spread * 1.12), Vector3((x0 + len) * side, y0 - 0.03, z0 + spread * 1.18)]
		_finger(b, pts, 0.0098 if f < 3 else 0.009, 0.02)
	var thumb := [Vector3(0.982 * side, y0 - 0.006, z0 + 0.032), Vector3(1.024 * side, y0 - 0.014, z0 + 0.056),
			Vector3(1.056 * side, y0 - 0.024, z0 + 0.063)]
	_finger(b, thumb, 0.011, 0.017)


# ---------------- gear: the headphones, a cream tuft on his chest ----------------

const CUP_A := 0.62       # the cups' angle round his neck (0 his left side, PI / 2 his front)
const CUP_R := 0.112      # their cushions' distance from the neck's middle
const CUP_Y := 1.905

static func _cup_frame(side: float) -> Array:
	var a := CUP_A if side > 0.0 else PI - CUP_A
	var zc := M.neck_zc(1.9)
	var out := Vector3(cos(a), 0.0, sin(a))
	var ax := (out + Vector3(0, 0.55, 0)).normalized()
	var c := Vector3(0, CUP_Y, zc) + out * CUP_R
	return [c, ax, out]


static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(_at(Vector3(0.0, 1.87, -0.01)))
	var tops := []
	for side: float in [-1.0, 1.0]:
		var f := _cup_frame(side)
		var c: Vector3 = f[0]
		var ax: Vector3 = f[1]
		# cushion (black), shell (orange), a silver rim and an orange cap
		_lathe(b, c, ax, [[0.03, -0.001], [0.043, 0.0], [0.048, 0.006], [0.046, 0.013]], 24, SH.P_DARK)
		_lathe(b, c, ax, [[0.044, 0.012], [0.051, 0.016], [0.051, 0.03], [0.045, 0.037]], 24, SH.P_CUP)
		_lathe(b, c, ax, [[0.046, 0.0355], [0.042, 0.04], [0.034, 0.041]], 24, SH.P_SILVER)
		_lathe(b, c, ax, [[0.035, 0.0405], [0.022, 0.0435], [0.0, 0.0445]], 24, SH.P_CUP)
		# the yoke: a silver fork from the band down to the cup's back edge
		var back := (Vector3(0, 1, 0) - ax * ax.y).normalized()
		tops.append(c + ax * 0.02 + back * 0.055)
		b.group()
		b.paint(Color(1, 1, 1, 1), SH.P_SILVER)
		b.round_tube(K.spline([c + ax * 0.02 + back * 0.049, c + ax * 0.022 + back * 0.058], 3), ax, 6,
				func(_t: float) -> float: return 0.006)
	# the band: round the back of his neck between the cups' tops, padded, black
	var zc := M.neck_zc(1.9)
	var pts := []
	var n := 22
	for i in n + 1:
		var t := float(i) / n
		var a := lerpf(CUP_A + 0.05, -PI - CUP_A - 0.05, t)
		var back := 1.0 - absf(t - 0.5) * 2.0
		var r := CUP_R + 0.012 + 0.004 * back
		var p := Vector3(cos(a) * r, CUP_Y + 0.05 + 0.012 * back, zc + sin(a) * r)
		if i == 0:
			p = tops[0]
		elif i == n:
			p = tops[1]
		pts.append([p, Vector3(cos(a), 0.25, sin(a)).normalized()])
	_strap(b, pts, 0.024, 0.01, SH.P_DARK)
	# a tuft of cream fur on his chest under the throat
	for k in 3:
		var u := float(k) - 1.0
		var a := PI * 0.5 + u * 0.12
		var r0 := torso_out(1.83 - 0.01 * absf(u), a, -0.003)
		var nrm := torso_nrm(1.83, a)
		var dir := (Vector3(u * 0.25, -1.0, 0.0) + nrm * 0.3).normalized()
		b.use(_at(r0))
		HH.lock(b, [r0, r0 + dir * 0.022 + nrm * 0.004, r0 + dir * 0.042 + nrm * 0.006, r0 + dir * 0.055 + nrm * 0.004], nrm,
				0.022, 0.007, 1.0, SH.P_LOCK, 6, 6)
	_cache["gear"] = HH.finish(b.commit())
	return _cache["gear"]


# ---------------- the lower body: legs, feet, sash ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), SH.P_FUR)
		M.leg_tube(b, side, M.LEG_TOP, M.LEG_BOT, 0.0, 20, true)
	for side: float in [-1.0, 1.0]:
		_foot(b, side)
	_sash(b)
	_cache["lower"] = HH.finish(b.commit())
	return _cache["lower"]


# A long squirrel foot flat on the floor, heel to toes, broadening to four toes with small dark claws.
static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	b.use(K.LEG_L if side > 0.0 else K.LEG_R)
	var path := K.spline([Vector3(x, 0.07, -0.105), Vector3(x, 0.08, -0.045), Vector3(x, 0.058, 0.06), Vector3(x, 0.04, 0.15),
			Vector3(x, 0.032, 0.195)], 14)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_FUR)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 14.0
		var w := lerpf(0.036, 0.05, smoothstep(0.25, 0.95, t)) - 0.012 * smoothstep(0.93, 1.0, t)
		var h := lerpf(0.062, 0.03, smoothstep(0.15, 1.0, t)) * lerpf(0.75, 1.0, sqrt(smoothstep(0.0, 0.15, t)))
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		return Vector2(cos(a) * w * (1.0 - 0.3 * smoothstep(0.92, 1.0, t)), yy), true)
	for k in 4:
		var u := float(k) / 3.0 - 0.5
		var tz := 0.205 - 0.03 * absf(u) * 2.0
		var c := Vector3(x + u * 0.072 * side, 0.022, tz)
		b.group()
		b.paint(Color(0, 0, 0, 1), SH.P_FUR)
		b.blob(c, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.0145, 0.019, 0.03))
		var fwd := Vector3(u * 0.4 * side, 0.0, 1.0).normalized()
		var tip := c + fwd * 0.026 + Vector3(0, 0.004, 0)
		_claw(b, [tip - fwd * 0.006, tip + fwd * 0.012, tip + fwd * 0.02 + Vector3(0, -0.014, 0)], 0.0058)


# The sash: a band of Dutch-orange cloth round his hips, a gold acorn buckle at the front, knotted at his left hip with
# its two ends hanging.
static func _sash(b) -> void:
	b.use(M.rule())
	var pts := []
	for i in 48:
		var a := TAU * i / 48.0
		pts.append([torso_out(BELT_Y, a, 0.009), torso_nrm(BELT_Y, a)])
	_strap(b, pts, 0.05, 0.008, SH.P_SASH, true)
	# the knot (left hip, toward the front) and its ends, riding the hip and the left thigh
	var ka := 0.42
	var kc := torso_out(BELT_Y, ka, 0.02)
	var kn := torso_nrm(BELT_Y, ka)
	b.use(["hips"])
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_SASH)
	b.blob(kc, 7, 12, func(d: Vector3) -> Vector3:
		return d * Vector3(0.024, 0.021, 0.024) * (1.0 + 0.08 * sin(d.x * 9.0 + d.y * 5.0)))
	b.use(_tab_weights)
	for e in [[-0.012, 0.15, 0.02], [0.016, 0.12, -0.015]]:
		var ox: float = e[0]
		var L: float = e[1]
		var out := kn
		var tg := Vector3(-kn.z, 0.0, kn.x).normalized()
		var tail := []
		for k in 7:
			var t := float(k) / 6.0
			var p := kc + tg * (ox + float(e[2]) * t) + Vector3(0, -L * t, 0) + out * (0.006 + 0.012 * sin(PI * t * 0.8))
			tail.append([p, out])
		_strap(b, tail, 0.036 - 0.004, 0.006, SH.P_SASH)
	# the acorn buckle: a gold nut under a scaled cap, lying on the sash's front
	var bc := torso_out(BELT_Y, PI * 0.5, 0.0) + Vector3(0, -0.004, 0.02)
	b.use(["hips"])
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_GOLD)
	b.blob(bc + Vector3(0, -0.008, 0), 7, 12, func(d: Vector3) -> Vector3:
		return d * Vector3(0.018, 0.024 * (1.0 + 0.25 * maxf(-d.y, 0.0)), 0.009))
	b.group()
	b.paint(Color(0, 1, 0, 1), SH.P_GOLD)
	b.blob(bc + Vector3(0, 0.012, 0.001), 6, 12, func(d: Vector3) -> Vector3:
		return Vector3(d.x * 0.022, maxf(d.y, -0.3) * 0.012, d.z * 0.011))
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_GOLD)
	b.round_tube(K.spline([bc + Vector3(0, 0.02, 0.004), bc + Vector3(0.003, 0.03, 0.006), bc + Vector3(0.008, 0.035, 0.006)], 4),
			Vector3.FORWARD, 5, func(t: float) -> float: return 0.003 * (1.0 - 0.4 * t))


# ---------------- the kilt ----------------

# Front and back panels of white cloth hanging from the sash, held clear of his thighs: skinned to his hips at the top,
# easing onto both thighs lower down (the gargoyle's tabard's rule, as the Hellhound's kilt).
const TAB_TOP := BELT_Y - 0.012
static func _tab_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.1, 0.86, p.y)
	var s := 0.5 + 0.22 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


static func _kilt_mesh() -> ArrayMesh:
	if _cache.has("kilt"):
		return _cache["kilt"]
	var b := K.Bag.new()
	b.use(_tab_weights)
	for front: bool in [true, false]:
		var sg := 1.0 if front else -1.0
		var y1 := 0.8 if front else 0.83
		var a_mid := PI * 0.5 * sg
		var belt := M.torso_out(TAB_TOP, a_mid, 0.0, 0.0).z + 0.016 * sg
		var rows := []
		var nr := 20
		var nc := 14
		for i in nr + 1:
			var t := float(i) / nr
			var front_pts := []
			var back_pts := []
			for j in nc + 1:
				var u := float(j) / nc * 2.0 - 1.0
				var ybot := y1 - 0.04 * (1.0 - absf(u))
				var y := lerpf(TAB_TOP, ybot, t)
				var w := lerpf(0.15, 0.135, t)
				var x := u * w
				var z := belt
				if y > M.CROTCH_Y + 0.01:
					var a := M.front_a(y, x) if front else M.back_a(y, x)
					var zs := M.torso_out(y, a, 0.0, 0.0).z + 0.013 * sg
					z = maxf(z * sg, zs * sg) * sg
				for side: float in [-1.0, 1.0]:
					var lp := M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0 if front else PI, 0.0)
					z = maxf(z * sg, (lp.z + 0.045 * sg) * sg) * sg
				z -= sg * 0.5 * x * x
				front_pts.append(Vector3(x, y, z))
				back_pts.append(Vector3(x, y, z - 0.008 * sg))
			back_pts.reverse()
			rows.append(front_pts + back_pts)
		var last: Array = rows[rows.size() - 1]
		var closed := []
		var half := last.size() / 2
		for j in last.size():
			var k := j if j < half else last.size() - 1 - j
			closed.append(((last[k] as Vector3) + (last[last.size() - 1 - k] as Vector3)) * 0.5)
		rows.append(closed)
		b.group()
		b.paint(Color(1.0 if front else 0.0, 0, 0, 1), SH.P_CLOTH)
		HH.grid_col(b, rows, [], func(p: Vector3) -> Vector3: return Vector3(0, 0, sg) if absf(p.x) < 0.1 else Vector3(signf(p.x), 0, sg * 0.5), true)
		var base: int = b.v.size() - rows.size() * (rows[0] as Array).size()
		for i in rows.size():
			var cnt: int = (rows[i] as Array).size()
			for j in cnt:
				b.uv[base + i * cnt + j] = Vector2(float(j) / cnt, float(mini(i, nr)) / nr)
	_cache["kilt"] = HH.finish(b.commit())
	return _cache["kilt"]


# ---------------- the tail (its own bones: Sway) ----------------

# Out from the small of his back over the sash, down behind him and up in a tall S, its tip curling back. Skinned to
# four bones in a chain (Sway).
const TAIL := [Vector3(0.0, 1.2, -0.1), Vector3(0.0, 1.13, -0.2), Vector3(0.0, 1.1, -0.33), Vector3(0.0, 1.17, -0.46),
		Vector3(0.0, 1.34, -0.55), Vector3(0.0, 1.58, -0.585), Vector3(0.0, 1.82, -0.57), Vector3(0.0, 2.03, -0.53),
		Vector3(0.0, 2.2, -0.53), Vector3(0.0, 2.3, -0.61), Vector3(0.0, 2.29, -0.73), Vector3(0.0, 2.2, -0.78),
		Vector3(0.0, 2.12, -0.74)]
const TAIL_SPLIT := [0.2, 0.45, 0.72]
const TAIL_N := 56


static func _tail_path() -> Array:
	if not _cache.has("tail_path"):
		_cache["tail_path"] = K.spline(TAIL, TAIL_N)
	return _cache["tail_path"]


static func _tail_r(t: float) -> float:
	return K.curve([[0.0, 0.032], [0.07, 0.05], [0.2, 0.095], [0.4, 0.13], [0.6, 0.14], [0.78, 0.125], [0.9, 0.09],
			[0.97, 0.045], [1.0, 0.01]], t)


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
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var sides := 22
	var base: int = b.v.size()
	b.group()
	b.use(func(_p: Vector3) -> Dictionary: return {})
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var r := _tail_r(t)
		var tg: Vector3 = fr[i][2]
		for j in sides:
			var a := TAU * j / sides
			# tufts: soft ridges spiralling along it, their crests standing out (a ragged, fluffy outline)
			var x := float(j) / sides * 7.0 + t * 6.0
			var tooth := 1.0 - absf(fposmod(x, 1.0) * 2.0 - 1.0)
			var lobe := (0.26 * tooth * tooth - 0.08) * smoothstep(0.03, 0.2, t) * (1.0 - smoothstep(0.93, 1.0, t))
			var rr := r * (1.0 + lobe)
			b.paint(Color(tg.x * 0.5 + 0.5, tg.y * 0.5 + 0.5, tg.z * 0.5 + 0.5, tooth * tooth), SH.P_TAIL)
			b.add((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr + (fr[i][1] as Vector3) * sin(a) * rr,
					Vector2(float(j) / sides, t))
	for i in cnt - 1:
		var mid: Vector3 = ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var a := base + i * sides + j
			var bb := base + i * sides + j2
			var c := base + (i + 1) * sides + j2
			var d := base + (i + 1) * sides + j
			var o: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25 - mid
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)
	for i in cnt:
		b.use(_const_w(_tail_weights(float(i) / (cnt - 1))))
		var ri: int = b.cur_rule
		for j in sides:
			b.wfn[base + i * sides + j] = ri
	# locks all over it, lying along it toward the tip and flaring out: the fluff
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	# (thin wisps, many, scattered: broad blades in rows read as a pinecone)
	for i in 190:
		var t := lerpf(0.08, 0.96, pow(rng.randf(), 0.85))
		var k0 := int(t * (cnt - 1))
		var r := _tail_r(t)
		var tg: Vector3 = fr[k0][2]
		b.use(_const_w(_tail_weights(t)))
		var a := rng.randf() * TAU
		var out: Vector3 = ((fr[k0][0] as Vector3) * cos(a) + (fr[k0][1] as Vector3) * sin(a)).normalized()
		var root: Vector3 = (path[k0] as Vector3) + out * r * 0.8
		var L := r * rng.randf_range(1.0, 1.5) * (1.0 - 0.4 * smoothstep(0.85, 0.96, t))
		var dir := (tg * 0.85 + out * rng.randf_range(0.25, 0.45)).normalized()
		var side := out.cross(tg).normalized() * rng.randf_range(-0.15, 0.15)
		# (lying along it and curling back in at the tip: soft, not bristling)
		HH.lock(b, [root, root + dir * L * 0.35, root + dir * L * 0.7 + tg * L * 0.1 - out * L * 0.04 + side * L,
				root + dir * L + tg * L * 0.3 - out * L * 0.2 + side * L * 1.6],
				out, r * rng.randf_range(0.3, 0.45), r * 0.1, 0.0, SH.P_LOCK, 5, 4)
	# a crest of locks off the curled tip
	var tipi := cnt - 1
	b.use(_const_w(_tail_weights(1.0)))
	var ttg: Vector3 = fr[tipi][2]
	for k in 4:
		var a := TAU * k / 4.0
		var out: Vector3 = ((fr[tipi][0] as Vector3) * cos(a) + (fr[tipi][1] as Vector3) * sin(a)).normalized()
		var root: Vector3 = (path[tipi - 2] as Vector3)
		var dir := (ttg * 0.9 + out * 0.2).normalized()
		HH.lock(b, [root, root + dir * 0.025, root + dir * 0.045 - out * 0.004, root + dir * 0.055 - out * 0.012], out, 0.032, 0.009, 0.0, SH.P_LOCK, 6, 6)
	_cache["tail"] = HH.finish(b.commit())
	return _cache["tail"]


# What sways: the tail, on four helper bones in a chain off his hips (each at rest exactly on the hips, so without Sway
# the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a lazy
# sway side to side that runs up the tail, a squirrel's flick now and then, a damped spring pushed by his motion
# (streaming back as he runs, held back off his wings as he bends forward). (hellhound.gd's Sway, a squirrel's.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, yaw range, pitch range (+ forward), stiffness,
	#  damping, sway amplitude (radians), sway phase lag]
	const BONES := [
		["squirrel.tail0", "hips", "kneeIK.l", Vector2(-0.3, 0.3), Vector2(-0.9, 0.2), 40.0, 6.0, 0.05, 0.0],
		["squirrel.tail1", "squirrel.tail0", "kneeIK.r", Vector2(-0.35, 0.35), Vector2(-0.5, 0.3), 32.0, 5.0, 0.07, 0.7],
		["squirrel.tail2", "squirrel.tail1", "elbowIK.l", Vector2(-0.45, 0.45), Vector2(-0.5, 0.4), 26.0, 4.0, 0.09, 1.4],
		["squirrel.tail3", "squirrel.tail2", "elbowIK.r", Vector2(-0.6, 0.6), Vector2(-0.6, 0.6), 22.0, 3.2, 0.12, 2.1],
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

	# Where each bone turns: the tail's root, then its path at each split.
	static func pivots() -> Array:
		var path := K.spline(TAIL, TAIL_N)
		var out := [TAIL[0]]
		for s in TAIL_SPLIT:
			out.append(path[int(round(float(s) * (path.size() - 1)))])
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			var pv := pivots()
			for i in BONES.size():
				var e: Array = BONES[i]
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					_b.clear()
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (pv[i] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var gx := sk.global_transform
		var gb := gx.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		var at := gx * hp.origin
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
		var speed := Vector2(vl.x, vl.z).length() / maxf(gx.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		# (the hips' pitch: bent forward in a crouch the tail leans back so it stays off his back and wings)
		var bend := clampf(-(turn * Vector3.UP).z, -1.0, 1.0)
		# a flick now and then: the upper tail snaps forward and back
		var flick := pow(maxf(sin(_t * 0.85 + _ph), 0.0), 18.0) * (1.0 - run)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			var sw := float(e[7]) * (1.0 - 0.5 * run) * (sin(_t * 1.7 + _ph - float(e[8])) + 0.3 * sin(_t * 0.71 + _ph * 1.7 - float(e[8])))
			var lean := -(0.62 if i == 0 else 0.12) * run - (0.55 if i == 0 else 0.0) * maxf(bend, 0.0)
			lean += flick * (0.0 if i < 2 else 0.35) * sin(_t * 14.0)
			var push := Vector2(-al.x * 0.01, -al.z * 0.008) * (1.0 + i * 0.4)
			var lo := Vector2((e[3] as Vector2).x, (e[4] as Vector2).x)
			var hi := Vector2((e[3] as Vector2).y, (e[4] as Vector2).y)
			var aim := (Vector2(sw, lean) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[5]) * (aim - th) - float(e[6]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var bs := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - bs * piv)
			sk.set_bone_pose_rotation(bi, bs.get_rotation_quaternion())
		_known = true


# ---------------- his crown: a halo wreathed in oak leaves, with acorns ----------------

# Any angel can wear it: set over whatever head the hull describes (scaled to its width, the ring wide enough to let a
# squirrel's ears through), as the Pearly-gates Bouncer's is.
const HALO_CLEAR := 0.075
const HALO_TILT := 0.1

static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "AcornHalo"
	var own := _hull_size(hull())
	var hs := _hull_size(hull_pts)
	if hull_pts.is_empty() or hs[1] <= 0.0:
		hs = own
	var k := clampf(hs[1] / maxf(own[1], 0.001), 0.6, 2.5)
	var holder := Node3D.new()
	holder.name = "Halo"
	holder.position = Vector3(0, hs[0] + HALO_CLEAR * k, hs[2])
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.mesh = SH.halo_mesh()
	mi.material_override = SH.halo_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.84, 0.5)
	l.light_energy = 0.25
	l.omni_range = 0.9 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = holder.position
	n.add_child(l)
	return n


# [top, half-width a little under the top, middle front to back] of a head's hull.
static func _hull_size(pts: PackedVector3Array) -> Array:
	var top := -INF
	for p in pts:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in pts:
		if absf(p.y - (top - 0.06)) < 0.012:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.1:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	return [top if top > -INF else 0.38, rx, (z0 + z1) * 0.5 if z1 > z0 else 0.0]


# ---------------- wings: the Knight's feathers in his own colours ----------------

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("squirrel_wing", Knight.WING_SHADER, {"main_col": Color("#fff8ee").linear_to_srgb(),
			"tip_col": Color("#d8742e").linear_to_srgb(), "shade_col": Color("#eadcc8").linear_to_srgb(),
			"gold_col": Color("#f39a2a").linear_to_srgb()})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(Knight.WING_ROOT.x * side, Knight.WING_ROOT.y, Knight.WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Feathers"
		mi.mesh = Knight._wing_mesh(side)
		mi.material_override = mat
		wing.add_child(mi)
	return n
