# A disguise that goes over, and falls off what doesn't hold it up (Dec 25: "as a prop, you should be able to fall over
# fairly easily if oriented top-heavy or side-heavy or whatever"; as a hay bale on a pumpkin: "I should fall right off").
#
# player.gd has one of these for the prop it looks like, and asks it once a physics step (_update_prop_pose); so has a decoy (minion.gd). It works out
#   - how far it leans: starting, stopping, turning, landing and running into things rock it on the edge of its foot. A small
#     rock swings back and dies away; past the point where its middle is over that edge it goes over and lies on its side.
#     How easily comes from its own shape (assets/prop_solids.res: its center of mass, the foot it stands on), never from a list
#     of names. A crate or a hay bale on the floor never rocks at all.
#   - what holds it up: the ground is felt under its foot. With its middle over nothing it tips that way and slides off.
# Ctrl keeps it upright and holds it anywhere (player.gd: nothing here is asked then). Shift keeps it upright; it still slides off.
#
# Standing fairly on something it does nothing whatever: no number here changes, so nothing can creep or twitch.
# It goes by the player's own speed only: what a floor that moves does to where it stands comes in as `floor_moved` (step),
# and never rocks it or counts as going anywhere.
# Everything is in the prop's own facing (player.shown_yaw): x and z level, y up. All numbers are first guesses.
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const Settle = preload("res://scripts/prop_settle.gd")
const Knock = preload("res://scripts/knock.gd")

const PULL := 22.0            # m/s2: how hard it is pulled back onto its foot, or over
# Setting off at its full walking speed from standing (or stopping dead from it) is this share of what it takes to go over, by
# how wide its foot is for its height (reach of the foot / height of its middle). A torch goes at any brisk start, a lamp when
# it turns sharply, an urn when it turns right round. From 0.8 on: never.
const EASY := [Vector2(0.0, 1.3), Vector2(0.25, 0.92), Vector2(0.55, 0.68), Vector2(0.7, 0.42), Vector2(0.8, 0.0)]
const BRISK := 12.0           # m/s2: getting going (or stopping) slower than this doesn't rock it at all (ice, a careful walk with Ctrl)
const LIES := 0.5             # lower than this share of its length it lies there already (a club, a bench): it never rocks
const FOOT_LEAST := 0.3       # share of its half width its foot reaches at least (a flag's pole stands beside its middle: it stands all the same)
const BOUNCE := 0.35          # share of its swing left each time it comes back onto its foot
const NO_ROOM := 0.35         # ...and when it hits something on its way over
const LAND := 0.5             # landing: this share of the speed along the ground counts as stopping dead...
const LAND_HARD := 0.05       # ...and each m/s of a fall above LAND_SOFT as this much of its walking speed
const LAND_SOFT := 6.0
const BUMP := 0.5             # running into something taller than its middle: this share, and it rocks back, not on over it
const STILL_LEAN := 0.004     # radians, and STILL_SPIN radians a second: less than this is standing still
const STILL_SPIN := 0.06
const STILL_BACK := 0.3       # ...and coming back onto its foot slower than this it stays there
const STEER := 0.35           # share of your speed left while it goes over

const FEEL := 0.03            # m: what is this near under its foot holds it up
const UNEVEN := 0.12        # ...and for a bigger prop this share of half its foot (it would settle no further than a degree or two): cobbles, the lip of a slab
const UNEVEN_MOST := 0.06   # m
const STEEP := 1.2            # a slope, or stairs, as steep as this (50 degrees, player.floor_max_angle) hold it...
const STAIR := 0.3            # m: ...a step down no deeper than this
const DEEP := 0.9             # m: how far down it feels
const OUT := 0.01             # m its middle may be past the edge
const OFF_FROM := 0.6         # m/s it starts to slide off at
const OFF_MORE := 8.0         # m/s2
const OFF_MOST := 3.0         # m/s
const OFF_SPIN := 0.9         # radians a second it starts to lean at
const OFF_LEAN := 0.9         # radians it leans at the most while something still holds it...
const OFF_TILT := 0.6         # ...and one that would end up standing on its end (a spear, a hay bale lengthwise): it comes down flat
const OFF_STUCK := 0.25       # s of getting nowhere (a wall beside it), and it stays there
const LOOK_AGAIN := 0.25      # s between looks at what holds it while it stands still...
const LOOK_MOVED := 0.03      # ...and m it goes between them
const SWING_OUT := 8.0        # m/s its middle goes out over its edge at the most

var lean := Vector2.ZERO      # how far (radians) and which way it leans, x and z
var spin := Vector2.ZERO      # ...and how fast
var _kicked := Vector2.ZERO   # what our moving added to that this step
var base := Basis()           # the way it lay before it leaned
var going := Vector2.ZERO     # going right over, this way (ZERO: not)
var off := false              # sliding off what doesn't hold it
var jolts := true             # its own moving rocks it (not a decoy: only an edge does)
var just_fell := false        # it has come down on its side since the last look
var edge := INF               # m: how far its middle is from the edge it leans over, that way (INF: it stands on flat ground)

