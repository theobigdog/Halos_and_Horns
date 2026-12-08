# The Pearly-gates Bouncer (angel; Dec 8, the Pearly-gates Bouncer / Hell's Receptionist pair). An ORIGINAL design
# from Ted's to-do ("goofy: shades and a clipboard"; the SDXL pictures in tools/previews/concepts/bouncer/ were mood
# only): heaven's big, broad, good-natured doorman. Not menacing: he smirks, he checks the list, he lets you in.
#   - his head (pearly_bouncer_head.gd): a shaved, polished head on the men's face (amari_head.gd's), a calm closed half-smile, wraparound
#     shades with a gold brow bar, a security earpiece with a coiled wire down the back of his neck;
#   - a crisp white dinner jacket on the tall men's figure (tall_figure_m.gd, M), cut broad: it stands off his chest
#     and falls straight from it, padded shoulders squaring the sleeve heads (the figure's tables are shared, so the
#     breadth is the jacket's); notch lapels piped in gold, gold piping down the cutaway fronts and round the hem, one
#     gold button, hip pocket flaps, a gold silk pocket square, a little haloed-wings pin on his left lapel, a gold
#     satin lining;
#   - a white shirt with a stand collar and points, a gold satin tie, white cuffs with gold cufflinks;
#   - white trousers with a pressed crease, falling straight to a break over two-tone spectator shoes (polished white,
#     gold wingtip caps and heels, brogue dots, dark soles with a raised heel);
#   - the guest list: a pearl clipboard in his left hand (rigid on the wrist, part of the upper), its gold clip holding
#     a list of names (checked off in gold, one crossed out in red) and a white quill with a gold nib;
#   - his crown (crown(), "pearly_halo"): a neat gold halo with two tiny stanchions and a red velvet rope across its
#     front (no entry without a reservation);
#   - feathered white angel wings tipped and veined in gold, in span sections (Arm, Forearm, Hand) for the articulated
#     wing system (the structure of the Lighthouse Keeper's, copied: a smooth leading edge, rows of coverts, the flight
#     feathers hanging from just behind the bones), broader and rounder.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one
# shader (SHADER) paints everything but his face and his wings from the rest position, part id, COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/pearly_bouncer_head.gd")

const NAME := "PearlyBouncer"
const LABEL := "Pearly-gates Bouncer"
const ROLE := "angel"
const CROWN := "pearly_halo"
const CROWN_LABEL := "Velvet-rope halo"
# (his skin as drawn: another man's upper or lower under his head takes it)
const PALETTE := {
	"skin": "#b58a70",
	"suit": "#f4eee2", "suit_shade": "#b8ad97", "shirt": "#f6f8fc",
	"gold": "#f3c350", "gold_dark": "#9a6a1c", "gold_hi": "#fff0b8",
	"tie": "#e9b437", "tie_hi": "#ffe08a", "lining": "#f1e6cc",
	"shoe": "#fbf8f0", "sole": "#3a2c26",
	"board": "#efe9de", "paper": "#fdfcf7", "ink": "#3a3f55", "red": "#c8323c",
	"feather": "#fffdf6",
	"lens": "#101219", "lens_tint": "#4a2f18", "wire": "#e4ddcf",
	"velvet": "#a0162a", "velvet_hi": "#e0485a",
}

# Part ids (CUSTOM0.w, SHADER). The head module's shades and earpiece use H.P_LENS, H.P_FRAME, H.P_WIRE.
const P_SKIN := 0.0
const P_SHIRT := 1.0       # COLOR.a: 1 the shirt, 0.5 the collar, 0.3 a cuff
const P_JACKET := 2.0      # COLOR.a: 1 the body, 0.8 a lapel (UV.x across it), 0.6 a sleeve, 0.5 a pocket flap (UV), 0.4 the roll
const P_GOLD := 3.0        # COLOR.a: 1 polished, 0.5 a button (UV its face), 0.3 piping
const P_TIE := 4.0
const P_TROUSER := 5.0     # UV.x round the leg (0 / 1 its front: the crease)
const P_SHOE := 6.0        # COLOR.a: 1 the upper, 0.5 the sole
const P_BOARD := 7.0       # COLOR.a: 1 the board, 0.5 the paper (UV)
const P_FEATHER := 8.0     # UV (across 0..1, along 0..1)
const P_SILK := 9.0

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(H.PALETTE["skin"])
	var m := material(skin, false)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
			K.put(sk, "PB_Shades", H.shades_mesh(), m)
			K.put(sk, "PB_Earpiece", H.earpiece_mesh(), m)
		"upper":
			K.put(sk, "PB_Body", _body_mesh(), m)
			K.put(sk, "PB_Jacket", _jacket_mesh(), material(skin, true))
			K.put(sk, "PB_Trims", _trims_mesh(), m)
			K.put(sk, "PB_Clipboard", _clipboard_mesh(), material(skin, true))
		"lower":
			K.put(sk, "PB_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _smaxf(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# The torso angle (M.torso_point's a) of a point near the torso.
static func _surf_a(p: Vector3) -> float:
	var y := clampf(p.y, M.CROTCH_Y, M.TOP_Y)
	var hw := K.curve(M._col(M.TORSO, 1), y)
	var hd := K.curve(M._col(M.TORSO, 2), y)
	var zc := K.curve(M._col(M.TORSO, 3), y)
	return atan2((p.z - zc) / hd, p.x / hw)


static func _surf_n(p: Vector3) -> Vector3:
	return M.torso_normal(clampf(p.y, 1.0, 1.94), _surf_a(p), 1.0)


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


# An ellipsoid at c in the frame `bs` (its columns the axes), radii r.
static func _ellipsoid(b, c: Vector3, bs: Basis, r: Vector3, lat := 6, lon := 10) -> void:
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3: return bs * (d * r))


# A domed gold button facing n (UV = its face, -1..1: SHADER rings it and pricks four holes).
static func _button(b, c: Vector3, n: Vector3, r: float) -> void:
	var nn := n.normalized()
	var x0 := Vector3.UP.cross(nn)
	if x0.length_squared() < 0.01:
		x0 = Vector3.RIGHT
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_GOLD)
	_lathe(b, c - nn * 0.002, nn, x0, [[0.0, 0.0], [r, 0.0], [r * 1.02, r * 0.22], [r * 0.9, r * 0.36], [r * 0.6, r * 0.42],
			[r * 0.001, r * 0.44]], 12, true)


