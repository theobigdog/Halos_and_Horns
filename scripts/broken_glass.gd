# What's left of the glass in a broken-out window (Ted, Dec 4: "all of the broken windows in the Chapel and the
# Demon Den have the same break-pattern, with the same boring triangles remaining in about the same spots"). It
# was a ring of small triangles stuck round the edge, the same few sizes in every window. Now each window keeps
# a pane with a hole knocked through it, its own shape: the edge of the hole is cut in uneven steps, with
# spikes of glass standing into it.
#   "both": the hole takes the whole width up past head height: an angel (0.7 m across, Bodies) climbs in as
#           well as a demon. One such window in the chapel and one in the Den.
#   otherwise: the glass left at the sides narrows the hole to DEMON_GAP..DEMON_MAX, and is solid: a demon
#           (0.42 m across) gets through, an angel doesn't.
# Looks: the building's own glass material and colours (the chapel's shards carry its window's design).
extends RefCounted

const DEMON_GAP := 0.5     # the narrowest a demons-only hole gets, as high as PASS_H over the sill
const DEMON_MAX := 0.6     # and the widest anywhere (an angel is 0.7 across)
const PASS_H := 1.15       # a demon is 1.02 tall (0.63 crouched): the hole keeps its width this far up
const LIFT := 0.004        # the pane's two faces, either side of the wall's middle


# b: the building being made (Bld: tri / cbox). axis 1: the wall runs along z at x = c; 0: along x at z = c.
# op: the opening ("u" across, "w" wide, "b" its sill, "t" its arch's top). colour.call(rng) -> Color for a piece.
# pat: {"seed": int, "both": bool, "cx": the hole's middle across the window (m), "top": how far over the sill
# the hole reaches (m)}
static func pane(b, axis: int, c: float, op: Dictionary, mat: int, colour: Callable, pat: Dictionary) -> void:
	var r: float = op["w"] * 0.5
	var spring: float = op["t"] - r
	var u: float = op["u"]
	var y0: float = op["b"]
	var both: bool = pat.get("both", false)
	var cx: float = pat.get("cx", 0.0)
	var top: float = pat.get("top", 1.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pat.get("seed", 1))
	var nrm := Vector3(signf(c), 0, 0) if axis == 1 else Vector3(0, 0, signf(c))
	var at := func(s: float, y: float, off: float) -> Vector3:
		return Vector3(c + off, y, u + s) if axis == 1 else Vector3(u + s, y, c + off)
	var outer := func(y: float) -> float:   # half the window's width at height y (the arch narrows it)
		return r if y <= spring else sqrt(maxf(r * r - (y - spring) * (y - spring), 0.0))
	# rows of the cut, unevenly spaced (closer in the arch, so it follows the curve)
	var ys := PackedFloat32Array([y0])
	while ys[ys.size() - 1] < op["t"] - 0.001:
		var y: float = ys[ys.size() - 1]
		var step := rng.randf_range(0.05, 0.13) if y < spring else rng.randf_range(0.03, 0.06)
		ys.append(minf(y + step, op["t"]))
	# the hole's two edges on each row (none: glass right across)
	var half := rng.randf_range(DEMON_GAP * 0.5 + 0.015, DEMON_MAX * 0.5 - 0.02)
	var wander := 0.0
	var lean: float = pat.get("lean", 0.0)   # (the hole's middle drifts across this much a metre up)
	var holes := []
	for i_row in ys.size():
		var y := ys[i_row]
		var h := y - y0
		var ow: float = outer.call(y)
		var lo := -ow
		var hi := ow
		if h <= top:
			var spike := pow(rng.randf(), 2.5)   # (mostly a little; now and then a long spike)
			var spike2 := pow(rng.randf(), 2.5)
			if both:
				# the whole width, bar a few teeth along the jambs above head height and down from the arch
				var t := clampf((h - 1.8) / maxf(top - 1.8, 0.05), 0.0, 1.0)
				lo = -ow + (0.005 + spike * 0.06) * (0.2 + t) + t * t * ow * 0.7
				hi = ow - (0.005 + spike2 * 0.06) * (0.2 + t) - t * t * ow * 0.7
				if h < 0.04:
					lo = -ow
					hi = ow
			else:
				wander = clampf(wander + rng.randf_range(-0.02, 0.02), -0.05, 0.05)
				var mid := clampf(cx + lean * h + wander, -ow + half, ow - half)
				var hw := half
				if h > PASS_H:   # (closing in above: rounded, ragged)
					var t := clampf((h - PASS_H) / maxf(top - PASS_H, 0.05), 0.0, 1.0)
					hw = half * sqrt(maxf(1.0 - t * t, 0.0))
					lo = mid - hw + spike * 0.14 * (1.0 - t)
					hi = mid + hw - spike2 * 0.14 * (1.0 - t)
				else:
					# In a demon's way: every other row (left and right out of step) a spike stands into the hole,
					# the rows between are cut back to its full width, which is what you bump into (never
					# narrower than DEMON_GAP, never wider than DEMON_MAX): the cut zigzags.
					var into_l := ((i_row % 2) == 1) and rng.randf() < 0.8
					var into_r := ((i_row % 2) == 0) and rng.randf() < 0.8
					var hl := rng.randf_range(0.15, 0.23) if into_l else rng.randf_range(DEMON_GAP * 0.5 + 0.02, DEMON_MAX * 0.5)
					var hr := rng.randf_range(0.15, 0.23) if into_r else rng.randf_range(DEMON_GAP * 0.5 + 0.02, DEMON_MAX * 0.5)
					lo = mid - hl
					hi = mid + hr
			lo = maxf(lo, -ow)
			hi = minf(hi, ow)
		holes.append([lo, hi] if hi - lo > 0.01 else [])
	# the glass between the window's edge and the hole, one band of rows at a time (a missing hole is a point,
	# so the cut closes in a spike)
	for k in ys.size() - 1:
		var ya: float = ys[k]
		var yb: float = ys[k + 1]
		var oa: float = outer.call(ya)
		var ob: float = outer.call(yb)
		var ha: Array = holes[k]
		var hb: Array = holes[k + 1]
		var col: Color = colour.call(rng)
		if ha.is_empty() and hb.is_empty():
			_piece(b, mat, at, nrm, [Vector2(-oa, ya), Vector2(oa, ya), Vector2(ob, yb), Vector2(-ob, yb)], col, [1, 3])
			continue
		var la: float = ha[0] if not ha.is_empty() else (hb[0] + hb[1]) * 0.5
		var ra: float = ha[1] if not ha.is_empty() else la
		var lb: float = hb[0] if not hb.is_empty() else (ha[0] + ha[1]) * 0.5
		var rb: float = hb[1] if not hb.is_empty() else lb
		if la > -oa + 0.003 or lb > -ob + 0.003:
			_piece(b, mat, at, nrm, [Vector2(-oa, ya), Vector2(la, ya), Vector2(lb, yb), Vector2(-ob, yb)], col, [3])
		if ra < oa - 0.003 or rb < ob - 0.003:
			_piece(b, mat, at, nrm, [Vector2(ra, ya), Vector2(oa, ya), Vector2(ob, yb), Vector2(rb, yb)], colour.call(rng), [1])
	# what you bump into: none in a "both" window (as before); in a demons-only one, the glass at the sides, in
	# bands up to 0.3 m tall, each as narrow as its narrowest row (it never stands into the gap you can see)
	if both:
		return
	var k0 := 0
	while k0 < ys.size() - 1:
		var k1 := k0 + 1
		while k1 < ys.size() - 1 and ys[k1] - ys[k0] < 0.3:
			k1 += 1
		var ya: float = ys[k0]
		var yb: float = ys[k1]
		var ow := maxf(outer.call(ya), outer.call(yb))
		var left := ow
		var right := -ow
		var open := false
		for k in range(k0, k1 + 1):
			var hk: Array = holes[k]
			if not hk.is_empty():
				open = true
				left = minf(left, hk[0])
				right = maxf(right, hk[1])
		var mid_y := (ya + yb) * 0.5
		if not open:
			b.cbox(at.call(0.0, mid_y, 0.0), _size(axis, 0.08, yb - ya, 2.0 * ow))
		else:
			if left > -ow + 0.02:
				b.cbox(at.call((-ow + left) * 0.5, mid_y, 0.0), _size(axis, 0.08, yb - ya, left + ow))
			if right < ow - 0.02:
				b.cbox(at.call((right + ow) * 0.5, mid_y, 0.0), _size(axis, 0.08, yb - ya, ow - right))
		k0 = k1