var _type := ""
var _speed := Vector2.ZERO    # our own speed at the last step (world)
var _was := Vector3.INF
var _known := false
var _fall := 0.0
var _air := 0.0
var _slip := 0.0
var _way := Vector2.ZERO      # which way it slides off
var _last_way := Vector2.ZERO # which way it last went (for a prop square on top of a ball)
var _nowhere := 0.0
var _braced := false          # stuck beside something it would have to go through: it stays, till its player moves
var _shift := Vector2.ZERO    # its middle goes this fast as it turns over on its edge
var _sup := {}
var _sup_at := Vector3.INF
var _sup_yaw := 0.0
var _sup_tip := Basis()
var _sup_age := 0.0


# ---------------------------------------------------------------- its shape

static var _shapes := {}

# {"mid": its center of mass over the middle of its foot's box; "lo", "hi": how far its foot reaches from that box's middle, x and z}
static func shape_of(type_name: String) -> Dictionary:
	if _shapes.has(type_name):
		return _shapes[type_name]
	var d := PropLib.dims(type_name)
	var half := Vector2(d.x, d.z) * 0.5
	var mid := Vector3(0.0, d.y * 0.45, 0.0)
	var lo := -half
	var hi := half
	var s := Settle.solid_of(type_name)
	var k := PropLib.scale_of(type_name)
	if not s.is_empty() and (s["size"] as Vector3).is_equal_approx(d / k):
		mid = (s["com"] as Vector3) * k
		var low := INF
		for h: PackedVector3Array in s["parts"]:
			for q in h:
				low = minf(low, q.y)
		if low < INF:   # (none: a plain box)
			lo = Vector2.INF
			hi = -Vector2.INF
		for h: PackedVector3Array in s["parts"]:
			for q in h:
				if q.y < low + 0.04:
					lo = lo.min(Vector2(q.x, q.z))
					hi = hi.max(Vector2(q.x, q.z))
		if low < INF:
			lo = (lo * k).max(-half)
			hi = (hi * k).min(half)
	var at := Vector2(mid.x, mid.z)
	mid.y = maxf(mid.y, 0.02)
	lo = lo.min(at - half * FOOT_LEAST)
	hi = hi.max(at + half * FOOT_LEAST)
	_shapes[type_name] = {"mid": mid, "lo": lo, "hi": hi}
	return _shapes[type_name]


static func is_round(type_name: String) -> bool:
	return bool(PropLib.TYPES.get(type_name, {}).get("round", false))


static func is_tube(type_name: String) -> bool:
	return PropLib.TYPES.get(type_name, {}).get("shape", "") == "cylinder"


# How far the foot it stands on (upright, on flat ground) reaches from under its middle, that way.
static func foot_reach(type_name: String, way: Vector2) -> float:
	var s := shape_of(type_name)
	var lo: Vector2 = s["lo"] - Vector2(s["mid"].x, s["mid"].z)
	var hi: Vector2 = s["hi"] - Vector2(s["mid"].x, s["mid"].z)
	if is_tube(type_name):
		return maxf(minf(hi.x, -lo.x), minf(hi.y, -lo.y))
	return (hi.x if way.x > 0.0 else -lo.x) if absf(way.x) > absf(way.y) else (hi.y if way.y > 0.0 else -lo.y)


# How much of what it takes to go over that way one brisk start is (0: it never rocks).
static func easy(type_name: String, way: Vector2) -> float:
	var d := PropLib.dims(type_name)
	if is_round(type_name) or PropLib.TYPES.get(type_name, {}).get("lying", false) or d.y < maxf(d.x, d.z) * LIES:
		return 0.0
	var t: float = foot_reach(type_name, way) / shape_of(type_name)["mid"].y
	for i in range(1, EASY.size()):
		if t < EASY[i].x:
			return remap(t, EASY[i - 1].x, EASY[i].x, EASY[i - 1].y, EASY[i].y)
	return 0.0


# How hard it is to turn about an edge `reach` from under its middle (per kilo).
static func _heft(type_name: String, reach: float) -> float:
	var d := PropLib.dims(type_name)
	var c: float = shape_of(type_name)["mid"].y
	return (d.y * d.y + minf(d.x, d.z) * minf(d.x, d.z)) / 12.0 + reach * reach + c * c


# The swing (radians a second) that just takes it over an edge `reach` from under its middle.
static func over_spin(type_name: String, reach: float) -> float:
	var c: float = shape_of(type_name)["mid"].y
	return sqrt(2.0 * PULL * (sqrt(reach * reach + c * c) - c) / _heft(type_name, reach))