# ================================================================ the body: shirt (the torso), wrists, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the torso is the shirt above his waist (only its front shows, between the lapels) and the trousers below
	b.paint(Color(1, 1, 1, 1), P_SHIRT)
	var base := b.v.size()
	M.torso(b, 48, 1.0, 0.0, 1.3, 1.9, false)    # (no caps: a flat lid at 1.9 would cut out through his shoulders)
	# up under the collar the shirt gathers in round his neck (the collar stands snug on it, not out on his shoulders)
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		var zc := M.neck_zc(p.y)
		var hv := Vector2(p.x, (p.z - zc) / 1.05)
		# (only in the jacket's opening: under the lapels it stays out on him, so no gap shows beneath their edges)
		var t := smoothstep(1.82, 1.865, p.y) * (1.0 - smoothstep(1.0, 1.3, atan2(absf(hv.x), hv.y)))
		if t <= 0.0:
			continue
		var rt := hv.length()
		var nr := lerpf(rt, minf(rt, H.neck_skin(p.y) + 0.003), t)
		hv *= nr / maxf(rt, 1e-5)
		b.v[i] = Vector3(hv.x, p.y, hv.y * 1.05 + zc)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TROUSER)
	M.torso(b, 24, 1.0, 0.0, M.CROTCH_Y, 1.3)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.arm_tube(b, side, 0.875, 0.985, 0.0, 16, false)
		b.group()
		M.hand(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ the jacket

const JD := 0.011              # the jacket's distance out from the shirt...
const JACKET_TOP := 1.912      # ...up to here round the back of his neck
const BUTTON_Y := 1.405        # the one button; the lapels roll from here
const HEM := 0.955
const NOTCH_Y := 1.795         # where the lapel's notch meets the collar
const PAD := 0.009             # the shoulder pads (on top of the sleeve heads)


# How far the jacket stands off the shirt at (y, a): a broad man's cut, standing off his chest and falling straight
# from it past the waist, a little fuller over his shoulder blades.
const FRONT_FILL := [[0.95, 0.006], [1.12, 0.006], [1.25, 0.011], [1.36, 0.019], [1.45, 0.024], [1.55, 0.022], [1.64, 0.017],
		[1.72, 0.013], [1.8, 0.008], [1.87, 0.002], [1.95, 0.0]]
static func jd(y: float, a: float) -> float:
	var s := sin(a)
	var front := smoothstep(0.15, 0.8, s)
	var back := smoothstep(0.2, 0.85, -s)
	return JD + K.curve(FRONT_FILL, y) * front + 0.004 * back * g(y - 1.68, 0.12)


# The front edges' half gap (x) by height: the V from the button up to the collar, the cutaway below it (negative
# at the button: the left front laps over the right).
const OX := [[0.955, 0.026], [1.02, 0.023], [1.08, 0.02], [1.14, 0.017], [1.22, 0.011], [1.3, 0.008], [1.37, -0.004], [1.405, -0.007],
		[1.44, 0.003], [1.5, 0.02], [1.58, 0.038], [1.66, 0.054], [1.74, 0.068], [1.81, 0.079], [1.87, 0.085], [1.92, 0.084]]
static func _ox(y: float) -> float:
	return K.curve(OX, y)


# A point on the jacket's surface at height y, torso angle a, `d` out from the shirt (below the hips: hanging straight
# from the hips' ring, flaring a little).
static func _jbody(y: float, a: float, d: float) -> Vector3:
	if y >= M.HIP_Y:
		return M.torso_out(y, a, d, 1.0)
	var p := M.torso_out(M.HIP_Y, a, d, 1.0)
	var fl := 0.012 * (M.HIP_Y - y) / 0.13
	var dir := Vector2(p.x, p.z + 0.01).normalized()
	return Vector3(p.x + dir.x * fl, y, p.z + dir.y * fl)


# The jacket's body at height y, s round him from his right front edge (0) by his back to his left front edge (1).
static func _jacket_up(s: float, y: float, extra := 0.0) -> Vector3:
	var ox := _ox(y)
	var ys := maxf(y, M.HIP_Y)
	var a := lerpf(M.front_a(ys, -ox), M.front_a(ys, ox) + TAU, s)
	# (inside the arms' foot loops it dips a little, as the figure's own skin does under the arm's root: the sleeve
	# grows out of the jacket's surface there, tangent to it, and must always cover it)
	var dip := M._root_dip(y, a) * 2.5
	var lap := 0.0028 * smoothstep(0.86, 1.0, s)          # (the left front lies over the right)
	return _jbody(y, a, jd(y, a) + extra + lap - dip)


static func _jacket_ys() -> Array:
	var out := [HEM]
	var y := HEM
	while y < JACKET_TOP - 0.004:
		var step := 0.034
		step = minf(step, lerpf(0.028, 0.009, g(y - 1.9, 0.04)))
		step = minf(step, lerpf(0.028, 0.013, g(y - BUTTON_Y, 0.05)))
		step = minf(step, lerpf(0.028, 0.016, g(y - 1.66, 0.08)))
		y = minf(y + step, JACKET_TOP)
		out.append(y)
	if out[-1] < JACKET_TOP:
		out.append(JACKET_TOP)
	return out


static func _jacket_mesh() -> ArrayMesh:
	if _cache.has("jacket"):
		return _cache["jacket"]
	var b := K.Bag.new()
	b.use(M.rule())
	# ---- the body: from the hem to round his neck, open down the front
	b.paint(Color(1, 1, 1, 1), P_JACKET)
	var cols := 64
	var grid := []
	for y: float in _jacket_ys():
		var row := []
		for j in cols + 1:
			row.append(_jacket_up(float(j) / cols, y))
		grid.append(row)
	b.grid(grid, func(p: Vector3) -> Vector3: return _surf_n(p) if p.y > M.HIP_Y else Vector3(p.x, 0.0, p.z + 0.01))
	# ---- the sleeves
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_JACKET)
		var rings := []
		for x: float in M.arm_xs(M.ARM_X0, 0.915):
			var ring := []
			for j in 24:
				ring.append(_sleeve_pt(side, x, TAU * j / 24.0))
			rings.append(ring)
		b.tube(rings, false)
		# the turned-in end, so the cuff's opening has a thickness
		b.group()
		var inner := []
		for e: Array in [[0.915, 0.0], [0.912, -0.0035], [0.895, -0.0045]]:
			var ring := []
			for j in 24:
				var phi := TAU * j / 24.0
				var p := _sleeve_pt(side, float(e[0]), phi)
				var c := M.arm_center(side, float(e[0]))
				ring.append(p + (p - c).normalized() * float(e[1]))
			inner.append(ring)
		b.tube(inner, false)
	# ---- the lapels and the collar, and the soft roll along their fold
	_collar(b)
	# ---- hip pocket flaps
	for side: float in [-1.0, 1.0]:
		_flap(b, side)
	_cache["jacket"] = b.commit()
	return _cache["jacket"]


# The sleeve at x, phi (from the top toward his front): grown out of the jacket at the root (the same distance out as
# the jacket's body where each part of the root's foot loop lies), padded over the shoulder, then a straight, roomy
# sleeve that no longer follows the arm's muscles, tapering to the cuff.
static func _sleeve_raw(side: float, x: float, phi: float) -> Vector3:
	var s := clampf((x - M.ARM_X0) / (M.ARM_JOIN - M.ARM_X0), 0.0, 1.0)
	var f: Array = M._foot(phi)
	var at_foot := jd(float(f[4].x), float(f[4].y))
	var d := lerpf(at_foot, 0.016, smoothstep(0.0, 1.0, s)) + 0.004 * smoothstep(0.4, 0.9, x)
	var top := pow(maxf(cos(phi), 0.0), 1.3)
	d += PAD * smoothstep(0.17, 0.25, x) * smoothstep(0.46, 0.3, x) * top
	return M.arm_point(side, x, phi, d)


const STIFF_X0 := 0.43
const STIFF_X1 := 0.915
static func _sleeve_pt(side: float, x: float, phi: float) -> Vector3:
	var here := _sleeve_raw(side, x, phi)
	var stiff := smoothstep(0.34, 0.45, x)
	if stiff <= 0.0:
		return here
	var c := M.arm_center(side, x)
	var r0 := (_sleeve_raw(side, STIFF_X0, phi) - M.arm_center(side, STIFF_X0)).length()
	var r1 := (_sleeve_raw(side, STIFF_X1, phi) - M.arm_center(side, STIFF_X1)).length()
	var a := lerpf(r0, r1, clampf((x - STIFF_X0) / (STIFF_X1 - STIFF_X0), 0.0, 1.0))
	if x < STIFF_X0:
		a = maxf(a, (here - c).length())
	var m := (M.arm_point(side, x, phi) - c).length() + 0.009
	var r := _smaxf(a, m, 0.006)
	# a soft crease inside the elbow
	var fold := 0.004 * pow(sin(clampf((x - 0.56) / 0.15, 0.0, 1.0) * PI * 2.5), 2.0) * smoothstep(0.54, 0.58, x) \
			* smoothstep(0.72, 0.68, x) * smoothstep(-0.4, 0.7, sin(phi))
	var stiffp := c + (here - c).normalized() * (r + fold)
	return here.lerp(stiffp, stiff)


# ---- the lapels and collar
# The line of the lapels' fold: up his left front edge from the button, round the back of his neck, down his right
# front edge. Each point: [point, across (out over the jacket, away from the opening), normal, width].
const LAPEL_W := [[1.405, 0.004], [1.44, 0.022], [1.5, 0.037], [1.58, 0.05], [1.66, 0.06], [1.74, 0.067], [1.8, 0.07]]
const COLLAR_W := 0.031
static func _lapel() -> Array:
	if _cache.has("lapel"):
		return _cache["lapel"]
	var pts := []
	var ys := [BUTTON_Y + 0.001, 1.45, 1.52, 1.6, 1.68, 1.76, 1.83, 1.875]
	for y: float in ys:
		pts.append(_jacket_up(1.0, y))
	for s: float in [0.9, 0.78, 0.64, 0.5, 0.36, 0.22, 0.1]:
		pts.append(_jacket_up(s, JACKET_TOP - 0.004))
	for k in ys.size():
		pts.append(_jacket_up(0.0, float(ys[ys.size() - 1 - k])))
	var path := K.spline(pts, 140)
	var n := path.size()
	var out := []
	for i in n:
		var p: Vector3 = path[i]
		var t := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var nrm := _surf_n(p)
		var across := nrm.cross(t).normalized()
		if across.dot(Vector3(signf(p.x), -1.0, 0.0)) < 0.0:
			across = -across
		var f := float(i) / (n - 1)
		var e := minf(f, 1.0 - f)
		var wl := K.curve(LAPEL_W, p.y)
		var notch := smoothstep(NOTCH_Y - 0.012, NOTCH_Y + 0.022, p.y) if e < 0.36 else 1.0
		var w := lerpf(wl, COLLAR_W, notch)
		out.append([p, across, nrm, w])
	# the across directions eased along the outline, so the outer edge (and its piping) runs as one clean curve
	for _pass in 6:
		var acr := []
		for i in n:
			var a0: Vector3 = out[maxi(i - 1, 0)][1]
			var a1: Vector3 = out[i][1]
			var a2: Vector3 = out[mini(i + 1, n - 1)][1]
			acr.append((a0 * 0.25 + a1 * 0.5 + a2 * 0.25).normalized())
		for i in n:
			out[i][1] = acr[i]
	_cache["lapel"] = out
	return out


# A line eased along itself (ends kept): takes out the little steps where a clamp or a turn kinks it.
static func _eased(pts: Array, passes: int) -> Array:
	var cur := pts.duplicate()
	for _pass in passes:
		var nxt := [cur[0]]
		for i in range(1, cur.size() - 1):
			nxt.append((cur[i - 1] as Vector3) * 0.25 + (cur[i] as Vector3) * 0.5 + (cur[i + 1] as Vector3) * 0.25)
		nxt.append(cur[-1])
		cur = nxt
	return cur


