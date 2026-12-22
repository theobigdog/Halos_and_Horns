# What shades people from a "Drinks daylight" darkhouse's beam (darkhouse_gloom.gd draws it): a small map of the first
# WALL out from the heart in every direction the beam ever points. It is made with the very rays darkhouse.gd hits()
# asks with (_blocker: walls, ground and trees stop the beam; props, people and disguises never do), so a room the beam
# can't blind you in doesn't go dark either, and a dark spot is never a safe one.
# Each cell keeps the flat plane its ray hit, as a vector n with n.x = 1 on that plane (x in the tower's own metres, from
# the heart; zero = nothing in the way): a slope or a roof is then exact between the cells too, and never shades itself.
# The first round of rays is spread over a few seconds (BUDGET a tick); after that the cells the beam is about to reach
# are asked again, a column a tick (about half a millisecond on Ted's PC), for one more turn in a round (whatever was still
# loading), and for as long as it stands in Creative (a wall moved there counts by the next sweep). First guesses all.
extends RefCounted

const AZ := 1024                      # cells round (0.35 degrees: 25 cm at the beam's far end)
const EL := 88                        # ...and down (half a degree)
const EL_TOP := deg_to_rad(-2.0)      # from just under level...
const EL_LOW := deg_to_rad(-46.0)     # ...to nearly the tower's own foot
const BUDGET := 1500                  # microseconds a tick for the first round
const LEAD := 90                      # how many cells ahead of the beam's middle they are asked again
const BATCH := 24                     # cells between looks at whether the picture needs sending to the card again
const THIN := [0.32, 0.08]            # metres behind a wall's face: in the shade from the first, not yet at the second

var tex: ImageTexture
var full := false                     # the first round is done
var keep_asking := false              # (Creative)
var _again := AZ                      # columns still to ask again
var _cells := PackedByteArray()       # RGBA half floats, a row for each step down
var _next := 0
var _since := 0
var _dirty := false


func _init() -> void:
	_cells.resize(AZ * EL * 8)
	tex = ImageTexture.create_from_image(_image())


func _image() -> Image:
	return Image.create_from_data(AZ, EL, false, Image.FORMAT_RGBAH, _cells)


# One physics tick: `beam` is the darkhouse.gd node, `turn` its angle now.
func tick(beam: Node3D, space: PhysicsDirectSpaceState3D, turn: float) -> void:
	if not full:
		var t0 := Time.get_ticks_usec()
		while _next < AZ and Time.get_ticks_usec() - t0 < BUDGET:
			_column(beam, space, _next)
			_next += 1
		if _next >= AZ:
			full = true
			_next = -1
			tex.update(_image())
			_dirty = false
		return
	if _again <= 0 and not keep_asking:
		return
	var ahead := posmod(int(turn / TAU * AZ) + LEAD, AZ)
	if _next < 0 or posmod(ahead - _next, AZ) > 12:   # (just begun, or the clock jumped)
		_next = ahead
	for i in 2:   # (64 columns a second go under the beam: now and then a tick asks two)
		if _next == posmod(ahead + 1, AZ):
			break
		_column(beam, space, _next)
		_next = posmod(_next + 1, AZ)
		_since += 1
		_again -= 1
	if _since >= BATCH or _again <= 0:
		_since = 0
		if _dirty:
			tex.update(_image())
			_dirty = false


# All of it at once (tests and preview tools).
func ask_all(beam: Node3D, space: PhysicsDirectSpaceState3D) -> void:
	for c in AZ:
		_column(beam, space, c)
	full = true
	_next = -1
	tex.update(_image())
	_dirty = false


func _column(beam: Node3D, space: PhysicsDirectSpaceState3D, c: int) -> void:
	var tower: Transform3D = beam.get_parent().global_transform
	var back := tower.basis.inverse()
	var heart := beam.global_position
	var a := (c + 0.5) * TAU / AZ
	var skip: Array[RID] = beam._own_body()
	for r in EL:
		var e := lerpf(EL_TOP, EL_LOW, (r + 0.5) / EL)
		var d := Vector3(cos(a) * cos(e), sin(e), -sin(a) * cos(e))
		var to: Vector3 = heart + tower.basis * (d * (beam.reach + 3.0))
		var hit: Dictionary = beam._blocker(space, heart + (to - heart).normalized() * beam.START, to, skip.duplicate())
		var n := Vector3.ZERO
		if not hit.is_empty():
			var at: Vector3 = back * (hit["position"] - heart)
			var nn := (tower.basis.transposed() * (hit["normal"] as Vector3)).normalized()
			var k := nn.dot(at)
			if absf(k) < 0.05:
				nn = -d   # (seen exactly edge-on: take it as facing the heart)
				k = nn.dot(at)
			n = nn / k
		var o := (r * AZ + c) * 8
		for i in 3:
			var was := _cells.decode_half(o + i * 2)
			if absf(was - n[i]) > 0.002:
				_dirty = true
				_cells.encode_half(o + i * 2, n[i])


# Is a point (the tower's own metres, from the heart) in front of what stands that way? 1 = the beam reaches it. The
# shader's `reached()` again, for the tests: keep them the same.
func reached(v: Vector3) -> float:
	var x := fposmod(atan2(-v.z, v.x) / TAU, 1.0) * AZ - 0.5
	var y := clampf((asin(clampf(v.normalized().y, -1.0, 1.0)) - EL_TOP) / (EL_LOW - EL_TOP), 0.0, 1.0) * EL - 0.5
	var fx := x - floorf(x)
	var fy := y - floorf(y)
	var out := 0.0
	for j in 2:
		for i in 2:
			var o := (clampi(int(floorf(y)) + j, 0, EL - 1) * AZ + posmod(int(floorf(x)) + i, AZ)) * 8
			var n := Vector3(_cells.decode_half(o), _cells.decode_half(o + 2), _cells.decode_half(o + 4))
			var before := (1.0 - n.dot(v)) / maxf(n.length(), 1e-4)
			out += smoothstep(-THIN[0], -THIN[1], before) * (fx if i == 1 else 1.0 - fx) * (fy if j == 1 else 1.0 - fy)
	return out
