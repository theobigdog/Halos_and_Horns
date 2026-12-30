# Boop (angel; Dec 11, Ted's "one more" pair: Boop / Jess). A messenger angel in his wedding best. An ORIGINAL design,
# a nod through theme only: never a likeness of the real man (no face is modelled on him), nothing from any film (no
# top hat, no cane, no film logos), no courier company's name, colours or logos (the parcels are plain brown paper).
# Warm, fun, a bit dishevelled-dapper. Built on a copy of pearly_bouncer.gd (its men's suit kit) on the tall men's
# figure (tall_figure_m.gd, M):
#   - his head (boop_head.gd, amari_head.gd's men's head through rowan_head.gd): shaggy, messy sandy hair, a scruffy
#     beard and stubble, a big lopsided grin;
#   - a plum velvet morning coat: one button at the waist, the fronts curving away from it into tails that hang to
#     his knees (a vent up the back between them), on a coat rule that hands the tails to his thighs as a coat skirt
#     does (_coat_weights); plum satin lapels piped in gold, a marigold silk pocket square, a little haloed-wings pin;
#     a gold satin lining;
#   - a loud waistcoat (marigold, teal and magenta harlequin diamonds, a pointed front, little gold buttons) over a
#     white shirt with a stand collar, and a big floppy polka-dot bow tie (marigold, magenta dots) whose loops droop;
#   - striped trousers (dove grey, plum stripes) breaking over two-tone shoes (cream, oxblood wingtip caps and heels),
#     a pair of little feathered wings at each ankle (the messenger's);
#   - a leather messenger satchel across his chest (strap over his left shoulder, the bag on his right hip) stuffed with
#     brown-paper parcels tied with twine and letters sealed with red wax;
#   - his crown (crown(), "messenger_halo"): a gold halo with a pair of little feathered wings, a small brown-paper parcel
#     tied with twine riding on its back (special delivery);
#   - feathered ivory wings tipped in marigold gold, in span sections (the Bouncer's articulated wing kit).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one
# shader (SHADER) paints everything but his face and his wings from the rest position, part id, COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/boop_head.gd")

const NAME := "Boop"
const LABEL := "Delivery Boy"
const ROLE := "angel"
const CROWN := "messenger_halo"
const CROWN_LABEL := "Special-delivery halo"
# (his skin as drawn: another man's upper or lower under his head takes it)
const PALETTE := {
	"skin": "#e7b996",
	"suit": "#5a1a44", "suit_shade": "#2c0a22", "shirt": "#f6f4ee",
	"gold": "#f0bd4c", "gold_dark": "#94651c", "gold_hi": "#fff0b8",
	"tie": "#f2a516", "tie_hi": "#ffd66a", "dot": "#c2186b", "lining": "#e9c77a",
	"vest_a": "#f0a81c", "vest_b": "#12807f", "vest_c": "#c2186b",
	"stripe_a": "#aaa6ae", "stripe_b": "#3e2244",
	"shoe": "#f3ead6", "cap": "#6b1a22", "sole": "#2e221c",
	"leather": "#9a5e2c", "leather_dk": "#5a3416", "paper": "#b88a58", "envelope": "#f2e8d2",
	"twine": "#e6d3a6", "wax": "#b3121e",
	"feather": "#fff8ec",
}

# Part ids (CUSTOM0.w, SHADER).
const P_SKIN := 0.0
const P_SHIRT := 1.0       # COLOR.a: 1 the shirt (and the waistcoat painted on it), 0.5 the collar, 0.3 a cuff
const P_JACKET := 2.0      # COLOR.a: 1 the body, 0.8 a lapel (UV.x across it), 0.6 a sleeve, 0.5 a pocket flap (UV), 0.4 the roll
const P_GOLD := 3.0        # COLOR.a: 1 polished, 0.5 a button (UV its face), 0.3 piping
const P_TIE := 4.0         # the bow tie
const P_TROUSER := 5.0     # UV.x round the leg; the torso's part above the waistcoat's hem is the waistcoat
const P_SHOE := 6.0        # COLOR.a: 1 the upper, 0.5 the sole
const P_LEATHER := 7.0     # the satchel: COLOR.a 1 the bag (UV its face), 0.5 the strap (UV.y along)
const P_PAPER := 8.0       # COLOR.a 1 a parcel (UV its face, -1..1), 0.5 an envelope (UV), 0.2 twine
const P_SILK := 9.0
const P_WAX := 10.0
const P_FEATHER := 11.0    # the ankle wings: UV.y along a feather (root 0, tip 1)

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
		"upper":
			K.put(sk, "Boop_Body", _body_mesh(), m)
			K.put(sk, "Boop_Coat", _jacket_mesh(), material(skin, true))
			K.put(sk, "Boop_Trims", _trims_mesh(), m)
			K.put(sk, "Boop_Satchel", _satchel_mesh(), material(skin, true))
		"lower":
			K.put(sk, "Boop_Legs", _legs_mesh(), m)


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
const HEM := 0.955                # (the Bouncer's; Boop's coat uses TAIL_Y / FRONT_HEM / _hem)
const TAIL_Y := 0.64             # the tails' ends, at his knees
const FRONT_HEM := 1.3           # the fronts cut away just under the button
const VENT := 0.3                # how far up the vent between the tails runs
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
	var out := [TAIL_Y]
	var y := TAIL_Y
	while y < JACKET_TOP - 0.004:
		var step := lerpf(0.06, 0.034, smoothstep(1.0, 1.3, y))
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
	b.use(_coat_weights)
	# ---- the body: from the hem (the tails behind, curving up to the cut-away fronts) to round his neck, open down
	# the front. Each column's rows are the same spread squeezed between its own hem and the collar.
	b.paint(Color(1, 1, 1, 1), P_JACKET)
	var cols := 44
	var ys := _jacket_ys()
	var grid := []
	for y: float in ys:
		var row := []
		for j in cols + 1:
			var s := float(j) / cols
			var h := _hem(s)
			var yy := h + (y - TAIL_Y) * (JACKET_TOP - h) / (JACKET_TOP - TAIL_Y)
			row.append(_jacket_up(s, yy))
		grid.append(row)
	b.grid(grid, func(p: Vector3) -> Vector3: return _surf_n(p) if p.y > M.HIP_Y else Vector3(p.x, 0.0, p.z + 0.01))
	# ---- the sleeves
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_JACKET)
		var rings := []
		for x: float in M.arm_xs(M.ARM_X0, 0.915):
			var ring := []
			for j in 18:
				ring.append(_sleeve_pt(side, x, TAU * j / 18.0))
			rings.append(ring)
		b.tube(rings, false)
		# the turned-in end, so the cuff's opening has a thickness
		b.group()
		var inner := []
		for e: Array in [[0.915, 0.0], [0.912, -0.0035], [0.895, -0.0045]]:
			var ring := []
			for j in 18:
				var phi := TAU * j / 18.0
				var p := _sleeve_pt(side, float(e[0]), phi)
				var c := M.arm_center(side, float(e[0]))
				ring.append(p + (p - c).normalized() * float(e[1]))
			inner.append(ring)
		b.tube(inner, false)
	# ---- the lapels and the collar, and the soft roll along their fold
	_collar(b)
	_cache["jacket"] = b.commit()
	return _cache["jacket"]


