# The human ear, one for every head whose ears show. Seen from the side it runs from the eyebrow down to the bottom of the
# nose, its front edge a little ahead of the middle of the head (front to back), and it leans back a little; it stands off the head
# along its back edge. Its forms, each a soft ridge over a shallow dish: the rolled rim, which starts inside the bowl, runs up in
# front, over the top and down the back; the inner fold, a Y whose two legs run up and forward under the rim; the deep bowl; the
# small flap in front of the bowl and the bump across from it; a soft full lobe.
#   add(b, c, s, h, w, look)   b a tall_kit.gd Bag (its own group opened by the caller); c the ear's middle, a few mm outside the
#                              skin; s 1 her left, -1 her right; h, w its half height and half width
#     look  "lean" how far its top leans back (radians), "flare" how far its back stands off, "tuck" how far its lobe comes in,
#           "tip" how far its top is drawn up into a point, "back" how far back and "away" how far out from the head (metres)
#   seat(at, s, h, w, skin, look)   `at` moved in or out (x) till the ear's front just rests on the skin: what to give add() as c,
#                              counted from the head's middle. skin(d) -> where the skin is that way, from the head's middle
#   arm(c, s, h, w, look)      where a pair of glasses' arm runs from `c`, the seated ear's middle: over its root, then down behind it (3 points)
#   frame(s, look)             [out, up, forward], the ear's own directions (earrings, glasses)
#   man(b, dc, s, skin, look), woman(...)   the two in one, where a head on man_face.gd or woman_face.gd has it (MAN, WOMAN: the
#                              ear's middle from the head's, her left; then its half height and half width)
# COLOR.r of what it adds is 1, less in the folds (0 at the deepest): SHADE is the line a head's shader darkens its skin with.
extends RefCounted

const LOOK := {"lean": 0.2, "flare": 0.31, "tuck": 0.25, "tip": 0.0, "back": 0.0}
const SHADE := "c *= mix(vec3(0.5, 0.3, 0.26), vec3(1.0), vcol.r);"

const WOMAN := Vector3(0.0935, -0.004, -0.002)
const WOMAN_H := 0.0385
const WOMAN_W := 0.0235
const MAN := Vector3(0.1125, -0.005, -0.001)
const MAN_H := 0.0425
const MAN_W := 0.0265

const RINGS := [0.0, 0.16, 0.3, 0.42, 0.52, 0.61, 0.69, 0.765, 0.835, 0.9, 0.955, 1.0]
const COLS := 40
const MID := Vector2(0.06, -0.06)     # the rings' middle (forward, up; 1 = the half width, the half height)
# The outline, from in front of the bowl round over the top, down the back to the lobe.
const EDGE := [Vector2(0.9, -0.12), Vector2(0.86, 0.12), Vector2(0.95, 0.4), Vector2(0.88, 0.7), Vector2(0.55, 0.93), Vector2(0.08, 1.0),
		Vector2(-0.42, 0.93), Vector2(-0.8, 0.68), Vector2(-0.98, 0.3), Vector2(-0.96, -0.08), Vector2(-0.76, -0.45), Vector2(-0.42, -0.77),
		Vector2(0.02, -0.98), Vector2(0.44, -0.98), Vector2(0.7, -0.76), Vector2(0.82, -0.44)]
# The ridges: [half width, height (mm, over the dish)] and the line it runs on, each point (forward, up, how much of it is there).
const RIM := [0.15, 7.2, [Vector3(0.28, -0.02, 0.35), Vector3(0.5, 0.06, 0.75), Vector3(0.7, 0.26, 0.95), Vector3(0.73, 0.52, 1.0), Vector3(0.48, 0.78, 1.0),
		Vector3(0.06, 0.86, 1.0), Vector3(-0.4, 0.78, 1.0), Vector3(-0.7, 0.54, 1.0), Vector3(-0.83, 0.22, 1.0), Vector3(-0.8, -0.1, 0.95),
		Vector3(-0.62, -0.4, 0.8), Vector3(-0.34, -0.64, 0.4)]]
const FOLD := [0.17, 5.4, [Vector3(0.34, -0.54, 0.95), Vector3(0.06, -0.46, 0.9), Vector3(-0.2, -0.26, 1.0), Vector3(-0.33, 0.02, 1.0), Vector3(-0.29, 0.28, 0.95),
		Vector3(-0.14, 0.48, 0.7), Vector3(0.04, 0.62, 0.45)]]
const LEG := [0.13, 4.6, [Vector3(-0.29, 0.26, 0.9), Vector3(-0.05, 0.36, 0.95), Vector3(0.22, 0.4, 0.85), Vector3(0.48, 0.4, 0.6)]]


static func man(b, dc: Vector3, s: float, skin: Callable, look := {}) -> void:
	add(b, dc + seat(MAN, s, MAN_H, MAN_W, skin, look), s, MAN_H, MAN_W, look)


static func woman(b, dc: Vector3, s: float, skin: Callable, look := {}) -> void:
	add(b, dc + seat(WOMAN, s, WOMAN_H, WOMAN_W, skin, look), s, WOMAN_H, WOMAN_W, look)


static func frame(s: float, look := {}) -> Array:
	var k := LOOK.duplicate()
	k.merge(look, true)
	var fl: float = k["flare"]
	var out := Vector3(s * cos(fl), -float(k["tuck"]), sin(fl)).normalized()
	var up := Vector3(0.0, cos(k["lean"]), -sin(k["lean"]))
	up = (up - out * up.dot(out)).normalized()
	return [out, up, out.cross(up) * s]


