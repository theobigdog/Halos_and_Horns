# The Sysop Seraph (angel; Dec 13, restyled Dec 14): a guardian of uptime, the helpful, kind half of the sysadmin pair
# (his demon is gloat_imp.gd). An ORIGINAL design, a nod through theme and general traits only (tall, lean, wavy short
# dirty-blond hair, a chin strap and goatee): no real face is modelled. On the shared men's figure (tall_figure_m.gd, M:
# torso, arms, hands; his head is sysop_head.gd, "kind"), so his head, upper and lower mix with every other man's.
# (Dec 14, Ted's wife: "more metrosexual and polished", her two pictures of a tailored sweater-vest look; clothing style
# only, nobody's likeness. The tool pouch, patch cable, sandbox cube and lanyard went; the trousers sit at his natural
# waist like every man's now.)
#   - a crisp, fitted dress shirt, white with a fine sky-blue pinstripe, a point collar (two leaves folded down over its
#     band, their points spread on his chest), the sleeves rolled neatly to just below the elbow (a folded cuff each
#     side, its plain inside showing);
#   - a slim navy tie with a fine sky-blue diagonal stripe, a neat knot between the collar's points;
#   - over it a fitted charcoal-heather knitted sweater vest (its own shell, _vest_mesh): a V neck to mid chest, deep
#     armholes, ribbed bands at the neck, armholes and hem; the hem just over the trousers' waistband;
#   - a little access badge clipped to the vest's left chest (a halo-and-wings mark, a photo, a barcode, a green light,
#     a tiny rubber duck in its corner: the old sandbox's duck);
#   - a slim steel watch on his left wrist (Dec 17: its face a quarter bigger), a soft cyan glance on its dark face;
#   - slim tailored navy trousers at his natural waist (the hips are the upper's torso: TROUSER_TOP), the seat smoothed
#     over (_tailor), the legs falling straight from the knee (garment_kit.gd's trouser leg), a pressed crease down
#     each leg, slanted side pockets, a light break over the shoes;
#   - brown suede double monk-strap shoes, the straps in smooth leather with brushed silver buckles;
#   - his crown (sysop_halo.gd, "uptime_halo"): a ring of status lights with a slow loading glow running round it;
#   - wings: the Delivery Boy's articulated feather kit (boop.gd's meshes) in white, with fine circuit traces running
#     along the vanes toward silver tips, a faint cyan pulse travelling out along them (well under 1 Hz).
# gloat_imp.gd borrows the geometry helpers here (_lathe, _torus, _box, _ellipsoid, _band, _arm_ring, _sneaker,
# _trouser_ring, neck_at): keep their signatures and their part ids (_sneaker paints P_SHOE 3.0).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/sysop_head.gd")
const HALO = preload("res://scripts/tall/sysop_halo.gd")
const BP = preload("res://scripts/tall/boop.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")

const NAME := "SysopSeraph"
const LABEL := "Sysop Seraph"
const ROLE := "angel"
const CROWN := "uptime_halo"
const CROWN_LABEL := "Seraph's Server"
const PALETTE := {
	"skin": "#eabb9a",
	"shirt": "#f7f8fb", "stripe": "#6f9fd8", "shirt_shade": "#c9d3e0",
	"tie": "#1b2a52", "tie_stripe": "#8fb9e8",
	"vest": "#5b5f66", "vest_dark": "#3f4248", "fleck": "#8b8f96",
	"trouser": "#1e2940", "trouser_dark": "#111827",
	"suede": "#5e3d26", "suede_dark": "#3b2617", "strap": "#5a3a22", "sole": "#2f2016", "metal": "#c8ccd2",
	"badge": "#fbfbf8", "badge_band": "#5aa2e0", "duck": "#ffd21e", "beak": "#ff8a1c",
	"watch_face": "#18202c", "glance": "#57d8f0",
	"wing_white": "#fbfcff", "wing_ivory": "#eef2f8", "wing_shade": "#c8d2e2", "trace": "#57d8f0", "tip": "#d6dde8",
}
# His hair and beard: dirty blond (Ted's wife, Dec 14: "more dirty blond than blond"), passed over sysop_head.gd's
# PALETTE (the Trash-Talk Imp keeps the head's own blond).
const HAIR := {
	"hair": "#a58a5a", "hair_dark": "#5f472a", "hair_light": "#cdb685",
	"brows": "#7a5d37", "beard": "#8c6f45", "stubble": "#7b6340",
}

# Part ids (CUSTOM0.w, SHADER).
const P_SKIN := 0.0
const P_SHIRT := 1.0       # COLOR.a: 1 the torso (the trousers' hips below TROUSER_TOP), 0.6 an arm, 0.3 a rolled cuff, 0.5 the collar
const P_TROUSER := 2.0     # the trouser legs
const P_SHOE := 3.0        # COLOR.a: 1 the upper (suede here; gloat_imp's sneakers use it too), 0.5 the sole
const P_LEATHER := 4.0     # the monk straps
const P_METAL := 5.0
const P_TIE := 6.0
const P_BADGE := 7.0       # UV its face (0..1); COLOR.a 0.5 its edges
const P_VEST := 8.0        # the knitted vest (cut to shape in SHADER: vest_d)
const P_WATCH := 9.0       # the watch's face
const P_DUCK := 11.0       # (gloat_imp.gd's old id; unused here)

const ROLL_X := 0.69      # the sleeves end here (rolled), the forearm bare beyond
# The trousers' top: his natural waist, just under the narrowest of his torso (M.WAIST_Y 1.4), the waistband's lower
# seam at WAISTBAND_Y. The shirt above is tucked in (the vest's hem covers the join).
const TROUSER_TOP := 1.395
const WAISTBAND_Y := 1.358
# The vest (SHADER's vest_d is the same shape, in GLSL): its hem, the V's point and slope, the armholes (an ellipse in
# the angle round from his side and height: centre, half height, half width in radians), its neck (NECK_R: how far
# from the neck's middle line its edge lies, round behind and over the shoulders). Dec 17 (Ted: "The fabric ends and
# the vest stays up on both sides impossibly"): the armholes used to rise past the shoulder's top and the neck was cut
# level at 1.878, so front and back never met; now the armholes close below the shoulder and the vest's straps run on
# over the top of each shoulder to its neck edge.
const VEST_HEM := 1.332
const V_BOT := 1.635
const V_SLOPE := 0.27
const ARM_YC := 1.772
const ARM_HY := 0.1
const NECK_R := 0.112
const NECK_Y0 := 1.868     # (below this the neck never cuts it: his back is flat, near the neck's line)
# (and the armhole's top: an ellipsoid round the shoulder joint, so each strap ends inside the sleeve's cap, which
# rises above the torso out past ~0.145)
const SH_C := Vector3(0.205, 1.80, -0.005)
const SH_R := Vector3(0.101, 0.118, 0.12)
const ARM_WA := 0.6
const VEST_OFF := 0.0075   # how far the vest stands off the shirt (the tie under it, 2-4 mm)

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := HAIR.duplicate()
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal, "kind")
		"upper":
			var m := material(skin, false)
			K.put(sk, "Sysop_Body", _body_mesh(), m)
			K.put(sk, "Sysop_Vest", _vest_mesh(), material(skin, true))
			K.put(sk, "Sysop_Gear", _gear_mesh(), m)
		"lower":
			K.put(sk, "Sysop_Legs", _legs_mesh(), material(skin, false))


static func hull() -> PackedVector3Array:
	return H.hull("kind")


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HALO.crown(hull_pts)


# ================================================================ small tools (gloat_imp.gd uses these too)

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A lathe round `axis` through c: prof = [[r, h], ...] (bottom middle, out, up, back in at the top).
static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int, local_uv := false) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	var rmax := 0.0
	for e in prof:
		rmax = maxf(rmax, float(e[0]))
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			var uv := Vector2(cos(a), sin(a)) * r / maxf(rmax, 1e-5) if local_uv else Vector2(float(j) / segs, float(i) / (m - 1))
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, uv)
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


