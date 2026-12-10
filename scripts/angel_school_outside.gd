# The angel school's outside, the fine work (classroom.gd is the building): the four Ionic columns, the pediment's
# relief (the chapel's relic, the halo with its sunburst and star, between two great carved feathered wings), the
# name in gold on the frieze, the polished gold ridge beam, the cupola with the school bell, the acroteria, the
# windows (square marble frames, casements with their panes and handles on the room's side, some standing wide open
# on their hinges), the doors' marble surrounds (the doors themselves are DoorKit's), the foundation's big bevelled
# stones (an AI-made picture, assets/textures/angel_school/plinth.png, made on the 4090 with SDXL like the street
# surfaces). Ted's Dec 9 notes on the outside: handles inside, wings that read as wings, a shiny chased ridge beam, no
# cornice over the main door's sunburst, volutes clear of everything, square marble window frames.
extends RefCounted

const C = preload("res://scripts/classroom.gd")
const K = preload("res://scripts/demon_den.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const WHITE := Color(0.96, 0.955, 0.94)
const GOLD_DEEP := Color(0.8, 0.58, 0.2)


# What you bump into, outside: the doors' marble surrounds, the steps at the side and back doors (the doors are
# DoorKit's: classroom.gd collides them).
static func build(b, look: int, HB) -> void:
	var stone: Color = C.marble(look)
	for d: Dictionary in C.doors(look):
		if d["side"] != "hall":
			_surround(b, HB, d, stone, C.gild(look))
	# two steps up to the side and back doors (the floor inside is 0.3 up)
	var sd: Array = C.DOOR_SIDE
	var bd: Array = C.DOOR_BACK
	var hw := C.W * 0.5
	var hd := C.D * 0.5
	var sw := float(sd[1]) * 0.5 + 0.35
	b.ab(HB.PAVED, Vector3(hw, 0.0, float(sd[0]) - sw), Vector3(hw + 0.33, C.F1 - 0.1, float(sd[0]) + sw), stone.darkened(0.06))
	b.ab(HB.PAVED, Vector3(hw + 0.33, 0.0, float(sd[0]) - sw), Vector3(hw + 0.66, C.F1 - 0.2, float(sd[0]) + sw), stone.darkened(0.1))
	var bw := float(bd[1]) * 0.5 + 0.35
	b.ab(HB.PAVED, Vector3(float(bd[0]) - bw, 0.0, -hd - 0.33), Vector3(float(bd[0]) + bw, C.F1 - 0.1, -hd), stone.darkened(0.06))
	b.ab(HB.PAVED, Vector3(float(bd[0]) - bw, 0.0, -hd - 0.66), Vector3(float(bd[0]) + bw, C.F1 - 0.2, -hd - 0.33), stone.darkened(0.1))


# An outer door's marble surround (door space: x along the wall from the door's middle, y up from its foot, z out of
# the wall's outside face): plinth blocks at its feet, an eared architrave round the kit's jamb linings (their edges
# showing 12 mm), a frieze, a gilt fillet and a cornice over it. Looks-only boxes (so the flicker check sees them),
# each with a box to bump into.
static func _surround(b, HB, d: Dictionary, stone: Color, gold: Color) -> void:
	var DK = C.DK
	var w: float = d["w"]
	var h: float = d["h"]
	var jt: float = d["jamb"]
	var zo: float = d["z_out"]
	var xi: float = w * 0.5 - jt + DK.REVEAL
	var xo: float = xi + C.SURR
	var yb := 0.0 if d["side"] == "front" else -0.1   # (the portico's floor, or the top step)
	var pt := C.PB_TOP - C.F1
	var hy0: float = h - jt + DK.REVEAL
	var hy1: float = hy0 + C.SURR
	var lit := stone.lightened(0.2)
	var put := func(m: int, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, solid := true) -> void:
		var p0: Vector3 = DK._dp(d, Vector3(x0, y0, zo + z0))
		var p1: Vector3 = DK._dp(d, Vector3(x1, y1, zo + z1))
		b.ab(m, p0, p1, col, false)
		if solid:
			var q0: Vector3 = DK._dp(d, Vector3(x0, y0, zo))
			b.solid(q0.min(p1), q0.max(p1))
	# (each piece's back let a different depth into the wall: their backs would otherwise all lie in one plane)
	for sx: float in [-1.0, 1.0]:
		put.call(HB.CARVED, sx * (xi - 0.012), sx * (xo + 0.025), yb, pt, 0.0, C.PB_OUT, stone.lightened(0.12))
		put.call(HB.CARVED, sx * xi, sx * xo, pt, hy0, -0.008, C.SURR_OUT, lit)
	put.call(HB.CARVED, -(xo + 0.03), xo + 0.03, hy0, hy1, -0.016, C.SURR_OUT + 0.012, lit)
	put.call(HB.CARVED, -xo, xo, hy1, hy1 + 0.14, -0.024, 0.035, lit.lightened(0.1))
	if int(d.get("leaves", 1)) == 2:
		# the main door: no cornice (Ted, Dec 9: "the horizontal shelf blocking the sun thing here can please go"),
		# the frieze capped by its gilt fillet, kept behind the sunburst's face
		put.call(HB.GOLD, -(xo + 0.05), xo + 0.05, hy1 + 0.14, hy1 + 0.165, -0.032, 0.042, gold)
		return
	put.call(HB.GOLD, -(xo + 0.05), xo + 0.05, hy1 + 0.14, hy1 + 0.165, -0.032, 0.09, gold)
	put.call(HB.CARVED, -(xo + 0.09), xo + 0.09, hy1 + 0.165, hy1 + 0.27, -0.04, 0.15, lit)
	put.call(HB.CARVED, -(xo + 0.11), xo + 0.11, hy1 + 0.27, hy1 + 0.3, -0.048, 0.17, lit.lightened(0.08))


# Where a door's surround ends along its wall (from the door's middle): the foundation course runs 2 mm into its
# plinth blocks (Ted, Dec 7, note 5A).
static func surround_end(d: Dictionary) -> float:
	return float(d["w"]) * 0.5 - float(d["jamb"]) + C.DK.REVEAL + C.SURR + 0.025 - 0.002


static func _st(k: Dictionary, m: String) -> SurfaceTool:
	return K._st(k, m)


# A box between two corners (flat faces, all six drawn).
static func bx(st: SurfaceTool, a: Vector3, b: Vector3, col: Color, bas := Basis()) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	K._box(st, bas * ((lo + hi) * 0.5), hi - lo, col, bas)


static func dress(k: Dictionary, look: int) -> void:
	var gold: Color = C.gild(look)
	var stone: Color = C.marble(look)
	for x: float in C.COLS:
		_column(k, Vector3(x, C.F1, C.PZ), gold, stone)
	_pediment(k, gold, stone)
	_name(k, gold)
	_cupola(k, gold, stone)
	_ridge(k, gold)
	_plinth(k, stone)
	for w: Array in C.WINDOWS:
		_window(k, w, gold)
		_frame(k, w, stone)
	_fanlight(k, gold)


# ---------------------------------------------------------------- the columns

# An Ionic column standing at `foot`: a square plinth and an Attic base, a fluted shaft that swells a little and
# narrows toward the top, a necking, and the capital: an echinus under two cushions that roll up into the volutes
# (gilded) at front and back, and a thin abacus.
static func _column(k: Dictionary, foot: Vector3, gold: Color, stone: Color) -> void:
	var m := _st(k, "marble")
	var r := C.COL_R
	bx(m, foot + Vector3(-0.4, 0.0, -0.4), foot + Vector3(0.4, 0.12, 0.4), stone)
	K._lathe(m, [[0.37, 0.12, true], [0.37, 0.16], [0.35, 0.2], [0.32, 0.215, true], [0.3, 0.235], [0.33, 0.255, true], [0.34, 0.28], [0.32, 0.3], [0.0, 0.3]], foot, 12, stone)
	var top := C.CAP - foot.y - 0.42
	var pts := []
	var radii := []
	for i in 4:
		var t := i / 3.0
		pts.append(foot + Vector3(0, 0.3 + t * (top - 0.3), 0))
		radii.append(r * (1.0 + 0.025 * sin(t * PI * 0.9) - 0.13 * t))
	K._sweep(m, pts, radii, 32, stone, {"open": true, "sec": func(a: float, _u: float) -> float:
		return 1.0 - 0.06 * pow(absf(sin(a * 8.0)), 0.6)})   # (sixteen flutes, the arrises sharp)
	var ty := foot.y + top
	var rt: float = radii[3]
	# (the bell and the echinus flare no wider than rt + 0.07: at rt + 0.1 they reached out through the volutes, Ted's
	# Dec 9 note: "clipped off by the pillars")
	K._lathe(m, [[0.0, ty], [rt, ty, true], [rt + 0.025, ty + 0.02], [rt + 0.02, ty + 0.05, true], [rt - 0.005, ty + 0.07], [rt + 0.05, ty + 0.16, true], [rt + 0.07, ty + 0.22, true], [0.0, ty + 0.22]].map(func(q: Array) -> Array:
		var o := q.duplicate()
		o[1] = float(o[1]) - foot.y
		return o), foot, 12, stone)
	# the cushions, front to back on each side, waisted in the middle, and the block between them under the abacus
	var cy := ty + 0.27
	bx(m, Vector3(foot.x - 0.27, cy - 0.03, foot.z - 0.31), Vector3(foot.x + 0.27, cy + 0.097, foot.z + 0.31), stone)
	for sx: float in [-1.0, 1.0]:
		var cp := []
		var cr := []
		for i in 5:
			var t := i / 4.0
			cp.append(Vector3(foot.x + sx * 0.27, cy - 0.02, foot.z - 0.32 + 0.64 * t))
			cr.append(0.115 * (1.0 - 0.25 * sin(t * PI)))
		K._sweep(m, cp, cr, 8, stone, {"side": Vector3.UP})
		# the volutes, one on each face, wholly in front of everything behind them and under the abacus: a scroll
		# starting at the canalis' end at the top, rolling outward and down and in, tightening to a boss at its eye
		for sz: float in [-1.0, 1.0]:
			var sp := []
			var sr := []
			var c0 := Vector3(foot.x + sx * 0.27, cy - 0.05, foot.z + sz * 0.335)
			var segs := 20 if sz > 0.0 else 12   # (the street's side rounder; the back faces the wall)
			for j in segs + 1:
				var t := float(j) / segs
				var a := PI * 0.5 - sx * t * TAU * 1.75
				var rad := 0.125 * (1.0 - 0.74 * t)
				sp.append(c0 + Vector3(cos(a) * rad, sin(a) * rad, sz * 0.008 * t))
				sr.append(lerpf(0.017, 0.011, t))
			K._sweep(_st(k, "ch_gold"), sp, sr, 4, gold, {"side": Vector3.BACK * sz})
			K._blob(_st(k, "ch_gold"), c0 + Vector3(0, 0, sz * 0.012), Vector3(0.03, 0.014, 0.03), gold, {"lat": 2, "lon": 6}, Basis(Vector3.RIGHT, PI * 0.5))
	# the canalis: a gilt band across each face from one volute's top to the other's
	for sz: float in [-1.0, 1.0]:
		bx(_st(k, "ch_gold"), Vector3(foot.x - 0.27, cy + 0.058, foot.z + sz * 0.3), Vector3(foot.x + 0.27, cy + 0.09, foot.z + sz * 0.342), gold)
	# the echinus between them, and the abacus on top
	K._lathe(m, [[0.0, cy - 0.12], [rt + 0.02, cy - 0.12, true], [rt + 0.05, cy - 0.06], [rt + 0.065, cy - 0.02, true], [0.0, cy - 0.02]].map(func(q: Array) -> Array:
		var o := q.duplicate()
		o[1] = float(o[1]) - foot.y
		return o), foot, 12, stone)
	bx(m, Vector3(foot.x - 0.39, cy + 0.1, foot.z - 0.34), Vector3(foot.x + 0.39, C.CAP, foot.z + 0.34), stone.lightened(0.1))
	bx(_st(k, "ch_gold"), Vector3(foot.x - 0.372, cy + 0.095, foot.z - 0.322), Vector3(foot.x + 0.372, cy + 0.112, foot.z + 0.322), gold)


# ---------------------------------------------------------------- the pediment

# In the tympanum: the chapel's relic as a gilded relief (its foot and knop, the halo, the sunburst of long and short
# rays, the gems, the star), with a great carved wing spreading either side of it along the slope.
static func _pediment(k: Dictionary, gold: Color, stone: Color) -> void:
	var face := C.D * 0.5 - 0.04   # (the tympanum's face)
	var s := 1.7
	var at := Vector3(0, C.WT + 0.1, face)
	relic(k, at, s, gold, Basis())
	# the wings (Ted, Dec 9: the old rows of flat shards didn't read as anything): a great wing spread along each slope,
	# its leading edge under the raking cornice, the long primaries fanning out into the corner, the secondaries
	# hanging from the arm, two rows of short coverts over their roots, a gilt line along the leading edge
	var st := _st(k, "ch_stone")
	var z0 := face - 0.004   # (every feather's edges let into the tympanum)
	var lim := func(x: float) -> float: return C.WT + (C.W * 0.5 - absf(x)) * C.PITCH - 0.22   # (under the cornice)
	var arm := [Vector2(0.72, 1.08), Vector2(1.4, 1.12), Vector2(2.2, 0.9), Vector2(3.0, 0.64), Vector2(3.6, 0.44)]
	var arm_y := func(x: float) -> float:
		for i in arm.size() - 1:
			if x <= arm[i + 1].x or i == arm.size() - 2:
				return C.WT + lerpf(arm[i].y, arm[i + 1].y, clampf((x - arm[i].x) / (arm[i + 1].x - arm[i].x), 0.0, 1.0))
		return C.WT
	# (the way a feather points, by where along the arm it springs: steep near the body, flat along the slope at the tip)
	var fdir := func(x: float) -> Vector2: return Vector2(0.25, -1.0).lerp(Vector2(1.0, -0.3), smoothstep(0.9, 3.6, x)).normalized()
	var pale := WHITE.lerp(stone, 0.4)
	for sx: float in [-1.0, 1.0]:
		var fe := func(root: Vector2, tip: Vector2, hw: float, h: float, col: Color) -> void:
			_feather(st, Vector2(root.x * sx, root.y), Vector2(tip.x * sx, tip.y), hw, h, z0, col)
		# the primaries, outermost first: from the wrist out into the corner
		for i in 6:
			var f := 1.0 - i / 5.0
			var rx := lerpf(2.55, 3.55, f)
			var tx := lerpf(3.25, 4.75, f)
			var ty: float = minf(lerpf(C.WT + 0.12, lim.call(4.75) - 0.09, f), lim.call(tx) - 0.09)
			fe.call(Vector2(rx, arm_y.call(rx) - 0.02), Vector2(tx, ty), 0.075, 0.05, stone.darkened(0.03))
		# the secondaries, hanging from the arm
		for i in 7:
			var f := i / 6.0
			var rx := lerpf(0.95, 2.45, f)
			fe.call(Vector2(rx, arm_y.call(rx) - 0.03), Vector2(rx + lerpf(0.3, 0.66, f), C.WT + 0.1 + 0.3 * pow(1.0 - f, 1.5)), 0.1, 0.055, stone)   # (the inner ones shorter)
		# the coverts: two rows of short rounded feathers over the roots (the lower row first: the upper lies on it)
		for i in 7:
			var rx := lerpf(1.0, 3.3, i / 6.0)
			var d: Vector2 = fdir.call(rx)
			var r := Vector2(rx, arm_y.call(rx) - 0.06) + d * 0.12
			fe.call(r, r + d * 0.42, 0.09, 0.07, pale)
		for i in 8:
			var rx := lerpf(0.85, 3.45, i / 7.0)
			var d: Vector2 = fdir.call(rx)
			var r := Vector2(rx, arm_y.call(rx) - 0.01)
			fe.call(r, r + d * 0.34, 0.085, 0.085, WHITE.lerp(stone, 0.2))
		# the arm: a rounded leading edge along the top, tapering to the wrist, a gilt line along it
		var ap := []
		var ar := []
		var gp := []
		for p: Vector2 in arm:
			ap.append(Vector3(p.x * sx, C.WT + p.y + 0.03, face + 0.02))
			ar.append(lerpf(0.06, 0.035, (p.x - 0.72) / 2.88))
			gp.append(Vector3(p.x * sx, C.WT + p.y + 0.03 + 0.8 * float(ar.back()), face + 0.02 + 0.5 * float(ar.back())))
		K._sweep(st, ap, ar, 6, WHITE.lerp(stone, 0.2), {"side": Vector3.BACK})
		K._sweep(_st(k, "ch_gold"), gp, [0.011, 0.011, 0.01, 0.009, 0.008], 4, gold)
		# the wing's shoulder, a rounded boss where it springs
		K._blob(st, Vector3(sx * 0.74, C.WT + 1.06, face + 0.02), Vector3(0.17, 0.15, 0.06), WHITE.lerp(stone, 0.2), {"lat": 4, "lon": 8})
	# acroteria: a gilded urn at each corner and a halo with its star at the peak
	for sx: float in [-1.0, 1.0]:
		var u := Vector3(sx * (C.W * 0.5 - 0.15), C.WT + 0.28, C.D * 0.5 - 0.05)
		K._lathe(_st(k, "ch_gilt"), [[0.0, 0.0], [0.13, 0.0, true], [0.13, 0.04], [0.06, 0.08, true], [0.07, 0.12], [0.15, 0.24], [0.13, 0.36], [0.08, 0.4, true], [0.1, 0.43], [0.05, 0.47], [0.0, 0.55]], u, 12, gold)
	var pk := Vector3(0, _cap_y() + 0.36, C.D * 0.5 - 0.05)   # (its foot let into the ridge beam's roll)
	K._lathe(_st(k, "ch_gilt"), [[0.0, -0.18], [0.12, -0.18, true], [0.05, -0.1], [0.025, 0.0], [0.0, 0.04]], pk, 12, gold)
	K._ring(_st(k, "ch_gilt"), pk + Vector3(0, 0.3, 0), Vector3.RIGHT, Vector3.UP, 0.24, 0.022, gold, 22, 4)
	ChapelDress()._starburst(_st(k, "ch_star"), pk + Vector3(0, 0.3, 0), 0.15, Color(1.0, 0.9, 0.62), Basis(Vector3.BACK, PI * 0.25), true)


# One carved feather in relief on the tympanum (a plane of z, the wall's face): from root to tip (x, y), half as wide
# as hw, standing h proud along its shaft; its edges are let into the wall at z0. A narrow quill, widest a third
# along, a rounded tip; each half its own smooth face, so the shaft is a crisp ridge down its middle.
static func _feather(st: SurfaceTool, root: Vector2, tip: Vector2, hw: float, h: float, z0: float, col: Color) -> void:
	var d := tip - root
	var ln := d.length()
	d /= ln
	var nv := Vector2(-d.y, d.x)
	var ts := [0.0, 0.35, 0.7, 0.88, 1.0]
	var wf := [0.45, 1.0, 0.92, 0.66, 0.0]
	var hf := [0.6, 1.0, 0.85, 0.55, 0.0]
	var mid := []
	var halves := [[], []]
	for i in ts.size():
		var p: Vector2 = root + d * ln * float(ts[i])
		var w: float = hw * float(wf[i])
		halves[0].append(Vector3(p.x + nv.x * w, p.y + nv.y * w, z0))
		halves[1].append(Vector3(p.x - nv.x * w, p.y - nv.y * w, z0))
		mid.append(Vector3(p.x, p.y, z0 + h * float(hf[i])))
	# (shaded in the colour too: the edges, where it meets the stone, a little darker, the shaft lighter, so the shape
	# reads in flat light)
	var dk := col.darkened(0.2)
	var lt := col.lightened(0.08)
	var uv := Vector2(0, 0.6)
	for e: Array in halves:
		K._grp(st)
		for i in 4:
			var a: Vector3 = e[i]
			var b: Vector3 = e[i + 1]
			var n := (b - a).cross(mid[i] - a)
			if n.z < 0.0:
				n = -n
			if i == 3:
				K._t(st, a, b, mid[i], dk, n, uv, uv, uv, dk, lt)
			else:
				K._t(st, a, b, mid[i + 1], dk, n, uv, uv, uv, dk, lt)
				K._t(st, a, mid[i + 1], mid[i], dk, n, uv, uv, uv, lt, lt)
	K._grp(st)
	K._t(st, halves[0][0], mid[0], halves[1][0], dk, Vector3(-d.x, -d.y, 0.0))   # (the quill's end, closed)


static func ChapelDress():
	return load("res://scripts/chapel_dress.gd")


# The relic (chapel_dress.gd `_relic`, the monstrance on the chapel's altar) at `at`, `s` times its size, turned by
# bas: a stepped foot, a turned stem with a jewelled knop, a halo round a sunburst of rays and a star of light.
static func relic(k: Dictionary, at: Vector3, s: float, gold: Color, bas: Basis) -> void:
	var g := _st(k, "ch_gilt")
	var prof := [[0.0, 0.385], [0.014, 0.38], [0.012, 0.3, true], [0.03, 0.285, true], [0.04, 0.265], [0.03, 0.245, true], [0.013, 0.23], [0.011, 0.12], [0.02, 0.1, true], [0.03, 0.085],
			[0.05, 0.05], [0.085, 0.03], [0.1, 0.022, true], [0.1, 0.012], [0.112, 0.01, true], [0.112, 0.0]]
	var up := [[0.0, 0.0]]   # (its foot closed underneath)
	for i in range(prof.size() - 1, -1, -1):
		var q: Array = prof[i].duplicate()
		q[0] = float(q[0]) * s
		q[1] = float(q[1]) * s
		up.append(q)
	up[1] = [up[1][0], up[1][1], true]   # (a hard edge round the foot)
	K._lathe(g, up, at, 12, gold, bas)
	for j in 6:
		var a := TAU * j / 6.0
		K._blob(_st(k, "ch_gem"), at + bas * (Vector3(cos(a) * 0.04, 0.265, sin(a) * 0.04) * s), Vector3.ONE * 0.009 * s, Color(0.85, 0.1, 0.15) if j % 2 == 0 else Color(0.15, 0.35, 0.95), {"lat": 3, "lon": 6})
	var c := at + bas * (Vector3(0, 0.56, 0) * s)
	var ax := bas * Vector3.RIGHT
	var ay := bas * Vector3.UP
	var az := bas * Vector3.BACK
	K._ring(g, c, ax, ay, 0.15 * s, 0.013 * s, gold, 24, 4)
	K._ring(g, c, ax, ay, 0.118 * s, 0.006 * s, gold.darkened(0.15), 20, 3)
	for j in 24:
		var a := TAU * j / 24.0
		var dir := ax * cos(a) + ay * sin(a)
		var ln := (0.13 if j % 2 == 0 else 0.075) * s
		K._point(g, c + dir * 0.16 * s, dir.cross(az) * (0.017 if j % 2 == 0 else 0.012) * s, az * 0.006 * s, c + dir * (0.16 * s + ln), gold, 4, gold.lightened(0.2))
	for j in 4:
		var a := TAU * (j + 0.5) / 4.0
		K._blob(_st(k, "ch_gem"), c + (ax * cos(a) + ay * sin(a)) * 0.15 * s + az * 0.012 * s, Vector3(0.012, 0.012, 0.008) * s, Color(0.15, 0.35, 0.95), {"lat": 3, "lon": 8})
	ChapelDress()._starburst(_st(k, "ch_star"), c, 0.1 * s, Color(1.0, 0.9, 0.62), bas * Basis(Vector3.BACK, PI * 0.25), true)


# ---------------------------------------------------------------- the name

# On the frieze, in gilt capitals: the school's name, a halo at each end; on the architrave under it, smaller, when
# it was founded.
static func _name(k: Dictionary, gold: Color) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var g := _st(k, "ch_gilt")
	var z := C.PZ + 0.3 + 0.011
	TF._text_flat(g, "HALO HEIGHTS ACADEMY", Vector3(0, C.CAP + 0.47, z), 0.27, 8.2, gold, 0.0)
	TF._text_flat(g, "EST. IN THE BEGINNING", Vector3(0, C.CAP + 0.12, C.PZ + 0.35 + 0.011), 0.12, 3.4, gold.darkened(0.08), 0.0)
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 4.85, C.CAP + 0.6, z + 0.01)
		K._ring(g, c, Vector3.RIGHT, Vector3.UP, 0.12, 0.018, gold, 16, 4)
		for j in 8:   # (little rays round it)
			var a := TAU * (j + 0.5) / 8.0
			var d := Vector3(cos(a), sin(a), 0)
			K._point(g, c + d * 0.15, d.cross(Vector3.BACK) * 0.014, Vector3(0, 0, 0.004), c + d * 0.21, gold, 3)