# ---------------------------------------------------------------- what it does

func reset() -> void:
	lean = Vector2.ZERO
	spin = Vector2.ZERO
	going = Vector2.ZERO
	off = false
	edge = INF
	_slip = 0.0
	_shift = Vector2.ZERO
	_nowhere = 0.0


# Somebody else (a new look, a shove, a pull, a fall we didn't work out): what it felt before counts for nothing.
func forget() -> void:
	reset()
	_known = false
	_braced = false
	_sup = {}
	_fall = 0.0
	_air = 0.0


func busy() -> bool:
	return lean != Vector2.ZERO or spin != Vector2.ZERO


# How it is turned now, about its middle (player._tumble).
func pose() -> Basis:
	var a := lean.length()
	if a < 0.00001:
		return base
	return (Basis(Vector3.UP.cross(Vector3(lean.x, 0.0, lean.y) / a).normalized(), a) * base).orthonormalized()


# How far its middle rises as it turns on the edge it hangs over (player._pose_lift; its height is `h`).
func lift(h: float) -> float:
	var a := lean.length()
	var half := PropLib.half_tall(_type, base)
	return (half + edge * sin(a)) / maxf(cos(a), 0.3) - h * 0.5


var _hangs := 0.0             # m its far side hangs down past the edge it goes over on

# How far up it is drawn, turned like `b` about its middle (its height is `h`; `now`: so far): it rests on whatever part of it is lowest
# (bumps and corners lift it as it goes over).
func lifted(p: CharacterBody3D, b: Basis, h: float, now: float, delta: float) -> float:
	var to := 0.0
	if not b.is_equal_approx(Basis()):
		var centre := Vector3(0.0, h * 0.5, 0.0)
		var low := Vector3.INF
		for q: Vector3 in p.hull():
			var at := b * (q - centre) + centre
			if at.y < low.y:
				low = at
		to = -low.y if low.y < INF else 0.0
		# (over an edge it turns on that, and its far side hangs down past it; so it falls, and comes to the ground)
		if edge != INF and busy():
			_hangs = maxf(to - lift(h), 0.0)
		elif p.is_on_floor() and not off:
			_hangs = maxf(_hangs - delta * 6.0, 0.0)
		if _hangs > 0.0:
			_hangs = minf(_hangs, _room_under(p, Basis(Vector3.UP, p.shown_yaw()) * low))
			to -= _hangs
	else:
		_hangs = 0.0
	var ease := 1.0 if _hangs > 0.0 else minf(1.0, delta * (45.0 if busy() else 20.0))
	return lerpf(now, to, ease) if absf(now - to) > 0.0002 else to


# How far below its foot the ground is, under that corner of it.
static func _room_under(p: CharacterBody3D, corner: Vector3) -> float:
	var foot := p.global_position
	var from := Vector3(foot.x + corner.x, foot.y + 0.1, foot.z + corner.z)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.0, p.collision_mask, p._not_us())
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(foot.y - hit["position"].y, 0.0) if not hit.is_empty() else INF


# What to add to our speed for this step (world): sliding off, and its middle swinging out over its edge as it goes over.
func push(yaw: float) -> Vector3:
	var v := _shift + _way * _slip
	return Basis(Vector3.UP, yaw) * Vector3(v.x, 0.0, v.y) if v != Vector2.ZERO else Vector3.ZERO


# One step, after the move. `upright`: Shift is held (no rocking). `left_be`: it lies as it was found or as a shove left it
# (nothing here touches it till its player moves). `lies`: player._tumble as it is. `floor_moved`: how far what it stands on
# took it since the last step (rides.gd; anything else that moves with things on it goes the same way).
func step(p: CharacterBody3D, delta: float, upright: bool, left_be: bool, lies: Basis, floor_moved := Vector3.ZERO) -> void:
	just_fell = false
	_type = _looks_like(p)
	var now := Vector2(p.velocity.x, p.velocity.z)
	var dv := now - _speed
	var went: Vector3 = p.global_position - _was - floor_moved if _known else Vector3.ZERO
	if not _known or went.length() > 0.6 + p.velocity.length() * delta * 2.0:
		forget()   # (put somewhere else, or only just this prop)
		dv = Vector2.ZERO
		went = Vector3.ZERO
	var before := _speed
	_speed = now
	_was = p.global_position
	_known = true
	_shift = Vector2.ZERO
	if p._move_dir != Vector2.ZERO:
		_braced = false
	var inv := Basis(Vector3.UP, -p.shown_yaw())
	if now.length() > 0.5:
		_last_way = _flat(inv * Vector3(now.x, 0.0, now.y)).normalized()
	if not busy() and going == Vector2.ZERO:
		base = lies
	if not p.is_on_floor():
		_in_the_air(p, delta, upright)
		return
	var landed := _fall if _air > 0.05 else 0.0
	_air = 0.0
	_fall = 0.0
	if left_be:
		reset()
		return
	var stood := lies.y.y > 0.97   # (upright: only then does moving rock it)
	var rocks := (stood or busy()) and not upright
	_look_under(p, delta, floor_moved)
	if going == Vector2.ZERO:
		_hold(p, delta, _flat(inv * went), rocks)
	if is_round(_type) or upright:
		lean = Vector2.ZERO
		spin = Vector2.ZERO
		going = Vector2.ZERO
		return
	_kicked = Vector2.ZERO
	if rocks and jolts and going == Vector2.ZERO and not off and base.y.y > 0.97:
		_jolt(p, delta, _flat(inv * Vector3(dv.x, 0.0, dv.y)), _flat(inv * Vector3(before.x, 0.0, before.y)), landed, inv)
	if busy() or off or _kicked != Vector2.ZERO:
		_swing(p, delta)