# A ring round c in the plane facing `nrm`: radius R, wire r.
static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 12, m := 5) -> void:
	var nn := nrm.normalized()
	var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := nn.cross(xa)
	var rows := []
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var q := c + (xa * cos(a) + ya * sin(a)) * R
		var d := (q - c).normalized()
		var row := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(q + d * cos(bb) * r + nn * sin(bb) * r)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var fp := f - nn * f.dot(nn)
		return p - (c + fp.normalized() * R), true)


# A box at c in the frame bs (its columns the axes), half sizes h; UV on each face -1..1.
static func _box(b, c: Vector3, bs: Basis, h: Vector3) -> void:
	for ax in 3:
		for s: float in [-1.0, 1.0]:
			b.group()
			var n: Vector3 = bs[ax] * s
			var u: Vector3 = bs[(ax + 1) % 3]
			var v: Vector3 = bs[(ax + 2) % 3]
			var hu: float = h[(ax + 1) % 3]
			var hv: float = h[(ax + 2) % 3]
			var o: Vector3 = c + n * h[ax]
			var i0: int = b.add(o - u * hu - v * hv, Vector2(-1, -1))
			var i1: int = b.add(o + u * hu - v * hv, Vector2(1, -1))
			var i2: int = b.add(o + u * hu + v * hv, Vector2(1, 1))
			var i3: int = b.add(o - u * hu + v * hv, Vector2(-1, 1))
			b.tri(i0, i1, i2, n)
			b.tri(i0, i2, i3, n)


static func _ellipsoid(b, c: Vector3, bs: Basis, r: Vector3, lat := 6, lon := 10) -> void:
	b.group()
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3: return bs * (d * r))


# A band round the torso: rows [y, d] (d out from the fitted surface), n round.
static func _band(b, rows: Array, n := 48) -> void:
	var rings := []
	for e in rows:
		rings.append(M.torso_ring(float(e[0]), n, float(e[1]), 1.0))
	b.group()
	b.tube(rings, false)


# A ring round an arm: rows [x, d], n round.
static func _arm_ring(b, side: float, rows: Array, n := 22) -> void:
	var rings := []
	for e in rows:
		var ring := []
		for j in n:
			ring.append(M.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(ring)
	b.group()
	b.tube(rings, false)


# The neck's centre and radii at y (for collars and chains).
static func neck_at(y: float, d: float, th: float) -> Vector3:
	var r := H.neck_skin(y) + d
	return Vector3(sin(th) * r, y, cos(th) * r * 1.05 + M.neck_zc(y))


# p pushed out (level, away from the torso's middle line) until it is at least `dmin` outside the shirt (the fitted
# torso, gathered in round his neck as _body_mesh does).
static func _outside(p: Vector3, dmin: float) -> Vector3:
	var zc := M.neck_zc(p.y) if p.y > 1.84 else -0.006
	var v := Vector2(p.x, p.z - zc)
	var want := atan2(v.y, v.x)
	var a := want
	var q := Vector3.ZERO
	for it in 4:
		q = M.torso_point(clampf(p.y, M.CROTCH_Y, M.TOP_Y), a, 1.0)
		a += wrapf(want - atan2(q.z - zc, q.x), -PI, PI)
	var rq := Vector2(q.x, q.z - zc).length()
	# (the shirt gathers in round his neck up there, _body_mesh: measure from it, not from the torso it covers)
	var gt := smoothstep(1.86, 1.895, p.y)
	if gt > 0.0:
		rq = lerpf(rq, minf(rq, H.neck_skin(p.y) + 0.0015), gt)
	rq += dmin
	if v.length() >= rq:
		return p
	var u := v.normalized()
	return Vector3(u.x * rq, p.y, zc + u.y * rq)


# ================================================================ the body: shirt (the torso, the trousers' hips), arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_SHIRT)
	var base := b.v.size()
	M.torso(b, 48, 1.0)
	# (up under the collar's band the shirt gathers in round his neck, so the collar stands snug on it)
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		var t := smoothstep(1.86, 1.895, p.y)
		if t <= 0.0:
			continue
		var zc := M.neck_zc(p.y)
		var hv := Vector2(p.x, (p.z - zc) / 1.05)
		var rt := hv.length()
		var nr := lerpf(rt, minf(rt, H.neck_skin(p.y) + 0.0015), t)
		hv *= nr / maxf(rt, 1e-5)
		b.v[i] = Vector3(hv.x, p.y, hv.y * 1.05 + zc)
	_tailor(b, base)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_SHIRT)
		M.arm(b, side)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.hand(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# The trousers' seat (the torso below TROUSER_TOP, vertices from `base` on): cloth spans the cleft between his cheeks
# instead of following it in (each point in the cleft is moved back to the line of the cheeks behind it), so the seat
# reads as tailored cloth, not a body suit. (The legs below are cloth already: _legs_mesh.)
static func _tailor(b, base: int) -> void:
	var back_z := {}
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		if p.z >= 0.0 or p.y > TROUSER_TOP or p.y < M.CROTCH_Y:
			continue
		var w := (1.0 - smoothstep(0.02, 0.09, absf(p.x))) * smoothstep(0.96, 1.05, p.y) * smoothstep(1.34, 1.2, p.y)
		if w <= 0.0:
			continue
		var key := snappedf(p.y, 0.0005)
		if not back_z.has(key):
			var zmin := 0.0
			for j in 64:
				zmin = minf(zmin, M.torso_point(p.y, TAU * j / 64.0, 1.0).z)
			back_z[key] = zmin
		var zt: float = back_z[key] + 0.0015 * smoothstep(0.0, 0.09, absf(p.x))
		if zt < p.z:
			b.v[i] = Vector3(p.x, p.y, lerpf(p.z, zt, w))


# ================================================================ the sweater vest

# How far inside the vest a point is (metres-ish; < 0 outside): the V neck, the armholes and the top round his neck.
# The hem is the mesh's own bottom. SHADER's vest_d is this, line for line.
static func _vest_d(p: Vector3) -> float:
	var ax := absf(p.x)
	var th := atan2(ax, p.z)                     # 0 his front, PI his back
	var dv := 1.0
	if th < 1.3:
		dv = (ax - V_SLOPE * (p.y - V_BOT)) * 0.965
	var zc := -0.006 + 0.012 * (p.y - 1.84) / 0.2   # (M.neck_zc)
	var dt := maxf(Vector2(p.x, (p.z - zc) / 1.05).length() - NECK_R, NECK_Y0 - p.y)
	var ph := PI * 0.5 - th
	var e := Vector2(ph / ARM_WA, (p.y - ARM_YC) / ARM_HY).length()
	var da := (e - 1.0) * 0.1
	var e2 := ((Vector3(ax, p.y, p.z) - SH_C) / SH_R).length()
	da = minf(da, (e2 - 1.0) * 0.1)
	return minf(minf(dv, dt), da)


# The vest: one shell round the fitted torso from its hem to round his neck, cut to shape by SHADER (vest_d: the V,
# the armholes and the back of the neck are drawn exactly there, their ribbed bands painted); quads wholly outside
# are left out. It stands VEST_OFF off the shirt, easing in toward its cut edges (so they lie close and read as knit,
# not a shell), and its hem turns under in a ribbed roll.
static func _vest_mesh() -> ArrayMesh:
	if _cache.has("vest"):
		return _cache["vest"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_VEST)
	var n := 72
	var ys: Array = M.torso_ys(VEST_HEM, 1.925)
	var rows := []
	var ds := []
	# the hem's roll: the first row turned under, then out to the vest
	var hem_rows := [[VEST_HEM + 0.004, 0.0025], [VEST_HEM, 0.0052]]
	for e: Array in hem_rows:
		var row := []
		var drow := []
		for j in n:
			var a := TAU * j / n - PI * 0.5
			row.append(M.torso_out(float(e[0]), a, float(e[1]), 1.0))
			drow.append(1.0)
		rows.append(row)
		ds.append(drow)
	for y: float in ys:
		var row := []
		var drow := []
		for j in n:
			var a := TAU * j / n - PI * 0.5
			var s := M.torso_point(y, a, 1.0)
			var dd := _vest_d(s)
			var off := lerpf(0.0045, VEST_OFF, smoothstep(0.0, 0.025, dd))
			# (the hem band hugs a touch closer, the rib pulling in)
			off -= 0.0012 * smoothstep(VEST_HEM + 0.04, VEST_HEM + 0.02, y)
			# (over the tie, 2-5 mm off the shirt, it stands 9 mm off: never through it)
			if s.z > 0.0 and y < 1.75:
				off = maxf(off, 0.009 * (1.0 - smoothstep(0.045, 0.075, absf(s.x))))
			var p := M.torso_out(y, a, off, 1.0)
			# (up round his neck it gathers in with the shirt under it: _body_mesh's gather, this far out)
			var t := smoothstep(1.86, 1.895, p.y)
			if t > 0.0:
				var zc := M.neck_zc(p.y)
				var hv := Vector2(p.x, (p.z - zc) / 1.05)
				var rt := hv.length()
				var nr := lerpf(rt, minf(rt, H.neck_skin(p.y) + 0.0015 + off), t)
				hv *= nr / maxf(rt, 1e-5)
				p = Vector3(hv.x, p.y, hv.y * 1.05 + zc)
			# (over the top of each shoulder the sleeve's cap is the arm's, standing above the torso: the strap lies
			# over it, off it as far as the vest is off the shirt)
			if absf(p.x) > 0.115 and p.y > 1.83:
				var sd := signf(p.x)
				var c := M.arm_center(sd, absf(p.x))
				var q2 := Vector2(p.y - c.y, p.z - c.z)
				var phi := atan2(q2.y, q2.x)
				var w := 1.0 - smoothstep(0.75, 1.15, absf(phi))
				if w > 0.0:
					var ap := M.arm_point(sd, absf(p.x), phi if phi >= 0.0 else phi + TAU)
					var rs := Vector2(ap.y - c.y, ap.z - c.z).length() + off + 0.0015
					var rq := q2.length()
					if rq < rs:
						q2 *= lerpf(rq, rs, w) / maxf(rq, 1e-5)
						p = Vector3(p.x, c.y + q2.x, c.z + q2.y)
			row.append(p)
			drow.append(_vest_d(p))
		rows.append(row)
		ds.append(drow)
	b.group()
	var base: int = b.v.size()
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], Vector2(float(j) / n, float(i) / (rows.size() - 1)))
	for i in rows.size() - 1:
		for j in n:
			var j2 := (j + 1) % n
			var dmax := maxf(maxf(ds[i][j], ds[i][j2]), maxf(ds[i + 1][j], ds[i + 1][j2]))
			if dmax < -0.004:
				continue
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			var mid: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25
			var o := Vector3(mid.x, 0.0, mid.z + 0.006)
			if i == 0:
				o = Vector3.DOWN
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)
	_cache["vest"] = b.commit()
	return _cache["vest"]