# The coat's hem round him (s as _jacket_up's): the tails hang to TAIL_Y behind, a vent up between them at his back's
# middle, and from his sides the hem sweeps up in a curve to the cut-away fronts at FRONT_HEM.
static func _hem(s: float) -> float:
	var u := absf(s - 0.5) * 2.0
	var h := lerpf(TAIL_Y, FRONT_HEM, pow(smoothstep(0.2, 0.92, u), 0.75))
	return h + VENT * exp(-pow(u / 0.045, 2.0)) - 0.012 * exp(-pow((u - 0.14) / 0.08, 2.0))


# The coat's weights: the body's own rule from the waist up, a coat skirt's below (the tails easing onto his thighs).
static func _coat_weights(p: Vector3) -> Dictionary:
	if p.y >= 1.3:
		return M.body_weights(p)
	var sk := M.skirt_weights(p)
	if p.y <= 1.18:
		return sk
	var t := smoothstep(1.18, 1.3, p.y)
	var bw := M.body_weights(p)
	var out := {}
	for k in bw:
		out[k] = float(bw[k]) * t
	for k in sk:
		out[k] = float(out.get(k, 0.0)) + float(sk[k]) * (1.0 - t)
	return M._top4(out)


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
	# and round the hem (the cut-away fronts, the tails, the vent)
	var hp := []
	# (round the hem: the cut-away fronts, the tails, the vent between them; on the coat's own weights, as the hem is)
	b.use(_coat_weights)
	for j in range(95, 0, -1):
		var s := j / 96.0
		hp.append(_jacket_up(s, _hem(s), 0.001) + Vector3(0, 0.0005, 0))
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
	# ---- the bow tie: big and floppy, its loops drooping a little, two short tails under the knot
	b.paint(Color(1, 1, 1, 1), P_TIE)
	var kc := M.torso_front(1.893, 0.0, 0.0, 1.0)
	var kn := _neck_base(1.893, 0.0, 0.0068 + _apple(0.0))
	var knot := Vector3(0.0, 1.893, maxf(kc.z, kn.z) + 0.0062)
	b.group()
	b.blob(knot, 6, 12, func(d: Vector3) -> Vector3:
		var sx := signf(d.x) * pow(absf(d.x), 0.6)
		var sy := signf(d.y) * pow(absf(d.y), 0.7)
		return Vector3(sx * 0.0105, sy * 0.0135, d.z * 0.0068 * (1.0 if d.z > 0.0 else 0.5)))
	for s: float in [-1.0, 1.0]:
		var lc := knot + Vector3(s * 0.047, -0.002, -0.003)
		b.group()
		b.blob(lc, 9, 18, func(d: Vector3) -> Vector3:
			var o := d.x * s                                       # -1 at the knot .. 1 its outer end
			var pinch := lerpf(0.3, 1.0, smoothstep(-1.0, 0.2, o))
			var ex := pow(absf(d.x), 0.8) * signf(d.x)
			var flop := -0.011 * pow((o + 1.0) * 0.5, 2.0) + 0.0022 * sin(o * 4.0 + d.y * 2.5 + s)
			var puff := 0.0042 * (1.0 - o * o) * (1.0 if d.z > 0.0 else 0.4)
			return Vector3(ex * 0.045, d.y * 0.029 * pinch + flop * 1.3, d.z * 0.0065 + signf(d.z) * puff * 1.2))
		# a tail: from under the knot down and out over his shirt
		var tp := []
		for k in 7:
			var t := float(k) / 6.0
			var y := lerpf(1.888, 1.842, t)
			var x := s * lerpf(0.004, 0.024, t)
			tp.append(M.torso_front(y, x, 0.0085 + 0.004 * (1.0 - t), 1.0))
		tp[0] = knot + Vector3(s * 0.002, -0.004, -0.001)
		b.group()
		b.sweep(tp, Vector3(0, 0, 1), 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / 6.0
			var a := TAU * j / 8.0
			return Vector2(cos(a) * lerpf(0.007, 0.0125, t), sin(a) * 0.0016))
	# ---- the waistcoat's little gold buttons, down his front under the coat's button and in its V
	for y: float in [1.245, 1.305, 1.47]:
		var bpz := M.torso_front(y, 0.0, 0.0014, 1.0)
		_button(b, bpz, Vector3(0, 0, 1), 0.0052)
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
		# the messenger's little wings at his ankles: four ivory feathers fanning back and up from under the hem,
		# on the outer side of each heel
		b.paint(Color(1, 1, 1, 1), P_FEATHER)
		var root := Vector3(M.HIP_X * side + side * 0.046, 0.068, -0.07)
		var ups := [0.1, 0.3, 0.52, 0.76]
		var lens := [0.105, 0.125, 0.118, 0.095]
		for k in 4:
			var dir := Vector3(side * 0.5, float(ups[k]), -0.85)
			_feather(b, root + Vector3(side * 0.002 * k, 0.005 * k, 0.007 * k), dir, Vector3(side, 0.0, 0.0), float(lens[k]),
					0.02 - 0.0015 * k, Vector3(0.0, 0.3, 0.0))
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