func _look_under(p: CharacterBody3D, delta: float, floor_moved: Vector3) -> void:
	_sup_at += floor_moved
	_sup_age += delta
	if not _sup.is_empty() and _sup_age < LOOK_AGAIN and not off and _sup_at.distance_to(p.global_position) < LOOK_MOVED \
			and absf(wrapf(p.shown_yaw() - _sup_yaw, -PI, PI)) < 0.05 and p._fit == _sup_tip:
		return
	_sup = _support(p, false)
	if not _sup["ok"]:   # (about to say that nothing holds it: felt again, by what its box really touches)
		_sup = _support(p, true)
	_sup_at = p.global_position
	_sup_yaw = p.shown_yaw()
	_sup_tip = p._fit
	_sup_age = 0.0


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _in_the_air(p: CharacterBody3D, delta: float, upright: bool) -> void:
	_air += delta
	_fall = maxf(_fall, -p.velocity.y)
	_sup = {}
	if off or _slip > 0.0:   # (clear of what held it: it flies on as it slid)
		var v := Basis(Vector3.UP, p.shown_yaw()) * Vector3(_way.x, 0.0, _way.y) * _slip
		p.velocity += v
		_speed += Vector2(v.x, v.z)
		off = false
		_slip = 0.0
		if lean.length() > 0.2 and going == Vector2.ZERO and _lies_lower(_axis(lean)):
			going = _axis(lean)
	edge = INF
	if upright:
		lean = Vector2.ZERO
		spin = Vector2.ZERO
		going = Vector2.ZERO
	elif going != Vector2.ZERO:   # (turning over as it falls)
		var a := lean.dot(going) + clampf(spin.dot(going), 1.5, 5.0) * delta
		lean = going * a
		if a >= PI * 0.5:
			_lie_down()
	elif busy():
		spin = Vector2.ZERO
		lean = lean.move_toward(Vector2.ZERO, delta * 1.5)


# The way it goes over: a tube any way, a box over one of its edges, never a corner (as the real ones do: knock._edge_toward).
func _axis(way: Vector2) -> Vector2:
	if is_tube(_type) and base.y.y > 0.7:
		return way.normalized()
	var best := Vector2.ZERO
	for a: Vector2 in _axes():
		if a.dot(way) > best.dot(way):
			best = a
	return best.normalized() if best != Vector2.ZERO else way.normalized()


# Which ways its box's sides face, level.
func _axes() -> Array:
	var out := []
	for i in 3:
		var a := Vector2(base[i].x, base[i].z)
		if a.length() > 0.5:
			out.append(a.normalized())
			out.append(-a.normalized())
	return out


# Gone right over that way, would it lie at least as low as now? Nothing ends up standing on its end.
func _lies_lower(way: Vector2) -> bool:
	var b := Basis(Vector3.UP.cross(Vector3(way.x, 0.0, way.y)).normalized(), PI * 0.5) * base
	return PropLib.half_tall(_type, b) <= PropLib.half_tall(_type, base) + 0.01


func _lie_down() -> void:
	base = (Basis(Vector3.UP.cross(Vector3(going.x, 0.0, going.y)).normalized(), PI * 0.5) * base).orthonormalized()
	reset()
	just_fell = true