# Over the main door: the relic's sunburst again in gilt, its disc whole (the surround's cornice, which hid its lower
# half, is gone: Ted, Dec 9), set back against the wall and over the frieze, its rays fanning up.
static func _fanlight(k: Dictionary, gold: Color) -> void:
	var g := _st(k, "ch_gilt")
	var h := float(C.DOOR_MAIN[3]) - C.F1
	var c := Vector3(C.DOOR_MAIN[0], C.F1 + h - 0.05 + C.DK.REVEAL + C.SURR + 0.3 + 0.004, C.FZ + 0.05)
	K._lathe(g, [[0.0, -0.06], [0.24, -0.06, true], [0.24, 0.02], [0.0, 0.02]], c, 20, gold, Basis(Vector3.RIGHT, PI * 0.5))
	for j in 11:
		var a := PI * (j + 1) / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		var ln := 0.34 if j % 2 == 0 else 0.22
		K._point(g, c + d * 0.25, d.cross(Vector3.BACK) * 0.03, Vector3(0, 0, 0.012), c + d * (0.25 + ln), gold, 4, gold.lightened(0.2))
	K._ring(g, c, Vector3.RIGHT, Vector3.UP, 0.25, 0.02, gold, 24, 5)
	ChapelDress()._starburst(_st(k, "ch_star"), c + Vector3(0, 0.05, 0.04), 0.09, Color(1.0, 0.9, 0.62), Basis(Vector3.BACK, PI * 0.25), true)