# A point on the lapel: along index i, v 0 (the fold) .. 1 (its outer edge), never closer than 3 mm to the jacket.
static func _lapel_pt(L: Array, i: int, v: float, lift := 0.0) -> Vector3:
	var e: Array = L[i]
	var p: Vector3 = e[0]
	var nrm: Vector3 = e[2]
	var q := p + (e[1] as Vector3) * (v * float(e[3])) + nrm * (0.003 + 0.0055 * pow(1.0 - v, 2.0) + lift)
	var a := _surf_a(q)
	var s := _jbody(clampf(q.y, 1.0, JACKET_TOP), a, jd(q.y, a))
	var sn := _surf_n(q)
	var d := (q - s).dot(sn)
	if d < 0.003 + lift:
		q += sn * (0.003 + lift - d)
	return q


static func _collar(b) -> void:
	var L := _lapel()
	b.group()
	b.paint(Color(1, 1, 1, 0.8), P_JACKET)
	var vs := [0.0, 0.1, 0.25, 0.45, 0.65, 0.82, 0.92, 1.0]
	var grid := []
	var uvs := []
	var along := 0.0
	for i in L.size():
		if i > 0:
			along += (L[i][0] as Vector3).distance_to(L[i - 1][0])
		var row := []
		var ur := []
		for v: float in vs:
			row.append(_lapel_pt(L, i, v))
			ur.append(Vector2(v, along))
		grid.append(row)
		uvs.append(ur)
	for c in vs.size():
		var col := []
		for i in grid.size():
			col.append(grid[i][c])
		col = _eased(col, 3)
		for i in grid.size():
			grid[i][c] = col[i]
	b.grid(grid, func(p: Vector3) -> Vector3: return _surf_n(p), false, uvs)
	# the soft roll along the fold, over the jacket's raw edge
	b.group()
	b.paint(Color(1, 1, 1, 0.4), P_JACKET)
	var roll := []
	for i in L.size():
		roll.append(_lapel_pt(L, i, 0.0) - (L[i][1] as Vector3) * 0.0016 - (L[i][2] as Vector3) * 0.0022)
	roll = _eased(roll, 3)
	b.round_tube(roll, L[0][2], 5, func(t: float) -> float:
		return 0.0043 * lerpf(0.45, 1.0, smoothstep(0.0, 0.06, minf(t, 1.0 - t))))
	# gold piping round the lapels' outer edge
	b.group()
	b.paint(Color(1, 1, 1, 0.3), P_GOLD)
	var pipe := []
	for i in L.size():
		pipe.append(_lapel_pt(L, i, 1.0, 0.0006))
	pipe = _eased(pipe, 3)
	b.round_tube(pipe, L[0][2], 5, func(t: float) -> float:
		return 0.0021 * lerpf(0.5, 1.0, smoothstep(0.0, 0.03, minf(t, 1.0 - t))))
	# and down the cutaway fronts from the button and round the hem
	var hp := []
	var ys: Array = _jacket_ys()
	var below := []
	for y: float in ys:
		if y < BUTTON_Y - 0.003:
			below.append(y)
	for k in range(below.size() - 1, -1, -1):
		hp.append(_jacket_up(1.0, float(below[k]), 0.001))
	for j in range(71, 0, -1):
		hp.append(_jacket_up(j / 72.0, HEM, 0.001) + Vector3(0, 0.0005, 0))
	for k in below.size():
		hp.append(_jacket_up(0.0, float(below[k]), 0.001))
	hp = _eased(hp, 2)
	b.group()
	b.round_tube(hp, Vector3.UP, 6, func(_t: float) -> float: return 0.0021)


# A hip pocket flap on `side` (UV (s, t): SHADER pipes its lower edge in gold and stitches round it).
static func _flap(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_JACKET)
	var fg := []
	var fuv := []
	var thc := 1.02
	for i in 5:
		var t := float(i) / 4.0
		var row := []
		var ur := []
		for j in 9:
			var s := float(j) / 8.0
			var drop := 0.004 * (1.0 - pow(absf(s - 0.5) * 2.0, 2.0))
			var y := lerpf(1.215, 1.172 - drop, t)
			var th := thc + lerpf(-0.24, 0.24, s)
			var a := PI * 0.5 - th
			var p := _jbody(y, a, jd(y, a) + 0.0035 + 0.0015 * t)
			row.append(Vector3(p.x * side, p.y, p.z))
			ur.append(Vector2(s, t))
		fg.append(row)
		fuv.append(ur)
	b.grid(fg, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01), false, fuv)


# ================================================================ the trims: collar, tie, cuffs, button, pocket square, pin

# A point on max(the torso, his neck) at height y, th round from his front toward his left, `off` out.
static func _neck_base(y: float, th: float, off: float) -> Vector3:
	var a := PI * 0.5 - th
	var zc := M.neck_zc(y)
	var pt := M.torso_point(minf(y, M.TOP_Y), a, 1.0)
	var v := Vector2(pt.x, (pt.z - zc) / 1.05)
	var rt := v.length()
	var rn := H.neck_skin(y)
	# (the torso's excess over the neck eased to a centimetre at most: across the trapezius it runs out toward his
	# shoulders, and a collar following it there would fan out through the jacket in a flat sheet)
	var ex := maxf(rt * (1.0 - smoothstep(1.872, 1.9, y)) - rn, 0.0)
	var r := rn + 0.01 * (1.0 - exp(-ex / 0.01))
	return Vector3(sin(th) * (r + off), y, zc + cos(th) * (r * 1.05 + off))


# the collar stands further off at the front, clear of his Adam's apple
static func _apple(th: float) -> float:
	return 0.003 * exp(-pow(th / 0.55, 2.0))


