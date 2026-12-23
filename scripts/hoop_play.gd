# A ball at a basketball hoop (Dec 22): it drops through the ring and the net, and bounces off the ring and the board.
#
# hoops.gd's ring is solid in twelve short boxes, and everything that moved a ball met them as something else than a ball:
# a loose prop goes by one ray under its middle (knock.gd), a disguised player is a cylinder with a flat bottom, which stands
# on a ring it isn't dead over. So a ball stayed on top. Here a ball is a ball: a round thing against the hoop's true lines
# (the ring a hoop of rod, the board a plate, the arms bars), worked out by hand, the same sum on every screen, for
#   a loose ball knocked about         knock.gd step() (a practice bot's and a shoved player's too: the same code)
#   a player disguised as a ball       player.gd, after its own move (let_in() first: its cylinder is let past the hoop's head)
#   a ball the map placed there        prop_settle.gd, as the round starts and with Creative's Drop: let_fall()
# Everything else (people, crates) goes by the boxes, as before.
#
# A volleyball net (volley_net.gd) goes by it too: a "sheet" and the tape along its top, and no ring.
#
# Balls are everything "round" in PropLib.TYPES, as big as they are (scaled ones too), at the hoop's own scale. One that is
# too wide for the ring can't go in: it rolls off the front. Nothing on a hoop is a place to rest for a ball: every edge is
# rounded, what would cradle one is ridged, so it always comes down, and no player can be left lying in the net.
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")

const GROUP := "hoop"
# A volleyball net is solid on two layers and not on the world's (1): on the invisible walls' (main.gd BOUNDS_LAYER), which
# stops people, and on one of its own, for what else must meet it: loose props (a crate knocked at it stops there, as a demon
# who looks like one does) and a click in Creative. Throws, the crosshair, the camera and the host's checks go through its holes.
const NET_LAYER := 1 << 22
# All first guesses.
const NEAR := 2.2             # m from the ring: further off, the hoop isn't there for a ball
const BIT := 0.03             # m: a move is taken in bits no longer than this (a fast ball doesn't jump over the rod)
const RIM_BOUNCE := 0.45      # share of its speed kept off the ring from outside, off a bar...
const RIM_IN := 0.12          # ...off the ring from inside (our balls are bigger than real ones: a good shot still drops in)...
const BOARD_BOUNCE := 0.55    # ...the board...
const NET_BOUNCE := 0.1       # ...and the net, from outside (a volleyball net: either side)
const SOFT := 0.7             # m/s: slower than this against it, and it doesn't bounce at all
const NET_FALL := 2.4         # m/s: the net slows a falling ball toward this...
const NET_GRIP := 14.0        # ...by this share of the difference a second (one it touches all round; a small one less)
const NET_CALM := 9.0         # share of its sideways speed lost a second in the net
const LID := 0.21             # radians: how much the ring slopes to the front for a ball that can't go in
const DROP_G := 16.0          # (prop_settle.gd's and knock.gd's)


static func is_ball(type_name: String) -> bool:
	return bool(PropLib.TYPES.get(type_name, {}).get("round", false)) and PropLib.height(type_name) > PropLib.half_width(type_name)   # (not a coin)


# The hoops a ball at c (r its radius) could touch: [[node, its place, that turned round, its scale], ...].
static func near(tree: SceneTree, c: Vector3, r: float) -> Array:
	var out := []
	for h in tree.get_nodes_in_group(GROUP):
		var n := h as Node3D
		if n == null or not n.is_inside_tree():
			continue
		var xf := n.global_transform
		var s := xf.basis.get_scale().x
		var spec: Dictionary = n.get_meta("hoop")
		if c.distance_to(xf * (spec["ring"] as Vector3)) < float(spec.get("near", NEAR)) * s + r:
			out.append([n, xf, xf.affine_inverse(), s])
	return out


# The solid parts a ball goes by here, for a query that must look past them.
static func heads(tree: SceneTree) -> Array[RID]:
	var out: Array[RID] = []
	for h in tree.get_nodes_in_group(GROUP):
		var b := (h as Node).get_node_or_null("Head") as StaticBody3D
		if b != null:
			out.append(b.get_rid())
	return out


# A ball went from `from` to `to` (its middle) in `dt` s at the speed v: where it really gets to, and how fast it is then.
# {} if there is no hoop about; "hit": how hard it struck anything (m/s).
static func along(tree: SceneTree, from: Vector3, to: Vector3, v: Vector3, r: float, dt: float) -> Dictionary:
	if tree == null:
		return {}
	var hoops := near(tree, to, r + from.distance_to(to))
	if hoops.is_empty():
		return {}
	var n := clampi(ceili(from.distance_to(to) / BIT), 1, 40)
	var move := (to - from) / n
	var c := from
	var hit := 0.0
	var touched := false
	for i in n:
		c += move
		for h: Array in hoops:
			var got := _touch(h, c, v, r, dt / n)
			if got.is_empty():
				continue
			touched = true
			c = got[0]
			if v != got[1]:
				v = got[1]
				move = v * dt / n
			hit = maxf(hit, got[2])
	return {"c": c, "v": v, "hit": hit, "touched": touched}