# ---------------------------------------------------------------- the ridge beam

# The middle of the builder's gilt ridge cap (HollowBuildings' gable_roof: 0.36 wide, 0.22 tall), which the beam here
# is drawn round.
static func _cap_y() -> float:
	return C.RIDGE + 0.2 / cos(atan(C.PITCH)) + 0.02


# The gold ridge beam (Ted, Dec 9: "a bit more shiny, and with a little texture... just a prismatic rectangle"): a
# polished roll on a fascia, drawn round the builder's plain cap, with chased lines along the roll, a bead-and-reel
# along each edge, two chased bands near the ends and a small sunburst on its front end, under the halo.
static func _ridge(k: Dictionary, gold: Color) -> void:
	var g := _st(k, "ch_gilt")
	var cy := _cap_y()
	var z1 := C.D * 0.5 + 0.215
	var r := 0.22   # (the roll: its chords stay clear of the cap's corners)
	var right := [Vector2(0.235, cy - 0.12), Vector2(0.235, cy - 0.012), Vector2(r, cy)]
	for i in range(1, 8):
		var a := PI * 0.5 * i / 8.0
		right.append(Vector2(cos(a), sin(a) * 1.0) * r + Vector2(0, cy))
	var prof := right.duplicate()
	prof.append(Vector2(0, cy + r))
	for i in range(right.size() - 1, -1, -1):
		prof.append(Vector2(-right[i].x, right[i].y))
	var mid := Vector2(0, cy - 0.04)
	_extrude(g, prof, -z1, z1, mid, gold, 2)
	# the bottom, closed (inside the roof)
	K._grp(g)
	K._q(g, Vector3(-0.235, cy - 0.12, -z1), Vector3(0.235, cy - 0.12, -z1), Vector3(0.235, cy - 0.12, z1), Vector3(-0.235, cy - 0.12, z1), gold, Vector3.DOWN)
	# its ends
	for zs: float in [-1.0, 1.0]:
		K._grp(g)
		for i in prof.size():
			var p: Vector2 = prof[i]
			var q: Vector2 = prof[(i + 1) % prof.size()]
			K._t(g, Vector3(mid.x, mid.y, z1 * zs), Vector3(p.x, p.y, z1 * zs), Vector3(q.x, q.y, z1 * zs), gold, Vector3(0, 0, zs))
	# chased lines along the roll
	for a: float in [PI / 6.0, PI / 3.0, PI * 2.0 / 3.0, PI * 5.0 / 6.0]:
		var rd := Vector3(cos(a), sin(a), 0)
		K._box(g, Vector3(0, cy, 0) + rd * r, Vector3(0.007, 0.006, z1 * 2.0 - 0.06), gold.lightened(0.1), Basis(Vector3(-rd.y, rd.x, 0), rd, Vector3.BACK))
	# two chased bands, each a little proud of the roll, near the ends
	var band := []
	for i in 9:
		var a := PI * i / 8.0
		band.append(Vector2(cos(a), sin(a)) * (r + 0.009) + Vector2(0, cy))
	for zc: float in [z1 - 0.5, -(z1 - 0.5)]:
		_extrude(g, band, zc - 0.025, zc + 0.025, mid, gold.lightened(0.06), 0)
		for sx: float in [-1.0, 1.0]:   # (its feet, closed, on the roll's springing)
			K._q(g, Vector3(sx * (r - 0.004), cy, zc - 0.025), Vector3(sx * (r + 0.009), cy, zc - 0.025), Vector3(sx * (r + 0.009), cy, zc + 0.025), Vector3(sx * (r - 0.004), cy, zc + 0.025), gold, Vector3.DOWN)
		for zs: float in [-1.0, 1.0]:   # (its two sides: the ring between the roll and the band's edge)
			K._grp(g)
			for i in 8:
				var a0 := PI * i / 8.0
				var a1 := PI * (i + 1) / 8.0
				var zz := zc + zs * 0.025
				K._q(g, Vector3(cos(a0) * (r - 0.004), cy + sin(a0) * (r - 0.004), zz), Vector3(cos(a1) * (r - 0.004), cy + sin(a1) * (r - 0.004), zz),
						Vector3(cos(a1) * (r + 0.009), cy + sin(a1) * (r + 0.009), zz), Vector3(cos(a0) * (r + 0.009), cy + sin(a0) * (r + 0.009), zz), gold, Vector3(0, 0, zs))
	# bead-and-reel along both edges of the roll (none inside the cupola's base)
	var pitch := 0.5
	var z := -z1 + 0.2
	while z < z1 - 0.15:
		if z < -1.25 - 0.2 or z > 0.45 + 0.2:
			for sx: float in [-1.0, 1.0]:
				var e := Vector3(sx * 0.236, cy - 0.006, z)
				K._blob(g, e, Vector3(0.022, 0.17, 0.022), gold, {"lat": 2, "lon": 4}, Basis(Vector3.RIGHT, PI * 0.5))
				K._blob(g, e + Vector3(0, 0, pitch * 0.5), Vector3(0.027, 0.012, 0.027), gold.darkened(0.05), {"lat": 2, "lon": 4}, Basis(Vector3.RIGHT, PI * 0.5))
		z += pitch
	# a sunburst on the front end, under the halo
	var c := Vector3(0, cy + 0.06, z1 - 0.004)
	K._lathe(g, [[0.0, 0.0], [0.085, 0.0, true], [0.085, 0.016], [0.05, 0.03], [0.0, 0.034]], c, 12, gold, Basis(Vector3.RIGHT, PI * 0.5))
	for j in 12:
		var a := TAU * (j + 0.5) / 12.0
		var dd := Vector3(cos(a), sin(a), 0)
		if dd.y < -0.8:
			continue   # (none straight down off the beam's end)
		K._point(g, c + Vector3(0, 0, 0.012) + dd * 0.08, dd.cross(Vector3.BACK) * 0.018, Vector3(0, 0, 0.006), c + Vector3(0, 0, 0.012) + dd * (0.17 if j % 2 == 0 else 0.13), gold, 3)