# Is its middle over what holds it up? If not it starts to slide off.
func _hold(p: CharacterBody3D, delta: float, went: Vector2, rocks: bool) -> void:
	if _sup["ok"] or _braced:
		if off:
			off = false
			_slip = 0.0
			_nowhere = 0.0
		return
	if not off:
		off = true
		_nowhere = 0.0
		_slip = OFF_FROM
	var way: Vector2 = _sup["way"]
	if way == Vector2.ZERO:   # (square on top of a ball: the way it was going)
		way = _way if _slip > OFF_FROM and _way != Vector2.ZERO else _last_way if _last_way != Vector2.ZERO else Vector2(0.0, 1.0)
	_way = way
	# is it getting anywhere?
	_nowhere = _nowhere + delta if went.dot(way) < _slip * delta * 0.25 and p._move_dir == Vector2.ZERO else maxf(_nowhere - delta, 0.0)
	if _nowhere > OFF_STUCK:
		off = false
		_slip = 0.0
		_nowhere = 0.0
		_braced = true
		return
	_slip = minf(_slip + OFF_MORE * delta, OFF_MOST)
	if rocks and not is_round(_type):
		var a := _axis(way)
		if spin.dot(a) < OFF_SPIN and lean.dot(a) < OFF_LEAN:
			spin = a * OFF_SPIN


# What our own moving does to it: `dv` how our speed changed, `before` what it was, `landed` how fast we came down.
func _jolt(p: CharacterBody3D, delta: float, dv: Vector2, before: Vector2, landed: float, inv: Basis) -> void:
	if p.is_dashing() and not p.is_on_wall():
		return   # (a dash carries it; only what it runs into rocks it)
	if p.is_on_wall() and before.length() > 1.0:   # (run into something)
		var n := _flat(inv * p.get_wall_normal())
		if n.length() > 0.3:
			n = n.normalized()
			var into := dv.dot(n)
			if into > 1.0 and _taller(p, n):
				dv -= n * into * (1.0 + BUMP)
	if landed > 0.0:
		var along := _flat(inv * Vector3(_speed.x, 0.0, _speed.y))
		dv -= along * LAND * minf(landed / LAND_SOFT, 1.0)
		var hard := maxf(landed - LAND_SOFT, 0.0) * LAND_HARD * PropLib.speed(_type)
		if hard > 0.0:
			dv -= (along.normalized() if along.length() > 0.3 else Vector2(0.0, 1.0)) * hard
	if dv.length() < BRISK * delta:
		return
	if is_tube(_type):
		_kicked = -dv * _kick(-dv.normalized())
	else:
		for way: Vector2 in [Vector2(-signf(dv.x), 0.0), Vector2(0.0, -signf(dv.y))]:
			if way != Vector2.ZERO:
				_kicked += way * absf(dv.dot(way)) * _kick(way)


func _kick(way: Vector2) -> float:
	var e := easy(_type, way)
	return e * over_spin(_type, foot_reach(_type, way)) / PropLib.speed(_type) if e > 0.0 else 0.0


# Does what we ran into (it faces us along `n`) come up to our middle? A kerb or a low box trips us; a wall throws us back.
func _taller(p: CharacterBody3D, n: Vector2) -> bool:
	var at: Vector3 = p.global_position + Vector3.UP * float(shape_of(_type)["mid"].y)
	var way: Vector3 = Basis(Vector3.UP, p.shown_yaw()) * Vector3(-n.x, 0.0, -n.y)
	var d := PropLib.dims(_type)
	var q := PhysicsRayQueryParameters3D.create(at, at + way * (Vector2(d.x, d.z).length() * 0.5 + 0.2), p.collision_mask, [p.get_rid()])
	return not p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# It swings: back onto its foot, or on over.
func _swing(p: CharacterBody3D, delta: float) -> void:
	if going != Vector2.ZERO:
		lean = going * lean.dot(going)
		spin = going * maxf(spin.dot(going), 0.6)
	if is_tube(_type) and base.y.y > 0.7:
		var push := spin + _kicked
		var way := lean.normalized() if lean.length() > 0.001 else push.normalized() if push != Vector2.ZERO else _axis(_way)
		var side := way.orthogonal()
		var r := _one(p, way, lean.dot(way), spin.dot(way), delta)
		spin = way * r.y + side * spin.dot(side) * maxf(1.0 - delta * 6.0, 0.0)
		lean = way * r.x + side * spin.dot(side) * delta if r.x > 0.0 or r.y != 0.0 else Vector2.ZERO
		if lean == Vector2.ZERO and r.y == 0.0:
			spin = Vector2.ZERO
	else:
		var ax := _axes()
		if ax.is_empty():
			reset()
			return
		var u: Vector2 = ax[0]
		var w := u.orthogonal()
		var l := Vector2.ZERO
		var s := Vector2.ZERO
		for a: Vector2 in [u, w]:
			var way := a if lean.dot(a) > 0.0001 or (absf(lean.dot(a)) <= 0.0001 and (spin + _kicked).dot(a) > 0.0) else -a
			var r := _one(p, way, lean.dot(way), spin.dot(way), delta)
			l += way * r.x
			s += way * r.y
			if just_fell:
				return
		lean = l
		spin = s