# A ball let go at rest at c, till it has left the hoop below it: [[seconds, its middle], ...] ([]: it isn't at one).
static func let_fall(tree: SceneTree, c: Vector3, r: float) -> Array:
	if tree == null or near(tree, c, r).is_empty():
		return []
	const DT := 1.0 / 60.0
	var v := Vector3.ZERO
	var out := [[0.0, c]]
	var met := -1   # (the last step in which it touched anything)
	for i in 360:
		v.y -= DROP_G * DT
		var got := along(tree, c, c + v * DT, v, r, DT)
		if got.is_empty():
			break
		c = got["c"]
		v = got["v"]
		if got["touched"]:
			met = i
		elif not _over(tree, c, r):
			if met < 0:
				return []   # (beside it, or under it: nothing to do with this one)
			if i - met > 3:
				out.append([(i + 1) * DT, c])
				break
		if i % 4 == 3:
			out.append([(i + 1) * DT, c])
	return [] if met < 0 else out


# Is any of a hoop's head still under (or about) a ball at c?
static func _over(tree: SceneTree, c: Vector3, r: float) -> bool:
	for h: Array in near(tree, c, r):
		var spec: Dictionary = (h[0] as Node).get_meta("hoop")
		var p: Vector3 = h[2] * c
		if p.y + r / float(h[3]) > (spec["ring"] as Vector3).y - float(spec["net"]) \
				and absf(p.x) < float(spec["wide"]) + r / float(h[3]) and p.z > -0.5 and p.z < float(spec["front"]) + r / float(h[3]):
			return true
	return false


# ---------------------------------------------------------------- one bit of its way

# [its middle, its speed, how hard] after the hoop has had its say, [] if it didn't touch it.
static func _touch(h: Array, c: Vector3, v: Vector3, r: float, dt: float) -> Array:
	var spec: Dictionary = (h[0] as Node).get_meta("hoop")
	var s: float = h[3]
	var q := r / s
	var p: Vector3 = h[2] * c
	var ring: Vector3 = spec["ring"]
	if p.distance_to(ring) > float(spec.get("near", NEAR)) + q:
		return []
	var turn := (h[1] as Transform3D).basis.orthonormalized()
	var w: Vector3 = turn.transposed() * v   # (its speed as the hoop sees it)
	var was := p
	var w0 := w
	var hit := 0.0
	for e: Array in _contacts(spec, p, q):
		var n: Vector3 = e[0]
		var deep: float = e[1]
		p += n * deep
		var into := w.dot(n)
		if into < 0.0:
			var keep: float = float(e[2]) if -into > SOFT else 0.0
			w -= n * into * (1.0 + keep)
			if e[2] != NET_BOUNCE:
				hit = maxf(hit, -into)
	# in the net: slowed, and drawn to its middle as it narrows
	var o := p - ring
	var flat := Vector2(o.x, o.z)
	if spec.has("R") and o.y < 0.0 and o.y > -float(spec["net"]) and flat.length() <= _net_r(spec, o.y) and q < float(spec["R"]):
		var most := maxf(_net_r(spec, o.y) - q, 0.0)
		if flat.length() > most:
			var out := flat.normalized()
			flat = out * most
			p.x = ring.x + flat.x
			p.z = ring.z + flat.y
			var going := w.x * out.x + w.z * out.y
			if going > 0.0:
				w.x -= out.x * going
				w.z -= out.y * going
		var snug := clampf(q / float(spec["foot"]), 0.2, 1.0)
		if w.y < -NET_FALL:
			w.y = lerpf(w.y, -NET_FALL, 1.0 - exp(-NET_GRIP * snug * dt))
		elif w.y > 0.0:
			w.y *= exp(-NET_GRIP * 0.5 * snug * dt)
		w.x *= exp(-NET_CALM * snug * dt)
		w.z *= exp(-NET_CALM * snug * dt)
	if p == was and w == w0:
		return []
	return [(h[1] as Transform3D) * p, turn * w, hit]


# How far from the ring's middle the net hangs, y under it.
static func _net_r(spec: Dictionary, y: float) -> float:
	return lerpf(float(spec["R"]), float(spec["foot"]), sin(clampf(-y / float(spec["net"]), 0.0, 1.0) * PI * 0.5))