# ================================================================ his satchel: a messenger's bag stuffed with post

# The bag sits on his right hip, a little forward (clear of his hanging arm), curved round him; its strap runs from
# its inner top corner up across his chest, over his left shoulder, down his back and round his right side to its
# outer corner. Parcels and letters stick up out of its open top.
const BAG_Y := 1.165           # the bag's middle
const BAG_X := -0.125          # where on his front it sits (his right)
const BAG_W := 0.105           # half width, half height, half depth
const BAG_H := 0.078
const BAG_D := 0.027
const BAG_BEND := 0.24         # the radius it curves round him at
const STRAP_W := 0.0125        # the strap's half width
const STRAP_OFF := 0.009       # how far the strap lies off the coat
const SHOULDER_X := 0.118      # where it crosses his left shoulder
const SHOULDER_TOP := 1.93


# The bag's frame: [middle, inward (toward his middle, across the bag), up, out (its face)].
static func _bag_frame() -> Array:
	if _cache.has("bag_frame"):
		return _cache["bag_frame"]
	var a := M.front_a(BAG_Y, BAG_X)
	var s := _jbody(BAG_Y, a, jd(BAG_Y, a))
	var n := _surf_n(s)
	n.y = 0.0
	n = n.normalized()
	var r := Vector3.UP.cross(n).normalized()
	if r.x < 0.0:
		r = -r
	var f := [s + n * (BAG_D + 0.007), r, Vector3.UP, n]
	_cache["bag_frame"] = f
	return f


# A point in the bag's frame (lx across, ly up, lz out from its middle), bent round him.
static func _bag_pt(lx: float, ly: float, lz: float) -> Vector3:
	var f := _bag_frame()
	var c: Vector3 = f[0]
	var r: Vector3 = f[1]
	var n: Vector3 = f[3]
	return c + r * lx + Vector3.UP * ly + n * (lz - lx * lx / (2.0 * BAG_BEND))


static func _bag_basis(rot: float) -> Basis:
	var f := _bag_frame()
	var r: Vector3 = f[1]
	var n: Vector3 = f[3]
	return Basis(r, Vector3.UP, n).rotated(n, rot)


# The bag rides his hips, its bottom swinging a little with his right thigh.
static func _bag_weights(p: Vector3) -> Dictionary:
	var t := 0.3 * smoothstep(1.15, 1.06, p.y)
	if t <= 0.0:
		return {"hips": 1.0}
	return {"hips": 1.0 - t, "upperleg.r": t}


# A box: six flat faces (each its own smoothing group), UV -1..1 across each.
static func _box(b, c: Vector3, bs: Basis, h: Vector3) -> void:
	var axes := [bs.x.normalized(), bs.y.normalized(), bs.z.normalized()]
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var nv: Vector3 = axes[i] * sg
			var rows := []
			var uvs := []
			for v: float in [-1.0, 1.0]:
				var row := []
				var urow := []
				for u: float in [-1.0, 1.0]:
					row.append(c + nv * h[i] + (axes[j] as Vector3) * u * h[j] + (axes[k] as Vector3) * v * h[k])
					urow.append(Vector2(u, v))
				rows.append(row)
				uvs.append(urow)
			b.group()
			b.grid(rows, func(_p: Vector3) -> Vector3: return nv, false, uvs)


# A feather: a slim vane from `root` along `dir`, its flat facing `face`, the tip curling toward `curl`.
static func _feather(b, root: Vector3, dir: Vector3, face: Vector3, length: float, w: float, curl: Vector3) -> void:
	var n := 9
	var path := []
	var d := dir.normalized()
	for i in n + 1:
		var t := float(i) / n
		path.append(root + d * length * t + curl * length * t * t)
	b.group()
	b.sweep(path, face.normalized(), 6, func(i: int, j: int) -> Vector2:
		var t := float(i) / n
		var a := TAU * j / 6.0
		var ww := w * (0.3 + 0.7 * smoothstep(0.0, 0.3, t)) * (1.0 - 0.8 * smoothstep(0.62, 1.0, t))
		return Vector2(cos(a) * ww, sin(a) * 0.0011 * (1.0 - 0.5 * t)))


# A point on the coat at (y, a) with the strap's offset.
static func _on_coat(y: float, a: float) -> Vector3:
	return _jbody(y, a, jd(y, a) + STRAP_OFF)


