# Long locs tied back at the nape, for man_head.gd's "locs" hair (basics, Dec 22). Every loc is a real rope: rounded, a little
# uneven, lumpy, its hair wrapped round it (man_head.gd's shader draws the wraps by the metres along it, UV2.x).
#   - over the scalp they run from the hairline back to the tie like meridians round it, so none crosses another, half sunk
#     in the thin hair under them;
#   - through the tie (a wrapped cord) as one bundle;
#   - down his back in one narrow tail between the wings, held clear of hoods and collars: bound to the head at the top,
#     easing to the chest and a little to the spine (no bones of its own), so it follows the back as he runs and crouches.
# Model space at rest. build() gets what it needs from the head as Callables, so this file knows nothing of its options.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const P_LOC := 5.0       # COLOR.r its tone, .g how much shade gathers at its sides, .b how light its tip is; UV2.x metres along
const P_METAL := 6.0
const P_TIE := 7.0

const DEFAULTS := {
	"n": 31, "r": 0.0098,             # over the scalp: how many, how thick
	"tail_n": 17, "tail_r": 0.0094,   # hanging
	"tie": Vector3(0.0, -0.2, -0.98), # where the tie sits (a direction from the head's middle)
	"end": 1.635, "end_more": 0.11,  # the lowest tip, and how much shorter the shortest is
	"rings": [[1, 0.3], [4, 0.62], [6, 0.44], [9, 0.74], [12, 0.36], [15, 0.58], [13, 0.82]],   # [hanging loc, how far down it]
	"scalp_rings": [[3, 0.62], [27, 0.62], [6, 0.8], [25, 0.72]],                                # [scalp loc, how far from the tie]
}


static func _h(i: int, k: float) -> float:
	return K.hash1(i * 1.73 + k * 9.1 + 0.37)


# Head to chest by height, the tail's.
static func weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.9, 2.05, p.y)
	if h > 0.999:
		return {"head": 1.0}
	var s := (1.0 - h) * smoothstep(1.72, 1.5, p.y) * 0.4
	return {"head": h, "chest": (1.0 - h) - s, "spine": s}


# A rope along `path`, `up0` away from what it lies on: its radius r(t), uneven, its section a little flat and turning.
static func _rope(b, path: Array, up0: Vector3, r: Callable, sides: int, seed: int) -> void:
	var fr: Array = K.frames(path, up0)
	var rings := []
	var u2 := []
	var m := _h(seed, 20.0)
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		if i > 0:
			m += (path[i] as Vector3).distance_to(path[i - 1])
		var rr: float = float(r.call(t)) * (1.0 + 0.24 * (K.noise2(m * 62.0, seed * 3.7) - 0.5))
		var tw := m * 34.0 + seed
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var k := rr * (1.0 + 0.085 * cos(2.0 * (a - tw)))
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * k + (fr[i][1] as Vector3) * sin(a) * k)
		rings.append(ring)
		u2.append(Vector2(m, t))
	b.tube(rings, true, u2, true)


# A metal cuff round a rope at path point i.
static func _cuff(b, path: Array, i: int, r: float) -> void:
	i = clampi(i, 1, path.size() - 2)
	var c: Vector3 = path[i]
	var t: Vector3 = ((path[i + 1] as Vector3) - (path[i - 1] as Vector3)).normalized()
	var s := t.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var u := s.cross(t)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	var rings := []
	for e in [[-0.0066, 0.7], [-0.0062, 1.12], [-0.0038, 1.24], [0.0, 1.16], [0.0038, 1.24], [0.0062, 1.12], [0.0066, 0.7]]:
		var ring := []
		for j in 10:
			var a := TAU * j / 10
			ring.append(c + t * float(e[0]) + (s * cos(a) + u * sin(a)) * r * float(e[1]))
		rings.append(ring)
	b.tube(rings, false)