const COLLAR_GAP := 0.05        # the collar's opening at his throat (radians either side of the front)


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(M.rule())
	# ---- the shirt collar: a stand round his neck (lower at the front), its two points down over the tie's knot
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_SHIRT)
		var rows := []
		for k in 7:
			var v := float(k) / 6.0
			var row := []
			for j in 25:
				var th := lerpf(COLLAR_GAP, PI, float(j) / 24.0)
				var back := smoothstep(0.4, 2.2, th)
				var y0 := lerpf(1.86, 1.9, back)
				var y1 := lerpf(1.91, 1.94, back)
				var y := lerpf(y0, y1, v)
				var p := _neck_base(y, th, 0.0062 + 0.0012 * v + _apple(th))
				row.append(Vector3(p.x * side, p.y, p.z))
			rows.append(row)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - M.neck_zc(p.y)))
		# its inside (seen at the back of his neck, past the open front)
		var inner := []
		for k in 3:
			var v := float(k) / 2.0
			var row := []
			for j in 25:
				var th := lerpf(COLLAR_GAP, PI, float(j) / 24.0)
				var back := smoothstep(0.4, 2.2, th)
				var y := lerpf(lerpf(1.86, 1.9, back), lerpf(1.908, 1.938, back), v)
				var p := _neck_base(y, th, 0.0046 + _apple(th))
				row.append(Vector3(p.x * side, p.y, p.z))
			inner.append(row)
		b.grid(inner, func(p: Vector3) -> Vector3: return Vector3(-p.x, 0.0, M.neck_zc(p.y) - p.z))
		# its top edge rolled (a little thickness)
		var lip := []
		for j in 25:
			var th := lerpf(COLLAR_GAP, PI, float(j) / 24.0)
			var y1 := lerpf(1.91, 1.94, smoothstep(0.4, 2.2, th))
			var p := _neck_base(y1, th, 0.0074 + _apple(th))
			lip.append(Vector3(p.x * side, p.y, p.z))
		b.group()
		b.round_tube(lip, Vector3.UP, 5, func(_t: float) -> float: return 0.0017)
		# the point: from the collar's front edge out and down over his chest
		var pg := []
		for k in 5:
			var v := float(k) / 4.0
			var row := []
			for j in 5:
				var u := float(j) / 4.0
				# u 0 the collar's front edge .. 1 its outer side; v 0 its top .. 1 the point
				var top := Vector2(lerpf(0.016, 0.046, u), lerpf(1.905, 1.898, u))
				var tip := Vector2(lerpf(0.03, 0.04, u), lerpf(1.846, 1.858, u))
				var q := top.lerp(tip, v)
				var p := M.torso_front(q.y, q.x * side, 0.0035 + 0.003 * (1.0 - v) + 0.0016 * u, 1.0)
				var nb := _neck_base(q.y, atan2(absf(p.x), p.z - M.neck_zc(q.y)), 0.0088)
				var pz := lerpf(p.z, maxf(p.z, nb.z), smoothstep(1.85, 1.88, q.y))
				row.append(Vector3(p.x, p.y, pz))
			pg.append(row)
		b.group()
		b.grid(pg, func(p: Vector3) -> Vector3: return Vector3(0.0, 0.25, 1.0))
	# ---- the tie: a knot at his throat, the blade down his shirt and under the button
	b.paint(Color(1, 1, 1, 1), P_TIE)
	var kc := M.torso_front(1.896, 0.0, 0.0, 1.0)
	var kn := _neck_base(1.896, 0.0, 0.0068 + _apple(0.0))
	var knot := Vector3(0.0, 1.897, maxf(kc.z, kn.z) + 0.0052)
	b.group()
	# a neat four-in-hand knot: a rounded trapezoid, wide at the collar, narrowing into the blade
	b.blob(knot, 7, 12, func(d: Vector3) -> Vector3:
		var w := lerpf(0.0068, 0.0128, smoothstep(-0.9, 0.9, d.y))
		var sx := signf(d.x) * pow(absf(d.x), 0.6)
		var sy := signf(d.y) * pow(absf(d.y), 0.75)
		return Vector3(sx * w, sy * 0.0118, d.z * 0.0062 * (1.0 if d.z > 0.0 else 0.6)))
	var bp := []
	for y: float in [1.884, 1.85, 1.79, 1.72, 1.64, 1.56, 1.48, 1.41, 1.37]:
		bp.append(M.torso_front(y, 0.0, 0.0045 + 0.004 * smoothstep(1.86, 1.8, y) + 0.008 * smoothstep(1.83, 1.884, y), 1.0))
	var blade := K.spline(bp, 30)
	var bn := blade.size()
	b.group()
	b.sweep(blade, Vector3(0, 0, 1), 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (bn - 1)
		var a := TAU * j / 10.0
		var w := lerpf(0.0105, 0.031, smoothstep(0.0, 0.85, t))
		return Vector2(cos(a) * w, sin(a) * 0.0024 + 0.0012), true)
	# ---- shirt cuffs out of the sleeves, gold cufflinks on the outside
	for side: float in [-1.0, 1.0]:
		var rings := []
		for e: Array in [[0.895, 0.0085], [0.915, 0.0095], [0.94, 0.0095], [0.947, 0.0075], [0.948, 0.004], [0.945, 0.0005]]:
			var ring := []
			for j in 22:
				ring.append(M.arm_point(side, float(e[0]), TAU * j / 22.0, float(e[1])))
			rings.append(ring)
		b.group()
		b.paint(Color(1, 1, 1, 0.3), P_SHIRT)
		b.tube(rings, false)
		var phi := 0.25
		var cp := M.arm_point(side, 0.93, phi, 0.0105)
		var cn := (cp - M.arm_center(side, 0.93)).normalized()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		_ellipsoid(b, cp + cn * 0.002, Basis(Vector3(side, 0, 0), cn.cross(Vector3(side, 0, 0)).normalized(), cn), Vector3(0.0055, 0.0055, 0.0028), 4, 8)
	# ---- the button (the left front over the right)
	var bpos := _jacket_up(1.0, BUTTON_Y, 0.0) * Vector3(0, 1, 1) + Vector3(0.004, 0, 0)
	var bsurf := _jbody(BUTTON_Y, M.front_a(BUTTON_Y, 0.004), jd(BUTTON_Y, PI * 0.5) + 0.0028)
	_button(b, bsurf + Vector3(0, 0, 0.001), Vector3(0, 0.05, 1), 0.0098)
	# ---- the pocket square: gold silk, three peaks out of his breast pocket
	b.paint(Color(1, 1, 1, 1), P_SILK)
	var pk := [[0.075, 0.021], [0.093, 0.029], [0.112, 0.019]]
	for k in pk.size():
		var cx: float = pk[k][0]
		var ht: float = pk[k][1]
		var rows := []
		for i in 4:
			var t := float(i) / 3.0
			var row := []
			for j in 5:
				var u := float(j) / 4.0 * 2.0 - 1.0
				var x := cx + u * 0.012 * (1.0 - t * 0.92)
				var y := 1.625 + ht * t - 0.003 * absf(u)
				var a := M.front_a(y, x)
				row.append(_jbody(y, a, jd(y, a) + 0.0035 + 0.0015 * k + 0.002 * (1.0 - absf(u))))
			rows.append(row)
		b.group()
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0.1, 0.0, 1.0))
	# ---- the lapel pin: a little gold halo over two tiny wings, on his left lapel
	var L := _lapel()
	var li := 0
	var best := 1e9
	for i in L.size() / 2:
		var dy := absf((L[i][0] as Vector3).y - 1.705)
		if dy < best:
			best = dy
			li = i
	var pc := _lapel_pt(L, li, 0.5, 0.003)
	var pn: Vector3 = L[li][2]
	var pu := Vector3.UP - pn * Vector3.UP.dot(pn)
	pu = pu.normalized()
	var pr := pu.cross(pn).normalized()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	_torus(b, pc + pu * 0.011, pn.lerp(pu, 0.75).normalized(), 0.0068, 0.0015, 14, 5)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ellipsoid(b, pc + pr * s * 0.008 + pu * 0.002, Basis(pr.rotated(pn, s * 0.45), pu.rotated(pn, s * 0.45), pn), Vector3(0.008, 0.004, 0.0018), 4, 8)
	b.group()
	_ellipsoid(b, pc, Basis(pr, pu, pn), Vector3(0.0035, 0.0045, 0.0025), 4, 8)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# ================================================================ trousers and shoes

# The trousers fall straight: never closer than STRAIGHT(y) to the leg's line, and always 6 mm off the leg.
const STRAIGHT := [[1.2, 0.0], [1.06, 0.0], [0.95, 0.11], [0.78, 0.112], [0.58, 0.11], [0.36, 0.106], [0.12, 0.104]]


static func _trouser_pt(side: float, y: float, a: float, extra := 0.0) -> Vector3:
	var c := M.leg_center(side, y)
	var p := M.leg_point(side, y, a, 0.0)
	var dv := p - c
	dv.y = 0.0
	var dist := dv.length()
	var dir := dv / maxf(dist, 1e-5)
	var r := _smaxf(dist + 0.009, K.curve(STRAIGHT, y), 0.008) + extra
	# the pressed crease: a sharp ridge down the front (and a softer one behind) from the hip to the hem
	var aw := wrapf(a, -PI, PI)
	var press := smoothstep(1.02, 0.9, y)
	r += press * (0.0042 * exp(-pow(aw / 0.13, 2.0)) + 0.0022 * exp(-pow((absf(aw) - PI) / 0.16, 2.0)))
	return c + dir * r


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		var rings := []
		var ys := M.leg_ys(M.LEG_TOP, 0.13)
		for y: float in ys:
			var ring := []
			for j in 24:
				ring.append(_trouser_pt(side, y, TAU * j / 24.0))
			rings.append(ring)
		# the hem: breaking over the shoe's instep in front, lower behind; turned in
		for e: Array in [[0.0, 0.0], [0.0, -0.004]]:
			var ring := []
			for j in 24:
				var a := TAU * j / 24.0
				var yh := 0.087 + 0.022 * (0.5 + 0.5 * cos(a))
				ring.append(_trouser_pt(side, yh, a, float(e[1])))
			rings.append(ring)
		var ring_in := []
		for j in 24:
			var a := TAU * j / 24.0
			var yh := 0.087 + 0.022 * (0.5 + 0.5 * cos(a)) + 0.012
			ring_in.append(_trouser_pt(side, yh, a, -0.005))
		rings.append(ring_in)
		b.tube(rings, false)
		_shoe(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# A two-tone dress shoe along the foot (heel at -0.125, toe at 0.218), its top line, its sole: rings round it
# (a rounded box, the ends closed round), the sole a slab under it with a raised heel and a gap under the arch.
const SHOE_Z0 := -0.127
const SHOE_Z1 := 0.222
const SHOE_W := [[0.0, 0.034], [0.2, 0.038], [0.45, 0.046], [0.62, 0.05], [0.78, 0.047], [0.9, 0.039], [1.0, 0.026]]
const SHOE_TOP := [[0.0, 0.082], [0.1, 0.098], [0.28, 0.104], [0.42, 0.098], [0.58, 0.076], [0.74, 0.06], [0.88, 0.052], [1.0, 0.04]]
const SOLE_TOP := [[0.0, 0.026], [0.22, 0.026], [0.3, 0.02], [0.45, 0.016], [0.6, 0.013], [1.0, 0.012]]


static func _shoe_end(t: float) -> float:
	return pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)


static func _shoe(b, side: float) -> void:
	var x0 := M.HIP_X * side
	var nr := 26
	var ns := 18
	var rings := []
	var srings := []
	for i in nr + 1:
		var t := float(i) / nr
		t = 0.5 - 0.5 * cos(t * PI)       # (closer at the ends)
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := _shoe_end(t)
		var w := K.curve(SHOE_W, t) * re + 0.0004
		var top := K.curve(SHOE_TOP, t)
		var bot := K.curve(SOLE_TOP, t) - 0.001
		var mid := (top + bot) * 0.5
		var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
		var xin := 0.004 * smoothstep(0.5, 1.0, t)      # (the toes turn in a touch)
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			var cx := cos(a)
			var sy := sin(a)
			var e := 2.0 / 2.7
			var px := signf(cx) * pow(absf(cx), e) * w
			var py := signf(sy) * pow(absf(sy), e if sy > 0.0 else 0.45) * hh
			ring.append(Vector3(x0 + px - xin * side, mid + py, z))
		rings.append(ring)
		# the sole: a slab a little proud of the upper all round
		var sw := K.curve(SHOE_W, t) * re + 0.0032 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s0 := 0.0 + 0.009 * arch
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


