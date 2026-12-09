# DoorKit: one carpenter-correct door for every walk-in building (Ted, Dec 7, note 2: hinges where hinges go, leaves
# that fit the frame they close into, thick enough, attached at every angle, hardware on the latch side).
#
# HOW A BUILDING USES IT
#   var d := DoorKit.make({"at": .., "along": .., "out": .., "w": 1.0, "h": 2.2, ...})   # same spec in build() and dress()
#   DoorKit.collide(b, d)      # in build(): b.cbox() boxes for the frame, casings, sill and the leaves where they stand
#   DoorKit.draw(k, d)         # in dress(): writes into the dressing's buckets k (name -> SurfaceTool from P.begin())
#   DoorKit.cut(d, -1 / +1)    # [half width, top] (door space) where a band on the inside / outside face (skirting,
#                              # wainscot, plaster, plinth) should end: 2 mm into the casing or the frame, never touching
#   DoorKit.on_wall(side, W, D, u, y, T) -> {"at", "along", "out"} for the four walls of a box building.
# The wall opening itself is the building's: cut it with the wall (HollowBuildings Bld.wall/shell) and give the door
# op kind "hole" so the shell draws no trim of its own round it (the kit's frame lines the opening).
#
# DOOR SPACE: x along the wall (`along`), y up from the opening's foot (the finished floor), z out of the building
# (`out`); `at` is the middle of the opening's foot, in the middle of the structural wall.
#
# SPEC (only at, along, out, w, h are needed; the rest have defaults by style):
#   w, h            the opening cut in the wall (between its cut faces; h from the floor to the head)
#   z_in, z_out     the finished wall faces (default -0.125 / +0.125; pass z_in = -T/2 - lining for a plastered room)
#   style           "panel" (4 or 6 raised panels, "panels": 4/6), "glazed" (shop door: glass over a panel,
#                   "bars": Vector2i glazing bars), "plank" (ledged and braced: boards outside, ledges and braces on the
#                   side it swings to, every brace's foot at the hinge side), "oak" (heavy two-layer boarded door with
#                   studs and iron bands)
#   leaves          1 or 2 (a pair: hinged on both jambs, an astragal on the first leaf's stop side, flush bolts)
#   hinge           a single leaf's hinge jamb: -1 the jamb toward -along, +1 toward +along
#   swing           -1 opens into the building (toward -out), +1 opens outward
#   open            degrees (0 shut); -1 = propped all the way back: the largest angle that clears the casing, the
#                   frame, the wall's linings ("clear") and anything in "avoid"; an Array gives one per leaf
#   split           a stable door: each leaf cut in two at this height (both halves at the same angle)
#   transom         height of a transom bar under a glazed light (0: none); the leaves stop under it
#   exterior        true: a hardwood sill and threshold, a weatherboard on an in-swinging leaf, 3 hinges, a keyhole
#   frame           "lining" (jamb linings and planted stops, casings), "heavy" (chunky rebated timber frame standing
#                   proud of both faces, no casings: cottages, barns), "none" (a gate between posts: no frame drawn)
#   jamb            the jamb/lining thickness across the opening (lining 0.034, exterior 0.05, heavy 0.09)
#   proud           how far a heavy frame stands out of each finished face (0.025)
#   thick           leaf thickness (panel 0.048, exterior 0.058, glazed 0.055, plank 0.062, oak 0.085)
#   casing_in/out   [width, thickness] of the architrave on that face, [] for none (lining frames: [0.085, 0.03])
#   plinth_in/out   [height, thickness]: plinth blocks under the casing (a skirting thicker than the casing ends in them)
#   hinges          "butt" (3 per tall or outside door, else 2; the knuckle's throw grows by itself when the leaf must
#                   fold back over a casing), "strap" (bands on pintles, on the ledges), "heavy" (long wide straps)
#   hardware        "knob", "lever", "push" (bar handles and kick plates), "latch" (Suffolk latch: grip outside, bar,
#                   staple and keeper inside), "ring" (ring handles), "none"; knob_h its height (0.97)
#   clear           [leaf face, hardware]: how far the open leaf must stay off the finished wall face it folds toward
#   avoid           extra [x0, x1, z0, z1] boxes (door space, plan) the open leaf must not enter
#   col, frame_col, casing_col, metal (Color: iron or brass by style), mats {"leaf": bucket, "frame": bucket,
#                   "iron":.., "brass":.., "glass":..} to rename the buckets drawn into (defaults "paint", "iron"...)
#
# Hinges: every knuckle's axis is at the corner of the leaf's hinge edge and the face it swings toward, against the
# jamb's corner, and the leaf is drawn by turning the shut leaf about exactly that axis, so it is hung at any angle.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const GAP := 0.003       # leaf to frame (each side and the top)
const MEET := 0.004      # between a pair's leaves
const SET := 0.004       # the shut leaf's swing-side face is this far inside the frame's
const REVEAL := 0.012    # the casing stands back from the jamb's face this much (the lining's edge shows)
const BRASS := Color(0.8, 0.63, 0.3)
const IRON := Color(0.13, 0.12, 0.11)
const ASTRAGAL := [0.02, 0.013]   # how far a pair's astragal reaches past the first leaf's meeting edge, how thick
const STRIKE := [0.013, 0.007, 0.022]   # the strike's hole: half height, half depth across the jamb; the mortise's depth


static func on_wall(side: String, w: float, d: float, u: float, y: float, t := 0.25) -> Dictionary:
	match side:
		"front": return {"at": Vector3(u, y, d * 0.5 - t * 0.5), "along": Vector3.RIGHT, "out": Vector3.BACK}
		"back": return {"at": Vector3(u, y, -d * 0.5 + t * 0.5), "along": Vector3.RIGHT, "out": Vector3.FORWARD}
		"right": return {"at": Vector3(w * 0.5 - t * 0.5, y, u), "along": Vector3.BACK, "out": Vector3.RIGHT}
	return {"at": Vector3(-w * 0.5 + t * 0.5, y, u), "along": Vector3.BACK, "out": Vector3.LEFT}


# ---------------------------------------------------------------- the numbers