static func _strap_path() -> Array:
	var pts := []
	# from the bag's inner top corner up across his chest
	var ci := _bag_pt(BAG_W - 0.016, BAG_H - 0.004, -BAG_D * 0.2)
	pts.append(ci)
	var x0 := ci.x
	var y0 := ci.y + 0.03
	for k in range(1, 9):
		var t := float(k) / 8.0
		var y := lerpf(y0, 1.86, t)
		var x := lerpf(x0, SHOULDER_X, t)
		pts.append(_on_coat(y, M.front_a(y, x)))
	# over his left shoulder
	var fp: Vector3 = pts[-1]
	var bp := _on_coat(1.86, M.back_a(1.86, SHOULDER_X))
	var cz := (fp.z + bp.z) * 0.5
	var rz := (fp.z - bp.z) * 0.5
	for k in range(1, 8):
		var ph := PI * float(k) / 8.0
		pts.append(Vector3(lerpf(fp.x, bp.x, float(k) / 8.0), 1.86 + (SHOULDER_TOP - 1.86) * sin(ph), cz + rz * cos(ph)))
	pts.append(bp)
	# down his back
	for k in range(1, 8):
		var t := float(k) / 8.0
		var y := lerpf(1.86, 1.21, t)
		var x := lerpf(SHOULDER_X, -0.15, t)
		pts.append(_on_coat(y, M.back_a(y, x)))
	# round his right side to the bag's outer top corner
	var co := _bag_pt(-BAG_W + 0.016, BAG_H - 0.004, -BAG_D * 0.2)
	var a0 := M.back_a(1.21, -0.15)
	var a1 := _surf_a(co)
	if a1 > 0.0:
		a1 -= TAU
	for k in range(1, 6):
		var t := float(k) / 6.0
		pts.append(_on_coat(lerpf(1.21, co.y, t), lerpf(a0, a1, t)))
	pts.append(co)
	return K.spline(pts, 64)


static func _satchel_mesh() -> ArrayMesh:
	if _cache.has("satchel"):
		return _cache["satchel"]
	var b := K.Bag.new()
	var f := _bag_frame()
	var bn: Vector3 = f[3]
	# ---- the strap (on his body's own weights)
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_LEATHER)
	var path := _strap_path()
	b.group()
	b.sweep(path, bn, 8, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 8.0
		var s := sin(a)
		return Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.35) * STRAP_W, signf(s) * pow(absf(s), 0.5) * 0.0019))
	# a brass buckle on the strap, high on his chest
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var bi := int(path.size() * 0.075)
	var bq: Vector3 = path[bi]
	var bt: Vector3 = ((path[bi + 1] as Vector3) - (path[bi - 1] as Vector3)).normalized()
	var bnorm := _surf_n(bq)
	var bsd := bt.cross(bnorm).normalized()
	_box(b, bq + bnorm * 0.0032 + bt * 0.012, Basis(bsd, bt, bnorm), Vector3(0.0155, 0.0024, 0.0012))
	_box(b, bq + bnorm * 0.0032 - bt * 0.004, Basis(bsd, bt, bnorm), Vector3(0.0155, 0.0024, 0.0012))
	for s: float in [-1.0, 1.0]:
		_box(b, bq + bnorm * 0.0032 + bt * 0.004 + bsd * s * 0.0145, Basis(bsd, bt, bnorm), Vector3(0.0018, 0.0095, 0.0012))
	# ---- the bag, curved round his hip, open at the top
	b.use(_bag_weights)
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var c: Vector3 = f[0]
	b.group()
	b.blob(c, 12, 26, func(d: Vector3) -> Vector3:
		var lx := signf(d.x) * pow(absf(d.x), 0.22) * BAG_W
		var ly := signf(d.y) * pow(absf(d.y), 0.2) * BAG_H
		var lz := signf(d.z) * pow(absf(d.z), 0.45) * BAG_D
		return _bag_pt(lx, ly, lz) - c)
	# the front flap's two straps down its face, brass buckles at their ends
	for s: float in [-1.0, 1.0]:
		var lx := s * 0.052
		b.paint(Color(1, 1, 1, 0.3), P_LEATHER)
		var sp := []
		for k in 6:
			var ly := lerpf(BAG_H + 0.006, -0.012, float(k) / 5.0)
			sp.append(_bag_pt(lx, ly, BAG_D + 0.0012 + 0.004 * smoothstep(BAG_H - 0.02, BAG_H + 0.006, ly)))
		b.group()
		b.sweep(sp, bn, 6, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a) * 0.0085, sin(a) * 0.0012))
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var bb := _bag_pt(lx, -0.008, BAG_D + 0.0026)
		_torus(b, bb, bn, 0.0105, 0.0019, 12, 4)
		b.group()
		_ellipsoid(b, bb + bn * 0.0012, _bag_basis(0.0), Vector3(0.0016, 0.009, 0.0014), 3, 6)
	# ---- the post: brown-paper parcels tied with twine, letters sealed with red wax
	b.paint(Color(1, 1, 1, 1), P_PAPER)
	var parcels := [[-0.035, 0.034, -0.004, Vector3(0.046, 0.036, 0.018), 0.16], [0.056, 0.016, 0.002, Vector3(0.03, 0.03, 0.016), -0.22],
			[-0.082, 0.006, 0.008, Vector3(0.022, 0.026, 0.012), 0.38]]
	for e: Array in parcels:
		_box(b, _bag_pt(float(e[0]), BAG_H + float(e[1]), float(e[2])), _bag_basis(float(e[4])), e[3])
	# twine bows on the big parcel's top
	var top_c := _bag_pt(-0.035, BAG_H + 0.034, -0.004) + _bag_basis(0.16).y * 0.0365
	b.paint(Color(1, 1, 1, 0.2), P_PAPER)
	for s: float in [-1.0, 1.0]:
		var ax := _bag_basis(0.16).x * s
		_torus(b, top_c + ax * 0.008 + Vector3.UP * 0.003, (bn + ax * 0.3).normalized(), 0.0065, 0.0013, 10, 4)
	var letters := [[0.012, 0.024, 0.016, 0.07], [-0.07, 0.028, 0.012, 0.3], [0.088, 0.02, 0.012, -0.36]]
	for e: Array in letters:
		var bs := _bag_basis(float(e[3]))
		var lc := _bag_pt(float(e[0]), BAG_H + float(e[1]), float(e[2]))
		b.paint(Color(1, 1, 1, 0.5), P_PAPER)
		_box(b, lc, bs, Vector3(0.04, 0.028, 0.0014))
		b.paint(Color(1, 1, 1, 1), P_WAX)
		b.group()
		_ellipsoid(b, lc + bs.z * 0.0018 + bs.y * 0.004, bs, Vector3(0.0072, 0.0072, 0.0018), 4, 10)
	_cache["satchel"] = b.commit()
	return _cache["satchel"]