# ================================================================ the gear: collar, tie, cuffs, badge, watch

static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(M.rule())
	# ---- the collar: its band round his neck, closed at the throat, and the two leaves folded down over it
	b.paint(Color(1, 1, 1, 0.5), P_SHIRT)
	_collar(b, 0.11, 1.873, 1.918)
	for s: float in [-1.0, 1.0]:
		_collar_leaf(b, s)
	# ---- the tie: its knot between the collar's points, the blade down his front under the vest
	b.paint(Color(1, 1, 1, 1), P_TIE)
	_tie(b)
	# ---- the rolled cuffs: a neat fold of the sleeve just below each elbow, both ends tucked into the arm
	for side: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 0.3), P_SHIRT)
		_arm_ring(b, side, [[ROLL_X - 0.046, -0.002], [ROLL_X - 0.042, 0.0045], [ROLL_X - 0.03, 0.0075], [ROLL_X - 0.012, 0.008],
				[ROLL_X - 0.002, 0.0068], [ROLL_X + 0.004, 0.003], [ROLL_X + 0.006, -0.002]], 22)
	# ---- the badge on the vest's left chest
	_badge(b, 1.665, 0.088)
	# ---- the watch on his left wrist
	_watch(b, 1.0)
	_cache["gear"] = b.commit()
	return _cache["gear"]


# A band collar round his neck from y0 to y1, open by `gap` radians either side of his throat.
static func _collar(b, gap: float, y0: float, y1: float) -> void:
	var n := 40
	var rows := []
	for e: Array in [[y0 - 0.004, -0.002], [y0, 0.0035], [y1 - 0.004, 0.0045], [y1, 0.0035], [y1 + 0.0015, 0.0012]]:
		var row := []
		for j in n + 1:
			var th := lerpf(gap, TAU - gap, float(j) / n)
			# (the front edges round off toward the top)
			var y: float = e[0]
			var edge := 1.0 - smoothstep(0.0, 0.25, minf(th - gap, TAU - gap - th))
			y -= edge * 0.012 * smoothstep(y0, y1, y)
			row.append(neck_at(y, float(e[1]), th))
		rows.append(row)
	var buv := []
	for r in rows:
		var ur := []
		for j in (r as Array).size():
			ur.append(Vector2(float(j) / n, -1.0))
		buv.append(ur)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		return Vector3(p.x, 0.0, (p.z - M.neck_zc(p.y)) / 1.05), false, buv)


# One leaf of the point collar (side s: +1 his left): folded down over the band from its top edge, round from the back
# of his neck to its point, which lies spread on his chest over the vest's V beside the tie's knot. Rows from the fold
# (v 0) to the edge (v 1): the fold rolled round the band's top, then the leaf standing off his neck round the sides
# and back and lying out on his chest in front (_outside: clear of the shirt and the vest under it), thicker at its edge (an inner layer and
# edge strips). UV = (t along, v): SHADER darkens its roll, its under-edge and a topstitch line, so the white leaf
# reads on the white shirt (with the real shadow it casts, standing off).
const LEAF_TIP := Vector2(0.066, 1.824)
static func _collar_leaf(b, s: float) -> void:
	var cols := 20
	var rws := 6
	var tip := _outside(M.torso_front(LEAF_TIP.y, LEAF_TIP.x * s, 0.0), VEST_OFF + 0.0048)
	var outer := []
	var inner := []
	var uvs := []
	var th_of := func(t: float) -> float: return s * lerpf(PI, 0.15, t)
	for k in rws + 1:
		var v := float(k) / rws
		var row := []
		var row_in := []
		var uvr := []
		for j in cols + 1:
			var t := float(j) / cols
			var th: float = th_of.call(t)
			var fold := neck_at(lerpf(1.926, 1.904, t), 0.0068, th)
			var edge: Vector3
			if t <= 0.55:
				edge = neck_at(lerpf(1.898, 1.893, t / 0.55), 0.019, th)
			else:
				var u := (t - 0.55) / 0.45
				var e0 := neck_at(1.893, 0.019, th_of.call(0.55))
				var ctl := neck_at(1.866, 0.024, s * 0.45)
				edge = e0.lerp(ctl, u).lerp(ctl.lerp(tip, u), u)
			# (the front edge, from the fold at his throat down to the point, runs a little concave)
			var p := fold.lerp(edge, v)
			var out := Vector3(p.x, 0.0, p.z - M.neck_zc(clampf(p.y, 1.84, 2.0))).normalized()
			# (rolled at the fold: it stands out round the band's top before it falls)
			p += out * (0.0032 * sin(PI * clampf(v * 1.4, 0.0, 1.0)))
			p = _outside(p, lerpf(0.004, VEST_OFF + 0.0042, smoothstep(0.2, 0.9, v)) if p.y < 1.9 else 0.0)
			row.append(p)
			row_in.append(p - out * 0.0016 + Vector3(0, 0.0006, 0))
			uvr.append(Vector2(t, v))
		outer.append(row)
		inner.append(row_in)
		uvs.append(uvr)
	var outf := func(p: Vector3) -> Vector3:
		var o := Vector3(p.x, 0.0, p.z - M.neck_zc(clampf(p.y, 1.84, 2.0))).normalized()
		# (lying out on him toward its edge, it faces up and out more than round)
		return (o + Vector3.UP * smoothstep(1.9, 1.86, p.y) * 0.8).normalized()
	b.group()
	b.grid(outer, outf, false, uvs)
	b.group()
	b.grid(inner, func(p: Vector3) -> Vector3: return -outf.call(p), false, uvs)
	# its edges (UV.v 1: drawn as the under-edge): the outer edge (last row), the back end and the point's front edge
	var e1 := []
	var e1i := []
	var eu := []
	for j in cols + 1:
		e1.append(outer[rws][j])
		e1i.append(inner[rws][j])
		eu.append(Vector2(float(j) / cols, 1.0))
	b.group()
	b.grid([e1, e1i], func(p: Vector3) -> Vector3: return (Vector3.DOWN * 0.6 + outf.call(p)).normalized(), false, [eu, eu])
	for jj: int in [0, cols]:
		var c1 := []
		var c1i := []
		var cu := []
		for k in rws + 1:
			c1.append(outer[k][jj])
			c1i.append(inner[k][jj])
			cu.append(Vector2(float(jj) / cols, 1.0))
		b.group()
		b.grid([c1, c1i], func(_p: Vector3) -> Vector3: return Vector3(-s if jj == cols else s, -0.3, 0.2 if jj == cols else -1.0),
				false, [cu, cu])