static func make(spec: Dictionary) -> Dictionary:
	var d := spec.duplicate(true)
	var style: String = d.get("style", "panel")
	d["style"] = style
	var boarded := style == "plank" or style == "oak"
	var frame: String = d.get("frame", "heavy" if boarded else "lining")
	d["frame"] = frame
	var ext: bool = d.get("exterior", false)
	d["exterior"] = ext
	var leaves := int(d.get("leaves", 1))
	d["leaves"] = leaves
	var s := float(d.get("swing", -1.0))
	d["swing"] = s
	d["hinge"] = float(d.get("hinge", -1.0))
	d["split"] = float(d.get("split", 0.0))
	d["transom"] = float(d.get("transom", 0.0))
	d["along"] = (d["along"] as Vector3).normalized()
	d["out"] = (d["out"] as Vector3).normalized()
	var t := float(d.get("wall", 0.25))
	d["z_in"] = float(d.get("z_in", -t * 0.5))
	d["z_out"] = float(d.get("z_out", t * 0.5))
	var jt := float(d.get("jamb", {"lining": 0.05 if ext else 0.034, "heavy": 0.09, "none": 0.0}.get(frame, 0.034)))
	d["jamb"] = jt
	d["proud"] = float(d.get("proud", 0.025 if frame == "heavy" else 0.0))
	var thick_def := {"panel": 0.058 if ext else 0.048, "glazed": 0.055, "plank": 0.062, "oak": 0.085}
	d["thick"] = float(d.get("thick", thick_def.get(style, 0.05)))
	var cas_def := [0.085, 0.03] if frame == "lining" else []
	d["casing_in"] = d.get("casing_in", cas_def)
	d["casing_out"] = d.get("casing_out", cas_def)
	d["plinth_in"] = d.get("plinth_in", [])
	d["plinth_out"] = d.get("plinth_out", [])
	d["hinges"] = str(d.get("hinges", {"plank": "strap", "oak": "heavy"}.get(style, "butt")))
	d["hardware"] = str(d.get("hardware", {"panel": "knob", "glazed": "push", "plank": "latch", "oak": "ring"}.get(style, "knob")))
	d["knob_h"] = float(d.get("knob_h", 0.97))
	d["clear"] = d.get("clear", [0.03, 0.03])
	d["col"] = d.get("col", Color(0.35, 0.3, 0.25))
	d["frame_col"] = d.get("frame_col", Color(0.93, 0.91, 0.86))
	d["casing_col"] = d.get("casing_col", d["frame_col"])
	d["metal"] = d.get("metal", IRON if boarded else BRASS)
	var mats: Dictionary = {"leaf": "paint", "frame": "paint", "iron": "iron", "brass": "brass", "glass": "glass"}
	mats.merge(d.get("mats", {}), true)
	d["mats"] = mats
	d["avoid"] = d.get("avoid", [])
	var w: float = d["w"]
	var h: float = d["h"]
	var zw: float = d["z_in"] if s < 0.0 else d["z_out"]
	d["zw"] = zw
	d["zfs"] = zw + s * float(d["proud"])               # the frame's face on the swing side
	d["zfi"] = float(d["z_in"]) - float(d["proud"])
	d["zfo"] = float(d["z_out"]) + float(d["proud"])
	var sill_top := 0.026 if ext and bool(d.get("sill", true)) and frame != "none" else 0.0
	d["sill_top"] = sill_top
	var bottom := sill_top + (0.007 if sill_top > 0.0 else 0.01)
	d["bottom"] = bottom
	var head_y: float = d["transom"] if float(d["transom"]) > 0.0 else h - jt
	d["head_y"] = head_y
	d["lh"] = head_y - GAP - bottom
	var clear_w := w - 2.0 * jt
	d["lw"] = clear_w - 2.0 * GAP if leaves == 1 else (clear_w - 2.0 * GAP - MEET) * 0.5
	d["zface"] = float(d["zfs"]) - s * SET            # the shut leaf's swing-side face
	# the knuckle's throw (its axis in front of the swing-side face): a plain butt's barrel, a band's eye; more when a
	# leaf has to fold back over a casing (a projecting butt, as old houses used for just that)
	# (Ted, Dec 7, Demon Store 1.2: "the pins should be right where the small gap is": a band's eye wraps the leaf's
	# corner, so its pin stands just in front of that corner, not 16 mm off it with a strip of frame showing between)
	var c := {"butt": 0.0095, "strap": 0.009, "heavy": 0.011}.get(d["hinges"], 0.0095) as float
	var opens: Array = d["open"] if d.get("open") is Array else []
	if opens.is_empty():
		for i in leaves:
			opens.append(float(d.get("open", 0.0)))
	var full := false
	for o in opens:
		full = full or float(o) < 0.0
	var cs: Array = d["casing_in"] if s < 0.0 else d["casing_out"]
	var pbk: Array = d["plinth_in"] if s < 0.0 else d["plinth_out"]
	if full and not cs.is_empty() and d["hinges"] == "butt":
		var ct := maxf(float(cs[1]), float(pbk[1]) if not pbk.is_empty() else 0.0)
		c = clampf((ct + 0.005 + SET - float(d["proud"])) * 0.5, c, 0.034)
	d["c"] = c
	d["A0"] = GAP * 0.5
	d["A1"] = GAP * 0.5 + float(d["lw"])
	d["RS"] = -c
	d["RB"] = -c - float(d["thick"])
	d["B"] = Basis(d["along"], Vector3.UP, d["out"])
	var L := []
	for i in leaves:
		var hs: float = d["hinge"] if leaves == 1 else (-1.0 if i == 0 else 1.0)
		var lf := {"i": i, "hs": hs, "pl": Vector3(hs * (w * 0.5 - jt - GAP * 0.5), bottom, float(d["zface"]) + s * c)}
		var ang := float(opens[mini(i, opens.size() - 1)])
		if ang < 0.0:
			ang = _max_open(d, lf)
		lf["ang"] = ang
		_pose(d, lf)
		L.append(lf)
	d["L"] = L
	return d


# Where a leaf is in the building at its angle: pivot, the leaf's own axes (a across from the hinge, r to its swing side).
static func _pose(d: Dictionary, lf: Dictionary) -> void:
	var th := deg_to_rad(float(lf["ang"]))
	var ea: Vector3 = (d["along"] as Vector3) * -float(lf["hs"])
	var er: Vector3 = (d["out"] as Vector3) * float(d["swing"])
	lf["p"] = _dp(d, lf["pl"])
	lf["ad"] = ea * cos(th) + er * sin(th)
	lf["rd"] = -ea * sin(th) + er * cos(th)
	lf["B"] = Basis(lf["ad"], Vector3.UP, lf["rd"])


static func _dp(d: Dictionary, v: Vector3) -> Vector3:
	return (d["at"] as Vector3) + (d["along"] as Vector3) * v.x + Vector3.UP * v.y + (d["out"] as Vector3) * v.z


static func _lp(lf: Dictionary, a: float, y: float, r: float) -> Vector3:
	return (lf["p"] as Vector3) + (lf["ad"] as Vector3) * a + Vector3.UP * y + (lf["rd"] as Vector3) * r


# ---------------------------------------------------------------- how far it opens

# The leaf's plan (door space x, z) at angle th, from leaf-space (a, r) points.
static func _plan(d: Dictionary, lf: Dictionary, th: float, pts: Array) -> Array:
	var out := []
	var hs: float = lf["hs"]
	var s: float = d["swing"]
	var pl: Vector3 = lf["pl"]
	for q: Vector2 in pts:
		out.append(Vector2(pl.x - hs * (q.x * cos(th) - q.y * sin(th)), pl.z + s * (q.x * sin(th) + q.y * cos(th))))
	return out


static func _rect(x0: float, x1: float, z0: float, z1: float, m := 0.003) -> Array:
	var a := minf(x0, x1) - m
	var b := maxf(x0, x1) + m
	var c := minf(z0, z1) - m
	var e := maxf(z0, z1) + m
	return [Vector2(a, c), Vector2(b, c), Vector2(b, e), Vector2(a, e)]


static func _hit(p: Array, q: Array) -> bool:
	for poly: Array in [p, q]:
		var n := poly.size()
		for i in n:
			var e: Vector2 = (poly[(i + 1) % n] as Vector2) - (poly[i] as Vector2)
			var ax := Vector2(-e.y, e.x)
			var a0 := INF
			var a1 := -INF
			var b0 := INF
			var b1 := -INF
			for v: Vector2 in p:
				a0 = minf(a0, v.dot(ax))
				a1 = maxf(a1, v.dot(ax))
			for v: Vector2 in q:
				b0 = minf(b0, v.dot(ax))
				b1 = maxf(b1, v.dot(ax))
			if a1 < b0 or b1 < a0:
				return false
	return true


# The hardware on the swing-side face that reaches furthest: [a, how far it stands off the face].
static func _hw_tip(d: Dictionary) -> Vector2:
	var A1: float = d["A1"]
	match d["hardware"]:
		"knob": return Vector2(A1 - 0.065, 0.074)
		"lever": return Vector2(A1 - 0.065, 0.068)
		"push": return Vector2(A1 - 0.07, 0.064)
		"latch": return Vector2(A1 + 0.04, 0.03)
		"ring": return Vector2(A1 - 0.1, 0.045)
	return Vector2(A1 - 0.05, 0.0)