# A profile (x, y points, in order) pushed along z from z0 to z1, each side facing away from `mid`; `flat` sides at the
# start and end of the list are crisp, the rest one smooth face.
static func _extrude(st: SurfaceTool, prof: Array, z0: float, z1: float, mid: Vector2, col: Color, flat: int) -> void:
	K._grp(st)
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		if i < flat or i >= prof.size() - 1 - flat:
			K._grp(st)
		elif i == flat:
			K._grp(st)
		var m := (p + q) * 0.5 - mid
		K._q(st, Vector3(p.x, p.y, z0), Vector3(q.x, q.y, z0), Vector3(q.x, q.y, z1), Vector3(p.x, p.y, z1), col, Vector3(m.x, m.y, 0))


# ---------------------------------------------------------------- the cupola

# On the ridge: six slender columns on a moulded base round the school bell, under a gilded dome with a halo on
# its finial.
static func _cupola(k: Dictionary, gold: Color, stone: Color) -> void:
	var m := _st(k, "marble")
	var c := Vector3(0, C.RIDGE + 0.68, -0.4)
	K._lathe(m, [[0.8, 0.0, true], [0.8, 0.06], [0.74, 0.1], [0.0, 0.1]], c, 16, stone)   # (no disc under: it sits on its pedestal)
	for i in 6:
		var a := TAU * i / 6.0   # (two of them carry the bell's bar; it swings out between the others, front and back)
		var f := c + Vector3(cos(a) * 0.62, 0.1, sin(a) * 0.62)
		K._lathe(m, [[0.075, 0.0, true], [0.075, 0.05], [0.045, 0.1, true], [0.038, 0.95], [0.075, 1.04, true]], f, 8, stone)
	var e := c + Vector3(0, 1.14, 0)
	K._lathe(m, [[0.0, 0.0], [0.72, 0.0, true], [0.8, 0.05], [0.8, 0.16, true], [0.86, 0.2], [0.86, 0.25, true], [0.0, 0.25]], e, 16, stone.lightened(0.05))
	K._ring(_st(k, "ch_gold"), e + Vector3(0, 0.105, 0), Vector3.RIGHT, Vector3.BACK, 0.805, 0.014, gold, 20, 4)
	var dome := []
	for i in 7:
		var t := i / 6.0
		var a := t * PI * 0.5
		dome.append([0.74 * cos(a), 0.25 + 0.68 * sin(a)])
	dome.append([0.0, 0.25 + 0.68])
	dome[0] = [dome[0][0], dome[0][1], true]
	dome.push_front([0.0, 0.25])   # (closed underneath, a hard edge round its rim: the rim was open to see up into)
	K._lathe(_st(k, "ch_gilt"), dome, e, 16, gold)
	var fin := e + Vector3(0, 0.93, 0)
	K._lathe(_st(k, "ch_gilt"), [[0.0, 0.0], [0.09, 0.0, true], [0.03, 0.08], [0.06, 0.16], [0.07, 0.2], [0.05, 0.25], [0.015, 0.3], [0.015, 0.42], [0.0, 0.44]], fin, 12, gold)
	K._ring(_st(k, "ch_gilt"), fin + Vector3(0, 0.62, 0), Vector3.RIGHT, Vector3.BACK.rotated(Vector3.RIGHT, -0.25), 0.2, 0.022, gold, 20, 4)
	# the bar across the top, between two columns: the bell's axle. The bell itself is the chapel's (chapel_bell.gd,
	# hung by classroom.gd's dress() at bell_at()): it swings and rings when someone bumps it, and is solid (Dec 10:
	# it was drawn into the building's mesh, so it neither rang nor stopped anyone).
	var bar_y := e.y - 0.06
	bx(_st(k, "steel"), Vector3(-0.62, bar_y - 0.04, c.z - 0.03), Vector3(0.62, bar_y, c.z + 0.03), Color(0.2, 0.2, 0.22))