# The same for one way it can go: how far (>= 0) and how fast it leans that way -> after this step.
func _one(p: CharacterBody3D, way: Vector2, a: float, s: float, delta: float) -> Vector2:
	var kick := _kicked.dot(way)
	if a <= 0.0 and s == 0.0 and not off and kick <= 0.0:
		return Vector2.ZERO
	var flat := _reach(way)
	var reach := flat
	if not _sup.is_empty() and not _braced:
		reach = minf(flat, _sup_reach(way))
	if going != Vector2.ZERO:
		reach = maxf(reach, 0.0)
	edge = reach if reach < flat - 0.02 else INF
	var c := _middle()
	var heft := (flat * flat + c * c) * 1.33 if base.y.y < 0.97 else _heft(_type, maxf(reach, 0.0))
	var pull := PULL * (c * sin(a) - reach * cos(a)) / heft
	var to := a
	var was := s
	if kick > 0.0 and s >= 0.0 and reach > 0.0:
		# (its foot goes out from under it. All it gets is counted as swing, so a start that is only a share of what takes it over
		# stays that share, however long it lasts)
		var all := pow(sqrt(s * s + _rise(a, reach, c, heft)) + kick, 2.0)
		to = a + s * delta
		if all < _rise(to, reach, c, heft):
			to = a
		s = sqrt(maxf(all - _rise(to, reach, c, heft), 0.0))
		pull = 0.0
	else:
		s += kick
		was = s
		if a <= 0.0 and pull < 0.0 and s <= STILL_SPIN:
			return Vector2.ZERO
		to = a + (s + pull * delta * 0.5) * delta
		s += pull * delta
	if to <= 0.0 and kick <= 0.0:   # (back on its foot: a smaller rock the other way, or none)
		# (as fast as it fell from where it leaned, not as fast as a whole step makes it: small things would rattle for ever)
		var hits := sqrt(was * was + _rise(a, reach, c, heft))
		return Vector2.ZERO if hits < STILL_BACK else Vector2(-0.0001, -hits * BOUNCE)
	if a < STILL_LEAN and absf(s) < STILL_SPIN and pull <= 0.0 and kick <= 0.0:
		return Vector2.ZERO
	if off:
		var most := OFF_LEAN if _lies_lower(_axis(way)) else OFF_TILT
		if to > most:
			return Vector2(most, 0.0)
		return Vector2(to, minf(s, 4.0))
	if going == Vector2.ZERO and to > atan2(maxf(reach, 0.0), c) and s > 0.0:
		var over := _axis(way)
		if over.dot(way) > 0.7 and _lies_lower(over) and room(p, over, a):
			going = over
			spin = over * s
			lean = over * to
		else:
			return Vector2(a, -s * NO_ROOM)
	if going != Vector2.ZERO:
		var full := _half_high()
		_shift = going * minf((flat * sin(to) + full * cos(to)) * s, SWING_OUT)   # (its middle goes out over the edge it turns on)
		if to >= PI * 0.5:
			_lie_down()
			return Vector2.ZERO
		s = minf(s, 6.0)
	return Vector2(to, s)


# What leaning `a` over that edge takes (as swing squared).
static func _rise(a: float, reach: float, c: float, heft: float) -> float:
	return maxf(2.0 * PULL * (c * cos(a) + reach * sin(a) - c) / heft, 0.0)


# Half its height the way it lies now, and how high its middle of mass is.
func _half_high() -> float:
	return PropLib.half_tall(_type, base)


func _middle() -> float:
	return shape_of(_type)["mid"].y if base.y.y > 0.97 else _half_high()


# How far what it stands on (flat ground) reaches from under its middle, that way, the way it lies now.
func _reach(way: Vector2) -> float:
	if base.y.y > 0.97:
		return foot_reach(_type, way)
	return half_along(_type, base, way)


# Half as long as its box is that way (level), turned like `b`.
static func half_along(type_name: String, b: Basis, way: Vector2) -> float:
	var d := PropLib.dims(type_name) * 0.5
	var w := Vector3(way.x, 0.0, way.y)
	if is_tube(type_name):
		var up := absf(b.y.dot(w))
		return d.y * up + d.x * sqrt(maxf(1.0 - up * up, 0.0))
	return d.x * absf(b.x.dot(w)) + d.y * absf(b.y.dot(w)) + d.z * absf(b.z.dot(w))