# ================================================================ his crown: a winged halo with a parcel on it

const HALO_R := 0.16
const HALO_TUBE := 0.011
const HALO_CLEAR := 0.045
const HALO_TILT := 0.12


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "MessengerHalo"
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
	for key in ["gold", "gold_dark", "gold_hi", "feather", "paper", "twine"]:
		pal[key + "_col"] = Color(PALETTE[key])
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.mesh = _halo_mesh()
	mi.material_override = K.material("boop_halo", HALO_SHADER, pal)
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
	_torus(b, Vector3.ZERO, Vector3.UP, HALO_R, HALO_TUBE, 44, 8)
	# a little feathered wing either side (part 2), sweeping back and up off the ring
	b.paint(Color(1, 1, 1, 1), 2.0)
	for s: float in [-1.0, 1.0]:
		var root := Vector3(HALO_R * s, 0.0, -0.01)
		for i in 6:
			var f := float(i) / 5.0
			var dir := Vector3(s * (0.5 - 0.12 * f), 0.32 + 0.34 * f, -0.62 - 0.1 * f)
			_feather(b, root + Vector3(s * 0.004, 0.003 * i, -0.006 * i), dir, Vector3(s, 0.0, 0.0),
					0.115 - 0.028 * f, 0.023 - 0.003 * f, Vector3(s * 0.1, 0.3, 0.0))
	# the parcel riding on its back (part 3: brown paper, twine drawn across it), a twine bow on top (part 4)
	b.paint(Color(1, 1, 1, 1), 3.0)
	var pc := Vector3(0.012, HALO_TUBE + 0.031, -HALO_R + 0.006)
	var pb := Basis(Vector3.UP, 0.32) * Basis(Vector3.BACK, 0.1)
	_box(b, pc, pb, Vector3(0.046, 0.032, 0.036))
	b.paint(Color(1, 1, 1, 1), 4.0)
	var top := pc + pb.y * 0.033
	for s: float in [-1.0, 1.0]:
		_torus(b, top + pb.x * s * 0.009 + Vector3.UP * 0.004, (pb.z + pb.x * s * 0.4).normalized(), 0.0075, 0.0016, 10, 4)
	b.group()
	_ellipsoid(b, top + Vector3.UP * 0.002, pb, Vector3(0.0035, 0.003, 0.003), 4, 8)
	_cache["halo"] = b.commit_rigid()
	return _cache["halo"]