# Where the school bell's pivot is (building space): on the cupola's bar, in the middle.
static func bell_at() -> Vector3:
	return Vector3(0, C.RIDGE + 0.68 + 1.14 - 0.06 - 0.02, -0.4)


# ---------------------------------------------------------------- the foundation

# Big bevelled stones round the foot of the walls, stopping at the doors, and down the podium's sides and front.
static func _plinth(k: Dictionary, stone: Color) -> void:
	var st := _st(k, "plinth")
	var hw := C.W * 0.5
	var hd := C.D * 0.5
	var col := stone
	var y1 := 0.64
	var o := 0.1
	# the back (cut at the back door)
	var ends := {}
	for d: Dictionary in C.doors(0):
		ends[d["side"]] = [float(d["u"]) - surround_end(d), float(d["u"]) + surround_end(d)]
	var b0: float = ends["back"][0]
	var b1: float = ends["back"][1]
	for seg: Array in [[-hw - o, b0], [b1, hw + o]]:
		bx(st, Vector3(seg[0], -0.01, -hd - o), Vector3(seg[1], y1, -hd + 0.02), col)
	# the right (cut at the side door), the left
	var s0: float = ends["right"][0]
	var s1: float = ends["right"][1]
	for seg: Array in [[-hd + 0.02, s0], [s1, C.FZ]]:
		bx(st, Vector3(hw - 0.02, -0.01, seg[0]), Vector3(hw + o, y1, seg[1]), col)
	bx(st, Vector3(-hw - o, -0.01, -hd + 0.02), Vector3(-hw + 0.02, y1, C.FZ), col)
	# the podium under the portico: its sides and front, a little proud of the marble floor's edge
	for sx: float in [-1.0, 1.0]:
		bx(st, Vector3(sx * hw - 0.02 * sx, -0.01, C.FZ), Vector3(sx * (hw + o), C.F1 - 0.006, hd + o), col)
	bx(st, Vector3(-hw + 0.01, C.F1 - 0.1, hd - 0.02), Vector3(hw - 0.01, C.F1 - 0.006, hd + 0.012), col)