# What a ball of radius q at p is in: [[the way out, how deep, how much of its speed it keeps], ...].
static func _contacts(spec: Dictionary, p: Vector3, q: float) -> Array:
	var out := []
	var ring: Vector3 = spec["ring"]
	if spec.has("sheet"):   # (a volleyball net: off it on the side the ball is on)
		var s: Array = spec["sheet"]
		var back := Vector3.BACK if p.z >= 0.0 else Vector3.FORWARD
		_push(out, p, _on_plate(p, s), q + float(s[4]), NET_BOUNCE, back)
		for b: Array in spec["bars"]:
			_push(out, p, Geometry3D.get_closest_point_to_segment(p, b[0], b[1]), q + float(b[2]), NET_BOUNCE, back)
		return out
	var R: float = spec["R"]
	var t: float = spec["t"]
	var o := p - ring
	var rho := Vector2(o.x, o.z).length()
	var side := Vector3(o.x, 0.0, o.z) / rho if rho > 0.0001 else Vector3.BACK
	if q < R - t - 0.001:
		_push(out, p, ring + side * R, q + t, RIM_IN if rho < R else RIM_BOUNCE, -side)
		# (behind the ring, between it and the board: a small ball rolls over the rod instead of lying there)
		_push(out, p, _on_plate(p, spec["slope"]), q + 0.005, 0.0, Vector3.BACK)
		# the net, from outside
		if o.y < 0.0 and rho > _net_r(spec, o.y):
			var y := maxf(o.y, -float(spec["net"]))
			_push(out, p, ring + side * _net_r(spec, y) + Vector3(0, y, 0), q + 0.004, NET_BOUNCE, side)
	else:   # too wide for it: the ring is a lid that slopes to the front
		var up := Vector3(0.0, cos(LID), sin(LID))
		var hinge := ring + Vector3(0.0, 0.0, R)
		var d := (p - hinge).dot(up)
		var on := p - up * d
		var off := on - (hinge - Vector3(0.0, -sin(LID), cos(LID)) * R)
		if off.length() > R:
			on = p - up * d - off + off.normalized() * R
		_push(out, p, on, q + t, RIM_BOUNCE, Vector3.BACK)
	_push(out, p, _on_plate(p, spec["board"]), q + float(spec["board"][4]), BOARD_BOUNCE, Vector3.BACK)
	for b: Array in spec["bars"]:
		_push(out, p, Geometry3D.get_closest_point_to_segment(p, b[0], b[1]), q + float(b[2]), RIM_BOUNCE, Vector3.RIGHT if p.x >= 0.0 else Vector3.LEFT)
	if q * 2.0 > float(spec["gap"]):   # (it would lie on the two arms behind the board)
		var g: Array = spec["ridge"]
		_push(out, p, Geometry3D.get_closest_point_to_segment(p, g[0], g[1]), q + float(g[2]), 0.0, Vector3.RIGHT if p.x >= 0.0 else Vector3.LEFT)
	return out


# `lean`: the way it goes when it is right on top of something round.
static func _push(out: Array, p: Vector3, on: Vector3, reach: float, keep: float, lean: Vector3) -> void:
	var d := p - on
	var l := d.length()
	if l >= reach:
		return
	var n := d / l if l > 0.0001 else (Vector3.UP + lean).normalized()
	if n.y > 0.99:
		n = (n + lean * 0.15).normalized()
	out.append([n, reach - l, keep])


# The nearest spot on a flat plate: [middle, along (unit), up it (unit), half sizes, its roundness].
static func _on_plate(p: Vector3, b: Array) -> Vector3:
	var d := p - (b[0] as Vector3)
	var h: Vector2 = b[3]
	return b[0] + b[1] * clampf(d.dot(b[1]), -h.x, h.x) + b[2] * clampf(d.dot(b[2]), -h.y, h.y)


# ---------------------------------------------------------------- a player disguised as a ball

# Before it moves: the hoops near it are no obstacle for its cylinder (`past`: the ones it is let past now), as long as it
# is a ball. After it moved: where the ball it looks like gets to.
static func let_in(p: CharacterBody3D, form: String, past: Array) -> void:
	var tree := p.get_tree()
	var want := []
	if form != "" and is_ball(form):
		for h: Array in near(tree, p.global_position + Vector3.UP * PropLib.height(form) * 0.5, PropLib.half_width(form) + 0.6):
			want.append((h[0] as Node).get_node("Head"))
	for b in past.duplicate():
		if not b in want:
			past.erase(b)
			if is_instance_valid(b):
				p.remove_collision_exception_with(b)
	for b in want:
		if not b in past:
			past.append(b)
			p.add_collision_exception_with(b)


# True if the hoop turned it.
static func moved(p: CharacterBody3D, form: String, from: Vector3, dt: float) -> bool:
	var up := Vector3.UP * PropLib.height(form) * 0.5
	var to := p.global_position + up
	var got := along(p.get_tree(), from + up, to, p.velocity, PropLib.half_width(form), dt)
	if got.is_empty() or not got["touched"]:
		return false
	p.global_position += (got["c"] as Vector3) - to
	p.velocity = got["v"]
	return true