# The tie: a knot (a rounded wedge, wider at its top) at his throat between the collar's points, and the blade from
# under it down his shirt front to a point at his waist, hidden under the vest below the V. UV.x across (-1..1), UV.y
# down it (metres, for the stripe).
const KNOT_TOP := 1.904
const KNOT_BOT := 1.858
static func _tie(b) -> void:
	# the knot
	var rings := []
	var nk := 7
	for i in nk + 1:
		var t := float(i) / nk
		var y := lerpf(KNOT_TOP, KNOT_BOT, t)
		var hw := lerpf(0.0215, 0.0125, t * t)
		var hd := lerpf(0.0062, 0.0042, t)
		var c := neck_at(y, 0.0105 + hd * 0.6 + 0.004 * t, 0.0)
		c = _outside(c, 0.0085 + hd)
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			var cx := cos(a)
			var sz := sin(a)
			var px := signf(cx) * pow(absf(cx), 0.6) * hw
			# (its face a little rounded, its back flat against the collar's band)
			var pz := sz * hd * (1.0 if sz > 0.0 else 0.6)
			ring.append(c + Vector3(px, 0.0, pz))
		rings.append(ring)
	b.group()
	b.tube(rings, true)
	# the blade: front and back faces and their edges, lying on his shirt
	var ys := []
	var y := 1.866
	while y > 1.47:
		ys.append(y)
		y -= 0.018 if y > 1.6 else 0.035
	ys.append(1.47)
	var front := []
	var back := []
	var uvs := []
	for yy: float in ys:
		var w := lerpf(0.0135, 0.034, smoothstep(1.865, 1.56, yy))
		var tipk := smoothstep(1.53, 1.47, yy)
		var fr := []
		var bk := []
		var uv := []
		for j in 5:
			var u := lerpf(-1.0, 1.0, j / 4.0)
			var x := u * w * (1.0 - tipk * (1.0 - absf(u)) * 0.0)
			# the point: the middle runs on down, the sides come in to it
			var yp := yy - tipk * 0.026 * (1.0 - absf(u))
			var d0 := 0.0022 + 0.0009 * (1.0 - u * u)
			fr.append(M.torso_front(yp, x * (1.0 - tipk * 0.5 * absf(u)), d0 + 0.0019))
			bk.append(M.torso_front(yp, x * (1.0 - tipk * 0.5 * absf(u)), d0))
			uv.append(Vector2(u, 1.866 - yy))
		front.append(fr)
		back.append(bk)
		uvs.append(uv)
	var fn := func(p: Vector3) -> Vector3: return M.torso_normal(clampf(p.y, 1.0, 1.85), M.front_a(clampf(p.y, 1.0, 1.85), p.x), 1.0)
	b.group()
	b.grid(front, fn, false, uvs)
	b.group()
	b.grid(back, func(p: Vector3) -> Vector3: return -fn.call(p), false, uvs)
	for jj: int in [0, 4]:
		var e := []
		var ei := []
		for i in front.size():
			e.append(front[i][jj])
			ei.append(back[i][jj])
		b.group()
		b.grid([e, ei], func(_p: Vector3) -> Vector3: return Vector3(1.0 if jj == 4 else -1.0, 0.0, 0.0))


# The badge: a little card on a clip, on the vest's left chest at (x, y).
static func _badge(b, y: float, x: float) -> void:
	var bc := M.torso_front(y, x, VEST_OFF + 0.0032)
	var bn := M.torso_normal(y, M.front_a(y, x), 1.0)
	var bup := (Vector3.UP - bn * Vector3.UP.dot(bn)).normalized()
	var bx := bup.cross(bn).normalized()
	var bb := Basis(-bx, bup, bn)
	var w := 0.021
	var hh := 0.03
	var th := 0.0012
	# the clip over its top
	b.paint(Color(1, 1, 1, 1), P_METAL)
	_box(b, bc + bup * (hh + 0.004) + bn * 0.0012, bb, Vector3(0.0055, 0.008, 0.0016))
	b.paint(Color(1, 1, 1, 1), P_BADGE)
	b.group()
	for s: float in [1.0, -1.0]:
		var o := bc + bn * th * s
		var i0: int = b.add(o + bb * Vector3(-w, -hh, 0), Vector2(0 if s > 0 else 1, 1))
		var i1: int = b.add(o + bb * Vector3(w, -hh, 0), Vector2(1 if s > 0 else 0, 1))
		var i2: int = b.add(o + bb * Vector3(w, hh, 0), Vector2(1 if s > 0 else 0, 0))
		var i3: int = b.add(o + bb * Vector3(-w, hh, 0), Vector2(0 if s > 0 else 1, 0))
		b.tri(i0, i1, i2, bn * s)
		b.tri(i0, i2, i3, bn * s)
		b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BADGE)
	for e: Array in [[Vector3(-w, -hh, 0), Vector3(w, -hh, 0), -bup], [Vector3(w, -hh, 0), Vector3(w, hh, 0), -bx],
			[Vector3(w, hh, 0), Vector3(-w, hh, 0), bup], [Vector3(-w, hh, 0), Vector3(-w, -hh, 0), bx]]:
		var a0 := bc + bb * (e[0] as Vector3)
		var a1 := bc + bb * (e[1] as Vector3)
		b.group()
		b.grid([[a0 + bn * th, a1 + bn * th], [a0 - bn * th, a1 - bn * th]], func(_p: Vector3) -> Vector3: return e[2])


# A slim steel watch on the wrist (side): a link bracelet round it, the case on the back of the wrist (palm down at rest:
# the arm's top), its dark face.
# (Dec 17, Ted: "slightly increase the watch-face size": the case and face WATCH_K bigger, the bracelet a little wider)
const WATCH_X := 0.94
const WATCH_K := 1.25
static func _watch(b, side: float) -> void:
	b.paint(Color(1, 1, 1, 1), P_METAL)
	_arm_ring(b, side, [[WATCH_X - 0.0098, -0.001], [WATCH_X - 0.0088, 0.0026], [WATCH_X + 0.0088, 0.0026], [WATCH_X + 0.0098, -0.001]], 20)
	var top := M.arm_point(side, WATCH_X, 0.0, 0.0)
	var c := M.arm_center(side, WATCH_X)
	var up := (top - c).normalized()
	var along := Vector3(side, 0, 0)
	var k := WATCH_K
	_lathe(b, top + up * 0.001, up, along, [[0.0, 0.0], [0.0135 * k, 0.0], [0.0145 * k, 0.0022], [0.0138 * k, 0.0046], [0.0118 * k, 0.0054], [0.0, 0.0054]], 22)
	# the crown, at the side toward his hand
	_lathe(b, top + up * 0.0028 + along * 0.0142 * k, along, up, [[0.0, 0.0], [0.0022, 0.0], [0.0022, 0.003], [0.0, 0.003]], 8)
	b.paint(Color(1, 1, 1, 1), P_WATCH)
	_lathe(b, top + up * 0.0064, up, along, [[0.0, -0.0004], [0.0112 * k, -0.0004], [0.0112 * k, 0.0003], [0.0, 0.0003]], 22, true)