static func _max_open(d: Dictionary, lf: Dictionary) -> float:
	var hs: float = lf["hs"]
	var s: float = d["swing"]
	var w: float = d["w"]
	var jt: float = d["jamb"]
	var zw: float = d["zw"]
	var obst := []
	var outer := w * 0.5
	var cs: Array = d["casing_in"] if s < 0.0 else d["casing_out"]
	if not cs.is_empty():
		outer = w * 0.5 - jt + REVEAL + float(cs[0])
		obst.append(_rect(hs * (w * 0.5 - jt + REVEAL), hs * outer, zw, zw + s * float(cs[1])))
	var pb: Array = d["plinth_in"] if s < 0.0 else d["plinth_out"]
	if not pb.is_empty():
		obst.append(_rect(hs * (w * 0.5 - jt + REVEAL - 0.003), hs * (outer + 0.006), zw, zw + s * float(pb[1])))
		outer += 0.006
	if float(d["proud"]) > 0.0 or d["hinges"] != "butt":
		var fx := w * 0.5 + (0.02 if d["frame"] == "heavy" else 0.0)
		obst.append(_rect(hs * (w * 0.5 - jt), hs * fx, zw, zw + s * (float(d["proud"]) + 0.008)))
		outer = maxf(outer, fx)
	var clr: Array = d["clear"]
	obst.append(_rect(hs * outer, hs * (outer + 4.0), zw - s * 0.5, zw + s * float(clr[0])))
	for e: Array in d["avoid"]:
		obst.append(_rect(e[0], e[1], e[2], e[3]))
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var rs: float = float(d["RS"]) + (0.008 if d["hinges"] != "butt" else 0.0)
	var rb: float = d["RB"]
	var a1 := A1
	if int(d["leaves"]) == 2 and int(lf["i"]) == 0:   # (the astragal: on this leaf's swing side, past its meeting edge)
		rs = maxf(rs, float(d["RS"]) + ASTRAGAL[1] + 0.001)
		a1 = A1 + MEET + ASTRAGAL[0]
	var tip := _hw_tip(d)
	var wall_hw := _rect(hs * outer, hs * (outer + 4.0), zw - s * 0.5, zw + s * float(clr[1]))
	for k in range(356, 120, -1):
		var th := deg_to_rad(k * 0.5)
		var body := _plan(d, lf, th, [Vector2(A0, rs), Vector2(a1, rs), Vector2(a1, rb), Vector2(A0, rb)])
		var ok := true
		for o: Array in obst:
			if _hit(body, o):
				ok = false
				break
		if ok and tip.y > 0.0:
			var tp: Vector2 = _plan(d, lf, th, [Vector2(tip.x, float(d["RS"]) + tip.y)])[0]
			var dot := [tp - Vector2(0.004, 0.004), tp + Vector2(0.004, -0.004), tp + Vector2(0.004, 0.004), tp + Vector2(-0.004, 0.004)]
			ok = not _hit(dot, wall_hw)
			for o: Array in obst.slice(0, obst.size() - 1 - (d["avoid"] as Array).size()):
				ok = ok and not _hit(dot, o)
		if ok:
			return k * 0.5
	return 60.0


# ---------------------------------------------------------------- bands that meet the door

# [half width from the door's middle, top] (door space) where a band on the inside (-1) or outside (+1) face must
# end: 2 mm inside the casing (or the plinth block, or a heavy frame), so its end is hidden and nothing touches.
static func cut(d: Dictionary, face: int) -> Array:
	var w: float = d["w"]
	var h: float = d["h"]
	var jt: float = d["jamb"]
	var cs: Array = d["casing_in"] if face < 0 else d["casing_out"]
	if not cs.is_empty():
		return [w * 0.5 - jt + REVEAL + float(cs[0]) - 0.002, h - jt + REVEAL + float(cs[0]) - 0.002]
	if d["frame"] == "heavy":
		return [w * 0.5 + 0.018, h - 0.002]
	return [w * 0.5 - 0.002, h - 0.002]


# ---------------------------------------------------------------- collision

static func collide(b, d: Dictionary) -> void:
	var w: float = d["w"]
	var h: float = d["h"]
	var jt: float = d["jamb"]
	var s: float = d["swing"]
	var B := _proper(d["B"])
	var box := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
		b.cbox(_dp(d, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), B)
	if d["frame"] != "none":
		var st: float = d["sill_top"]
		var zfi: float = d["zfi"]
		var zfo: float = d["zfo"]
		for sx: float in [-1.0, 1.0]:
			box.call(sx * (w * 0.5 - jt), sx * w * 0.5, st, h, zfi, zfo)
		box.call(-(w * 0.5 - jt), w * 0.5 - jt, h - jt, h, zfi, zfo)
		var sp := _stop_span(d)
		for sx: float in [-1.0, 1.0]:
			box.call(sx * (w * 0.5 - jt - 0.013), sx * (w * 0.5 - jt), st, d["head_y"], sp[0], sp[1])
		box.call(-(w * 0.5 - jt), w * 0.5 - jt, float(d["head_y"]) - 0.013, d["head_y"], sp[0], sp[1])
		if float(d["transom"]) > 0.0:
			var tr: float = d["transom"]
			box.call(-(w * 0.5 - jt), w * 0.5 - jt, tr, tr + 0.07, zfi, zfo)
			box.call(-(w * 0.5 - jt), w * 0.5 - jt, tr + 0.07, h - jt, -0.012, 0.012)
		if st > 0.0:
			box.call(-w * 0.5, w * 0.5, -0.03, st, d["z_in"], float(d["z_out"]) + 0.05)
		for face: int in [-1, 1]:
			var cs: Array = d["casing_in"] if face < 0 else d["casing_out"]
			if cs.is_empty():
				continue
			var zf: float = d["z_in"] if face < 0 else d["z_out"]
			var zt := zf + face * float(cs[1])
			var x0 := w * 0.5 - jt + REVEAL
			var x1 := x0 + float(cs[0])
			for sx: float in [-1.0, 1.0]:
				box.call(sx * x0, sx * x1, 0.0, h - jt + REVEAL + float(cs[0]), zf, zt)
			box.call(-x1, x1, h - jt + REVEAL, h - jt + REVEAL + float(cs[0]), zf, zt)
	for lf: Dictionary in d["L"]:
		var a := (float(d["A0"]) + float(d["A1"])) * 0.5
		var r := (float(d["RS"]) + float(d["RB"])) * 0.5
		var lh: float = d["lh"]
		b.cbox(_lp(lf, a, lh * 0.5, r), Vector3(d["lw"], lh, float(d["thick"]) + 0.004), _proper(lf["B"]))


static func _proper(bas: Basis) -> Basis:
	if bas.determinant() < 0.0:
		return Basis(bas.x, bas.y, -bas.z)
	return bas


# The stop's depth range (door-space z) on the far side of the shut leaf.
static func _stop_span(d: Dictionary) -> Array:
	var s: float = d["swing"]
	var z0: float = float(d["zface"]) - s * (float(d["thick"]) + 0.0006)
	var far: float = d["zfo"] if s < 0.0 else d["zfi"]
	var depth := minf(0.036, absf(far - z0) - 0.004)
	return [z0, z0 - s * depth]


# ---------------------------------------------------------------- drawing

static func _st(k: Dictionary, d: Dictionary, m: String) -> SurfaceTool:
	var name: String = (d["mats"] as Dictionary).get(m, m)
	if not k.has(name):
		k[name] = P.begin()
	return k[name]


# A box in door space between two corners.
static func _fb(st: SurfaceTool, d: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color) -> void:
	P.hbox(st, _dp(d, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), col, d["B"])


# A box in a leaf's space (a across from the hinge, y up from its foot, r toward its swing side), turned `rot` in
# the leaf's plane if asked.
static func _lb(st: SurfaceTool, lf: Dictionary, a0: float, a1: float, y0: float, y1: float, r0: float, r1: float, col: Color, rot := 0.0) -> void:
	var bas: Basis = lf["B"]
	if rot != 0.0:
		bas = bas * Basis(Vector3.BACK, rot)
	P.hbox(st, _lp(lf, (a0 + a1) * 0.5, (y0 + y1) * 0.5, (r0 + r1) * 0.5), Vector3(absf(a1 - a0), absf(y1 - y0), absf(r1 - r0)), col, bas)


# A turned piece (lathe profile along +y) standing out of a face along `n`.
static func _turned(st: SurfaceTool, at: Vector3, n: Vector3, prof: Array, sides := 12) -> void:
	var y := n.normalized()
	var x := (Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).cross(y).normalized()
	P.into(st, Transform3D(Basis(x, y, x.cross(y)), at), func(t: SurfaceTool) -> void:
		P.lathe(t, prof, Vector3.ZERO, sides))