# skin(d) -> the skin's point that way from the head's middle dc (as an offset); over(d) -> how far over the hairline the
# skin is that way (m, below 0 under it). pts gets the scalp locs' tops (for the crowns' hull).
static func build(b, skin: Callable, over: Callable, dc: Vector3, opts: Dictionary, pts: PackedVector3Array) -> void:
	var s := DEFAULTS.duplicate()
	s.merge(opts, true)
	var dt: Vector3 = (s["tie"] as Vector3).normalized()
	var at: Vector3 = dc + (skin.call(dt) as Vector3) + dt * 0.019
	var ax := Vector3(0.0, -0.62, -0.78)      # the way the bundle leaves the tie
	var bx := Vector3.RIGHT
	var by := ax.cross(bx).normalized()
	# ---- over the scalp
	b.use(K.HEAD)
	var n: int = s["n"]
	var e1 := (Vector3.UP - dt * dt.dot(Vector3.UP)).normalized()
	var e2 := dt.cross(e1)
	var scalp := {}
	for i in n:
		var f := (i + 0.5) / n * 2.0 - 1.0
		var ph := f * 2.42 + 0.03 * (_h(i, 1.0) - 0.5)
		# (the ones that would run into the ear bow up over it to the temple)
		var bow := -signf(ph) * 0.34 * exp(-pow((absf(ph) - 1.5) / 0.3, 2.0))
		var bend := func(a: float) -> Vector3:
			var q := ph + bow * sin(PI * clampf(a / 2.3, 0.0, 1.0))
			return e1 * cos(q) + e2 * sin(q)
		# from the tie outward till the hairline
		var a1 := 0.3
		while a1 < 2.7 and float(over.call((dt * cos(a1) + (bend.call(a1) as Vector3) * sin(a1)).normalized())) > 0.0015:
			a1 += 0.01
		if a1 < 0.36:
			continue
		var r0: float = float(s["r"]) * (0.9 + 0.22 * _h(i, 2.0))
		var seg := maxi(6, int(ceil(a1 / 0.135)))
		var path := []
		var hi := 0.35 + 0.65 * _h(i, 3.0)
		for k in seg + 1:
			var t := float(k) / seg          # 0 in the tie .. 1 at the hairline
			var a := lerpf(0.02, a1, t)
			var wob := 0.022 * sin(a * 5.0 + i * 2.1) * smoothstep(0.0, 0.3, t) * smoothstep(1.0, 0.8, t)
			var d := (dt * cos(a) + (bend.call(a) as Vector3).rotated(dt, wob) * sin(a)).normalized()
			var near := 1.0 - smoothstep(0.1, 0.62, a)
			var p: Vector3 = dc + (skin.call(d) as Vector3) + d * (r0 * lerpf(0.62, -0.15, smoothstep(0.86, 1.0, t)) + 0.0015 * sin(i * 2.7) + near * 0.02 * hi)
			var q := at - ax * 0.012 + (bx * sin(ph) * 0.017 + by * -cos(ph) * 0.017) * hi
			p = p.lerp(q, 1.0 - smoothstep(0.02, 0.26, a))
			path.append(p)
			if p.y > 1.99 and a > 0.5:
				pts.append(p + d * r0 * 0.8)
		b.group()
		b.paint(Color(_h(i, 4.0), 1.0, 0.0, 1.0), P_LOC)
		_rope(b, path, (path[0] as Vector3) - dc, func(t: float) -> float:
			return r0 * lerpf(0.66, 1.0, smoothstep(0.0, 0.3, t)) * lerpf(1.0, 0.5, smoothstep(0.84, 1.0, t)), 6, i)
		scalp[i] = [path, r0]
	for e in s["scalp_rings"]:
		if scalp.has(e[0]):
			var c: Array = scalp[e[0]]
			_cuff(b, c[0], roundi(float(e[1]) * (c[0].size() - 1)), float(c[1]) * 1.02)
	# ---- the tie: a cord wound four times round
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TIE)
	var rings := []
	for i in 17:
		var t := i / 16.0
		var w := absf(sin(t * PI * 4.0))
		var r := (0.0262 + 0.0044 * pow(w, 0.6)) * (1.0 if i > 0 and i < 16 else 0.8)
		var ring := []
		for j in 18:
			var a := TAU * j / 18
			ring.append(at + ax * ((t - 0.5) * 0.027 + 0.0014 * sin(a + 0.6)) + (bx * cos(a) * 1.06 + by * sin(a)) * r)
		rings.append(ring)
	b.tube(rings, true, [], true)
	# ---- the tail down his back
	b.use(weights)
	var m: int = s["tail_n"]
	var hung := []
	for i in m:
		var rad := sqrt((i + 0.5) / m)
		var an := 2.39996 * i + 0.4
		var ox := cos(an) * rad
		var oy := sin(an) * rad
		var r0: float = float(s["tail_r"]) * (0.86 + 0.3 * _h(i, 5.0))
		var end: float = float(s["end"]) + float(s["end_more"]) * (0.65 * _h(i, 6.0) + 0.35 * absf(ox))
		var off := bx * ox * 0.0195 + by * oy * 0.0195
		var deep := 0.5 - 0.5 * oy     # (0 next to his back .. 1 outermost: by points up and back)
		deep = clampf(0.5 + 0.5 * (off.normalized().dot(Vector3(0, 0.5, -0.86)) * rad), 0.0, 1.0)
		var ctl := [at - ax * 0.01 + off, at + ax * 0.02 + off * 1.05]
		var y0 := at.y - 0.05
		for k in 5:
			var t := k / 4.0
			var y := lerpf(y0, end, t)
			var x := ox * lerpf(0.032, 0.057, smoothstep(0.0, 0.7, t)) + 0.006 * sin(i * 1.9 + t * 4.0) * t
			# (off his back: more where a hood lies bunched, less under it)
			var clr := lerpf(0.03, 0.066, smoothstep(1.66, 1.76, y)) + deep * 0.03
			var z := at.z - 0.012 - deep * 0.03
			if y < 1.95:
				z = minf(z, M.torso_out(y, M.back_a(y, x), clr, 1.0).z)
			ctl.append(Vector3(x, y, z))
		var path: Array = K.spline(ctl, 19)
		var long := 0.0
		for k in path.size() - 1:
			long += (path[k] as Vector3).distance_to(path[k + 1])
		b.group()
		b.paint(Color(_h(i, 7.0), 0.55, _h(i, 8.0), 1.0), P_LOC)
		_rope(b, path, by, func(t: float) -> float:
			var left := (1.0 - t) * long
			return r0 * lerpf(0.72, 1.0, smoothstep(0.08, 0.3, t)) * lerpf(1.0, 0.86, smoothstep(0.5, 1.0, t)) \
					* sqrt(clampf(1.0 - pow(1.0 - minf(left / 0.013, 1.0), 2.0), 0.12, 1.0)), 7, i + 50)
		hung.append([path, r0])
	for e in s["rings"]:
		if int(e[0]) < hung.size():
			var c: Array = hung[e[0]]
			_cuff(b, c[0], roundi(float(e[1]) * (c[0].size() - 1)), float(c[1]) * 1.02)