# ---------------------------------------------------------------- windows

# A window's frame (in the opening, in the wall's middle), its transom light, and two casements of six panes each:
# shut, or standing wide open square to the wall (the open ones are big enough to climb through).
static func _window(k: Dictionary, w: Array, gold: Color) -> void:
	var at: Array = C._wall_at(w[0])
	var out := (Vector3.BACK if at[0] == 0 else Vector3.RIGHT) * float(at[4])
	var along := Vector3.RIGHT if at[0] == 0 else Vector3.BACK
	var y: Array = C.WIN1 if int(w[2]) == 1 else C.WIN2
	var u: float = w[1]
	var c0 := (Vector3(u, 0, at[1]) if at[0] == 0 else Vector3(at[1], 0, u))
	var bas := Basis(along, Vector3.UP, along.cross(Vector3.UP))   # (local x along the wall, z through it)
	var paint := _st(k, "paint")
	var glass := _st(k, "glass")
	var white := Color(0.97, 0.97, 0.95)
	var hw := C.WIN_W * 0.5 - 0.012   # (inside the stone frame's lip)
	var yb: float = float(y[0]) + 0.012
	var yt: float = float(y[1]) - 0.012
	var dep := 0.12
	var f := 0.065
	# the box frame and the transom bar
	_lbx(paint, c0, bas, Vector3(-hw, yb, -dep * 0.5), Vector3(-hw + f, yt, dep * 0.5), white)
	_lbx(paint, c0, bas, Vector3(hw - f, yb, -dep * 0.5), Vector3(hw, yt, dep * 0.5), white)
	_lbx(paint, c0, bas, Vector3(-hw + f, yt - f, -dep * 0.5), Vector3(hw - f, yt, dep * 0.5), white)
	_lbx(paint, c0, bas, Vector3(-hw + f, yb, -dep * 0.5 - 0.02), Vector3(hw - f, yb + 0.05, dep * 0.5 + 0.02), white.darkened(0.04))
	var tb := float(y[1]) - C.TRANSOM
	_lbx(paint, c0, bas, Vector3(-hw + f, tb - 0.03, -dep * 0.5), Vector3(hw - f, tb + 0.03, dep * 0.5), white)
	# the transom light: three panes
	for i in 2:
		var x := lerpf(-hw + f, hw - f, (i + 1) / 3.0)
		_lbx(paint, c0, bas, Vector3(x - 0.012, tb + 0.03, -0.015), Vector3(x + 0.012, yt - f, 0.015), white)
	_glass(glass, c0, bas, Vector3(-hw + f, tb + 0.03, 0.0), Vector3(hw - f, yt - f, 0.0), out)
	# the casements
	var lw := (hw - f) - 0.004
	var lh0 := yb + 0.05
	var lh1 := tb - 0.03
	for s: float in [-1.0, 1.0]:
		var pl := _place(w, s)
		# (its handle on the room's side: shut, that is in from the wall; swung open, the face toward the opening's
		# middle. Ted, Dec 9: on the right and back walls they were all outside, the leaf's own z read as "in")
		var inn: Vector3 = -out if not w[3] else -along * s
		_casement(paint, glass, pl[0], pl[1], lh0, lw, lh1 - lh0, s, white, gold, k, inn)
		if w[3]:   # (its two hinges: their knuckles on the frame's outer corner, the leaves let in out of sight)
			var g := _st(k, "ch_gold")
			var pt := func(a: float, yy: float, o: float) -> Vector3: return c0 + along * s * a + Vector3.UP * yy + out * o
			var e := hw - f   # (the stile's inner face)
			for yy: float in [lh0 + 0.12, lh1 - 0.12]:
				K._sweep(g, [pt.call(e + 0.004, yy - 0.05, dep * 0.5 + 0.006), pt.call(e + 0.004, yy + 0.05, dep * 0.5 + 0.006)], [0.007, 0.007], 6, gold)