# ================================================================ the guest list: a clipboard in his left hand

# Built in the rest pose about his left hand (palm down, fingers out along +X): the board lies flat just over his
# thumb, in front of his fingers, so hanging at his side it stands upright beside his leg, held by its back edge.
# Its outer face (+Y here) carries the list. Rigid on the wrist (the palm's bone).
const CB_X := Vector2(0.952, 1.222)     # along the arm (hanging: top .. bottom)
const CB_Z := Vector2(0.052, 0.252)     # from his hand forward
const CB_T := 0.0065


static func _cb_y() -> float:
	return M.ARM_Y + 0.0015


static func _round_rect(x0: float, x1: float, z0: float, z1: float, r: float, y: float, n := 4) -> Array:
	var out := []
	var cs := [Vector2(x1 - r, z1 - r), Vector2(x0 + r, z1 - r), Vector2(x0 + r, z0 + r), Vector2(x1 - r, z0 + r)]
	for k in 4:
		for i in n + 1:
			var a := PI * 0.5 * k + PI * 0.5 * float(i) / n
			var c: Vector2 = cs[k]
			out.append(Vector3(c.x + cos(a) * r, y, c.y + sin(a) * r))
	return out


static func _clipboard_mesh() -> ArrayMesh:
	if _cache.has("clipboard"):
		return _cache["clipboard"]
	var b := K.Bag.new()
	b.use(["wrist.l"])
	var y0 := _cb_y()
	var y1 := y0 + CB_T
	# the board: pearl-white, rounded corners, its edge gilt
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOARD)
	var lo := _round_rect(CB_X.x, CB_X.y, CB_Z.x, CB_Z.y, 0.014, y0)
	var hi := _round_rect(CB_X.x, CB_X.y, CB_Z.x, CB_Z.y, 0.014, y1)
	var mid := _round_rect(CB_X.x, CB_X.y, CB_Z.x, CB_Z.y, 0.014, (y0 + y1) * 0.5)
	b.tube([lo, mid, hi], true)
	# the list: a sheet on its outer face (UV: u across, v down from the top)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BOARD)
	var rows := []
	var uvs := []
	for i in 7:
		var v := float(i) / 6.0
		var row := []
		var ur := []
		for j in 5:
			var u := float(j) / 4.0
			var curl := 0.004 * pow(smoothstep(0.75, 1.0, v), 2.0) * smoothstep(0.6, 1.0, u)   # (a dog-eared corner)
			row.append(Vector3(lerpf(CB_X.x + 0.024, CB_X.y - 0.012, v), y1 + 0.0007 + curl, lerpf(CB_Z.x + 0.012, CB_Z.y - 0.012, u)))
			ur.append(Vector2(u, v))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3.UP, false, uvs)
	# the clip: a gold plate along the top edge, a rolled bar over the sheet
	var zc := (CB_Z.x + CB_Z.y) * 0.5
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	var plate_lo := _round_rect(CB_X.x + 0.004, CB_X.x + 0.03, zc - 0.034, zc + 0.034, 0.006, y1 + 0.0004, 3)
	var plate_hi := _round_rect(CB_X.x + 0.004, CB_X.x + 0.03, zc - 0.034, zc + 0.034, 0.006, y1 + 0.0032, 3)
	b.tube([plate_lo, plate_hi], true)
	var bar := []
	for k in 9:
		bar.append(Vector3(CB_X.x + 0.034, y1 + 0.0034, zc - 0.03 + 0.06 * k / 8.0))
	b.group()
	b.round_tube(bar, Vector3.RIGHT, 8, func(_t: float) -> float: return 0.0034)
	# the lever: a little wire loop standing off the plate
	var loop := []
	for k in 9:
		var a := PI * float(k) / 8.0
		loop.append(Vector3(CB_X.x + 0.017 - sin(a) * 0.004, y1 + 0.0045 + sin(a) * 0.006, zc - cos(a) * 0.018))
	b.group()
	b.round_tube(loop, Vector3.UP, 5, func(_t: float) -> float: return 0.0016)
	# the quill: a white feather tucked under the clip by its front corner, leaning up and out, a gold nib below
	var qroot := Vector3(CB_X.x + 0.042, y1 + 0.0055, CB_Z.y - 0.032)
	var qpath := K.spline([qroot, Vector3(CB_X.x - 0.02, y1 + 0.009, CB_Z.y - 0.012), Vector3(CB_X.x - 0.085, y1 + 0.016, CB_Z.y + 0.012),
			Vector3(CB_X.x - 0.135, y1 + 0.024, CB_Z.y + 0.04)], 16)
	var qn := qpath.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.round_tube([qroot + Vector3(0.026, -0.0015, -0.012), qroot], Vector3.UP, 6, func(t: float) -> float: return lerpf(0.0004, 0.0021, t))
	b.round_tube(qpath, Vector3.UP, 5, func(t: float) -> float: return 0.0016 * (1.0 - 0.6 * t))
	for face: float in [1.0, -1.0]:
		var rws := []
		var fuv := []
		for i in qn:
			var t := float(i) / (qn - 1)
			var p: Vector3 = qpath[i]
			var tg := ((qpath[mini(i + 1, qn - 1)] as Vector3) - (qpath[maxi(i - 1, 0)] as Vector3)).normalized()
			var side := tg.cross(Vector3.UP).normalized()
			var w := 0.017 * pow(smoothstep(0.08, 0.5, t), 0.7) * sqrt(maxf(1.0 - pow(smoothstep(0.7, 1.0, t), 2.0), 0.0)) + 0.0004
			var row := []
			var ur := []
			for j in 5:
				var u := float(j) / 4.0 * 2.0 - 1.0
				var ww := w * (0.55 if u < 0.0 else 1.0)
				row.append(p + side * u * ww + Vector3.UP * (0.0012 * (1.0 - u * u)) * face)
				ur.append(Vector2(u * 0.5 + 0.5, t))
			rws.append(row)
			fuv.append(ur)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FEATHER)
		b.grid(rws, func(_p: Vector3) -> Vector3: return Vector3.UP * face, false, fuv)
	_cache["clipboard"] = b.commit()
	return _cache["clipboard"]


# ================================================================ his crown: a gold halo with a velvet rope

const HALO_R := 0.088
const HALO_TUBE := 0.0072
const HALO_CLEAR := 0.036
const HALO_TILT := 0.12
const POST_A := 0.52           # the stanchions' angle either side of his front
const POST_H := 0.034


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PearlyHalo"
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if absf(p.y - (top - 0.06)) < 0.01:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.1:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.107
	var zc := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var k := clampf(rx / 0.107, 0.6, 2.5)
	var holder := Node3D.new()
	holder.name = "Halo"
	holder.position = Vector3(0, top + HALO_CLEAR * k, zc)
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var pal := {}
	for key in ["gold", "gold_dark", "gold_hi", "velvet", "velvet_hi"]:
		pal[key + "_col"] = Color(PALETTE[key])
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.mesh = _halo_mesh()
	mi.material_override = K.material("pearly_halo", HALO_SHADER, pal)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.86, 0.55)
	l.light_energy = 0.25
	l.omni_range = 0.9 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, top + HALO_CLEAR * k, zc)
	n.add_child(l)
	return n


static func _halo_mesh() -> ArrayMesh:
	if _cache.has("halo"):
		return _cache["halo"]
	var b := K.Bag.new()
	b.use(["head"])
	# the ring (part 0: gold, glowing)
	b.paint(Color(1, 1, 1, 1), 0.0)
	_torus(b, Vector3.ZERO, Vector3.UP, HALO_R, HALO_TUBE, 56, 10)
	# the stanchions (part 1: polished gold): a round foot on the ring, a slim post, a ball on top
	var tops := []
	for s: float in [-1.0, 1.0]:
		var c := Vector3(sin(POST_A * s) * HALO_R, HALO_TUBE * 0.6, cos(POST_A * s) * HALO_R)
		b.paint(Color(1, 1, 1, 1), 1.0)
		b.group()
		_lathe(b, c, Vector3.UP, Vector3.BACK, [[0.0, 0.0], [0.0078, 0.0], [0.0082, 0.0016], [0.0062, 0.0034], [0.0026, 0.0052],
				[0.0022, POST_H - 0.004], [0.0032, POST_H - 0.002], [0.0001, POST_H - 0.0018]], 12)
		b.group()
		_ellipsoid(b, c + Vector3(0, POST_H + 0.002, 0), Basis(), Vector3(0.0052, 0.0052, 0.0052), 6, 10)
		tops.append(c + Vector3(0, POST_H - 0.004, 0))
	# the rope (part 2: red velvet) hanging between them, gold hooks at its ends
	var a: Vector3 = tops[0]
	var c2: Vector3 = tops[1]
	var rope := []
	for k in 17:
		var t := float(k) / 16.0
		var p := a.lerp(c2, t)
		p.y -= 0.017 * (1.0 - pow(2.0 * t - 1.0, 2.0))
		p.z += 0.006 * (1.0 - pow(2.0 * t - 1.0, 2.0))
		rope.append(p)
	b.paint(Color(1, 1, 1, 1), 2.0)
	b.group()
	b.round_tube(rope, Vector3.UP, 8, func(t: float) -> float: return 0.0038 * lerpf(0.8, 1.0, smoothstep(0.0, 0.1, minf(t, 1.0 - t))))
	b.paint(Color(1, 1, 1, 1), 1.0)
	for e: Array in [[rope[0], rope[1]], [rope[16], rope[15]]]:
		var p0: Vector3 = e[0]
		var p1: Vector3 = e[1]
		var dirv := (p1 - p0).normalized()
		b.group()
		b.round_tube([p0 - dirv * 0.003, p0 + dirv * 0.009], Vector3.UP, 8, func(_t: float) -> float: return 0.0046)
	_cache["halo"] = b.commit_rigid()
	return _cache["halo"]