# ================================================================ the legs: slim tailored trousers and monk-strap shoes

const STRAIGHT := [[1.2, 0.0], [1.06, 0.0], [0.95, 0.12], [0.78, 0.122], [0.58, 0.118], [0.36, 0.113], [0.12, 0.11]]


static func _smaxf(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# A point of a trouser leg at y, `a` round from the front toward his outside: never closer than `table`(y) to the
# leg's line, and always `off` off the leg.
static func _trouser_pt(side: float, y: float, a: float, extra := 0.0, table := STRAIGHT, off := 0.009) -> Vector3:
	var c := M.leg_center(side, y)
	var p := M.leg_point(side, y, a, 0.0)
	var dv := p - c
	dv.y = 0.0
	var dist := dv.length()
	var dir := dv / maxf(dist, 1e-5)
	var r := _smaxf(dist + off, K.curve(table, y), 0.008) + extra
	return c + dir * r


static func _trouser_ring(side: float, y: float, n: int, extra := 0.0, table := STRAIGHT, off := 0.009) -> Array:
	var ring := []
	for j in n:
		ring.append(_trouser_pt(side, y, TAU * j / n, extra, table, off))
	return ring


# His trouser legs (garment_kit.gd's trouser leg, the same idea: Dec 14, "they hug the legs like leggings"): close at
# the seat and thigh, then falling straight from the knee to the hem (hang), a light break over the shoe (a few soft
# folds in front, the hem lower behind), a pressed crease down the front and back of each leg (_crease, added along the
# leg's own outward direction), the hem turned in. First guesses, all of them.
const SLACKS := {"hem": 0.114, "ease_top": 0.009, "ease_knee": 0.019, "hang": 0.079, "taper": 0.93, "stack": 0.0032,
		"knee": 0.0016, "drop": 0.013, "fold_h": 0.14}


static func _crease(y: float, a: float) -> float:
	var aw := wrapf(a, -PI, PI)
	var press := smoothstep(1.06, 0.92, y) * smoothstep(0.1, 0.2, y)
	return press * (0.0034 * exp(-pow(aw / 0.11, 2.0)) + 0.0016 * exp(-pow((absf(aw) - PI) / 0.14, 2.0)))


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	var n := 26
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		var o: Dictionary = SLACKS.merged({"phase": 0.8 if side > 0.0 else 2.2})
		var hem: float = o["hem"]
		var drop: float = o["drop"]
		var rings := []
		for y: float in GK.trouser_ys(M, M.LEG_TOP, hem, float(o["fold_h"]), true):
			var ring := []
			for j in n:
				var a := TAU * j / n
				var yy := y
				if y < hem + 0.06:
					yy = y - drop * smoothstep(hem + 0.06, hem, y) * (0.5 - 0.5 * cos(a))
				ring.append(GK.trouser_pt(M, side, yy, a, o, _crease(yy, a)))
			rings.append(ring)
		# the hem turned in: a short lip back up inside
		for e: Array in [[0.0, -0.0035], [0.012, -0.0045]]:
			var ring := []
			for j in n:
				var a := TAU * j / n
				ring.append(GK.trouser_pt(M, side, hem + float(e[0]) - drop * (0.5 - 0.5 * cos(a)), a, o, float(e[1])))
			rings.append(ring)
		b.tube(rings, false)
		_monk(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# A double monk-strap dress shoe along the foot (heel at SHOE_Z0, toe at SHOE_Z1): a sleek last (rings round it, the
# ends closed round, a slim chiselled toe), a sole and heel under it, two straps over the instep buckled on the outside.
const SHOE_Z0 := -0.127
const SHOE_Z1 := 0.226
const SHOE_W := [[0.0, 0.034], [0.2, 0.038], [0.45, 0.045], [0.62, 0.048], [0.78, 0.045], [0.9, 0.036], [1.0, 0.022]]
const SHOE_TOP := [[0.0, 0.08], [0.1, 0.095], [0.28, 0.101], [0.42, 0.097], [0.58, 0.078], [0.74, 0.06], [0.88, 0.049], [1.0, 0.037]]
const SOLE_TOP := [[0.0, 0.03], [0.22, 0.03], [0.3, 0.022], [0.45, 0.017], [0.6, 0.0135], [1.0, 0.012]]
const STRAP_T := [0.5, 0.585]     # where along the shoe the two straps cross the instep


static func _shoe_end(t: float) -> float:
	return pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)


# A point on the shoe's upper: t along (0 heel, 1 toe), a round (0 his left side, PI / 2 the top), `off` out.
static func _shoe_pt(side: float, t: float, a: float, off := 0.0) -> Vector3:
	var x0 := M.HIP_X * side
	var z := lerpf(SHOE_Z0, SHOE_Z1, t)
	var re := _shoe_end(t)
	var w := K.curve(SHOE_W, t) * re + 0.0004 + off
	var top := K.curve(SHOE_TOP, t)
	var bot := K.curve(SOLE_TOP, t) - 0.001
	var mid := (top + bot) * 0.5
	var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004 + off
	var xin := 0.004 * smoothstep(0.5, 1.0, t)
	var cx := cos(a)
	var sy := sin(a)
	var e := 2.0 / 2.7
	var px := signf(cx) * pow(absf(cx), e) * w
	var py := signf(sy) * pow(absf(sy), e if sy > 0.0 else 0.45) * hh
	return Vector3(x0 + px - xin * side, mid + py, z)


static func _monk(b, side: float) -> void:
	var nr := 26
	var ns := 18
	var rings := []
	var srings := []
	for i in nr + 1:
		var t := float(i) / nr
		t = 0.5 - 0.5 * cos(t * PI)
		var ring := []
		for j in ns:
			ring.append(_shoe_pt(side, t, TAU * j / ns))
		rings.append(ring)
		var x0 := M.HIP_X * side
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := _shoe_end(t)
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var sw := K.curve(SHOE_W, t) * re + 0.003 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s0 := 0.0 + 0.01 * arch
		var s1 := K.curve(SOLE_TOP, t) + 0.0015
		var sring := []
		for j in 10:
			var corner: Vector2 = [Vector2(1, -1), Vector2(1, -0.2), Vector2(1, 0.6), Vector2(0.92, 1), Vector2(0.5, 1),
					Vector2(-0.5, 1), Vector2(-0.92, 1), Vector2(-1, 0.6), Vector2(-1, -0.2), Vector2(-1, -1)][j]
			sring.append(Vector3(x0 + corner.x * sw - xin * side, lerpf(s0, s1, corner.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SHOE)
	b.tube(rings, true)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_SHOE)
	b.tube(srings, true)
	# the straps: from low on the inside over the instep to the outside, a buckle there
	var a_in := PI - 0.35 if side > 0.0 else 0.35          # (his inside: toward his middle)
	var a_out := 0.3 if side > 0.0 else PI - 0.3
	for st: float in STRAP_T:
		var rows := []
		for k in 3:
			var t := st + lerpf(-0.022, 0.022, k / 2.0)
			var row := []
			for j in 11:
				var a := lerpf(a_in, a_out, j / 10.0)
				var lift := 0.0019 * (1.0 if k == 1 else 0.6)
				row.append(_shoe_pt(side, t, a, lift))
			rows.append(row)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_LEATHER)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - M.HIP_X * side, p.y - 0.05, 0.0))
		# the buckle: a brushed silver frame on the outside, its prong across
		var bc := _shoe_pt(side, st, a_out, 0.0036)
		var on := Vector3(side, 0.25, 0.0).normalized()
		var bs := Basis(Vector3(0, 0, 1), on.cross(Vector3(0, 0, 1)).normalized(), on)
		b.paint(Color(1, 1, 1, 1), P_METAL)
		_box(b, bc, bs, Vector3(0.0105, 0.0075, 0.0013))