static func draw(k: Dictionary, d: Dictionary) -> void:
	if d["frame"] != "none":
		_frame(k, d)
	for lf: Dictionary in d["L"]:
		match d["style"]:
			"glazed": _glazed(k, d, lf)
			"plank": _plank(k, d, lf)
			"oak": _oak(k, d, lf)
			_: _panel(k, d, lf)
		_hinges(k, d, lf)
		_hardware(k, d, lf)
	if int(d["leaves"]) == 2:
		_pair(k, d)


# ---- the frame: jambs, head, stops, transom, sill, casings, plinth blocks

static func _frame(k: Dictionary, d: Dictionary) -> void:
	var fr := _st(k, d, "frame")
	var w: float = d["w"]
	var h: float = d["h"]
	var jt: float = d["jamb"]
	var zfi: float = d["zfi"]
	var zfo: float = d["zfo"]
	var fc: Color = d["frame_col"]
	var st: float = d["sill_top"]
	var heavy: bool = d["frame"] == "heavy"
	var sh := _strike_hole(d)
	for sx: float in [-1.0, 1.0]:
		var x0 := sx * (w * 0.5 - jt)
		var x1 := sx * (w * 0.5 + (0.02 if heavy else 0.0))
		var ya := st
		var yb := h - (jt if heavy else 0.0) - 0.001
		var cj := fc.darkened(0.03 * (sx + 1.0))
		if sh.is_empty() or sx != float(sh[0]):
			_fb(fr, d, x0, x1, ya, yb, zfi, zfo, cj)
			continue
		# the latch jamb, cut round the strike's mortise (its own faces line the hole) and the mortise's dark end grain
		var hy0: float = sh[1]
		var hy1: float = sh[2]
		var hz0: float = minf(sh[3], sh[4])
		var hz1: float = maxf(sh[3], sh[4])
		var xm := x0 + sx * float(STRIKE[2])
		_fb(fr, d, x0, x1, ya, hy0, zfi, zfo, cj)
		_fb(fr, d, x0, x1, hy1, yb, zfi, zfo, cj)
		_fb(fr, d, x0, x1, hy0, hy1, zfi, hz0, cj)
		_fb(fr, d, x0, x1, hy0, hy1, hz1, zfo, cj)
		_fb(fr, d, xm, x1, hy0, hy1, hz0, hz1, Color(0.05, 0.04, 0.035))
		# (the mortise's four walls, a shade lit only near the mouth: a quad each, facing into the hole)
		var al: Vector3 = d["along"]
		var ou: Vector3 = d["out"]
		var xa2 := x0 - sx * 0.0002
		var dk := Color(0.09, 0.075, 0.06)
		var e := 0.0002
		for wy: Array in [[hy0 + e, Vector3.UP], [hy1 - e, Vector3.DOWN]]:
			CP._quad(fr, _dp(d, Vector3(xa2, wy[0], hz0)), _dp(d, Vector3(xm, wy[0], hz0)), _dp(d, Vector3(xm, wy[0], hz1)), _dp(d, Vector3(xa2, wy[0], hz1)), dk, wy[1])
		for wz: Array in [[hz0 + e, 1.0], [hz1 - e, -1.0]]:
			CP._quad(fr, _dp(d, Vector3(xa2, hy0, wz[0])), _dp(d, Vector3(xm, hy0, wz[0])), _dp(d, Vector3(xm, hy1, wz[0])), _dp(d, Vector3(xa2, hy1, wz[0])), dk, ou * float(wz[1]))
	if heavy:   # (the head runs over the posts and on into the wall, as a frame's head does)
		_fb(fr, d, -(w * 0.5 + 0.06), w * 0.5 + 0.06, h - jt, h, zfi - 0.002, zfo + 0.002, fc.darkened(0.06))
	else:
		_fb(fr, d, -(w * 0.5 - jt), w * 0.5 - jt, h - jt, h, zfi, zfo, fc.darkened(0.02))
	# the stops (the rebate the leaf shuts against): both jambs and the head (or the transom bar)
	var sp := _stop_span(d)
	var hy: float = d["head_y"]
	var sc := fc.darkened(0.05)
	for sx: float in [-1.0, 1.0]:
		_fb(fr, d, sx * (w * 0.5 - jt - 0.013), sx * (w * 0.5 - jt + 0.001), st, hy, sp[0], sp[1], sc)
	_fb(fr, d, -(w * 0.5 - jt + 0.001), w * 0.5 - jt + 0.001, hy - 0.013, hy + 0.001, sp[0], sp[1], sc)
	if float(d["transom"]) > 0.0:
		var tr: float = d["transom"]
		var tb := 0.07
		_fb(fr, d, -(w * 0.5 - jt + 0.001), w * 0.5 - jt + 0.001, tr, tr + tb, zfi - 0.004, zfo + 0.004, fc)
		var gl := _st(k, d, "glass")
		var gy0 := tr + tb
		var gy1 := h - jt
		var gx := w * 0.5 - jt
		P.grp(gl)
		CP._quad(gl, _dp(d, Vector3(-gx, gy0, 0)), _dp(d, Vector3(gx, gy0, 0)), _dp(d, Vector3(gx, gy1, 0)), _dp(d, Vector3(-gx, gy1, 0)), Color.WHITE, d["out"])
		P.grp0(gl)
		for zs: float in [-1.0, 1.0]:   # (glazing beads both sides of the glass)
			_fb(fr, d, -gx, gx, gy0, gy0 + 0.02, zs * 0.001, zs * 0.016, fc)
			_fb(fr, d, -gx, gx, gy1 - 0.02, gy1, zs * 0.001, zs * 0.016, fc)
			for sx: float in [-1.0, 1.0]:
				_fb(fr, d, sx * gx, sx * (gx - 0.02), gy0 + 0.02, gy1 - 0.02, zs * 0.001, zs * 0.014, fc)
	if st > 0.0:
		# a hardwood sill: the threshold the leaf shuts over, sloped off outside to a nosing with a drip under it
		var oak := Color(0.5, 0.34, 0.2)
		var zi: float = d["z_in"]
		var zo: float = d["z_out"]
		_fb(fr, d, -w * 0.5 - 0.001, w * 0.5 + 0.001, -0.035, st, zi + 0.004, zo - 0.03, oak)
		_fb(fr, d, -w * 0.5 - 0.04, w * 0.5 + 0.04, -0.035, st - 0.012, zo - 0.035, zo + 0.045, oak.darkened(0.06))
	# casings (architraves) with a backband round their outer edge, and plinth blocks at their feet
	for face: int in [-1, 1]:
		var cs: Array = d["casing_in"] if face < 0 else d["casing_out"]
		if cs.is_empty():
			continue
		var cw: float = cs[0]
		var ct: float = cs[1]
		var zf: float = d["z_in"] if face < 0 else d["z_out"]
		var cc: Color = d["casing_col"]
		var cst := _st(k, d, "frame")
		var x0 := w * 0.5 - jt + REVEAL
		var x1 := x0 + cw
		var y0 := h - jt + REVEAL
		var top := y0 + cw
		var pb: Array = d["plinth_in"] if face < 0 else d["plinth_out"]
		var foot := 0.0 if face < 0 or st <= 0.0 else -0.03
		if not pb.is_empty():
			for sx: float in [-1.0, 1.0]:
				_fb(cst, d, sx * (x0 - 0.003), sx * (x1 + 0.006), foot, pb[0], zf, zf + face * float(pb[1]), cc.darkened(0.04))
			foot = float(pb[0]) - 0.002
		for sx: float in [-1.0, 1.0]:
			_fb(cst, d, sx * x0, sx * x1, foot, top - 0.003, zf, zf + face * ct, cc)
			_fb(cst, d, sx * (x1 - 0.018), sx * (x1 + 0.002), foot + 0.001, top - 0.004, zf, zf + face * (ct + 0.009), cc.darkened(0.03))
		_fb(cst, d, -(x1 + 0.004), x1 + 0.004, y0, top, zf, zf + face * (ct + 0.003), cc.darkened(0.02))
		_fb(cst, d, -(x1 + 0.006), x1 + 0.006, top - 0.018, top + 0.002, zf, zf + face * (ct + 0.012), cc.darkened(0.05))
	# the strike plate on the latch jamb (a single leaf that latches into the frame): a plate round a real hole
	# (Ted, Dec 7: "an actual hole being where the latch of the door would slide in. Right now, it's just a black
	# shape"), the mortise cut into the jamb behind it (above), two screws, the lip toward the swing side
	if not sh.is_empty():
		var hs: float = (d["L"][0] as Dictionary)["hs"]
		var xl: float = -hs * (w * 0.5 - jt)
		var s: float = d["swing"]
		var zf0: float = float(d["zface"]) + s * 0.012
		var zf1: float = float(d["zface"]) - s * float(d["thick"])
		var y := float(d["knob_h"])
		var br := _st(k, d, "brass")
		var xa := xl - hs * 0.0004
		var xb := xl + hs * 0.0012
		var hy0: float = sh[1]
		var hy1: float = sh[2]
		_fb(br, d, xa, xb, y - 0.055, hy0, zf0, zf1, BRASS)
		_fb(br, d, xa, xb, hy1, y + 0.055, zf0, zf1, BRASS)
		_fb(br, d, xa, xb, hy0, hy1, zf0, sh[3], BRASS)
		_fb(br, d, xa, xb, hy0, hy1, sh[4], zf1, BRASS)
		var zs := (zf0 + zf1) * 0.5
		for yy: float in [y - 0.038, y + 0.038]:
			_screw(br, _dp(d, Vector3(xb, yy, zs)), (d["along"] as Vector3) * hs, BRASS, 0.0036)