# A window's marble frame (Ted, Dec 9: "squared correctly... a beautiful marble"): one square architrave all round on
# the room's side, every member the same width, mitre lines meeting at the corners, lining the reveal through the
# wall; outside the same three sides standing on a sill with short horns. Drawn round the builder's old frames
# (classroom.gd `b.frames`: jambs, lintel, sill), which it hides wholly, so it looks the same with or without them.
static func _frame(k: Dictionary, w: Array, stone: Color) -> void:
	var at: Array = C._wall_at(w[0])
	var out := (Vector3.BACK if at[0] == 0 else Vector3.RIGHT) * float(at[4])
	var along := Vector3.RIGHT if at[0] == 0 else Vector3.BACK
	var c0 := (Vector3(w[1], 0, at[1]) if at[0] == 0 else Vector3(at[1], 0, w[1]))
	var bas := Basis(along, Vector3.UP, out)   # (x along the wall, z out of the building)
	var y: Array = C.WIN1 if int(w[2]) == 1 else C.WIN2
	var b := float(y[0])
	var t := float(y[1])
	var h0 := C.WIN_W * 0.5
	var fw := 0.21     # (every member's width)
	var lip := 0.018   # (into the opening past the wall's cut)
	var zf := 0.197    # (both faces 7 cm proud of the wall's)
	var m := _st(k, "marble")
	var col := stone.lightened(0.05)
	for sx: float in [-1.0, 1.0]:   # the sides, through the wall
		_lbx(m, c0, bas, Vector3(sx * (h0 - lip), b + lip, -zf), Vector3(sx * (h0 + fw), t + fw, zf), col)
	_lbx(m, c0, bas, Vector3(-(h0 - lip), t - lip, -zf), Vector3(h0 - lip, t + fw, zf), col)   # the head, between them
	_lbx(m, c0, bas, Vector3(-(h0 + fw), b - fw, -zf), Vector3(h0 + fw, b + lip, 0.0), col)   # the foot, inside
	_lbx(m, c0, bas, Vector3(-(h0 + 0.23), b - 0.135, 0.0), Vector3(h0 + 0.23, b + 0.03, 0.335), col.darkened(0.02))   # the sill, outside