const HALO_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col; uniform vec3 velvet_col; uniform vec3 velvet_hi_col;
varying vec3 rp;
varying float part;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	VERTEX.y += 0.0035 * sin(TIME * 1.3) + 0.0012 * sin(TIME * 3.1);
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.25;
	float metal = 0.55;
	float spec = 0.6;
	if (part < 0.5) {
		// the halo: warm polished gold, glowing softly, a slow glint running round it
		float ang = atan(rp.x, rp.z);
		float run = pow(0.5 + 0.5 * cos(ang * 2.0 - TIME * 0.9), 12.0);
		c = mix(gold_dark_col, gold_col, 0.55 + 0.45 * sky);
		c = mix(c, gold_hi_col, fres * 0.5 + run * 0.35);
		emit = gold_col * (0.32 + 0.35 * run);
	} else if (part < 1.5) {
		c = mix(gold_dark_col, gold_col, 0.5 + 0.5 * sky);
		c = mix(c, gold_hi_col, fres * 0.6);
		emit = gold_col * 0.12;
		rough = 0.2;
	} else {
		// red velvet: dark face-on, its nap catching the light at the edges
		float nap = 0.94 + 0.06 * h3(floor(rp * 3000.0));
		c = mix(velvet_col * 0.75, velvet_hi_col, pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.2) * 0.8) * nap;
		rough = 0.85;
		metal = 0.0;
		spec = 0.25;
		emit = velvet_col * 0.08;
	}
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = pow(emit, vec3(2.2));
}
"""


# ================================================================ his wings: white and gold, in span sections

const WING_ROOT := Vector3(0.09, 1.72, -0.165)
const WING_SCALE := 1.32
const G_ELBOW := Vector2(0.2, 0.32)
const G_WRIST := Vector2(0.44, 0.68)
const G_HAND := Vector2(0.68, 0.64)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("pearly_wing", WING_SHADER, {"white_col": Color("#fffdf7"), "ivory_col": Color("#f1e8d4"),
			"shade_col": Color("#d8d2c6"), "gold_col": Color(PALETTE["gold"]), "gold_hi_col": Color(PALETTE["gold_hi"])})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side)
		var joints := [Vector3.ZERO, _wj(G_ELBOW, side), _wj(G_WRIST, side)]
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


# A joint of the wing (its plane's point) in the wing node's space.
static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * WING_SCALE


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


# The leading edge at t (0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's tip): one smooth curve.
static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, G_ELBOW, G_WRIST, G_HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else (pts[3] as Vector2) * 2.0 - pts[2]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


# Across the wing at t: in its plane, square to the leading edge, toward the trailing edge.
static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


# The way a feather rooted at t points (angle in the wing's plane, 0 straight out, -PI/2 straight down): the
# secondaries hang down and a little in toward him, the primaries fan out from the wrist toward the tip.
static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


# The section a feather rooted at edge fraction t belongs to.
static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


# How deep the wing's layers are at t (thick over the arm, thinner over the hand).
static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


# A layer's own small step at t (each feather a hair deeper than the one before it toward the tip, so neighbours in
# a row never share a plane). `face` 1 above, -1 beneath.
static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# The colour fields at q: [paleness above (white toward the leading edge), greyness beneath (deeper in the wing)].
static func _fields(q: Vector2) -> Vector2:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return Vector2(0.75 * (1.0 - smoothstep(0.015, 0.13, d)) + 0.12 * smoothstep(0.1, 0.0, q.x) * smoothstep(-0.2, 0.1, q.y),
			smoothstep(0.08, 0.38, d))


# One feather: a vane from `root` along `dir`, `len` long, `hw` its half width (the leading vane `outer` times that),
# rows at `us` along it, columns at `vs` across. shape: 0 a primary (tapering to a rounded point, emarginated when
# `em` > 0), 1 a secondary (blunt, rounded), 2 a covert (short, round). z: its depth; cup lifts its middle, drop
# lowers its tip (toward `face`'s underside), curve bends it back along its length. UV = (across -1..1, along 0..1),
# UV2 = (seed, length), COLOR = (pos, paleness above, greyness beneath, 1), part = kind.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)      # (toward the wing's tip / leading edge: the narrow outer vane's side)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u)) * (1.0 - 0.32 * em * smoothstep(0.42, 0.72, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.8, 0.0) / 0.2, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: ten, from the hand, fanned and separate at their tips, the outer ones longest
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.52, 0.84, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.045, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# ---- secondaries and tertials: along the forearm and arm, hanging to a white trailing edge
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)       # from the wrist in toward him
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)       # (the innermost ones hang straight, clear of his back)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1): rows of [kind of row, offset behind the edge, length, half
	# width, count, t from, t to, layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.2, 0.034, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.19, 0.026, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.13, 0.03, 19, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.085, 0.027, 18, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.06, 0.021, 26, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue        # (beneath: greater, lesser and marginal underwing coverts)
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		# the alula: three small stiff feathers at the wrist, lying along the hand's leading edge
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.075 - 0.012 * i, 0.014,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# The wing's leading edge: a soft rounded edge over the bones, one per section, from just in front of the edge line
# back over the marginal coverts' roots (above and beneath), slimmer toward the tip. COLOR.a: 1 its upper side.
static func _edge_tube(bags: Array, side: float) -> void:
	var sides := 8
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))       # (closing to a point at the very tip)
			var aw := 0.021 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.047 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				var f := _fields(q)
				b.paint(Color(t, f.x, f.y, smoothstep(0.35, -0.35, sin(ph))), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph))) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0)) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)



# White feathers, warm ivory at their roots, a soft shade beneath; gold down the flight feathers' quills, a gilt
# crescent at their tips, a gold streak down some of the coverts, a few glints.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 ivory_col; uniform vec3 shade_col; uniform vec3 gold_col; uniform vec3 gold_hi_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float hv(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float deep = vc.b;
	bool top = FRONT_FACING;
	vec3 col;
	float gold = 0.0;
	if (kind > 2.5) {
		// the leading edge: soft white, tiny feathers over it in offset scallops
		col = mix(white_col, ivory_col, 0.12);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		float av = abs(v);
		col = mix(white_col, ivory_col, (1.0 - smoothstep(0.0, 0.5, u)) * 0.55);
		if (!top) { col = mix(col, shade_col, 0.2 + 0.25 * deep); }
		// barbs sweeping out from the quill toward the tip (faded where they would shimmer)
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.04 * barbs;
		// the quill: gold on the flight feathers, a fine warm line on the coverts
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		// the quill: a fine warm ivory line; on the big flight feathers a thin, soft gold one
		col = mix(col, ivory_col * 0.88, rl * 0.45);
		if (kind < 1.5) {
			gold = max(gold, rl * (kind < 0.5 ? 0.35 : 0.2) * smoothstep(0.2, 0.45, u));
			// gilded tips: a soft gold wash over the last tenth of each flight feather
			gold = max(gold, smoothstep(0.86, 0.95, u) * (kind < 0.5 ? 0.8 : 0.55));
		}
		// soft shading: the covered root darker, the vane's edge a touch darker, each feather a hair different
		col *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.06 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.04 * h1(seed * 29.0);
	}
	// gold leaf: a smooth sheen, brighter toward the very tip (no glitter)
	float glit = 0.0;
	vec3 gl = mix(gold_col, gold_hi_col, 0.25 + 0.35 * smoothstep(0.9, 1.0, u));
	col = mix(col, gl, gold);
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = mix(0.82, 0.3, gold);
	METALLIC = gold * 0.5;
	SPECULAR = 0.3;
	EMISSION = pow(gold_col, vec3(2.2)) * gold * 0.05;
	BACKLIGHT = vec3(0.3, 0.29, 0.27) * (1.0 - gold);
}
"""


# ================================================================ the material

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k])
	return K.material("pearly_bouncer" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 suit_col; uniform vec3 suit_shade_col; uniform vec3 shirt_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 tie_col; uniform vec3 tie_hi_col; uniform vec3 lining_col;
uniform vec3 shoe_col; uniform vec3 sole_col;
uniform vec3 board_col; uniform vec3 paper_col; uniform vec3 ink_col; uniform vec3 red_col;
uniform vec3 feather_col;
uniform vec3 lens_col; uniform vec3 lens_tint_col; uniform vec3 wire_col;
uniform vec3 velvet_col; uniform vec3 velvet_hi_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// polished gold: the room's light faked from the reflected view (so it never mirrors the flat preview sky brown)
vec3 goldc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(gold_dark_col, gold_col, 0.45 + 0.55 * sky);
	return mix(c, gold_hi_col, fres * 0.45 + 0.25 * pow(sky, 6.0));
}