# (gloat_imp.gd's trainers; his own shoes are _monk's.) A sneaker along the foot (heel at SN_Z0, toe at SN_Z1): rings
# round it (a rounded box, ends closed round), a thick cupsole under it. `high`: a high-top (its collar up round the
# ankle). UV.x round (0..1), UV.y along (0 heel, 1 toe).
const SN_Z0 := -0.13
const SN_Z1 := 0.228
const SN_W := [[0.0, 0.037], [0.2, 0.041], [0.45, 0.048], [0.62, 0.052], [0.78, 0.05], [0.9, 0.043], [1.0, 0.03]]
const SN_W_HIGH := [[0.0, 0.043], [0.2, 0.046], [0.45, 0.049], [0.62, 0.052], [0.78, 0.05], [0.9, 0.043], [1.0, 0.03]]
const SN_TOP := [[0.0, 0.1], [0.12, 0.114], [0.3, 0.11], [0.45, 0.097], [0.6, 0.079], [0.75, 0.066], [0.9, 0.057], [1.0, 0.047]]
const SN_TOP_HIGH := [[0.0, 0.172], [0.12, 0.178], [0.3, 0.168], [0.42, 0.142], [0.55, 0.094], [0.7, 0.07], [0.9, 0.058], [1.0, 0.048]]
const SN_SOLE := [[0.0, 0.036], [0.3, 0.032], [0.6, 0.03], [0.85, 0.03], [1.0, 0.032]]