const HALO_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col; uniform vec3 feather_col;
uniform vec3 paper_col; uniform vec3 twine_col;
varying vec3 rp;
varying float part;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	VERTEX.y += 0.0035 * sin(TIME * 1.3) + 0.0012 * sin(TIME * 3.1);
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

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
	} else if (part < 2.5) {
		// the little wings: ivory feathers, a fine quill, gilded tips
		float across = abs(UV.x - 0.5) * 2.0;
		c = feather_col * (0.9 + 0.1 * smoothstep(0.0, 0.6, across));
		c *= 1.0 - 0.12 * exp(-pow(abs(fract(UV.x * 2.0) - 0.5) / 0.04, 2.0)) * (1.0 - UV.y);
		float tip = smoothstep(0.7, 0.9, UV.y);
		c = mix(c, mix(gold_col, gold_hi_col, fres), tip * 0.85);
		rough = mix(0.8, 0.35, tip);
		metal = tip * 0.4;
		spec = 0.35;
		emit = feather_col * 0.06 + gold_col * tip * 0.1;
	} else if (part < 3.5) {
		// brown paper, a soft crumple, twine tied both ways round it
		c = paper_col * (0.9 + 0.14 * n3(rp * 400.0)) * (0.95 + 0.06 * n3(rp * 90.0));
		float tw = max(1.0 - smoothstep(0.06, 0.1, abs(UV.x)), 1.0 - smoothstep(0.06, 0.1, abs(UV.y)));
		c = mix(c, twine_col * (0.85 + 0.2 * sin((rp.x + rp.y + rp.z) * 2500.0)), tw);
		rough = 0.9;
		metal = 0.0;
		spec = 0.2;
	} else {
		c = twine_col * (0.85 + 0.2 * sin((rp.x + rp.y + rp.z) * 2500.0));
		rough = 0.9;
		metal = 0.0;
		spec = 0.2;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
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
	var mat := K.material("boop_wing", WING_SHADER, {"white_col": Color("#fff8ec"), "ivory_col": Color("#f2e2c4"),
			"shade_col": Color("#d9c9b0"), "gold_col": Color("#eaa73a"), "gold_hi_col": Color(PALETTE["gold_hi"])})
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
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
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
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()      # (as seen: the shader turns them linear once)
	return K.material("boop" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 suit_col; uniform vec3 suit_shade_col; uniform vec3 shirt_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 tie_col; uniform vec3 tie_hi_col; uniform vec3 dot_col; uniform vec3 lining_col;
uniform vec3 vest_a_col; uniform vec3 vest_b_col; uniform vec3 vest_c_col;
uniform vec3 stripe_a_col; uniform vec3 stripe_b_col;
uniform vec3 shoe_col; uniform vec3 cap_col; uniform vec3 sole_col;
uniform vec3 leather_col; uniform vec3 leather_dk_col; uniform vec3 paper_col; uniform vec3 envelope_col;
uniform vec3 twine_col; uniform vec3 wax_col; uniform vec3 feather_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// polished gold: the room's light faked from the reflected view (so it never mirrors the flat preview sky brown)
vec3 goldc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(gold_dark_col, gold_col, 0.45 + 0.55 * sky);
	return mix(c, gold_hi_col, fres * 0.45 + 0.25 * pow(sky, 6.0));
}

// plum velvet: deep face-on, its nap catching the light toward the turning edges, a fine pile
vec3 velvet(vec3 p, vec3 n, vec3 view, mat4 ivm) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 wn = (ivm * vec4(n, 0.0)).xyz;
	float pile = 0.94 + 0.06 * n3(p * 2600.0);
	pile = mix(pile, 0.97, smoothstep(0.3, 1.0, length(fwidth(p)) * 2600.0));
	float crush = 0.92 + 0.1 * n3(p * 30.0);
	vec3 c = mix(suit_col * 1.4 + vec3(0.05, 0.02, 0.05), suit_col * 0.9, pow(facing, 0.5)) * pile * crush;
	c = mix(suit_shade_col, c, 0.55 + 0.45 * smoothstep(-0.7, 0.6, wn.y));
	return c;
}

// soft creases: a shadowed fold with a lit ridge beside it, d the distance across it
float crease(float d, float w) { return exp(-pow(abs(d / w), 2.0)) - 0.5 * exp(-pow(abs((d - w * 1.6) / w), 2.0)); }

// the waistcoat's brocade: marigold and teal harlequin diamonds, a magenta pip in each, a gold thread between
vec3 vest(vec3 p) {
	float u = (p.x + (p.y - 1.4) * 0.72) * 34.0;
	float v = (p.x - (p.y - 1.4) * 0.72) * 34.0;
	vec2 f = vec2(fract(u), fract(v)) - 0.5;
	float k = mod(floor(u) + floor(v), 2.0);
	vec3 c = mix(vest_a_col, vest_b_col, k);
	float pip = inside(length(f) - 0.14);
	c = mix(c, vest_c_col, pip * (0.85 - 0.25 * k));
	float edge = min(0.5 - abs(f.x), 0.5 - abs(f.y));
	float thread = 1.0 - smoothstep(0.02, 0.05, edge);
	thread = mix(thread, 0.15, smoothstep(0.2, 0.8, fwidth(u)));
	c = mix(c, gold_col * 1.05, thread * 0.8);
	float far_v = smoothstep(0.3, 1.0, fwidth(u));
	c = mix(c, mix(vest_a_col, vest_b_col, 0.45) * 0.95, far_v * 0.6);
	return c * (0.95 + 0.05 * n3(p * 900.0));
}