# Where a casement hangs: [its hinge foot, its basis] (x away from the hinge along -s, z through the leaf). Open ones
# are swung out square to the wall, their hinge edge against the frame's outer corner.
static func _place(w: Array, s: float) -> Array:
	var at: Array = C._wall_at(w[0])
	var out := (Vector3.BACK if at[0] == 0 else Vector3.RIGHT) * float(at[4])
	var along := Vector3.RIGHT if at[0] == 0 else Vector3.BACK
	var c0 := (Vector3(w[1], 0, at[1]) if at[0] == 0 else Vector3(at[1], 0, w[1]))
	var bas := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var hinge := Vector3(s * (C.WIN_W * 0.5 - 0.012 - 0.065), 0, 0.0)
	if not w[3]:
		return [c0 + bas * hinge, bas]
	return [c0 + bas * (hinge - Vector3(s * 0.023, 0, 0)) + out * 0.065, Basis(-out * s, Vector3.UP, (-out * s).cross(Vector3.UP))]


# An open window's casements as boxes to bump into: [hinge foot, basis, corner, corner] (the basis' own space).
static func casements(w: Array) -> Array:
	var y: Array = C.WIN1 if int(w[2]) == 1 else C.WIN2
	var hw := C.WIN_W * 0.5 - 0.012
	var lw := (hw - 0.065) - 0.004
	var lh0: float = float(y[0]) + 0.062
	var lh1: float = float(y[1]) - C.TRANSOM - 0.03
	var res := []
	for s: float in [-1.0, 1.0]:
		var pl := _place(w, s)
		res.append([pl[0], pl[1], Vector3(-lw if s > 0.0 else 0.0, lh0, -0.022), Vector3(0.0 if s > 0.0 else lw, lh1, 0.022)])
	return res


# A box in a window's own frame (x along the wall, y up, z through it).
static func _lbx(st: SurfaceTool, o: Vector3, bas: Basis, a: Vector3, b: Vector3, col: Color) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	K._box(st, o + bas * ((lo + hi) * 0.5), hi - lo, col, bas)


# A pane of glass from a to b (in the frame's own space, z = 0), both faces.
static func _glass(st: SurfaceTool, o: Vector3, bas: Basis, a: Vector3, b: Vector3, out: Vector3) -> void:
	var p := [o + bas * Vector3(a.x, a.y, 0), o + bas * Vector3(b.x, a.y, 0), o + bas * Vector3(b.x, b.y, 0), o + bas * Vector3(a.x, b.y, 0)]
	K._flat(st)
	K._q(st, p[0], p[1], p[2], p[3], Color(0.8, 0.9, 0.97, 0.3), out)


# One casement leaf hung at `o` (its hinge, at the foot of the opening's height 0) in basis lb: it runs from the
# hinge along -s * x... drawn as stiles, rails and glazing bars, a pane behind them and a gilt handle.
static func _casement(paint: SurfaceTool, glass: SurfaceTool, o: Vector3, lb: Basis, y0: float, lw: float, lh: float, s: float, white: Color, gold: Color, k: Dictionary, inn: Vector3) -> void:
	var x0 := -lw if s > 0.0 else 0.0
	var x1 := 0.0 if s > 0.0 else lw
	var y1: float = y0 + lh
	var t := 0.022
	var st := 0.05
	_lbx(paint, o, lb, Vector3(x0, y0, -t), Vector3(x0 + st, y1, t), white)
	_lbx(paint, o, lb, Vector3(x1 - st, y0, -t), Vector3(x1, y1, t), white)
	_lbx(paint, o, lb, Vector3(x0 + st, y1 - st, -t), Vector3(x1 - st, y1, t), white)
	_lbx(paint, o, lb, Vector3(x0 + st, y0, -t), Vector3(x1 - st, y0 + 0.075, t), white)
	var xm := (x0 + x1) * 0.5
	_lbx(paint, o, lb, Vector3(xm - 0.01, y0 + 0.075, -0.012), Vector3(xm + 0.01, y1 - st, 0.012), white)
	for j in 2:   # (the glazing bars across: one each, through the upright bar, a hair thinner than it)
		var yy := lerpf(y0 + 0.075, y1 - st, (j + 1) / 3.0)
		_lbx(paint, o, lb, Vector3(x0 + st, yy - 0.01, -0.011), Vector3(x1 - st, yy + 0.01, 0.011), white)
	_glass(glass, o, lb, Vector3(x0 + st, y0 + 0.075, 0), Vector3(x1 - st, y1 - st, 0), lb.z)
	# a gilt lever handle on the meeting stile, on the inside face (`inn`), on its backplate
	var hx := x0 + st * 0.5 if s > 0.0 else x1 - st * 0.5
	var hy := y0 + lh * 0.48
	var g := _st(k, "ch_gold")
	var p0 := o + lb * Vector3(hx, hy, 0.0)
	inn = inn.normalized()
	var zi := t * signf(lb.z.dot(inn))   # (the inside face, in the leaf's own z)
	_lbx(g, o, lb, Vector3(hx - 0.013, hy - 0.06, zi), Vector3(hx + 0.013, hy + 0.03, zi * 1.27), gold)
	K._sweep(g, [p0 + inn * 0.026, p0 + inn * 0.045, p0 + inn * 0.05 + Vector3(0, -0.07, 0)], [0.008, 0.008, 0.007], 4, gold)


# ---------------------------------------------------------------- shaders

# The foundation stones: the AI picture laid on each face by where it is (a metre and a half to a copy), its own
# height for the bump; tinted toward the look's marble.
const PLINTH_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform bool detail = true;
uniform sampler2D tex_plinth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D h_plinth : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec3 n = abs(normalize(wn));
	vec2 uv = n.x > 0.5 ? wp.zy : (n.z > 0.5 ? wp.xy : wp.xz);
	uv = vec2(uv.x, -uv.y) / 1.6 + vec2(0.0, 0.17);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 c = vec3(0.6);
	float h = 0.5;
	if (detail) {
		c = texture(tex_plinth, uv).rgb;
		h = texture(h_plinth, uv).r;
	}
	// (the picture is a warm grey: lifted toward white, then the look's own marble)
	c = mix(c, vec3(1.0), 0.18) * tint * 1.25;
	ALBEDO = c;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	if (detail) {
		float hh = h * 0.012;
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
		AO = 0.65 + 0.35 * smoothstep(0.1, 0.5, h);
	}
}
"""