// a fine white wool: a twill running on the diagonal, soft blotches (faded where they would shimmer)
vec3 wool(vec3 base, vec3 p) {
	float tw = 0.5 + 0.5 * sin((p.y * 0.7 + (p.x + p.z) * 0.7) * 2400.0);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(p.y * 1700.0)));
	float blot = n3(p * 26.0);
	return base * (0.955 + 0.03 * tw + 0.03 * blot);
}

// the suit's cloth: warm off-white wool shading softly toward its turning edges and undersides (as the Guardian's
// ivory does), so it reads as cloth and never blows out to flat white
vec3 cloth(vec3 p, vec3 n, vec3 view, mat4 ivm) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 wn = (ivm * vec4(n, 0.0)).xyz;
	vec3 c = wool(suit_col, p);
	c = mix(suit_shade_col, c, 0.5 + 0.5 * pow(facing, 0.55));
	c *= 0.84 + 0.16 * smoothstep(-0.7, 0.6, wn.y);
	return c;
}

// soft creases: a shadowed fold with a lit ridge beside it, d the distance across it
float crease(float d, float w) { return exp(-pow(d / w, 2.0)) - 0.5 * exp(-pow((d - w * 1.6) / w, 2.0)); }

// the guest list (px across, read left to right; py down from the top)
vec3 guest_list(vec2 q) {
	vec3 c = paper_col;
	float asp = 1.4;
	// faint blue rules
	for (int i = 0; i < 9; i++) {
		float y = 0.245 + float(i) * 0.083;
		c = mix(c, vec3(0.72, 0.8, 0.92), band(q.y - y - 0.02, 0.0025) * 0.6);
	}
	// the heading: a little gold halo and two words
	vec2 hq = vec2((q.x - 0.13) / asp, q.y - 0.085);
	float ring = band(length(hq / vec2(1.0, 0.45)) - 0.04, 0.008);
	c = mix(c, gold_dark_col, ring);
	float w1 = inside(abs(q.y - 0.085) - 0.022) * inside(abs(q.x - 0.38) - 0.12);
	float w2 = inside(abs(q.y - 0.085) - 0.022) * inside(abs(q.x - 0.7) - 0.14);
	c = mix(c, ink_col, max(w1, w2) * 0.9);
	c = mix(c, gold_col * 0.9, band(q.y - 0.15, 0.006) * step(0.06, q.x) * step(q.x, 0.94));
	// the names: a box, a name (two words), checked off in gold; one crossed out in red
	for (int i = 0; i < 8; i++) {
		float y = 0.245 + float(i) * 0.083;
		float hsh = h1(float(i) * 7.31 + 2.0);
		vec2 bq = vec2(q.x - 0.11, q.y - y);
		float box = inside(max(abs(bq.x), abs(bq.y) * 0.75) - 0.032) * (1.0 - inside(max(abs(bq.x), abs(bq.y) * 0.75) - 0.02));
		c = mix(c, ink_col, box * 0.7);
		float l1 = 0.2 + 0.18 * hsh;
		float l2 = 0.12 + 0.2 * h1(float(i) * 3.7 + 9.0);
		float name = inside(abs(q.y - y) - 0.014) * (inside(abs(q.x - 0.21 - l1 * 0.5) - l1 * 0.5)
				+ inside(abs(q.x - 0.25 - l1 - l2 * 0.5) - l2 * 0.5));
		c = mix(c, ink_col, clamp(name, 0.0, 1.0) * 0.85);
		if (i == 5) {
			// the one who tried his luck: crossed out, an X in his box
			c = mix(c, red_col, band(q.y - y + (q.x - 0.5) * 0.03, 0.006) * step(0.19, q.x) * step(q.x, 0.3 + l1 + l2));
			float x1 = band(seg_d(vec2(bq.x, bq.y * 0.75), vec2(-0.03, -0.03), vec2(0.03, 0.03)), 0.007);
			float x2 = band(seg_d(vec2(bq.x, bq.y * 0.75), vec2(-0.03, 0.03), vec2(0.03, -0.03)), 0.007);
			c = mix(c, red_col, max(x1, x2));
		} else if (hsh > 0.25) {
			vec2 cq = vec2(bq.x, -bq.y * 0.75);
			float ck = min(seg_d(cq, vec2(-0.032, 0.004), vec2(-0.008, -0.026)), seg_d(cq, vec2(-0.008, -0.026), vec2(0.045, 0.04)));
			c = mix(c, gold_dark_col, band(ck, 0.008));
		}
	}
	return c;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.1;
	vec3 nv = normalize(NORMAL);
	float a = vcol.a;
	float fres = pow(1.0 - clamp(dot(nv, VIEW), 0.0, 1.0), 2.0);
	if (part < 0.5) {
		// skin: warm, a little ruddier over the knuckles
		c = skin_col * (0.97 + 0.05 * n3(rp * 120.0));
		float knuck = smoothstep(1.06, 1.09, abs(rp.x)) * step(rp.y, 1.83);
		c = mix(c, c * vec3(1.03, 0.9, 0.86), knuck * 0.5);
		rough = 0.55;
		spec = 0.4;
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.3;
		rim = 0.15;
	} else if (part < 1.5) {
		// the shirt: a crisp white oxford, a breath of blue in its shade
		float wv = 0.5 + 0.5 * sin(rp.y * 3000.0) * sin((rp.x + rp.z) * 3000.0);
		wv = mix(wv, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y * 3000.0)));
		c = shirt_col * (0.96 + 0.04 * wv);
		c = mix(c, c * vec3(0.9, 0.93, 1.0), (1.0 - clamp(dot(nv, VIEW), 0.0, 1.0)) * 0.25);
		rough = 0.72;
		spec = 0.32;
		back = vec3(0.2);
	} else if (part < 2.5) {
		if (!FRONT_FACING) {
			// the lining: gold satin, a quilted diamond stitch
			vec2 dq = vec2(rp.x + rp.y, rp.x - rp.y) * 60.0 + vec2(rp.z * 60.0);
			float quilt = min(abs(fract(dq.x) - 0.5), abs(fract(dq.y) - 0.5));
			quilt = mix(smoothstep(0.0, 0.08, quilt), 1.0, smoothstep(0.2, 0.8, fwidth(dq.x)));
			c = mix(gold_col, lining_col, 0.82 + 0.18 * quilt) * (0.9 + 0.2 * fres);
			rough = 0.4;
			spec = 0.45;
			metal = 0.0;
			emit = lining_col * 0.08;
		} else {
			c = cloth(rp, nv, VIEW, INV_VIEW_MATRIX);
			if (a > 0.9) {
				// the body: a seam down his back, the breast pocket's welt on his left chest, topstitching inside the edges
				c *= 1.0 - 0.14 * band(rp.x, 0.0006) * step(rp.z, -0.02) * step(1.05, rp.y);
				float wy = rp.y - (1.616 + 0.12 * (rp.x - 0.06));
				float welt = step(0.06, rp.x) * step(rp.x, 0.126) * step(0.0, rp.z);
				c = mix(c, suit_shade_col * 0.92, band(wy, 0.0007) * welt);
				c = mix(c, suit_shade_col, band(wy - 0.009, 0.0006) * welt * 0.7);
				c = mix(c, c * 1.04, inside(abs(wy - 0.0045) - 0.004) * welt);
			} else if (a > 0.7) {
				// a lapel: a broad gold band along its outer edge, a line of topstitching inside it
				float g = smoothstep(0.84, 0.86, UV.x);
				vec3 gc = goldc(nv, VIEW, INV_VIEW_MATRIX);
				c = mix(c, gc, g);
				metal = 0.45 * g;
				rough = mix(0.8, 0.3, g);
				c = mix(c, suit_shade_col * 0.85, band(UV.x - 0.8, 0.012) * 0.45);
			} else if (a > 0.55) {
				// a sleeve: soft folds in the crook of the elbow (on its front, as the arm hangs) and a seam under it
				float ex = abs(rp.x) - 0.629;
				float fr = smoothstep(-0.02, 0.03, rp.z - 0.0);
				float f = 0.0;
				for (int k = -1; k <= 1; k++) {
					float kk = float(k);
					f += crease(ex - kk * 0.022 - (rp.y - 1.82) * 0.35 * kk, 0.0035) * (1.0 - 0.3 * abs(kk));
				}
				c *= 1.0 - 0.13 * f * fr * exp(-pow(ex / 0.05, 2.0));
				c *= 1.0 - 0.1 * band(rp.y - 1.78 + 0.0 * rp.x, 0.0012) * step(rp.z, 0.0) * smoothstep(0.35, 0.45, abs(rp.x));
			} else if (a > 0.45) {
				// a pocket flap: gold-piped lower edge, stitched round
				float g = smoothstep(0.82, 0.86, UV.y);
				c = mix(c, goldc(nv, VIEW, INV_VIEW_MATRIX), g);
				metal = 0.45 * g;
				rough = mix(0.8, 0.3, g);
				float st = min(min(UV.x, 1.0 - UV.x), UV.y);
				c = mix(c, suit_shade_col * 0.85, band(st - 0.05, 0.01) * 0.35 * (1.0 - g));
			}
			rough = max(rough, 0.0);
			if (a > 0.45 && metal == 0.0) { rough = 0.82; }
			spec = mix(0.28, spec, metal);
			back = vec3(0.18);
			rim = 0.15;
		}
	} else if (part < 3.5) {
		c = goldc(nv, VIEW, INV_VIEW_MATRIX);
		metal = 0.5;
		rough = 0.24;
		spec = 0.6;
		emit = gold_col * 0.04;
		if (a > 0.4 && a < 0.6) {
			// a button: a raised rim, a dished face, four holes
			float r = length(UV);
			c *= 1.0 - 0.25 * band(r - 0.72, 0.06);
			vec2 hq = abs(UV) - vec2(0.24);
			c = mix(c, gold_dark_col * 0.35, inside(length(hq) - 0.1));
		} else if (a < 0.4) {
			// piping: a fine twisted cord
			float tw = 0.5 + 0.5 * sin(UV.x * 6.2832 * 2.0 + (rp.x + rp.y + rp.z) * 1400.0);
			tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth((rp.x + rp.y + rp.z) * 1400.0)));
			c *= 0.86 + 0.24 * tw;
		}
	} else if (part < 4.5) {
		// the tie: gold satin, a fine lighter stripe on the diagonal, a sheen along its folds
		float d = (rp.y + rp.x * 1.2) * 70.0;
		float stripe = band(fract(d) - 0.5, 0.06);
		stripe = mix(stripe, 0.12, smoothstep(0.3, 1.0, fwidth(d)));
		c = mix(tie_col, tie_hi_col, stripe * 0.6) * (0.8 + 0.4 * fres);
		rough = 0.32;
		spec = 0.6;
		metal = 0.15;
	} else if (part < 5.5) {
		// the trousers: white wool, a pressed crease down the front of each leg
		c = cloth(rp, nv, VIEW, INV_VIEW_MATRIX);
		if (rp.y < 0.96) {
			float fu = min(UV.x, 1.0 - UV.x);
			c *= 1.0 + 0.08 * band(fu, 0.004) - 0.07 * band(fu - 0.012, 0.008) - 0.05 * band(fu + 0.012 - 1.0, 0.008);
			// the break: two soft folds where the hem meets the shoe, and a few gentle drags behind the knee
			float brk = band(rp.y - 0.155 - 0.01 * sin(rp.x * 90.0), 0.007) + 0.7 * band(rp.y - 0.19, 0.006);
			c *= 1.0 - 0.09 * brk * step(0.0, rp.z - 0.0) * smoothstep(0.35, 0.15, fu);
			// soft folds behind the knee, and the outside leg seam
			float kb = smoothstep(0.3, 0.45, fu);
			float knee = crease(rp.y - 0.585 - 0.01 * sin(fu * 40.0), 0.006) + crease(rp.y - 0.618 - 0.008 * sin(fu * 33.0), 0.005)
					+ 0.7 * crease(rp.y - 0.65 - 0.006 * sin(fu * 51.0), 0.004);
			c *= 1.0 - 0.14 * knee * kb;
			c *= 1.0 - 0.09 * band(fu - 0.25, 0.0025);
		}
		rough = 0.82;
		back = vec3(0.18);
	} else if (part < 6.5) {
		if (a > 0.75) {
			// spectator shoes: polished white, gold wingtip caps and heels, a row of brogue dots round the caps, gold laces
			float lx = abs(rp.x) - 0.1453;
			float z = rp.z;
			float cap_d = z - (0.13 - 9.0 * lx * lx);
			float wing_d = min(z - 0.06, 0.036 + (z - 0.06) * 0.25 - rp.y) * step(0.026, abs(lx));
			float toe = max(cap_d, wing_d);
			float heel = -0.082 + 0.15 * (rp.y - 0.03) - z;
			float capd = max(toe, heel);
			float cap = smoothstep(-0.0008, 0.0008, capd);
			c = mix(shoe_col, gold_col * 0.95, cap);
			float dots = band(capd + 0.0035, 0.0013) * step(0.3, sin((rp.x * 0.7 + rp.y + rp.z) * 1900.0));
			c = mix(c, c * 0.55, dots * 0.8);
			// laces across the instep
			float lace = step(abs(lx), 0.013) * step(-0.035, z) * step(z, 0.045) * step(0.07, rp.y);
			float bars = band(fract(z * 70.0) - 0.5, 0.15);
			c = mix(c, gold_dark_col, lace * bars * 0.8);
			c = mix(c, c * 0.7, lace * band(lx, 0.0015));
			c = mix(c, c * 1.1 + 0.05, fres * 0.5);
			rough = mix(0.16, 0.22, cap);
			spec = 0.75;
			metal = cap * 0.25;
		} else {
			c = sole_col;
			c = mix(c, c * 1.5, band(rp.y - 0.02, 0.0008) * 0.6);
			rough = 0.5;
			spec = 0.35;
		}
	} else if (part < 7.5) {
		if (a > 0.75) {
			// the board: pearl, a faint rainbow at a glancing angle, its edge gilt
			float lx = rp.x;
			float ed = min(min(lx - 0.952, 1.222 - lx), min(rp.z - 0.052, 0.252 - rp.z));
			c = board_col * (0.96 + 0.04 * n3(rp * 300.0));
			vec3 bow = 0.5 + 0.5 * cos(6.2832 * (fres * 1.2 + vec3(0.0, 0.33, 0.67)));
			c = mix(c, c * (0.85 + 0.3 * bow), 0.25 * fres);
			float g = 1.0 - smoothstep(0.004, 0.0055, ed);
			c = mix(c, goldc(nv, VIEW, INV_VIEW_MATRIX), g);
			metal = 0.45 * g;
			rough = mix(0.35, 0.25, g);
			spec = 0.55;
		} else {
			c = guest_list(vec2(1.0 - UV.x, UV.y));
			rough = 0.85;
			spec = 0.2;
			back = vec3(0.25);
		}
	} else if (part < 8.5) {
		// the quill's feather: white barbs angled along it, a gold quill down the middle, a touch of gold at the tip
		float across = abs(UV.x - 0.5) * 2.0;
		float bp = UV.y * 90.0 - across * 6.0;
		float barbs = 0.5 + 0.5 * sin(bp);
		barbs = mix(barbs, 0.5, smoothstep(0.3, 1.0, fwidth(bp)));
		c = feather_col * (0.92 + 0.07 * barbs);
		c = mix(c, c * vec3(0.93, 0.92, 0.9), smoothstep(0.6, 1.0, across) * 0.4);
		float quill = (1.0 - smoothstep(0.06, 0.14, across)) * (1.0 - smoothstep(0.8, 0.95, UV.y));
		c = mix(c, gold_col, max(quill * 0.8, smoothstep(0.9, 1.0, UV.y) * 0.5));
		rough = 0.75;
		back = vec3(0.3, 0.29, 0.27);
		rim = 0.3;
	} else if (part < 9.5) {
		// the pocket square: gold silk
		c = mix(tie_col, tie_hi_col, fres * 0.7) * (0.85 + 0.15 * n3(rp * 400.0));
		rough = 0.3;
		spec = 0.6;
		metal = 0.2;
	} else if (part < 20.5) {
		if (a > 0.75) {
			// the shades' lens: smoked glass, darker at the top, the sky and the horizon in it, a gold flash at its edge
			vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nv), 0.0)).xyz;
			float sky = smoothstep(-0.05, 0.6, rv.y);
			float hor = exp(-pow(rv.y / 0.07, 2.0));
			float grad = smoothstep(2.088, 2.115, rp.y);
			c = mix(lens_tint_col * 1.25, lens_col, 0.35 + 0.65 * grad);
			// two diagonal glints across each lens, the cartoon cool-guy shine
			float dg = (abs(rp.x) - 0.036) + (rp.y - 2.1) * 1.3;
			float glint = exp(-pow(dg / 0.0032, 2.0)) + 0.6 * exp(-pow((dg - 0.0105) / 0.0016, 2.0));
			c += vec3(0.85, 0.88, 0.95) * glint * 0.42;
			c += vec3(0.42, 0.5, 0.62) * sky * (0.22 + 0.5 * fres);
			c += vec3(0.9, 0.85, 0.75) * hor * 0.18;
			c = mix(c, gold_hi_col * 0.8, fres * fres * 0.45);
			rough = 0.05;
			spec = 0.9;
		} else if (a > 0.35) {
			c = lens_col * 0.6;
			rough = 0.2;
			spec = 0.4;
		} else {
			c = lens_col * 1.4;
			rough = 0.25;
			spec = 0.5;
		}
	} else if (part < 21.5) {
		c = goldc(nv, VIEW, INV_VIEW_MATRIX);
		metal = 0.5;
		rough = 0.24;
		spec = 0.6;
	} else {
		// the earpiece: clear pale plastic, a glossy highlight
		c = wire_col * (0.85 + 0.3 * fres);
		rough = 0.18;
		spec = 0.7;
		back = wire_col * 0.3;
		rim = 0.3;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(max(back, vec3(0.0)), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.6;
}
"""