// the waistcoat's pointed hem (it covers the torso above this)
float vest_hem(vec3 p) {
	float ax = abs(p.x);
	float front = smoothstep(-0.02, 0.06, p.z);
	return mix(1.245, 1.228 - 0.024 * exp(-pow(abs((ax - 0.032) / 0.02), 2.0)) + 0.012 * smoothstep(0.05, 0.12, ax), front);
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
	bool is_vest = false;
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
		// the shirt: a crisp white cotton; on the torso the waistcoat over it, open in a V at his chest
		float wv = 0.5 + 0.5 * sin(rp.y * 3000.0) * sin((rp.x + rp.z) * 3000.0);
		wv = mix(wv, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y * 3000.0)));
		c = shirt_col * (0.96 + 0.04 * wv);
		c = mix(c, c * vec3(0.92, 0.93, 1.0), (1.0 - clamp(dot(nv, VIEW), 0.0, 1.0)) * 0.25);
		rough = 0.72;
		spec = 0.32;
		back = vec3(0.2);
		if (a > 0.9 && abs(rp.x) < 0.6) {
			float vx = 0.004 + max(rp.y - 1.5, 0.0) * 0.42;
			float open_v = step(0.0, rp.z) * step(1.5, rp.y) * inside(abs(rp.x) - vx);
			if (open_v < 0.5) { is_vest = true; }
			else {
				// the shirt's placket down the V
				c *= 1.0 - 0.1 * band(abs(rp.x) - 0.006, 0.0006);
			}
			// the waistcoat's edge: a shade where it lies over the shirt
			c *= 1.0 - 0.18 * exp(-pow(abs((abs(rp.x) - vx - 0.002) / 0.003), 2.0)) * step(1.5, rp.y) * step(0.0, rp.z) * (1.0 - open_v);
		}
	} else if (part < 2.5) {
		if (!FRONT_FACING) {
			// the lining: gold satin, a quilted diamond stitch
			vec2 dq = vec2(rp.x + rp.y, rp.x - rp.y) * 60.0 + vec2(rp.z * 60.0);
			float quilt = min(abs(fract(dq.x) - 0.5), abs(fract(dq.y) - 0.5));
			quilt = mix(smoothstep(0.0, 0.08, quilt), 1.0, smoothstep(0.2, 0.8, fwidth(dq.x)));
			c = mix(gold_col, lining_col, 0.82 + 0.18 * quilt) * (0.9 + 0.2 * fres);
			rough = 0.4;
			spec = 0.45;
			emit = lining_col * 0.06;
		} else {
			c = velvet(rp, nv, VIEW, INV_VIEW_MATRIX);
			rough = 0.9;
			spec = 0.2;
			if (a > 0.9) {
				// the body: a seam down his back to the vent, the breast pocket's welt on his left chest
				c *= 1.0 - 0.2 * band(rp.x, 0.0007) * step(rp.z, -0.02) * step(0.9, rp.y);
				float wy = rp.y - (1.616 + 0.12 * (rp.x - 0.06));
				float welt = step(0.06, rp.x) * step(rp.x, 0.126) * step(0.0, rp.z);
				c = mix(c, suit_shade_col * 0.9, band(wy, 0.0008) * welt);
				c = mix(c, c * 1.12, inside(abs(wy - 0.0045) - 0.004) * welt);
				// a waist seam round the back where the tails are let in
				c *= 1.0 - 0.15 * band(rp.y - 1.3, 0.0007) * step(rp.z, 0.0);
			} else if (a > 0.7) {
				// a lapel: plum satin with a sheen, a gold cord piping its edge
				vec3 sat = mix(suit_col * 0.9, suit_col * 1.9 + vec3(0.08, 0.04, 0.08), pow(fres, 1.4) * 0.8 + 0.1);
				c = sat;
				rough = 0.35;
				spec = 0.55;
				float g = smoothstep(0.86, 0.89, UV.x);
				c = mix(c, goldc(nv, VIEW, INV_VIEW_MATRIX), g);
				metal = 0.45 * g;
				rough = mix(rough, 0.3, g);
			} else if (a > 0.55) {
				// a sleeve: soft folds in the crook of the elbow, a seam under it, a gold cuff band
				float ex = abs(rp.x) - 0.629;
				float fr = smoothstep(-0.02, 0.03, rp.z);
				float f = 0.0;
				for (int k = -1; k <= 1; k++) {
					float kk = float(k);
					f += crease(ex - kk * 0.022 - (rp.y - 1.82) * 0.35 * kk, 0.0035) * (1.0 - 0.3 * abs(kk));
				}
				c *= 1.0 - 0.16 * f * fr * exp(-pow(abs(ex / 0.05), 2.0));
				float cuff = band(abs(rp.x) - 0.885, 0.0022);
				c = mix(c, goldc(nv, VIEW, INV_VIEW_MATRIX), cuff);
				metal = 0.45 * cuff;
			}
			back = suit_col * 0.3;
			rim = 0.3;
		}
	} else if (part < 3.5) {
		c = goldc(nv, VIEW, INV_VIEW_MATRIX);
		metal = 0.5;
		rough = 0.24;
		spec = 0.6;
		emit = gold_col * 0.04;
		if (a > 0.4 && a < 0.6) {
			float r = length(UV);
			c *= 1.0 - 0.25 * band(r - 0.72, 0.06);
			vec2 hq = abs(UV) - vec2(0.24);
			c = mix(c, gold_dark_col * 0.35, inside(length(hq) - 0.1));
		}
	} else if (part < 4.5) {
		// the bow tie: marigold silk, magenta polka dots, a sheen along its folds
		vec2 dq = vec2(rp.x * 1.0 + rp.z * 0.3, rp.y) * 190.0;
		vec2 df = fract(dq) - 0.5;
		float dots = inside(length(df) - 0.21);
		dots = mix(dots, 0.14, smoothstep(0.3, 0.9, fwidth(dq.x)));
		c = mix(tie_col, tie_hi_col, fres * 0.7);
		c = mix(c, dot_col, dots * 0.92);
		rough = 0.36;
		spec = 0.55;
		back = tie_col * 0.25;
	} else if (part < 5.5) {
		if (rp.y > 1.18 && rp.y > vest_hem(rp)) {
			is_vest = true;
		} else {
			// the trousers: dove grey, a plum stripe every couple of centimetres round the leg
			float lxa = rp.x - sign(rp.x) * 0.128;
			// (round each leg below, round him above, eased between so the stripes run on across the join)
			float ang = mix(atan(lxa, rp.z + 0.01), atan(rp.x, rp.z) * 1.6, smoothstep(0.97, 1.16, rp.y));
			float s = ang * 3.2;
			float st = band(fract(s) - 0.5, 0.11);
			st = mix(st, 0.26, smoothstep(0.3, 0.9, fwidth(s)));
			c = mix(stripe_a_col, stripe_b_col, st * 0.9);
			c *= 0.95 + 0.05 * n3(rp * 600.0);
			if (rp.y < 0.96) {
				// the break over the shoe and soft drags behind the knee
				float brk = band(rp.y - 0.155 - 0.01 * sin(rp.x * 90.0), 0.007) + 0.7 * band(rp.y - 0.19, 0.006);
				c *= 1.0 - 0.1 * brk * step(0.0, rp.z);
				float knee = crease(rp.y - 0.585 - 0.01 * sin(rp.x * 400.0), 0.006) + crease(rp.y - 0.618, 0.005);
				c *= 1.0 - 0.1 * knee * step(rp.z, 0.0);
			}
			rough = 0.82;
			back = vec3(0.16);
		}
	} else if (part < 6.5) {
		if (a > 0.75) {
			// two-tone shoes: cream uppers, oxblood wingtip caps and heels, brogue dots round the caps
			float lx = abs(rp.x) - 0.1453;
			float z = rp.z;
			float cap_d = z - (0.13 - 9.0 * lx * lx);
			float wing_d = min(z - 0.06, 0.036 + (z - 0.06) * 0.25 - rp.y) * step(0.026, abs(lx));
			float toe = max(cap_d, wing_d);
			float heel = -0.082 + 0.15 * (rp.y - 0.03) - z;
			float capd = max(toe, heel);
			float cap = smoothstep(-0.0008, 0.0008, capd);
			c = mix(shoe_col, cap_col, cap);
			float dots = band(capd + 0.0035, 0.0013) * step(0.3, sin((rp.x * 0.7 + rp.y + rp.z) * 1900.0));
			c = mix(c, c * 0.55, dots * 0.8);
			float lace = step(abs(lx), 0.013) * step(-0.035, z) * step(z, 0.045) * step(0.07, rp.y);
			float bars = band(fract(z * 70.0) - 0.5, 0.15);
			c = mix(c, cap_col * 0.6, lace * bars * 0.8);
			c = mix(c, c * 1.1 + 0.05, fres * 0.5);
			rough = mix(0.2, 0.18, cap);
			spec = 0.7;
		} else {
			c = sole_col;
			c = mix(c, c * 1.5, band(rp.y - 0.02, 0.0008) * 0.6);
			rough = 0.5;
			spec = 0.35;
		}
	} else if (part < 7.5) {
		// the satchel: tan leather, darker and worn at its edges and seams
		float grain = 0.9 + 0.12 * n3(rp * 700.0) + 0.05 * n3(rp * 60.0);
		c = mix(leather_col, leather_dk_col, fres * 0.55) * grain;
		if (a > 0.4 && a < 0.6) {
			// the strap: stitched down each edge
			float across = abs(UV.x - 0.25);
			float e = min(abs(UV.x - 0.06), abs(UV.x - 0.44));
			float stitch = band(e, 0.012) * step(0.5, fract(UV.y * 260.0));
			stitch *= step(UV.x, 0.5);
			c = mix(c, twine_col * 0.9, stitch * 0.7);
			c *= 1.0 - 0.15 * step(0.5, UV.x);
		} else if (a < 0.4) {
			c *= 0.85;
		}
		rough = 0.6;
		spec = 0.35;
		back = leather_col * 0.2;
	} else if (part < 8.5) {
		if (a > 0.75) {
			// brown paper, a soft crumple, twine tied round both ways
			c = paper_col * (0.9 + 0.14 * n3(rp * 400.0)) * (0.95 + 0.06 * n3(rp * 90.0));
			float tw = max(1.0 - smoothstep(0.06, 0.1, abs(UV.x)), 1.0 - smoothstep(0.06, 0.1, abs(UV.y)));
			c = mix(c, twine_col * (0.85 + 0.2 * sin((rp.x + rp.y + rp.z) * 2500.0)), tw);
			rough = 0.9;
		} else if (a > 0.35) {
			// an envelope: cream laid paper, its flap's V, a few lines of address
			c = envelope_col * (0.96 + 0.05 * n3(rp * 500.0));
			float flap = abs(UV.y - (0.85 - 0.75 * (1.0 - abs(UV.x))));
			c *= 1.0 - 0.18 * band(flap, 0.02);
			float addr = band(fract(UV.y * 5.0 + 0.5) - 0.5, 0.06) * step(abs(UV.x - 0.1), 0.45) * step(UV.y, -0.1) * step(-0.85, UV.y);
			c = mix(c, vec3(0.2, 0.22, 0.35), addr * 0.55);
			rough = 0.85;
		} else {
			c = twine_col * (0.85 + 0.2 * sin((rp.x + rp.y + rp.z) * 2500.0));
			rough = 0.9;
		}
		spec = 0.2;
		back = vec3(0.2);
	} else if (part < 9.5) {
		// the pocket square: marigold silk
		c = mix(tie_col, tie_hi_col, fres * 0.7) * (0.85 + 0.15 * n3(rp * 400.0));
		rough = 0.3;
		spec = 0.6;
		metal = 0.15;
	} else if (part < 10.5) {
		// sealing wax: deep red, glossy, a little lighter where it pooled thin at the rim
		c = mix(wax_col, wax_col * 1.5, fres * 0.6);
		rough = 0.22;
		spec = 0.6;
		back = wax_col * 0.3;
	} else {
		// the ankle wings: ivory feathers, a fine quill, gilded tips
		float across = abs(UV.x - 0.5) * 2.0;
		c = feather_col * (0.88 + 0.12 * smoothstep(0.0, 0.6, across));
		float tip = smoothstep(0.68, 0.9, UV.y);
		c = mix(c, goldc(nv, VIEW, INV_VIEW_MATRIX), tip * 0.85);
		rough = mix(0.8, 0.3, tip);
		metal = tip * 0.4;
		spec = 0.35;
		back = vec3(0.3) * (1.0 - tip);
		emit = gold_col * tip * 0.06;
	}
	if (is_vest) {
		c = vest(rp);
		rough = 0.5;
		spec = 0.45;
		metal = 0.0;
		back = vec3(0.12);
		rim = 0.15;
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