# Is there room for it to go over that way? Its box half way down and lying, a little slimmer (as knock._tip_clear does for a
# real one), must be clear of all that is solid.
const SLACK := 0.06
func room(p: CharacterBody3D, way: Vector2, a := 0.0) -> bool:
	var yaw := Basis(Vector3.UP, p.shown_yaw())
	var d := (PropLib.dims(_type) - Vector3.ONE * SLACK * 2.0).max(Vector3.ONE * 0.02)
	var shape: Shape3D
	if is_tube(_type):
		shape = CylinderShape3D.new()
		shape.radius = d.x * 0.5
		shape.height = d.y
	else:
		shape = BoxShape3D.new()
		shape.size = d
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = p.collision_mask
	var skip := _let_past(p)
	q.exclude = skip
	var axis := Vector3.UP.cross(Vector3(way.x, 0.0, way.y)).normalized()
	var flat := _reach(way)
	var c := _half_high()
	var from := c * sin(a) - flat * cos(a)
	for ang: float in [PI * 0.25, PI * 0.5]:
		var b := Basis(axis, ang) * base
		var out := c * sin(ang) - flat * cos(ang) - from
		var at := p.global_position + yaw * Vector3(way.x * out, PropLib.half_tall(_type, b) + SLACK * 0.5, way.y * out)
		q.transform = Transform3D(yaw * b, at)
		for hit in p.get_world_3d().direct_space_state.intersect_shape(q, 8):
			var on: Object = hit["collider"]
			if on is PhysicsBody3D and not (on is CharacterBody3D and _looks_like(on) == "") \
					and not (p.possessed_index >= 0 and on.get_meta("prop_index", -1) == p.possessed_index):
				return false
	return true


# Itself, and whatever it is let through just now. (By the player's own lists: get_collision_exceptions() prints an error, each
# time it is asked, for everybody on it who is gone since.)
static func _let_past(p: CharacterBody3D) -> Array[RID]:
	var out: Array[RID] = [p.get_rid()]
	for those: Array in [p._shells, p._went_through, p._pinned_by.keys(), p._hoops]:
		for b in those:
			if is_instance_valid(b):
				out.append(b.get_rid())
	return out


# ---------------------------------------------------------------- what holds it up