static func _size(axis: int, thick: float, tall: float, wide: float) -> Vector3:
	return Vector3(thick, tall, wide) if axis == 1 else Vector3(wide, tall, thick)


# One piece of glass (a quad in the window's own across/up coordinates), both faces.
static func _piece(b, mat: int, at: Callable, nrm: Vector3, q: Array, col: Color, skip: Array = []) -> void:   # skip: edges against the frame
	var p := []
	for v: Vector2 in q:
		p.append(at.call(v.x, v.y, 0.0))
	for sg: float in [1.0, -1.0]:
		var off := nrm * LIFT * sg
		b.tri(mat, p[0] + off, p[1] + off, p[2] + off, nrm * sg, col)
		b.tri(mat, p[0] + off, p[2] + off, p[3] + off, nrm * sg, col)
	var mid: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25   # (the pane's edges, so no gap shows between its faces)
	for i in 4:
		if i in skip:
			continue
		var a: Vector3 = p[i]
		var c: Vector3 = p[(i + 1) % 4]
		var out: Vector3 = (a + c) * 0.5 - mid
		var side: Vector3 = (c - a).cross(nrm).normalized()   # (the strip's true facing: across the edge, in the pane)
		out = side if side.dot(out) >= 0.0 else -side
		b.tri(mat, a + nrm * LIFT, c + nrm * LIFT, c - nrm * LIFT, out, col)   # (tri, not quad: demon_store's shim has only tri)
		b.tri(mat, a + nrm * LIFT, c - nrm * LIFT, a - nrm * LIFT, out, col)