# The strike's hole on the latch jamb: [that jamb's side (sx), y0, y1, z near the lip, z far], or [] for no strike.
static func _strike_hole(d: Dictionary) -> Array:
	if int(d["leaves"]) != 1 or not d["hardware"] in ["knob", "lever", "push"] or d["frame"] == "none":
		return []
	var s: float = d["swing"]
	var zf0: float = float(d["zface"]) + s * 0.012
	var zf1: float = float(d["zface"]) - s * float(d["thick"])
	var zm := (zf0 + zf1) * 0.5 - s * 0.004
	var y := float(d["knob_h"])
	var hy: float = STRIKE[0]
	var hz: float = STRIKE[1]
	return [-float((d["L"][0] as Dictionary)["hs"]), y - hy, y + hy, zm + s * hz, zm - s * hz]


# ---- leaf styles

static func _panel(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var st := _st(k, d, "leaf")
	var col: Color = d["col"]
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lh: float = d["lh"]
	var lw: float = d["lw"]
	var sw := minf(0.115, lw * 0.16)
	var tr := 0.115
	var br := 0.22
	var yl := float(d["knob_h"]) - float(d["bottom"])
	var lr := 0.18
	# stiles and rails, the full thickness
	_lb(st, lf, A0, A0 + sw, 0.0, lh, RB, RS, col)
	_lb(st, lf, A1 - sw, A1, 0.0, lh, RB, RS, col.darkened(0.01))
	var rows := [[br, yl - lr * 0.5], [yl + lr * 0.5, lh - tr]]
	_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, lh - tr, lh, RB, RS, col.darkened(0.02))
	_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, yl - lr * 0.5, yl + lr * 0.5, RB, RS, col.darkened(0.02))
	_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, 0.0, br, RB, RS, col.darkened(0.02))
	if int(d.get("panels", 4)) == 6:
		var fy: float = lerpf(yl + lr * 0.5, lh - tr, 0.62)
		_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, fy - 0.05, fy + 0.05, RB, RS, col.darkened(0.02))
		rows = [[br, yl - lr * 0.5], [yl + lr * 0.5, fy - 0.05], [fy + 0.05, lh - tr]]
	var mid := (A0 + A1) * 0.5
	var mw := 0.1
	for rw: Array in rows:
		_lb(st, lf, mid - mw * 0.5, mid + mw * 0.5, float(rw[0]) - 0.001, float(rw[1]) + 0.001, RB + 0.001, RS - 0.001, col)
		for cl: Array in [[A0 + sw, mid - mw * 0.5], [mid + mw * 0.5, A1 - sw]]:
			_field(st, lf, cl[0], cl[1], rw[0], rw[1], RS, RB, col)


# A sunk panel with a raised field on both faces, in an opening of the leaf's framing.
static func _field(st: SurfaceTool, lf: Dictionary, a0: float, a1: float, y0: float, y1: float, RS: float, RB: float, col: Color) -> void:
	var rm := (RS + RB) * 0.5
	var pt := (RS - RB) * 0.4
	_lb(st, lf, a0, a1, y0, y1, rm - pt * 0.5, rm + pt * 0.5, col.darkened(0.05))
	var ins := minf(0.04, minf(a1 - a0, y1 - y0) * 0.2)
	_lb(st, lf, a0 + ins, a1 - ins, y0 + ins, y1 - ins, rm + pt * 0.5 - 0.002, RS - 0.006, col.lightened(0.03))
	_lb(st, lf, a0 + ins, a1 - ins, y0 + ins, y1 - ins, RB + 0.006, rm - pt * 0.5 + 0.002, col.lightened(0.03))


static func _glazed(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var st := _st(k, d, "leaf")
	var col: Color = d["col"]
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lh: float = d["lh"]
	var sw := 0.11
	var tr := 0.1
	var br := 0.24
	var ym := float(d["knob_h"]) - float(d["bottom"]) - 0.05
	var mr := 0.16
	_lb(st, lf, A0, A0 + sw, 0.0, lh, RB, RS, col)
	_lb(st, lf, A1 - sw, A1, 0.0, lh, RB, RS, col.darkened(0.01))
	for r: Array in [[lh - tr, lh], [ym - mr * 0.5, ym + mr * 0.5], [0.0, br]]:
		_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, r[0], r[1], RB, RS, col.darkened(0.02))
	_field(st, lf, A0 + sw, A1 - sw, br, ym - mr * 0.5, RS, RB, col)
	# the glass, held by beads on both faces; glazing bars if asked
	var g0 := ym + mr * 0.5
	var g1 := lh - tr
	var rm := (RS + RB) * 0.5
	var gl := _st(k, d, "glass")
	P.grp(gl)
	CP._quad(gl, _lp(lf, A0 + sw, g0, rm), _lp(lf, A1 - sw, g0, rm), _lp(lf, A1 - sw, g1, rm), _lp(lf, A0 + sw, g1, rm), Color.WHITE, lf["rd"])
	P.grp0(gl)
	var bc := col.lightened(0.05)
	for fs: float in [-1.0, 1.0]:
		var ra := rm + fs * 0.001
		var rb := rm + fs * 0.014
		_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, g0 - 0.001, g0 + 0.018, ra, rb, bc)
		_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, g1 - 0.018, g1 + 0.001, ra, rb, bc)
		_lb(st, lf, A0 + sw - 0.001, A0 + sw + 0.018, g0 + 0.018, g1 - 0.018, ra, rb, bc)
		_lb(st, lf, A1 - sw - 0.018, A1 - sw + 0.001, g0 + 0.018, g1 - 0.018, ra, rb, bc)
	var bars: Vector2i = d.get("bars", Vector2i(1, 1))
	for i in range(1, bars.x):
		var a := lerpf(A0 + sw, A1 - sw, float(i) / bars.x)
		_lb(st, lf, a - 0.013, a + 0.013, g0, g1, rm - 0.012, rm + 0.012, bc)
	for j in range(1, bars.y):
		var y := lerpf(g0, g1, float(j) / bars.y)
		_lb(st, lf, A0 + sw, A1 - sw, y - 0.013, y + 0.013, rm - 0.0115, rm + 0.0115, bc)