# {"ok": its middle is over what holds it, "way": which way it would go (its facing), "holds": what holds it, from under its middle}
# `sure`: also by what its box really touches (something thinner than the gaps between where we feel).
func _support(p: CharacterBody3D, sure: bool) -> Dictionary:
	var lies: Basis = p._fit
	var upright := lies.y.y > 0.97
	var ax := Vector2(1.0, 0.0)
	var lo: Vector2
	var hi: Vector2
	var mid := Vector2.ZERO
	if upright:
		var s := shape_of(_type)
		mid = Vector2(s["mid"].x, s["mid"].z)
		lo = s["lo"]
		hi = s["hi"]
	else:
		for i in 3:
			var v := Vector2(lies[i].x, lies[i].z)
			if v.length() > 0.7:
				ax = v.normalized()
				break
		hi = Vector2(half_along(_type, lies, ax), half_along(_type, lies, ax.orthogonal()))
		if is_tube(_type):   # (a tube on its side touches along a line)
			var along := absf(Vector2(lies.y.x, lies.y.z).normalized().dot(ax)) > 0.7
			hi *= Vector2(1.0, 0.35) if along else Vector2(0.35, 1.0)
		lo = -hi
	var ay := Vector2(-ax.y, ax.x)   # (z, not Vector2.orthogonal()'s -z: a foot longer in front than behind is felt the right way round)
	var yaw := Basis(Vector3.UP, p.shown_yaw())
	var foot := p.global_position
	var space := p.get_world_3d().direct_space_state
	var skip := _let_past(p)
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = p.collision_mask
	q.exclude = skip
	var size := hi - lo
	var nx := 7 if size.x > 1.4 else 5
	var ny := 7 if size.y > 1.4 else 5
	var inset := (size * 0.1).min(Vector2.ONE * 0.012)
	var feel := clampf((size.x + size.y) * 0.25 * UNEVEN, FEEL, UNEVEN_MOST)
	var pts: Array[Vector2] = []
	var high := PackedFloat32Array()
	var sloped := []
	var things := []   # (props, and whoever looks like one, alike)
	var holds: Array[Vector2] = []
	var held := {}
	var edge_of := []
	var out_to := Vector2(half_along(_type, lies, ax), half_along(_type, lies, ay))   # (its box, wider than its foot)
	var disc := upright and (is_tube(_type) or is_round(_type))
	for i in nx:
		for j in ny:
			var u := Vector2(lerpf(lo.x + inset.x, hi.x - inset.x, float(i) / (nx - 1)), lerpf(lo.y + inset.y, hi.y - inset.y, float(j) / (ny - 1)))
			if disc:   # (the grid drawn in to a circle)
				var f := Vector2(float(i) / (nx - 1), float(j) / (ny - 1)) * 2.0 - Vector2.ONE
				var m := maxf(absf(f.x), absf(f.y))
				if m > 0.0:
					u = (lo + hi) * 0.5 + (size * 0.5 - inset) * f * (m / f.length())
			var at := ax * u.x + ay * u.y
			pts.append(at)
			var w := foot + yaw * Vector3(at.x, 0.0, at.y)
			q.from = w + Vector3.UP * 0.15
			q.to = w + Vector3.DOWN * DEEP
			var hit := space.intersect_ray(q)
			var h := -INF
			var tilt := false
			var thing := false
			var give := feel
			if not hit.is_empty():
				h = hit["position"].y - foot.y
				tilt = hit["normal"].y < 0.985
				thing = not Knock._map_piece(hit["collider"])
				if tilt and (i == 0 or j == 0 or i == nx - 1 or j == ny - 1):   # (on a slope it stands on the edge of its box, a little further up it)
					var gap := out_to.x - u.length() if disc else minf(out_to.x - absf(u.x), out_to.y - absf(u.y))
					give += STEEP * clampf(gap, 0.0, 0.15)
				if h > -give:
					var top = _ball_top(hit["collider"])
					if top != null:   # (a ball holds nothing but the point right over its middle)
						var t := _flat(yaw.inverse() * ((top as Vector3) - foot))
						if not t in holds:
							holds.append(t)
						h = -INF
			high.append(h)
			sloped.append(tilt)
			things.append(thing)
			if h > -give:
				held[i * ny + j] = true
				edge_of.append(i * ny + j)
	if sure:
		var touch := PhysicsShapeQueryParameters3D.new()
		touch.shape = p.shape_node.shape
		touch.transform = p.shape_node.global_transform.translated(Vector3.DOWN * FEEL)
		touch.collision_mask = p.collision_mask
		var balls := skip.duplicate()
		touch.exclude = skip
		for on in space.intersect_shape(touch, 16):
			if _ball_top(on["collider"]) != null:
				balls.append(on["rid"])
		touch.exclude = balls
		var c := space.collide_shape(touch, 16)
		for i in range(1, c.size(), 2):
			var at := _flat(yaw.inverse() * (c[i] - foot))
			if absf(c[i].y - foot.y) < FEEL * 2.0 and absf(at.dot(ax)) < out_to.x + 0.02 and absf(at.dot(ay)) < out_to.y + 0.02:
				holds.append(at)
	# (on from there, down a slope or a stair)
	while not edge_of.is_empty():
		var n: int = edge_of.pop_back()
		@warning_ignore("integer_division")
		var i := n / ny
		var j := n % ny
		for o: Array in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var a: int = i + o[0]
			var b: int = j + o[1]
			var k := a * ny + b
			if a < 0 or b < 0 or a >= nx or b >= ny or held.has(k) or high[k] == -INF:
				continue
			var down := absf(high[n] - high[k])
			var along := pts[n].distance_to(pts[k])
			if down <= 0.02 or (sloped[n] and sloped[k] and down <= STEEP * along + 0.02) or (down <= STAIR and not things[n] and not things[k]):
				held[k] = true
				edge_of.append(k)
	for k: int in held:
		holds.append(pts[k])
	var out := {"ok": true, "way": Vector2.ZERO, "holds": holds, "mid": mid}
	if holds.is_empty():   # (nothing to be felt: if it was sliding off, on it goes; else let it be)
		out["ok"] = sure and not off
		out["way"] = _way
		return out
	if holds.size() == 1 and held.is_empty() and (holds[0] - mid).length() <= OUT:
		out["ok"] = false   # (square on top of a ball)
		return out
	var round_it := Geometry2D.convex_hull(PackedVector2Array(holds)) if holds.size() > 2 else PackedVector2Array(holds)
	if round_it.size() > 3 and Geometry2D.is_point_in_polygon(mid, round_it):
		return out
	var near := holds[0]
	for i in range(1, round_it.size()):
		var on := Geometry2D.get_closest_point_to_segment(mid, round_it[i - 1], round_it[i])
		if on.distance_to(mid) < near.distance_to(mid):
			near = on
	if near.distance_to(mid) > OUT:   # (its middle is over nothing: straight away from the nearest that holds it)
		out["ok"] = false
		out["way"] = (mid - near).normalized()
	return out


func _sup_reach(way: Vector2) -> float:
	var r := -INF
	for h: Vector2 in _sup["holds"]:
		r = maxf(r, (h - (_sup["mid"] as Vector2)).dot(way))
	return r if r > -INF else INF


# What a body looks like: a real prop, or somebody disguised as one, alike ("": neither).
static func _looks_like(on: Object) -> String:
	if on.has_meta("prop_type"):
		return str(on.get_meta("prop_type"))
	for f in ["form", "prop_type", "possessed_type"]:
		if on.get(f) is String:
			return on.get(f)
	return ""


# The top of something round (a pumpkin, a ball), null for anything else.
static func _ball_top(on: Object):
	if on == null or not on is Node3D:
		return null
	var t := _looks_like(on)
	if t == "" or not is_round(t):
		return null
	return (on as Node3D).global_transform * Vector3(0.0, PropLib.height(t) * 0.5, 0.0)