static func _sneaker(b, side: float, high: bool) -> void:
	var x0 := M.HIP_X * side
	var nr := 26
	var ns := 18
	var rings := []
	var srings := []
	var wt: Array = SN_W_HIGH if high else SN_W
	var tt: Array = SN_TOP_HIGH if high else SN_TOP
	for i in nr + 1:
		var t := float(i) / nr
		t = 0.5 - 0.5 * cos(t * PI)
		var z := lerpf(SN_Z0, SN_Z1, t)
		var re := pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 6.0), 0.0), 0.5)
		var w := K.curve(wt, t) * re + 0.0004
		var top := K.curve(tt, t)
		var bot := K.curve(SN_SOLE, t) - 0.004
		var mid := (top + bot) * 0.5
		var hh := (top - bot) * 0.5 * lerpf(0.45, 1.0, re) + 0.0004
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			var cx := cos(a)
			var sy := sin(a)
			var px := signf(cx) * pow(absf(cx), 0.7) * w
			var py := signf(sy) * pow(absf(sy), 0.7 if sy > 0.0 else 0.4) * hh
			ring.append(Vector3(x0 + px, mid + py, z))
		rings.append(ring)
		# the cupsole: a rounded slab, proud of the upper all round, the toe's bumper turned up
		var sw := K.curve(wt, t) * re + 0.0045 * lerpf(0.4, 1.0, re)
		var s1 := K.curve(SN_SOLE, t) + 0.004 * smoothstep(0.85, 1.0, t)
		var sring := []
		for j in 12:
			var corner: Vector2 = [Vector2(1, -1), Vector2(1.04, -0.5), Vector2(1.05, 0.1), Vector2(1.03, 0.7), Vector2(0.94, 1),
					Vector2(0.4, 1.02), Vector2(-0.4, 1.02), Vector2(-0.94, 1), Vector2(-1.03, 0.7), Vector2(-1.05, 0.1),
					Vector2(-1.04, -0.5), Vector2(-1, -1)][j]
			sring.append(Vector3(x0 + corner.x * sw, lerpf(0.0, s1, corner.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SHOE)
	b.tube(rings, true)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_SHOE)
	b.tube(srings, true)


# ================================================================ his wings: the feather kit, white with circuit traces

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var pal := {}
	for k in ["wing_white", "wing_ivory", "wing_shade", "trace", "tip", "metal"]:
		pal[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	var mat := K.material("sysop_wing", WING_SHADER, pal)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(BP.WING_ROOT.x * side, BP.WING_ROOT.y, BP.WING_ROOT.z)
		n.add_child(wing)
		var meshes: Array = BP._wing_meshes(side)
		var joints := [Vector3.ZERO, BP._wj(BP.G_ELBOW, side), BP._wj(BP.G_WRIST, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


# (boop.gd's feather meshes: UV.x across the vane -1..1, UV.y along it 0 root .. 1 tip, UV2 (seed, length), CUSTOM0.w the
# kind: 0 primaries, 1 secondaries, 2 coverts, 3 the leading edge; COLOR.b how deep in the wing.)
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 wing_white_col; uniform vec3 wing_ivory_col; uniform vec3 wing_shade_col; uniform vec3 trace_col;
uniform vec3 tip_col; uniform vec3 metal_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

uint hu(uint x) { x ^= x >> 16u; x *= 2246822519u; x ^= x >> 13u; x *= 3266489917u; x ^= x >> 16u; return x; }
float h1(float n) { return float(hu(uint(int(floor(n * 97.0 + 0.5)) + 4096)) & 65535u) / 65535.0; }
float line(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float deep = vc.b;
	vec3 col;
	float trace = 0.0;
	float silver = 0.0;
	if (kind > 2.5) {
		col = mix(wing_white_col, wing_ivory_col, 0.15);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, smoothstep(0.25, 0.9, fwidth(sp.x)));
	} else {
		float av = abs(v);
		col = mix(wing_white_col, wing_ivory_col, (1.0 - smoothstep(0.0, 0.5, u)) * 0.5);
		if (!FRONT_FACING) { col = mix(col, wing_shade_col, 0.2 + 0.25 * deep); }
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.04 * barbs;
		// the quill: a fine silver line
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.8, 0.97, u));
		silver = max(silver, rl * 0.6);
		// circuit traces: two lines either side of the quill, running out along the vane, stepping out at 45 degrees
		// once or twice and ending in a little pad (the big feathers only; faded where they would shimmer)
		if (kind < 1.5) {
			float k1 = h1(seed * 7.0);
			for (int t = 0; t < 2; t++) {
				float side = t == 0 ? 1.0 : -1.0;
				float off = 0.32 + 0.2 * h1(seed * 13.0 + float(t));
				float step_u = 0.35 + 0.3 * k1;
				// the line's distance from the quill: off, then a 45-degree jog out to off + 0.22 after step_u
				float jog = clamp((u - step_u) * len * 9.0, 0.0, 0.22);
				float want = off + jog;
				float dv = v * side - want;
				float on = line(dv, 0.035) * smoothstep(0.12, 0.2, u) * (1.0 - smoothstep(0.84, 0.86, u));
				// the pad at its end
				vec2 pd = vec2((v * side - want) * 1.0, (u - 0.85) * len * 6.0);
				float pad = 1.0 - smoothstep(0.06, 0.06 + 2.0 * fwidth(pd.x), length(pd));
				trace = max(trace, max(on, pad));
			}
			trace *= 1.0 - smoothstep(0.25, 0.6, fwidth(v) * 12.0);
			// silver tips
			silver = max(silver, smoothstep(0.88, 0.97, u) * (kind < 0.5 ? 0.7 : 0.5));
		}
		col *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.06 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.04 * h1(seed * 29.0);
	}
	col = mix(col, mix(tip_col, metal_col, 0.5), silver);
	col = mix(col, trace_col * 0.85, trace * 0.75);
	// a soft pulse travelling out along the traces: one every 5 s, gentle
	float pulse = exp(-pow(abs((fract(TIME * 0.2 - seed * 0.13) - u) * 6.0), 2.0));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.82, 0.35, silver);
	METALLIC = silver * 0.55;
	SPECULAR = 0.3;
	EMISSION = pow(trace_col, vec3(2.2)) * trace * (0.12 + 0.35 * pulse);
	BACKLIGHT = vec3(0.29, 0.3, 0.32) * (1.0 - silver);
}
"""


# ================================================================ the material

static func material(skin: String, two_sided := false) -> ShaderMaterial:
	# (a Color sent to a vec3 uniform arrives linearised: send it as seen, the shader turns it linear once)
	var params := {"skin_col": Color(skin).linear_to_srgb()}
	for k in PALETTE:
		if k != "skin" and not str(k).begins_with("wing") and k != "trace" and k != "tip":
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	return K.material("sysop_body3" + ("b" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 shirt_col; uniform vec3 stripe_col; uniform vec3 shirt_shade_col;
uniform vec3 tie_col; uniform vec3 tie_stripe_col;
uniform vec3 vest_col; uniform vec3 vest_dark_col; uniform vec3 fleck_col;
uniform vec3 trouser_col; uniform vec3 trouser_dark_col;
uniform vec3 suede_col; uniform vec3 suede_dark_col; uniform vec3 strap_col; uniform vec3 sole_col; uniform vec3 metal_col;
uniform vec3 badge_col; uniform vec3 badge_band_col; uniform vec3 duck_col; uniform vec3 beak_col;
uniform vec3 watch_face_col; uniform vec3 glance_col;
varying vec3 rp;
varying float part;
varying vec4 vc;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
}

uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
float aa(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
// fine stripes (1 on a stripe), faded to their average before they shimmer
float stripes(float x, float duty) {
	float fw = fwidth(x);
	return mix(1.0 - step(duty, fract(x)), duty, smoothstep(0.2, 0.6, fw));
}
// rib: 0..1 ridges, faded to 0.5 where too fine
float rib(float x) {
	float r = 0.5 + 0.5 * sin(x);
	return mix(r, 0.5, smoothstep(0.3, 1.0, fwidth(x) / 3.0));
}

// ---- the vest's shape (sysop_seraph.gd _vest_d, line for line): > 0 inside it
float vest_d(vec3 p) {
	float ax = abs(p.x);
	float th = atan(ax, p.z);
	float dv = 1.0;
	if (th < 1.3) { dv = (ax - 0.27 * (p.y - 1.635)) * 0.965; }
	float zc = -0.006 + 0.012 * (p.y - 1.84) / 0.2;
	float dt = max(length(vec2(p.x, (p.z - zc) / 1.05)) - 0.112, 1.868 - p.y);
	float ph = 1.5707963 - th;
	float e = length(vec2(ph / 0.6, (p.y - 1.772) / 0.1));
	float da = (e - 1.0) * 0.1;
	float e2 = length((vec3(ax, p.y, p.z) - vec3(0.205, 1.80, -0.005)) / vec3(0.101, 0.118, 0.12));
	da = min(da, (e2 - 1.0) * 0.1);
	return min(min(dv, dt), da);
}

// the shirt's cloth: white with a fine sky-blue pinstripe, `s` across the stripes (metres round)
vec3 shirt_cloth(float s) {
	float st = stripes(s * 230.0, 0.22);
	return mix(shirt_col, stripe_col, 0.7 * st);
}

// navy trouser twill at p
vec3 twill(vec3 p) {
	float w = (p.y * 0.7 + p.x + p.z) * 1500.0;
	float tw = rib(w);
	return trouser_col * (0.92 + 0.08 * tw) * (0.95 + 0.08 * n3(p * 70.0));
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.55;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float ax = abs(rp.x);
	if (part < 0.5) {
		c = skin_col * (0.985 + 0.03 * n3(rp * 140.0));
		c = mix(c, c * vec3(1.02, 0.93, 0.9), 0.4 * smoothstep(1.07, 1.1, ax));
	} else if (part < 1.5) {
		rough = 0.74;
		spec = 0.32;
		if (vc.a > 0.9) {
			// ---- the torso: the shirt above his waist, the trousers' hips below it
			float ang = atan(rp.x, rp.z + 0.01);
			if (rp.y < 1.395) {
				c = twill(rp);
				rough = 0.84;
				spec = 0.22;
				// the waistband's lower seam, the fly's stitched J, slanted side pockets, welt pockets behind
				c *= 1.0 - 0.22 * lin(rp.y - 1.358, 0.0011);
				if (rp.z > 0.0) {
					float fx = 0.022 - 0.022 * smoothstep(1.06, 0.99, rp.y);
					float fly = lin(rp.x + fx, 0.0008) * step(0.985, rp.y) * step(rp.y, 1.358);
					fly = max(fly, lin(rp.x, 0.0007) * step(rp.y, 1.358));
					c *= 1.0 - 0.3 * fly;
					float pk = seg(vec2(ax, rp.y), vec2(0.128, 1.358), vec2(0.188, 1.235));
					c *= 1.0 - 0.35 * lin(pk, 0.0011) * step(rp.z, 0.2);
				} else {
					float wl = lin(rp.y - 1.262, 0.0012) * step(0.045, ax) * step(ax, 0.128);
					c *= 1.0 - 0.3 * wl;
				}
				// the belt loops (under the vest's hem, seen as he moves)
				float lp = min(abs(abs(ang) - 0.9), abs(abs(ang) - 2.4));
				c *= 1.0 - 0.18 * (1.0 - smoothstep(0.03, 0.05, lp)) * step(1.358, rp.y);
			} else {
				c = shirt_cloth(ang * 0.17);
				// the placket and its buttons down his front (seen beside the tie in the vest's V)
				float pl = lin(rp.x + 0.012, 0.0008) + lin(rp.x - 0.012, 0.0008);
				c *= 1.0 - 0.12 * pl * step(0.0, rp.z);
				float by = fract((rp.y - 1.6) / 0.085);
				float btn = 1.0 - smoothstep(0.0042, 0.0052, length(vec2(rp.x, (by - 0.5) * 0.085)));
				c = mix(c, shirt_shade_col * 0.95, btn * step(0.0, rp.z));
				// (a soft fold where it's tucked)
				c *= 1.0 - 0.1 * smoothstep(1.43, 1.395, rp.y);
			}
		} else if (vc.a > 0.55 && vc.a < 0.75) {
			// an arm: the sleeve to the roll, the forearm bare beyond; soft creases toward the roll and at the elbow
			if (ax > 0.69) {
				c = skin_col * (0.985 + 0.03 * n3(rp * 140.0));
				rough = 0.55;
				spec = 0.35;
			} else {
				float phi = atan(rp.y - 1.8213, rp.z);
				c = shirt_cloth(phi * 0.055);
				float cr = n3(vec3(ax * 60.0, rp.y * 90.0, rp.z * 90.0));
				c *= 1.0 - 0.08 * smoothstep(0.5, 0.65, ax) * smoothstep(0.45, 0.75, cr);
			}
		} else if (vc.a < 0.4) {
			// a rolled cuff: the stripes on its outside, a band of the plain inside showing at its top
			float phi = atan(rp.y - 1.8213, rp.z);
			c = shirt_cloth(phi * 0.055);
			float m = abs(ax - (0.69 - 0.03));
			c = mix(c, shirt_col, 1.0 - smoothstep(0.007, 0.0095, m));
			c *= 0.94 + 0.06 * n3(rp * 400.0);
		} else {
			// the collar: its band plain (UV.y -1); a leaf (UV.y 0 its fold .. 1 its edge) rolled at the fold, a topstitch
			// line near its edge and its edge's underside darker, so white on white it still reads
			c = shirt_cloth(atan(rp.x, rp.z) * 0.09);
			rough = 0.7;
			if (UV.y > -0.5) {
				float v = UV.y;
				c *= 1.0 - 0.16 * smoothstep(0.16, 0.0, v);
				c *= 1.0 - 0.3 * lin(v - 0.84, 0.018);
				c *= 1.0 - 0.32 * smoothstep(0.93, 1.0, v);
				if (!FRONT_FACING) { c *= 0.62; }
			} else {
				c *= 0.9;
			}
		}
	} else if (part < 2.5) {
		// ---- the trouser legs: navy twill, the crease catching the light a touch
		c = twill(rp);
		rough = 0.82;
		spec = 0.25;
	} else if (part < 3.5) {
		if (vc.a > 0.75) {
			// ---- suede: soft, matt, its nap mottled; darker toward the welt and the toe's tip
			float nap = n3(rp * 900.0) * 0.6 + n3(rp * 260.0) * 0.4;
			c = mix(suede_dark_col, suede_col, 0.72 + 0.28 * nap);
			c *= 1.0 - 0.18 * smoothstep(0.03, 0.017, rp.y);
			rough = 0.95;
			spec = 0.12;
			// the vamp's seam round the instep
			float zl = rp.z;
			float xc = rp.x - sign(rp.x) * 0.145303;
			c *= 1.0 - 0.25 * lin(length(vec2(xc * 1.25, zl - 0.13)) - 0.05, 0.0008) * step(0.05, rp.y);
		} else {
			// the leather sole and heel: dark, a stitched welt line round its top
			c = sole_col * (0.92 + 0.12 * n3(rp * 500.0));
			float zl = fract(rp.z * 260.0);
			c = mix(c, sole_col * 1.6, lin(zl - 0.5, 0.18) * smoothstep(0.009, 0.013, rp.y) * 0.5);
			rough = 0.55;
			spec = 0.35;
		}
	} else if (part < 4.5) {
		// the monk straps: smooth polished leather
		c = strap_col * (0.92 + 0.12 * n3(rp * 300.0));
		rough = 0.35;
		spec = 0.5;
	} else if (part < 5.5) {
		c = metal_col * (0.92 + 0.1 * n3(vec3(rp.x * 900.0, rp.y * 40.0, rp.z * 40.0)));
		rough = 0.3;
		metal = 0.85;
	} else if (part < 6.5) {
		// ---- the tie: navy silk, a fine sky-blue stripe running down to his right at 45 degrees
		float d = (rp.y + rp.x) * 180.0;
		float s = stripes(d, 0.16);
		c = mix(tie_col, tie_stripe_col, 0.7 * s);
		c *= 0.95 + 0.07 * n3(rp * 600.0);
		rough = 0.38;
		spec = 0.55;
	} else if (part < 7.5) {
		// ---- the badge: a white card, a sky band across the top with a halo-and-wings mark, a photo silhouette,
		// a barcode, a green light, and a tiny yellow duck in the corner
		if (vc.a < 0.75 || !FRONT_FACING) {
			c = badge_col * 0.9;
		} else {
			vec2 q = UV;
			c = badge_col;
			if (q.y < 0.24) {
				c = badge_band_col;
				vec2 m = vec2((q.x - 0.5) * 6.0, (q.y - 0.12) * 8.6);
				float halo = lin(length(m * vec2(1.0, 2.6) - vec2(0.0, -0.9) * vec2(1.0, 2.6)) - 0.28, 0.06);
				float wl = 1.0 - smoothstep(0.0, 0.05, seg(vec2(abs(m.x), m.y), vec2(0.12, 0.15), vec2(0.75, -0.25)) - 0.08);
				c = mix(c, vec3(1.0), max(halo, wl));
			}
			vec2 ph = (q - vec2(0.5, 0.47)) / vec2(0.5, 0.3);
			if (abs(ph.x) < 0.62 && abs(ph.y) < 0.62) {
				c = vec3(0.82, 0.86, 0.9);
				float head = length(vec2(ph.x, ph.y + 0.12) * vec2(1.0, 0.85)) - 0.26;
				float body = (length(vec2(ph.x / 0.55, (ph.y - 0.66) / 0.4)) - 1.0) * 0.3;
				c = mix(c, vec3(0.55, 0.62, 0.7), aa(min(head, body)));
			}
			if (q.y > 0.8 && q.y < 0.93 && q.x > 0.14 && q.x < 0.7) {
				float bar = step(0.5, hi(ivec3(int(floor(q.x * 46.0)), 3, 7)));
				c = mix(c, vec3(0.1), bar);
			}
			float gl = 1.0 - smoothstep(0.035, 0.045, length((q - vec2(0.85, 0.72)) * vec2(1.0, 1.43)));
			c = mix(c, vec3(0.2, 0.85, 0.35), gl);
			emit += vec3(0.05, 0.45, 0.12) * gl * 0.6;
			// the duck: a body, a head, an orange beak
			vec2 dq = (q - vec2(0.84, 0.88)) * vec2(1.0, 1.43);
			float dk = min(length((dq - vec2(0.0, 0.01)) * vec2(1.0, 1.6)) - 0.05, length(dq - vec2(0.02, -0.04)) - 0.028);
			c = mix(c, duck_col, aa(dk));
			c = mix(c, beak_col, aa(length((dq - vec2(0.05, -0.04)) * vec2(1.0, 2.2)) - 0.014));
		}
		rough = 0.25;
		spec = 0.6;
	} else if (part < 8.5) {
		// ---- the vest: charcoal heather knit, fine vertical ribs; the cut edges ribbed in a darker, denser band
		float d = vest_d(rp);
		if (d < 0.0) { discard; }
		float ang = atan(rp.x, rp.z);
		c = vest_col * (0.9 + 0.12 * rib(ang * 150.0));
		float fl = n3(rp * 420.0);
		c = mix(c, fleck_col, 0.35 * smoothstep(0.62, 0.9, fl));
		c = mix(c, vest_dark_col, 0.3 * smoothstep(0.6, 0.85, n3(rp * 700.0 + 11.0)));
		float edge = 1.0 - smoothstep(0.0125, 0.0145, d);
		float hem = 1.0 - smoothstep(1.369, 1.372, rp.y);
		float band = max(edge, hem);
		float rb = rib(ang * 300.0);
		if (edge > 0.0 && hem < 0.5) {
			// (the neck and armhole bands' ribs run across them)
			rb = rib((rp.y * 0.7 + ax) * 1900.0);
		}
		c = mix(c, vest_dark_col * (0.88 + 0.2 * rb), band);
		// a soft shade under its edges, a seam line where the band joins the body
		c *= 1.0 - 0.18 * lin(d - 0.0135, 0.0009) * (1.0 - hem);
		c *= 1.0 - 0.18 * lin(rp.y - 1.3705, 0.0009);
		c *= 1.0 - 0.2 * smoothstep(0.003, 0.0, d);
		rough = 0.95;
		spec = 0.18;
		if (!FRONT_FACING) { c = vest_dark_col * 0.6; }
	} else if (part < 9.5) {
		// the watch's face: dark, steel hands, a soft cyan glance at twelve (steady)
		vec2 q = UV;
		c = watch_face_col;
		float r = length(q);
		float ticks = lin(fract(atan(q.y, q.x) / 6.2831853 * 12.0) - 0.5, 0.06) * step(0.72, r) * step(r, 0.9);
		c = mix(c, metal_col, ticks);
		c = mix(c, metal_col, aa(seg(q, vec2(0.0), vec2(0.0, 0.62)) - 0.04));
		c = mix(c, metal_col, aa(seg(q, vec2(0.0), vec2(0.42, -0.2)) - 0.05));
		float gl = 1.0 - smoothstep(0.07, 0.1, length(q - vec2(0.0, 0.82)));
		c = mix(c, glance_col, gl);
		emit += pow(glance_col, vec3(2.2)) * gl * 0.4;
		rough = 0.12;
		spec = 0.7;
	} else {
		c = duck_col;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
}
"""