static func seat(at: Vector3, s: float, h: float, w: float, skin: Callable, look := {}) -> Vector3:
	var fr := frame(s, look)
	var c := at * Vector3(s, 1, 1)
	for turn in 4:
		var want := -INF
		for p: Vector2 in [Vector2(0.88, 0.55), Vector2(0.9, 0.3), Vector2(0.86, 0.1), Vector2(0.9, -0.12), Vector2(0.84, -0.4), Vector2(0.7, -0.7)]:
			var q: Vector3 = c + fr[1] * p.y * h + fr[2] * p.x * w
			want = maxf(want, (skin.call(q.normalized()) as Vector3).length() - q.length())
		c.x += s * (want + 0.0004)
	return c


static func arm(c: Vector3, s: float, h: float, w: float, look := {}) -> Array:
	var fr := frame(s, look)
	var out := []
	for p: Vector2 in [Vector2(0.6, 0.86), Vector2(-0.51, 0.78), Vector2(-0.89, 0.21)]:
		out.append(c + fr[1] * p.y * h + fr[2] * p.x * w)
	return out


# How near p is to a ridge's line: 1 on it, 0 from about two half widths away. Its own units are round: the ear's height is
# about 1.68 of its width.
static func _ridge(r: Array, p: Vector2) -> float:
	var line: Array = r[2]
	var best := 0.0
	var q := Vector2(p.x, p.y * 1.68)
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].y * 1.68)
		var d := Vector2(line[i + 1].x, line[i + 1].y * 1.68) - a
		var t := clampf((q - a).dot(d) / d.length_squared(), 0.0, 1.0)
		var x := (q - a - d * t).length() / float(r[0])
		best = maxf(best, exp(-x * x * 0.8) * lerpf(line[i].z, line[i + 1].z, t))
	return best


static func _bump(p: Vector2, c: Vector2, rx: float, ry: float) -> float:
	var d := (p - c) / Vector2(rx, ry)
	return exp(-d.length_squared())


# How high the ear stands over its plane (mm) at p, `k` 0 in its middle .. 1 at its edge.
static func height(p: Vector2, k: float) -> float:
	var z := 3.2
	z -= 5.2 * _bump(p, Vector2(0.24, -0.2), 0.36, 0.25)                 # the bowl
	z -= 1.6 * _bump(p, Vector2(0.24, 0.16), 0.3, 0.12)
	var lobe := smoothstep(-0.52, -0.74, p.y)
	z += lobe * 2.6
	var up := 0.0
	for r in [RIM, FOLD, LEG]:
		up = maxf(up, 0.0) + maxf(_ridge(r, p) * float(r[1]) - up * 0.75, 0.0)
	z += up
	z += 5.2 * _bump(p, Vector2(0.74, -0.2), 0.2, 0.17)                  # the flap in front of the bowl
	z -= (2.6 + 1.2 * lobe) * smoothstep(0.86, 1.0, k)                   # the edge turned under
	# (in front it runs out into her cheek)
	return lerpf(z, 0.0, smoothstep(0.9, 1.0, k) * smoothstep(0.35, 0.8, p.x) * smoothstep(0.85, 0.5, p.y))


static func add(b, c: Vector3, s: float, h: float, w: float, look := {}) -> void:
	var fr := frame(s, look)
	var out: Vector3 = fr[0]
	var up: Vector3 = fr[1]
	var fwd: Vector3 = fr[2]
	var tip: float = look.get("tip", 0.0)
	var back: float = look.get("back", 0.0)
	var away: float = look.get("away", 0.0)
	var mm := h / 37.0 * 0.001
	var n := EDGE.size()
	var edge := []
	for j in COLS:
		var u := float(j) / COLS * n
		var i := int(u)
		edge.append((EDGE[i] as Vector2).cubic_interpolate(EDGE[(i + 1) % n], EDGE[(i + n - 1) % n], EDGE[(i + 2) % n], u - i))
	var put := func(p: Vector2, z: float) -> Vector3:
		var t := pow(smoothstep(0.2, 1.0, p.y), 1.5)
		return c + out * (z * mm + away * t) + up * (p.y * h + tip * t) + fwd * (p.x * w * (1.0 - 0.55 * t * signf(tip)) - back * t)
	var rows := []
	var shade := PackedFloat32Array()
	for k: float in RINGS:
		var row := []
		for j in COLS:
			var p: Vector2 = MID + ((edge[j] as Vector2) - MID) * k
			var z := height(p, k)
			row.append(put.call(p, z))
			# (a fold is where the ear stands higher all round than here)
			var round_it := 0.0
			for a in 8:
				var q := p + Vector2(cos(TAU * a / 8.0) * 0.26, sin(TAU * a / 8.0) * 0.155)
				round_it += maxf(height(q, 0.5) - z, 0.0) / 8.0
			shade.append(1.0 - smoothstep(0.2, 4.6, round_it) * smoothstep(1.0, 0.88, k))
		rows.append(row)
	var from: int = b.v.size()
	b.grid(rows, func(_p: Vector3) -> Vector3: return out, true)
	for i in shade.size():
		var q: Color = b.col[from + i]
		q.r = shade[i]
		b.col[from + i] = q
	# (round its edge and down to the head behind it)
	var skirt := [rows[RINGS.size() - 1]]
	for e in [[0.97, -2.2], [0.8, -6.0], [0.62, -15.0]]:
		var row := []
		for j in COLS:
			var p: Vector2 = MID + ((edge[j] as Vector2) - MID) * float(e[0])
			row.append(put.call(p, minf(float(e[1]), height(p, 1.0) - 1.0)))
		skirt.append(row)
	b.grid(skirt, func(p: Vector3) -> Vector3:
		var d := p - c
		return (d - out * d.dot(out)).normalized() - out * 0.4, true)