# The pieces a leaf is made in: the whole height, or a stable door's two halves.
static func _pieces(d: Dictionary) -> Array:
	var lh: float = d["lh"]
	var sp: float = float(d["split"]) - float(d["bottom"])
	if float(d["split"]) <= 0.0 or sp < 0.4 or sp > lh - 0.4:
		return [[0.0, lh]]
	return [[0.0, sp - GAP * 0.5], [sp + GAP * 0.5, lh]]


# Where the ledges of a piece go (their middles) and how tall they are.
static func _ledges(y0: float, y1: float) -> Array:
	var ph := y1 - y0
	if ph > 1.6:
		return [[y0 + 0.17, 0.15], [(y0 + y1) * 0.5, 0.15], [y1 - 0.17, 0.15]]
	return [[y0 + 0.15, 0.14], [y1 - 0.15, 0.14]]


static func _plank(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var st := _st(k, d, "leaf")
	var col: Color = d["col"]
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lw: float = d["lw"]
	var bt := 0.032
	var n := maxi(3, roundi(lw / 0.14))
	var bw := lw / n
	for pc: Array in _pieces(d):
		var y0: float = pc[0]
		var y1: float = pc[1]
		# the boards (stop side): tongued and grooved, every other one a hair thinner, so each joint shows
		for j in n:
			var thin := 0.0015 if j % 2 == 1 else 0.0
			_lb(st, lf, A0 + j * bw, A0 + (j + 1) * bw, y0, y1, RB + thin, RB + bt - thin, col.darkened(0.035 * (j % 3)).lightened(0.02 * ((j + 1) % 2)))
		# ledges and braces (the swing side); every brace's foot is at the hinge side, so it holds the latch side up
		var led := _ledges(y0, y1)
		for l: Array in led:
			_lb(st, lf, A0 + 0.03, A1 - 0.03, float(l[0]) - float(l[1]) * 0.5, float(l[0]) + float(l[1]) * 0.5, RB + bt - 0.001, RS, col.darkened(0.1))
		for i in led.size() - 1:
			var lo: Array = led[i]
			var hi: Array = led[i + 1]
			var ya := float(lo[0]) + float(lo[1]) * 0.5 - 0.07
			var yb := float(hi[0]) - float(hi[1]) * 0.5 + 0.07
			var ang := 0.0
			var pa := Vector2.ZERO
			var pb := Vector2.ZERO
			for it in 3:
				var sa := sin(ang)
				pa = Vector2(A0 + 0.04 + 0.06 * sa, ya)
				pb = Vector2(A1 - 0.04 - 0.06 * sa, yb)
				ang = atan2(pb.y - pa.y, pb.x - pa.x)
			var m := (pa + pb) * 0.5
			var ln := pa.distance_to(pb)
			_lb(st, lf, m.x - ln * 0.5, m.x + ln * 0.5, m.y - 0.06, m.y + 0.06, RB + bt - 0.001, RS - 0.003, col.darkened(0.14), ang)


static func _oak(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var st := _st(k, d, "leaf")
	var ir := _st(k, d, "iron")
	var col: Color = d["col"]
	var ic: Color = d["metal"]
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lw: float = d["lw"]
	var lh: float = d["lh"]
	var bt := 0.042
	var n := maxi(3, roundi(lw / 0.16))
	var bw := lw / n
	for j in n:
		var thin := 0.002 if j % 2 == 1 else 0.0
		_lb(st, lf, A0 + j * bw, A0 + (j + 1) * bw, 0.0, lh, RB + thin, RB + bt - thin, col.darkened(0.04 * (j % 3)))
	var m := maxi(6, roundi(lh / 0.2))
	var bh := lh / m
	for j in m:
		var thin := 0.002 if j % 2 == 1 else 0.0
		_lb(st, lf, A0 + 0.003, A1 - 0.003, j * bh, (j + 1) * bh, RB + bt - 0.001, RS - thin, col.darkened(0.06 + 0.03 * (j % 2)))
	# iron bands across the outer face, studded; studs down the boards' joints between them
	var ys := [0.3, lh * 0.5, lh - 0.3]
	for y: float in ys:
		_lb(ir, lf, A0 + 0.01, A1 - 0.01, y - 0.028, y + 0.028, RB - 0.006, RB + 0.001, ic)
		for j in n:
			var a := A0 + (j + 0.5) * bw
			_lb(ir, lf, a - 0.012, a + 0.012, y - 0.012, y + 0.012, RB - 0.011, RB - 0.005, ic.lightened(0.08))
	for j in range(1, n):
		var a := A0 + j * bw
		for q in 6:
			var y: float = lerpf(0.3, lh - 0.3, (q + 0.5) / 6.0)
			_lb(ir, lf, a - 0.01, a + 0.01, y - 0.01, y + 0.01, RB - 0.007, RB + 0.001, ic.lightened(0.05))


# ---- hinges

static func _hinge_heights(d: Dictionary) -> Array:
	var lh: float = d["lh"]
	match d["hinges"]:
		"strap", "heavy":
			if d["style"] == "plank":
				var out := []
				for pc: Array in _pieces(d):
					var led := _ledges(pc[0], pc[1])
					out.append(led[0][0])
					out.append(led[led.size() - 1][0])
				return out
			return [0.3, lh - 0.3] if lh < 1.8 else [0.3, lh * 0.5, lh - 0.3]
	var three: bool = d["exterior"] or lh > 2.15 or int(d.get("n_hinges", 2)) == 3
	if three:
		return [0.25, (0.25 + lh - 0.2) * 0.5, lh - 0.2]
	return [0.25, lh - 0.2]


static func _hinges(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	for y: float in _hinge_heights(d):
		if d["hinges"] == "butt":
			_butt(k, d, lf, y)
		else:
			_strap(k, d, lf, y, d["hinges"] == "heavy")


# A butt hinge: the barrel on the axis (5 knuckles, a finial each end), one flap let into the leaf's edge, the other
# into the jamb's face; with a long throw the flaps carry the barrel out past the casing (a projecting butt).
static func _butt(k: Dictionary, d: Dictionary, lf: Dictionary, y: float) -> void:
	var st := _st(k, d, "brass" if (d["metal"] as Color).r > 0.4 else "iron")
	var col: Color = d["metal"]
	var c: float = d["c"]
	var hh := 0.11 if d["exterior"] else 0.1
	var rb := minf(0.0095, c)
	var foot: Vector3 = (lf["p"] as Vector3) + Vector3.UP * (y - hh * 0.5)
	# (cheap on purpose: a 1 cm barrel at 6 sides stands well within the model standard's 2.5 mm, and a butt hinge is
	# about 60 triangles: the barrel with its two pointed finials, one flap on the leaf, one on the jamb)
	P.lathe(st, [[0.0, -0.007, col.darkened(0.1)], [rb, -0.0015], [rb, hh * 0.5, col], [rb, hh + 0.0015], [0.0, hh + 0.007]], foot, 6)
	var A0: float = d["A0"]
	var RB: float = d["RB"]
	var y0 := y - hh * 0.5 + 0.003
	var y1 := y + hh * 0.5 - 0.003
	_lb(st, lf, A0 - 0.0016, A0 + 0.0008, y0, y1, RB + 0.008, -rb * 0.4, col)
	# the jamb's flap (it stays put)
	var w: float = d["w"]
	var hs: float = lf["hs"]
	var s: float = d["swing"]
	var xj: float = hs * (w * 0.5 - float(d["jamb"]))
	var pz: float = (lf["pl"] as Vector3).z
	var by: float = d["bottom"]
	_fb(st, d, xj + hs * 0.0008, xj - hs * 0.0016, by + y0, by + y1, pz - s * rb * 0.4, pz - s * (c + float(d["thick"]) - 0.008), col.darkened(0.05))
	# screws: two in each flap (the leaf's in its edge, the jamb's in the jamb's face)
	var rm := (RB + 0.008 - rb * 0.4) * 0.5
	var zj := pz - s * ((rb * 0.4 + c + float(d["thick"]) - 0.008) * 0.5)
	var al: Vector3 = d["along"]
	for yy: float in [y0 + 0.018, y1 - 0.018]:
		_screw(st, _lp(lf, A0 - 0.0016, yy, rm), -(lf["ad"] as Vector3), col)
		_screw(st, _dp(d, Vector3(xj - hs * 0.0016, by + yy, zj)), al * -hs, col)


# A band (strap) hinge on a pintle: the pintle's plate fixed to the frame's (or post's) face, its arm out to the pin
# on the axis; the band's eye round the pin, the band along the leaf's swing-side face (on a ledge), bolted through.
static func _strap(k: Dictionary, d: Dictionary, lf: Dictionary, y: float, heavy: bool) -> void:
	var ir := _st(k, d, "iron")
	var col: Color = d["metal"]
	var c: float = d["c"]
	var s: float = d["swing"]
	var hs: float = lf["hs"]
	var w: float = d["w"]
	var jt: float = d["jamb"]
	var by: float = d["bottom"]
	var pl: Vector3 = lf["pl"]
	var xj := hs * (w * 0.5 - jt)
	var zm: float = d["zfs"]
	var cs: Array = d["casing_in"] if s < 0.0 else d["casing_out"]
	if not cs.is_empty():
		zm += s * float(cs[1])
	var er := c - 0.0005   # (the eye reaches the leaf's face, where the band starts)
	var reach := maxf(0.05, minf(0.075, jt - 0.008)) if jt > 0.03 else 0.06
	# the pintle (fixed)
	_fb(ir, d, xj + hs * 0.004, xj + hs * reach, by + y - 0.085, by + y + 0.02, zm, zm + s * 0.006, col.darkened(0.05))
	for yy: float in [y - 0.072, y + 0.008]:
		_screw(ir, _dp(d, Vector3(xj + hs * (reach * 0.5 + 0.002), by + yy, zm + s * 0.006)), (d["out"] as Vector3) * s, col, 0.005)
	_fb(ir, d, pl.x, xj + hs * reach * 0.6, by + y - 0.052, by + y - 0.024, zm + s * 0.002, pl.z + s * 0.005, col)
	var pin: Vector3 = lf["p"]
	P.tube(ir, [pin + Vector3.UP * (y - 0.052), pin + Vector3.UP * (y + 0.03)], 0.0055, col.lightened(0.05), 6)
	P.lathe(ir, [[0.0, 0.0, col], [0.0075, 0.0], [0.0, 0.006]], pin + Vector3.UP * (y + 0.03), 6)
	# the band (moves with the leaf)
	var lw: float = d["lw"]
	var RS: float = d["RS"]
	var wide := 0.062 if heavy else 0.042
	var ln := lw * (0.82 if heavy else 0.62)
	P.tube(ir, [pin + Vector3.UP * (y - 0.022), pin + Vector3.UP * (y + 0.022)], er, col, 7)
	_lb(ir, lf, 0.0, ln * 0.7, y - wide * 0.5, y + wide * 0.5, RS - 0.0005, RS + 0.006, col)
	_lb(ir, lf, ln * 0.7 - 0.01, ln, y - wide * 0.36, y + wide * 0.36, RS - 0.0005, RS + 0.0055, col.darkened(0.04))
	var tip := wide * (0.95 if heavy else 0.75)
	_lb(ir, lf, ln - tip * 0.5, ln + tip * 0.5, y - tip * 0.5, y + tip * 0.5, RS - 0.0005, RS + 0.005, col.darkened(0.02), PI * 0.25)
	if heavy:   # (a cross bar near the eye, as a heavy band's T)
		_lb(ir, lf, 0.06, 0.1, y - wide * 1.1, y + wide * 1.1, RS - 0.0005, RS + 0.0058, col)
	for f: float in [0.3, 0.9]:
		var a := ln * f
		_lb(ir, lf, a - 0.008, a + 0.008, y - 0.008, y + 0.008, RS + 0.005, RS + 0.0095, col.lightened(0.12))


# A screw head standing out of a face at `at` along n: a low six-sided dome with a slot across it (10 triangles;
# Ted, Dec 7: "plates and hinges could use a little more detail with seeing the screw-tops"). The slot's turn comes
# from where the screw is, so screws don't all line up (as they never do).
# A round-headed screw: a low five-sided dome with a dark slot across it, 7 triangles (Ted's Demon Store note 1.2
# asked to see screw-tops; at 10 triangles they took the classroom and Demon Store past their budgets).
static func _screw(st: SurfaceTool, at: Vector3, n: Vector3, col: Color, r := 0.0042) -> void:
	var y := n.normalized()
	var x := (Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).cross(y).normalized()
	var z := x.cross(y)
	var h := 0.0011
	var lit := col.lightened(0.1)
	var top := at + y * h
	var t := fposmod(at.x * 731.0 + at.y * 197.0 + at.z * 413.0, PI)
	for j in 5:
		var a0 := t + TAU * j / 5.0
		var a1 := t + TAU * (j + 1) / 5.0
		CP._tri(st, at + (x * cos(a0) + z * sin(a0)) * r, at + (x * cos(a1) + z * sin(a1)) * r, top, lit, y)
	var u := (x * cos(t) + z * sin(t)) * r * 0.9
	var v := (x * -sin(t) + z * cos(t)) * 0.0004
	var lift := y * (h + 0.00012)   # (flat across the top: a slot pressed into the dome would cost a quad a side)
	CP._quad(st, at - u + lift - v, at - u + lift + v, at + u + lift + v, at + u + lift - v, col.darkened(0.7), y)


# ---- hardware

static func _hardware(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var y := float(d["knob_h"]) - float(d["bottom"])
	var rd: Vector3 = lf["rd"]
	var pair := int(d["leaves"]) == 2
	match d["hardware"]:
		"knob", "lever":
			var br := _st(k, d, "brass")
			var a := A1 - 0.065
			for fs: float in [1.0, -1.0]:
				var face := RS if fs > 0.0 else RB
				var at := _lp(lf, a, y, face)
				if d["hardware"] == "knob":
					_turned(br, at, rd * fs, [[0.0, -0.001, BRASS], [0.029, -0.001], [0.025, 0.008], [0.008, 0.012], [0.008, 0.032],
							[0.026, 0.05], [0.018, 0.069], [0.0, 0.074]], 8)
				else:
					_lb(br, lf, a - 0.022, a + 0.022, y - 0.12, y + 0.08, face, face + fs * 0.006, BRASS)
					for yy: float in [y - 0.108, y + 0.068]:
						_screw(br, _lp(lf, a, yy, face + fs * 0.006), rd * fs, BRASS, 0.0036)
					_turned(br, at + rd * fs * 0.005, rd * fs, [[0.0, 0.0, BRASS], [0.018, 0.0], [0.009, 0.014], [0.009, 0.05], [0.0, 0.052]], 6)
					var e := at + rd * fs * 0.05
					P.tube(br, [e, e - (lf["ad"] as Vector3) * 0.12 + Vector3.UP * -0.008], 0.0095, BRASS, 6)
				if d["exterior"] or d["hardware"] == "lever":   # (a keyhole below)
					var ky := y - 0.085
					_lb(br, lf, a - 0.013, a + 0.013, ky - 0.022, ky + 0.022, face, face + fs * 0.004, BRASS.darkened(0.05))
					# (the keyhole: one dark quad on the escutcheon's face, 0.8 mm off it: a box there was 10 hidden triangles)
					var kz := face + fs * 0.0048
					CP._quad(br, _lp(lf, a - 0.004, ky - 0.012, kz), _lp(lf, a + 0.004, ky - 0.012, kz), _lp(lf, a + 0.004, ky + 0.008, kz),
							_lp(lf, a - 0.004, ky + 0.008, kz), Color(0.06, 0.05, 0.04), rd * fs)
		"push":
			var br := _st(k, d, "brass")
			var a := A1 - 0.07
			for fs: float in [1.0, -1.0]:
				var face := RS if fs > 0.0 else RB
				P.bar_handle(br, _lp(lf, a, y - 0.22, face), _lp(lf, a, y + 0.26, face), rd * fs, 0.055, 0.012, BRASS)
				for yy: float in [y - 0.22, y + 0.26]:
					_turned(br, _lp(lf, a, yy, face), rd * fs, [[0.0, 0.0, BRASS], [0.02, 0.0], [0.0, 0.008]], 6)
				_lb(br, lf, float(d["A0"]) + 0.02, A1 - 0.02, 0.012, 0.21, face, face + fs * 0.0025, BRASS.darkened(0.04))
				for ka: float in [float(d["A0"]) + 0.04, A1 - 0.04]:
					for ky: float in [0.03, 0.192]:
						_screw(br, _lp(lf, ka, ky, face + fs * 0.0025), rd * fs, BRASS.darkened(0.04), 0.0036)
		"latch":
			var ir := _st(k, d, "iron")
			var ic: Color = d["metal"]
			var active := not pair or int(lf["i"]) == 1
			var pcs := _pieces(d)
			var lo: Array = pcs[0]
			if active:
				var yy := clampf(y, float(lo[0]) + 0.3, float(lo[1]) - 0.15)
				# outside: the grip with its cusped plates, the thumb press over it
				var ag := A1 - 0.09
				for e: float in [0.13, -0.13]:
					_lb(ir, lf, ag - 0.018, ag + 0.018, yy + e - 0.045, yy + e + 0.045, RB, RB - 0.005, ic)
				P.tube(ir, [_lp(lf, ag, yy + 0.12, RB - 0.004), _lp(lf, ag, yy + 0.09, RB - 0.042), _lp(lf, ag, yy - 0.09, RB - 0.042), _lp(lf, ag, yy - 0.12, RB - 0.004)], 0.008, ic, 6)
				_lb(ir, lf, ag - 0.008, ag + 0.008, yy + 0.165, yy + 0.18, RB - 0.004, RB - 0.04, ic, 0.0)
				# inside: the bar on its stud, through a staple, its end over the keeper
				var bl := yy + 0.12
				var ap := A1 - 0.3
				_lb(ir, lf, ap - 0.012, ap + 0.012, bl - 0.022, bl + 0.022, RS - 0.0005, RS + 0.005, ic)
				_lb(ir, lf, ap - 0.004, A1 + 0.045 + (MEET if pair else 0.0), bl - 0.008, bl + 0.008, RS + 0.014, RS + 0.021, ic.lightened(0.05))
				_lb(ir, lf, A1 - 0.085, A1 - 0.07, bl - 0.03, bl + 0.03, RS - 0.0005, RS + 0.026, ic)
				_lb(ir, lf, A1 - 0.085, A1 - 0.07, bl + 0.022, bl + 0.03, RS + 0.021, RS + 0.026, ic)
				# and a ring to pull it shut by
				_ring(ir, lf, A1 - 0.16, bl - 0.12, RS, 1.0, 0.04, 0.006, ic)
				if not pair:   # the keeper on the frame's face
					var w: float = d["w"]
					var hs: float = lf["hs"]
					var s: float = d["swing"]
					var xl := -hs * (w * 0.5 - float(d["jamb"]))
					var zf: float = d["zfs"]
					var by: float = d["bottom"]
					_fb(ir, d, xl - hs * 0.02, xl - hs * 0.07, by + bl - 0.05, by + bl - 0.009, zf, zf + s * 0.028, ic)
					_fb(ir, d, xl - hs * 0.02, xl - hs * 0.07, by + bl - 0.009, by + bl + 0.012, zf + s * 0.022, zf + s * 0.028, ic)
			else:
				# the standing leaf: the keeper for the other's bar, near its meeting edge; a cane bolt into the sill
				var bl := clampf(y, float(lo[0]) + 0.3, float(lo[1]) - 0.15) + 0.12
				_lb(ir, lf, A1 - 0.065, A1 - 0.015, bl - 0.05, bl - 0.009, RS - 0.0005, RS + 0.028, ic)
				_lb(ir, lf, A1 - 0.065, A1 - 0.015, bl - 0.009, bl + 0.012, RS + 0.022, RS + 0.028, ic)
				_lb(ir, lf, A1 - 0.09, A1 - 0.075, 0.0, 0.32, RS + 0.004, RS + 0.016, ic)
				for yy: float in [0.08, 0.26]:
					_lb(ir, lf, A1 - 0.1, A1 - 0.065, yy - 0.012, yy + 0.012, RS - 0.0005, RS + 0.018, ic)
			if pcs.size() > 1:   # (the upper half: a ring, and a hook that holds it to the lower)
				var up: Array = pcs[1]
				_ring(ir, lf, A1 - 0.12, float(up[0]) + 0.3, RS, 1.0, 0.035, 0.006, ic)
				_lb(ir, lf, A1 - 0.2, A1 - 0.17, float(up[0]) - 0.06, float(up[0]) + 0.05, RS - 0.0005, RS + 0.008, ic)
		"ring":
			var ir := _st(k, d, "iron")
			for fs: float in [1.0, -1.0]:
				var face := RS if fs > 0.0 else RB - (0.006 if d["style"] == "oak" else 0.0)
				_ring(ir, lf, A1 - 0.1, y, face, fs, 0.07, 0.009, d["metal"])
				_lb(ir, lf, A1 - 0.12, A1 - 0.08, y - 0.16, y - 0.11, face, face + fs * 0.005, d["metal"])


# A ring handle hanging from a rose on a face (fs: +1 the swing side, -1 the other).
static func _ring(st: SurfaceTool, lf: Dictionary, a: float, y: float, face: float, fs: float, r: float, tr: float, col: Color) -> void:
	var rd: Vector3 = lf["rd"]
	var ad: Vector3 = lf["ad"]
	var at := _lp(lf, a, y, face)
	_turned(st, at, rd * fs, [[0.0, 0.0, col], [r * 0.45, 0.0], [r * 0.15, 0.012], [0.0, 0.014]], 8)
	var c := at + rd * fs * (tr + 0.004) - Vector3.UP * r
	var pts := []
	for i in 11:
		var t := TAU * i / 10.0 + PI * 0.5
		pts.append(c + ad * cos(t) * r + Vector3.UP * sin(t) * r)
	P.tube(st, pts, tr, col, 5)


# A pair: the astragal on the first leaf's SWING side, reaching over the other leaf's meeting edge (Ted, Dec 7: on
# the stop side it stood in the way of shutting that leaf; this way the second leaf shuts first and the first shuts
# over it), screwed on; the first leaf's flush bolts in its edge.
static func _pair(k: Dictionary, d: Dictionary) -> void:
	var lf: Dictionary = (d["L"] as Array)[0]
	var st := _st(k, d, "leaf")
	var A1: float = d["A1"]
	var RB: float = d["RB"]
	var RS: float = d["RS"]
	var lh: float = d["lh"]
	var ac := (d["col"] as Color).darkened(0.04)
	var aw: float = ASTRAGAL[0]
	var at: float = ASTRAGAL[1]
	_lb(st, lf, A1 - 0.016, A1 + MEET + aw, 0.0, lh, RS - 0.0005, RS + at, ac)
	_lb(st, lf, A1 + MEET + aw - 0.005, A1 + MEET + aw, 0.0, lh, RS + at, RS + at + 0.003, ac.darkened(0.03))   # (its rounded nosing)
	var sc := _st(k, d, "brass" if (d["metal"] as Color).r > 0.4 else "iron")
	var n := maxi(3, int(lh / 0.5))
	for i in n:
		_screw(sc, _lp(lf, A1 - 0.007, 0.12 + (lh - 0.24) * i / (n - 1), RS + at), lf["rd"], d["metal"])
	if d["hardware"] != "latch":
		var br := _st(k, d, "brass")
		for yy: Array in [[0.04, 0.24], [lh - 0.24, lh - 0.04]]:
			_lb(br, lf, A1 - 0.0008, A1 + 0.0012, yy[0], yy[1], RB + 0.012, float(d["RS"]) - 0.012, BRASS)
