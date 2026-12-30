# The Horn Mill (halo_works_pieces.gd "hw_mill"), the demons' answer to the Great Press and as tall: a cast base with a crawl through it; on it
# a turntable with six iron heads, each with a pair of horns out of the Wardrobe; a red tower, and on that a boiler with a furnace grin, two
# gauges for eyes and two horns for chimneys. Out of its chin hangs a bell of steel. Old horns in, new horns out: every stroke brings the next
# head to the front, melts down what it wears, and lifts off another pair, still glowing (horn_mill_horns.gd has the twelve).
#
# The script is also what works it: the node "Works" (halo_works_pieces.gd _mill) carries it. press(), called by the mill's power link
# (power_links.gd) each time its lever is switched either way, is one stroke. Nothing else sets it off, ever, and it takes no notice of anybody.
#
# Every player sees the same pair at the same moment: what is shown follows from `strokes`, `begun` and the host's clock (Rides.host_now) and
# nothing else. A pull while it works does nothing, and whether it still worked is judged by the host's clock too, never by when word of it
# arrives. Somebody who joins is told both numbers (power_links.gd states()), and is in the same place of the same stroke.
#
# Origin: the bottom middle. Front +z.
extends Node3D

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const HP = preload("res://scripts/halo_works_press.gd")
const SH = preload("res://scripts/horn_mill_shaders.gd")
const Horns = preload("res://scripts/horn_mill_horns.gd")
const Rides = preload("res://scripts/rides.gd")

const SIDES := 12                          # its base and the railing: a flat side at +-x and +-z
const FOOT := 2.86                         # from the middle to a side
const SIZE := Vector3(6.0, 9.4, 6.0)
const CRAWL := Vector2(0.55, 0.85)         # demons only: right through the base along x, and out at the front in the middle
const TOP := 0.95                          # the base's
const TABLE := 1.2                         # the turntable's top
const PLATE := 1.62                        # what a head stands on
const STAND := 1.92                        # how far a stand is from the middle
const CROWN := 1.76                        # where a head's horns are measured from
const HEAD := 2.5                          # how big the heads are: times a demon's own
const RAIL := 1.76                         # the railing's top
const RAIL_AT := 2.74                      # from the middle to its sides
const TOWER := 0.72
const BOILER := Vector3(0.0, 5.65, 0.75)
const EGG := Vector3(1.55, 1.22, 1.5)
const BELL_AT := Vector3(0.0, 3.27, STAND) # the bell's origin at rest: the middle of its rim
const BELL := 0.6
const STROKE := 1.12                       # m it comes down
const VOICE_AT := Vector3(0.0, 3.4, 0.9)

const RED := Color(0.46, 0.085, 0.07, 1.0)
const DEEP := Color(0.33, 0.06, 0.055, 1.0)
const BLACK := Color(0.14, 0.12, 0.125, 1.0)
const COAL := Color(0.095, 0.085, 0.09, 1.0)
const IRON := Color(0.2, 0.2, 0.215, 0.25)
const HEADS := Color(0.17, 0.16, 0.17, 0.35)
const BRASS := Color(0.9, 0.56, 0.24, 0.6)
const STEEL := Color(0.78, 0.79, 0.81, 0.6)
const BONE := Color(0.87, 0.79, 0.63, 1.0)
const INK := Color(0.14, 0.08, 0.07, 1.0)
const LETTER := Color(0.98, 0.72, 0.36, 1.0)

# A stroke, in seconds. (assets/sfx/horn_mill.ogg is made to these: tools/sound_lab/horn_mill.py)
const TURNS := [0.1, 1.5]                  # the table goes round by one stand, tooth by tooth, and locks
const FALL := [1.55, 2.35]                 # the bell comes down, and strikes at the second
const SWAP := 2.6                          # the new pair is there, unseen
const RISE := [3.05, 4.65]
const LONG := 6.0
const TEETH := 54                          # round the table: nine to a stand
const STANDS := 6

var strokes := 0                           # how many pulls it has taken since the round began
var begun := -1000.0                       # the host's clock at the last one
var since := LONG                          # seconds into the stroke
var _turning: ShaderMaterial               # this mill's own copies: another one stands still meanwhile
var _steam: ShaderMaterial
var _cloud: MeshInstance3D
var _voice: AudioStreamPlayer3D
var _holders: Array[Node3D] = []           # seven: six stands and, out of sight, a scrap of the pair that comes next, or its materials would first be seen as the bell lifts
var _glowing: Node3D


func _ready() -> void:
	add_to_group("horn_mill")
	set_process(since < LONG)


# ---------------------------------------------------------------- working it

# Its link was switched, either way. moment: the host's clock then (under 0: this is the host, or practice).
func press(moment := -1.0) -> void:
	var at := moment if moment >= 0.0 else Rides.host_now()
	if strokes > 0 and at < begun + LONG:
		return
	strokes += 1
	begun = at
	_begin()


# For somebody who joins: [strokes, begun]; and putting it there, in the middle of a stroke if there is one.
func mark() -> Array:
	return [strokes, begun]


func set_mark(m: Array) -> void:
	if m.size() != 2 or not m.all(func(v: Variant) -> bool: return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(v)):
		return
	strokes = clampi(int(m[0]), 0, 1000000)
	begun = float(m[1])
	_begin()


# A round starts: everything as it was made.
func reset() -> void:
	strokes = 0
	begun = -1000.0
	since = LONG
	set_process(false)
	if _voice != null:
		_voice.stop()
	_show(LONG)


func working() -> bool:
	return since < LONG


func _begin() -> void:
	since = clampf(Rides.host_now() - begun, 0.0, LONG) if strokes > 0 else LONG
	_own()
	_show(since)
	set_process(since < LONG)
	if since >= LONG or DisplayServer.get_name() == "headless":
		return
	if _voice == null:
		if not ResourceLoader.exists("res://assets/sfx/horn_mill.ogg"):
			return
		var sfx: GDScript = load("res://scripts/sfx.gd")
		_voice = AudioStreamPlayer3D.new()
		sfx.put(_voice, sfx.file("horn_mill"))
		_voice.unit_size = 9.0
		_voice.max_distance = 90.0
		_voice.volume_db = -9.0              # (as the Great Press)
		add_child(_voice)
	_voice.play(since if since > 0.05 else 0.0)


# The first time: copies of the materials that change during a stroke.
func _own() -> void:
	if _turning != null or get_parent() == null:
		return
	_turning = SH.material("hm_turn").duplicate()
	for path in [^"HmTurn", ^"Ram/HmTurn"]:
		var mi := get_parent().get_node_or_null(path) as MeshInstance3D
		if mi != null:
			mi.material_override = _turning
	_cloud = get_parent().get_node_or_null(^"HmSteam") as MeshInstance3D
	if _cloud != null:
		_steam = SH.material("hm_steam").duplicate()
		_cloud.material_override = _steam


func _process(_delta: float) -> void:
	since = clampf(Rides.host_now() - begun, 0.0, LONG)
	if since >= LONG:
		set_process(false)
	_show(since)


# Everything as it is t seconds into the last stroke (LONG: at rest).
func _show(t: float) -> void:
	var mill := get_parent()
	if mill == null:
		return
	var table := mill.get_node_or_null(^"Table") as Node3D
	if table != null:
		table.rotation.y = table_angle(strokes, t)
	var ram := mill.get_node_or_null(^"Ram") as Node3D
	if ram != null:
		ram.position = BELL_AT - Vector3(0.0, STROKE * down(t), 0.0)
	_dress(table, strokes, t >= SWAP)
	var hot := heat(t)
	_glow(_holder(strokes) if hot > 0.0 and _turning != null else null, hot)
	if _turning != null:
		_turning.set_shader_parameter("press", pressure(t))
		_turning.set_shader_parameter("heat", pressure(t))
		_turning.set_shader_parameter("brow", smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(float(RISE[1]) - 0.4, float(RISE[1]) + 0.5, t)))
		_turning.set_shader_parameter("lamp", (0.55 + 0.45 * cos(t * TAU * 1.6)) * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(float(RISE[1]), RISE[1] + 0.4, t)))
	if _cloud != null:
		_cloud.visible = t > FALL[1] and t < LONG
		if _steam != null:
			_steam.set_shader_parameter("since", t - FALL[1])


# How far round the table is: a sixth of a turn for each stroke; the last one in nine small jerks, one for each tooth, and a knock as it locks.
static func table_angle(n: int, t: float) -> float:
	if n <= 0:
		return 0.0
	var u := clampf((t - TURNS[0]) / (TURNS[1] - TURNS[0]), 0.0, 1.0)
	var even := smoothstep(0.0, 1.0, u) * 9.0
	var tooth := floorf(even) + smoothstep(0.1, 0.75, even - floorf(even))
	var go := lerpf(even, tooth, 0.75) / 9.0
	if t > TURNS[1]:
		var on := t - float(TURNS[1])
		go = 1.0 + 0.012 * exp(-on * 16.0) * sin(on * 52.0)
	return -TAU / STANDS * (n - 1 + go)


# How far down the bell is, 0 to 1: gathering speed, then a shiver, a rest, and up without haste.
static func down(t: float) -> float:
	if t <= FALL[0] or t >= RISE[1]:
		return 0.0
	if t < FALL[1]:
		var u: float = (t - FALL[0]) / (FALL[1] - FALL[0])
		return 0.3 * u * u + 0.7 * pow(u, 4.5)
	var on: float = t - FALL[1]
	if t < RISE[0]:
		return 1.0 - 0.016 * exp(-on * 13.0) * absf(sin(on * 46.0))
	return 1.0 - smoothstep(float(RISE[0]), float(RISE[1]), t)


# What the gauges say and how the fire burns, 0 to 1: it builds, jumps with the strike, holds while the bell is down, and dies away.
static func pressure(t: float) -> float:
	if t < FALL[1]:
		return 0.62 * smoothstep(0.0, float(FALL[1]), t)
	var on: float = t - FALL[1]
	return (0.62 + 0.38 * (1.0 - exp(-on * 9.0)) + 0.07 * sin(on * 21.0) * exp(-on * 2.5)) * (1.0 - smoothstep(float(RISE[0]), LONG, t))


# How hot the new pair is: white under the bell, its own colors again by the end.
static func heat(t: float) -> float:
	if t < SWAP or t >= LONG:
		return 0.0
	return 1.0 - smoothstep(float(RISE[0]) + 0.35, LONG, t)


# Which pair of horns stand i carries after n strokes (its number in the endless row; Horns.KINDS over and over). The one coming to the front
# keeps its old pair until the bell is over it.
static func pair_on(i: int, n: int, swapped: bool) -> int:
	var k := n - posmod(n - i, STANDS)
	return k - STANDS if k == n and n > 0 and not swapped else k


# ---------------------------------------------------------------- its horns

func _holder(k: int) -> Node3D:
	for h in _holders:
		if h.get_meta(&"pair") == posmod(k, Horns.KINDS.size()):
			return h
	return null


# Puts every pair where it belongs. (Nothing is taken off a stand that stays as it is: only what changes is touched.)
func _dress(table: Node3D, n: int, swapped: bool) -> void:
	if table == null:
		return
	if _holders.is_empty():
		for i in STANDS + 1:
			var h := Node3D.new()
			h.name = "Horns%d" % i
			h.set_meta(&"pair", -1)
			table.add_child(h)
			_holders.append(h)
		for kind: String in Horns.KINDS:      # (all twelve now, so that nobody's pull of the lever has to wait for a pair)
			Horns.parts(kind)
	var want := {}   # pair -> its stand, or -1: ready, unseen
	for i in STANDS:
		want[posmod(pair_on(i, n, swapped), Horns.KINDS.size())] = i
	want[posmod(n + 1 if swapped or n == 0 else n, Horns.KINDS.size())] = -1
	var free := _holders.filter(func(h: Node3D) -> bool: return not want.has(h.get_meta(&"pair")))
	for k: int in want:
		var h := _holder(k)
		if h == null:
			h = free.pop_back()
			_fill(h, k, want[k] < 0)
		var i: int = want[k]
		if h.get_meta(&"stand", -2) == i:
			continue
		if i >= 0 and h.get_meta(&"scrap", false):
			_fill(h, k)
		h.set_meta(&"stand", i)
		h.visible = i >= 0
		if i >= 0:
			var b := Basis(Vector3.UP, TAU * i / STANDS)
			h.transform = Transform3D(b.scaled(Vector3.ONE * HEAD), b * Vector3(0.0, CROWN, STAND))


func _fill(h: Node3D, k: int, scrap := false) -> void:
	for c in h.get_children():
		h.remove_child(c)
		if c.is_inside_tree():
			c.queue_free()
		else:
			c.free()
	h.set_meta(&"pair", k)
	h.set_meta(&"scrap", scrap)
	h.set_meta(&"stand", -2)
	for e: Array in Horns.parts(Horns.KINDS[k]):
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		mi.mesh = e[6] if scrap else e[1]
		mi.material_override = e[2]
		mi.transform = e[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[0].begins_with("Horn") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = e[5]
		mi.set_meta("no_collide", true)
		mi.set_meta("no_grime", true)
		mi.set_meta(&"film", e[7])
		if scrap:
			mi.material_overlay = e[7]      # (cold, so there is nothing to see: its shader has to be ready too)
		h.add_child(mi)


# Only this pair is hot, and this much. (A film of its own for each of its horns: another mill's may be hot at another time.)
func _glow(h: Node3D, hot := 0.0) -> void:
	if h != _glowing:
		if _glowing != null:
			for mi: MeshInstance3D in _glowing.get_children():
				mi.material_overlay = null
		_glowing = h
	if h != null:
		for mi: MeshInstance3D in h.get_children():
			if mi.get_meta(&"film", null) != null:
				if mi.material_overlay == null:
					mi.material_overlay = mi.get_meta(&"film").duplicate()
				(mi.material_overlay as ShaderMaterial).set_shader_parameter("hm_hot", hot)


# ---------------------------------------------------------------- its surfaces

static func owns(b: String) -> bool:
	return SH.owns(b)


static func material(b: String) -> Material:
	return SH.material(b)


static func materials() -> Array:
	return SH.materials()


static func dress(mi: MeshInstance3D, b: String) -> void:
	if b == "hm_steam":   # (only drawn during a stroke; its puffs go far from where the mesh has them)
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-4.2, 1.0, -2.4), Vector3(8.4, 12.5, 6.8))


# What moves in "hm_turn", in the order of its numbers (horn_mill_shaders.gd EYE_L...BROW_R).
static func pivots() -> Array:
	var out := []
	for sx: float in [-1.0, 1.0]:
		out.append([_eye(sx).origin, _eye(sx).basis.z, -NEEDLE[1]])
	out.append([_gauge().origin, _gauge().basis.z, -NEEDLE[1]])
	for sx: float in [-1.0, 1.0]:
		out.append([_eye(sx) * Vector3(sx * 0.44, 0.38, 0.05), _eye(sx).basis.z, sx * 0.24])
	return out


# ---------------------------------------------------------------- what it is made of

static func _by(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


static func _al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# Something turned, its own y along dir.
static func _lathe(st: SurfaceTool, at: Vector3, prof: Array, n: int, dir := Vector3.UP, seed := 0.3) -> void:
	FK.into(st, Transform3D(F._aim(dir), at), func(t: SurfaceTool) -> void: FK.turn(t, prof, n, seed, Callable(), Callable(), 0.0, 1.0))


# Side s of the base or the railing: x to the right of whoever faces it, z out, `dist` from the middle.
static func _side(s: int, dist: float) -> Transform3D:
	var a := TAU * s / SIDES
	return HP._on(Vector3(sin(a), 0.0, cos(a)), dist)


static func _corner(s: int, dist: float) -> Vector3:
	var a := TAU * (s + 0.5) / SIDES
	return Vector3(sin(a), 0.0, cos(a)) * dist / cos(PI / SIDES)


# A moulding round all twelve sides: prof [[from the middle to a side, height, alpha?, new group?], ...], up the outside.
static func _twelve(st: SurfaceTool, prof: Array, col: Color, seed := 0.3) -> void:
	var tan_ := tan(PI / SIDES)
	for s in SIDES:
		var xf := _side(s, 0.0)
		var along := 0.0
		FK.grp(st, fposmod(seed + 0.071 * s, 0.99))
		for i in prof.size() - 1:
			if i > 0 and prof[i].size() > 3 and prof[i][3]:
				FK.grp(st, fposmod(seed + 0.071 * s, 0.99))
			var d := Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
			var next := along + d.length()
			var q := []
			for e: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
				var p: Array = prof[e[0]]
				var x: float = float(p[0]) * tan_ * float(e[1])
				q.append([xf * Vector3(x, p[1], p[0]), _al(col, p[2] if p.size() > 2 and p[2] != null else col.a), Vector2(x, along if e[0] == i else next)])
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * Vector3(0.0, -d.x, d.y))
			along = next


# A pair of small horns on a face, cast in one with a boss: the mill's mark. c: the middle of its foot; h: how tall; free: it stands on something
# and is seen from behind too, so its boss lies flat under it.
static func _mark(st: SurfaceTool, xf: Transform3D, h: float, col: Color, steps := 4, n := 5, free := false) -> void:
	for sx: float in [-1.0, 1.0]:
		var pts := []
		var rad := []
		for i in steps + 1:
			var t := float(i) / steps
			pts.append(xf * Vector3(sx * h * (0.14 + 0.5 * sin(t * 2.35)), h * (0.1 + 0.9 * pow(t, 1.35)) - h * 0.1 * sin(t * PI), h * 0.05))
			rad.append(maxf(h * 0.125 * pow(1.0 - t, 0.72), h * 0.012))
		FK.sweep(st, pts, rad, col, n, 0.3, xf.basis.z)
	HP._dome(st, xf.origin if free else xf * Vector3(0, h * 0.13, 0), xf.basis.y if free else xf.basis.z, h * 0.17, col, 8, 0.7)


# The end of a bar (HP._bar from a to b) that is let into nothing.
static func _plug(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n: int) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var pt := func(j: int) -> Array:
		var way := Vector2.from_angle(TAU * j / n)
		return [b + (u * way.x + v * way.y) * r, col, way * r]
	FK.grp(st, 0.2)
	for j in range(1, n - 1):
		FK.tri(st, pt.call(0), pt.call(j), pt.call(j + 1), d)


# On the boiler's skin: a, how far round from the front (radians), y above its middle, `off` clear of it.
static func _skin(a: float, y: float, off := 0.0) -> Vector3:
	var s := sqrt(maxf(1.0 - pow(y / EGG.y, 2.0), 0.0))
	return _at_skin(Vector3(sin(a) * s, y / EGG.y, cos(a) * s), off)


static func _at_skin(d: Vector3, off := 0.0) -> Vector3:
	return BOILER + d * EGG * (1.0 + _lump(d)) + (d / EGG).normalized() * off


static func _lump(d: Vector3) -> float:
	return -0.1 * maxf(-d.y, 0.0) * absf(d.x)


static func _eye(sx: float) -> Transform3D:
	var z := Vector3(sx * 0.36, 0.1, 1.0).normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), BOILER + Vector3(sx * 0.6, 0.3, 1.4))


static func _gauge() -> Transform3D:
	return HP._on(Vector3.FORWARD, 0.0, Vector3(0.0, 3.0, -TOWER - 0.09))


const NEEDLE := [-2.1, 3.9]                # radians from upright, clockwise, with nothing on it, and how far it can go


# ---------------------------------------------------------------- the machine

static func build(k: Dictionary) -> void:
	for part: Callable in parts():
		part.call(k)


static func parts() -> Array:
	return [_base, _crawl, _rails, _tower, _boiler, _eyes, _grin, _chimneys, _name, _back, _puffs]


# The cast base: black, a red panel with the mill's mark in each side, iron-framed mouths to the crawl at both ends and in front.
static func _base(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var c := CRAWL.x * 0.5
	var half := FOOT * tan(PI / SIDES)
	for s in SIDES:
		var xf := _side(s, FOOT)
		var mouth := s in [0, 3, 9]
		HP._rect(p, xf, Rect2(-half, 0.0, half * 2.0, 0.87), 0.0, BLACK, Rect2(-c, -0.1, c * 2.0, CRAWL.y + 0.1) if mouth else Rect2())
		for e: Array in ([[-half, -c - 0.09], [c + 0.09, half]] if mouth else [[-half, half]]):
			HP._bx(p, xf, Vector3(e[0], 0.0, -0.012), Vector3(e[1], 0.13, 0.034), COAL, 0.014)
		if mouth:
			for sg: float in [-1.0, 1.0]:
				HP._bx(m, xf, Vector3(sg * c, 0.0, -0.02), Vector3(sg * (c + 0.085), CRAWL.y, 0.04), IRON, 0.01, 0.0, 1)
				HP._rivets(m, xf * Vector3(sg * (c + 0.042), 0.2, 0.04), xf * Vector3(sg * (c + 0.042), 0.76, 0.04), xf.basis.z, 0.19, 0.014, STEEL)
				HP._panel(k, xf, Vector2(sg * 0.545, 0.5), Vector2(0.27, 0.56), DEEP, 0.03, BRASS)
			HP._bx(m, xf, Vector3(-c - 0.085, CRAWL.y, -0.02), Vector3(c + 0.085, CRAWL.y + 0.095, 0.04), IRON, 0.01, 0.0)
			HP._word(k, "MIND YOUR HORNS", xf, Vector3(0, CRAWL.y + 0.05, 0.042), 0.042, LETTER, 0.56)
		else:
			HP._panel(k, xf, Vector2(0, 0.5), Vector2(1.2, 0.56), DEEP, 0.034, BRASS)
			_mark(m, xf * Transform3D(Basis(), Vector3(0, 0.36, 0.004)), 0.27, BRASS, 4, 4)
			for sg: float in [-1.0, 1.0]:
				for y: float in [0.33, 0.67]:
					HP._dome(m, xf * Vector3(sg * 0.5, y, 0.005), xf.basis.z, 0.02, BRASS, 6)
		# a round iron pillar at each corner
		var at := _corner(s, FOOT - 0.012)
		HP._bar(m, at + Vector3(0, 0.0, 0), at + Vector3(0, 0.88, 0), 0.05, IRON, 8)
		for y: float in [0.13, 0.8]:
			_lathe(m, at + Vector3(0, y, 0), [[0.043, 0.0, BRASS], [0.07, 0.026], [0.043, 0.052]], 8)
	_twelve(m, [[FOOT - 0.01, 0.868, 0.5], [FOOT + 0.03, 0.88, 0.85], [FOOT + 0.03, 0.898, 0.85], [FOOT - 0.01, 0.91, 0.5]], BRASS)
	_twelve(p, [[FOOT - 0.012, 0.905, 0.5], [FOOT - 0.012, 0.92, 0.4], [FOOT - 0.045, TOP, 0.3, true], [FOOT - 0.1, TOP, 1.0, true], [2.28, TOP, 1.0]], BLACK)


# Inside the base: walls and a roof of painted plate, a rib here and there, three lamps (which hp_paint lights it by).
static func _crawl(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var c := CRAWL.x * 0.5
	var h := CRAWL.y
	var end := FOOT - 0.02
	var col := Color(0.5, 0.3, 0.27, 1.0)
	HP._rect(p, HP._on(Vector3.BACK, -c), Rect2(-end, 0, end * 2.0, h), 0.0, col, Rect2(), 2.1)
	for sg: float in [-1.0, 1.0]:
		HP._rect(p, HP._on(Vector3.FORWARD, -c), HP._span(sg * c, sg * end, 0, h), 0.0, col, Rect2(), 2.2)
		HP._rect(p, HP._on(Vector3(-sg, 0, 0), -c), HP._span(sg * c, sg * end, 0, h), 0.0, col, Rect2(), 2.3)
	HP._rect(p, HP._flat_down(h), Rect2(-end, -c, end * 2.0, c * 2.0), 0.0, col, Rect2(), 2.4)
	HP._rect(p, HP._flat_down(h), Rect2(-c, c, c * 2.0, end - c), 0.0, col, Rect2(), 2.4)
	var rib := _by(col, 0.7)
	for x: float in [-2.2, -0.75, 0.75, 2.2]:
		for sg: float in [-1.0, 1.0]:
			HP._bl(p, Transform3D(), Vector3(x - 0.035, 0.0, sg * (c + 0.01)), Vector3(x + 0.035, h, sg * (c - 0.01)), rib, "yYz" if sg > 0.0 else "yYZ", 2.5)
		HP._bl(p, Transform3D(), Vector3(x - 0.034, h - 0.01, -c + 0.01), Vector3(x + 0.034, h + 0.01, c - 0.01), rib, "yzZ", 2.6)
	for x: float in [-1.25, 0.0, 1.25]:
		HP._dome(FK.s(k, "hp_dial"), Vector3(x, h, 0), Vector3.DOWN, 0.05, Color(1.0, 0.68, 0.36, 0.0), 12, 0.26)
		_lathe(FK.s(k, "hp_metal"), Vector3(x, h, 0), [[0.07, 0.0, BRASS], [0.066, 0.013], [0.047, 0.008]], 14, Vector3.DOWN)


# The railing: nobody gets among the turning heads or under the bell. Iron bars, brass to lean on, small horns on every post.
static func _rails(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var half := RAIL_AT * tan(PI / SIDES)
	for s in SIDES:
		var xf := _side(s, RAIL_AT)
		HP._bar(m, xf * Vector3(-half, RAIL, 0), xf * Vector3(half, RAIL, 0), 0.028, BRASS, 8)
		HP._bar(m, xf * Vector3(-half, TOP + 0.12, 0), xf * Vector3(half, TOP + 0.12, 0), 0.016, IRON, 5)
		for i in 8:
			var x := -half + half * 2.0 * (i + 1) / 9.0
			HP._bar(m, xf * Vector3(x, TOP - 0.01, 0), xf * Vector3(x, RAIL - 0.02, 0), 0.0125, IRON, 4)
		var at := _corner(s, RAIL_AT)
		var post := Transform3D(Basis(Vector3.UP, TAU * (s + 0.5) / SIDES), at)
		HP._bl(p, post, Vector3(-0.032, TOP - 0.01, -0.032), Vector3(0.032, RAIL + 0.075, 0.032), COAL, "yY")
		HP._bl(m, post, Vector3(-0.047, TOP - 0.01, -0.047), Vector3(0.047, TOP + 0.045, 0.047), BRASS, "Y")
		HP._bl(m, post, Vector3(-0.043, RAIL + 0.07, -0.043), Vector3(0.043, RAIL + 0.1, 0.043), BRASS, "")
		_mark(m, post * Transform3D(Basis(), Vector3(0, RAIL + 0.095, 0)), 0.15, BRASS, 3, 4, true)
	# what it says to whoever comes near
	for e: Array in [[0, "OLD HORNS IN, NEW HORNS OUT", 1.24], [8, "KEEP TAILS CLEAR", 0.9], [3, "KEEP TAILS CLEAR", 0.9]]:
		var xf := _side(e[0], RAIL_AT)
		var w: float = e[2] * 0.5
		HP._bx(p, xf, Vector3(-w, 1.33, 0.012), Vector3(w, 1.53, 0.034), COAL, 0.006)
		F.mitred(m, w * 2.0, 0.2, [[0.0, 0.0, 0.5], [0.006, 0.012, 0.7], [0.018, 0.0, 0.5]], BRASS, xf * Transform3D(Basis(), Vector3(0, 1.43, 0.034)))
		HP._word(k, e[1], xf, Vector3(0, 1.43, 0.0345), 0.078, LETTER, w * 2.0 - 0.12)


# The red tower: a skirt over the hole in the table, riveted straps, a black head that carries the boiler.
static func _tower(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var neck := BOILER.y - 1.24
	_lathe(p, Vector3.ZERO, [[0.84, TABLE + 0.012, BLACK], [0.98, TABLE + 0.012], [0.98, TABLE + 0.06, null, true], [0.95, TABLE + 0.09, null, true], [0.83, TABLE + 0.2], [0.76, TABLE + 0.34], [TOWER, TABLE + 0.5, RED, true],
			[TOWER, neck - 0.32], [0.76, neck - 0.22, BLACK, true], [0.88, neck - 0.08], [1.05, neck + 0.02], [1.09, neck + 0.04, null, true], [1.09, neck + 0.17, null, true], [1.05, neck + 0.2, null, true], [0.0, neck + 0.2]], 36)
	_lathe(m, Vector3.ZERO, [[0.978, TABLE + 0.012, BRASS], [1.004, TABLE + 0.034], [0.978, TABLE + 0.062]], 36)
	_lathe(m, Vector3.ZERO, [[1.085, neck + 0.072, BRASS], [1.118, neck + 0.105], [1.085, neck + 0.138]], 36)
	for y: float in [TABLE + 0.52, 2.55, 3.35, neck - 0.36]:
		_lathe(m, Vector3(0, y, 0), [[TOWER - 0.005, -0.05, BRASS], [TOWER + 0.032, -0.042], [TOWER + 0.032, 0.042, null, true], [TOWER - 0.005, 0.05, null, true]], 36)
		for i in 14:
			var a := TAU * (i + 0.5) / 14.0
			var out := Vector3(cos(a), 0, sin(a))
			HP._dome(m, out * (TOWER + 0.031) + Vector3(0, y, 0), out, 0.021, STEEL, 6)
	# how the day goes, on both sides
	for sx: float in [-1.0, 1.0]:
		var xf := HP._on(Vector3(sx, 0, 0), TOWER + 0.03)
		HP._bx(p, xf, Vector3(-0.31, 2.72, -0.1), Vector3(0.31, 3.2, 0.03), COAL, 0.01)
		F.mitred(m, 0.62, 0.48, [[0.0, 0.0, 0.5], [0.009, 0.015, 0.7], [0.026, 0.0, 0.5]], BRASS, xf * Transform3D(Basis(), Vector3(0, 2.96, 0.03)))
		for e: Array in [["PAIRS TODAY", "2048", 3.13], ["MATCHING", "2031", 2.93]]:
			HP._word(k, e[0], xf, Vector3(0, e[2], 0.0305), 0.042, LETTER, 0.5)
			for j in 4:   # (its figures on drums, in a window each)
				var x := -0.135 + 0.09 * j
				HP._bl(p, xf, Vector3(x - 0.038, e[2] - 0.126, 0.02), Vector3(x + 0.038, e[2] - 0.034, 0.037), Color(0.82, 0.76, 0.64, 1.0), "Z")
				HP._word(k, (e[1] as String)[j], xf, Vector3(x, e[2] - 0.08, 0.0375), 0.06, INK)


# The boiler: an egg on its side, two riveted hoops round it, a seam, and a cradle under it.
static func _boiler(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	FK.into(p, Transform3D(Basis(), BOILER), func(t: SurfaceTool) -> void: FK.egg(t, EGG, RED, 18, 36, 0.3, _lump))
	for z: float in [0.3, -0.62]:
		var r := sqrt(1.0 - z * z)
		var pts := []
		for i in 37:
			var a := TAU * i / 36.0 - PI * 0.5
			pts.append(_at_skin(Vector3(cos(a) * r, sin(a) * r, z), 0.006))
		HP._strap(m, pts, Vector3(0, 0, 1), 0.12, 0.034, BRASS, false)
		for i in 22:
			var a := TAU * (i + 0.5) / 22.0
			var d := Vector3(cos(a) * r, sin(a) * r, z)
			HP._dome(m, _at_skin(d, 0.022), (d / EGG).normalized(), 0.025, STEEL, 6)
	# the cradle: two black irons from the tower's head up its flanks, bolted to it
	for sx: float in [-1.0, 1.0]:
		var pts := []
		for i in 9:
			var a := lerpf(-1.45, -0.3, i / 8.0)
			pts.append(_at_skin(Vector3(cos(a) * sx, sin(a), -0.2).normalized(), 0.018))
		HP._strap(p, pts, Vector3(0, 0, sx), 0.3, 0.075, BLACK, false)     # (its side turned round with it, or the left one's outer face is the one left out)
		for i: int in [4, 6, 8]:
			for z: float in [-0.095, 0.095]:
				var at: Vector3 = (pts[i] as Vector3).lerp(pts[i - 1], 0.35)
				var out := (at - BOILER) / EGG / EGG
				HP._dome(m, at + out.normalized() * 0.036 + Vector3(0, 0, z), out.normalized(), 0.032, BRASS, 7)
	# the socket under its chin: black, a brass ring round its mouth, and the bell's neck comes out of it
	var chin := Vector3(0, BELL_AT.y + 1.43, STAND)
	_lathe(p, chin, [[0.165, 0.05, COAL], [0.36, -0.01], [0.42, -0.01, BLACK, true], [0.42, 0.2], [0.36, 0.29], [0.2, 0.32], [0.0, 0.32]], 24)
	HP._ring(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), chin + Vector3(0, 0.02, 0)), 0.435, Vector2(0.05, 0.045), BRASS, 24, 6)
	# on top of it, a safety valve
	var top := _at_skin(Vector3(0, 1, -0.16).normalized(), -0.02)
	_lathe(m, top, [[0.17, 0.0, IRON], [0.17, 0.05], [0.12, 0.07, BRASS, true], [0.1, 0.2], [0.145, 0.24], [0.06, 0.3], [0.05, 0.37], [0.09, 0.42], [0.0, 0.48]], 14)


# Its eyes: a gauge each, lit from behind; the needles go up with the pressure, and heavy brows come down.
static func _eyes(k: Dictionary) -> void:
	var m := FK.s(k, "hp_metal")
	for j in 2:
		var sx := -1.0 + 2.0 * j
		var xf := _eye(sx)
		var z := xf.basis.z
		_lathe(m, xf.origin, [[0.45, -0.6, IRON], [0.45, 0.02], [0.45, 0.075, BRASS, true], [0.42, 0.125], [0.365, 0.125], [0.33, 0.05]], 28, z)
		for i in 9:
			var a := TAU * (i + 0.5) / 9.0
			var out := xf.basis * Vector3(cos(a), sin(a), 0)
			HP._dome(m, xf.origin + out * 0.449 + z * -0.02, out, 0.02, STEEL, 6)
		_dial(k, xf, 0.335, 0.06, SH.EYE_L + j, SH.IRIS)
		_brow(FK.s(k, "hm_turn"), xf, sx, (SH.BROW_L + j) * 10.0 + 0.3)


# A gauge's face: marks, a needle, and in the middle a boss (in the eyes: the pupil).
static func _dial(k: Dictionary, xf: Transform3D, r: float, y: float, needle: int, face := 0) -> void:
	var t := FK.s(k, "hm_turn")
	var ink := FK.s(k, "hp_paint")
	var up := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	if face > 0:
		FK.into(t, up, func(st: SurfaceTool) -> void: FK.disc(st, r, y, Color(1.0, 0.62, 0.18, 0.5), 28, true, face * 10.0 + 0.4))
	else:
		FK.into(FK.s(k, "hp_dial"), up, func(st: SurfaceTool) -> void: FK.disc(st, r, y, Color(0.95, 0.9, 0.78, 1.0), 24))
	for j in 11:
		var a: float = NEEDLE[0] + NEEDLE[1] * j / 10.0
		var to := Vector3(sin(a), cos(a), 0.0)
		var half := Vector3(to.y, -to.x, 0.0) * r * (0.03 if j % 5 == 0 else 0.014)
		var q := []
		for o: Vector3 in [to * r * (0.7 if j % 5 == 0 else 0.78) - half, to * r * (0.7 if j % 5 == 0 else 0.78) + half, to * r * 0.93 + half, to * r * 0.93 - half]:
			q.append([xf * (o + Vector3(0, 0, y + 0.0035)), INK if j < 8 else (Color(0.6, 0.08, 0.05, 1.0)), Vector2(o.x, o.y)])
		FK.grp(ink)
		FK.quad(ink, q[0], q[1], q[2], q[3], xf.basis.z)
	var sd := needle * 10.0 + 0.3
	var d := Vector3(sin(NEEDLE[0]), cos(NEEDLE[0]), 0.0)
	var s := Vector3(d.y, -d.x, 0.0) * r * 0.075
	var col := Color(0.12, 0.1, 0.1, 1.0)
	FK.grp(t, sd)
	for sg: float in [-1.0, 1.0]:   # (a ridge down its middle)
		for end: float in [0.84, -0.3]:
			FK.tri(t, [xf * (d * r * end + Vector3(0, 0, y + 0.012)), col, Vector2.ZERO], [xf * (s * sg + Vector3(0, 0, y + 0.012)), col, Vector2.ZERO], [xf * Vector3(0, 0, y + 0.026), col, Vector2.ZERO], xf.basis.z)
	HP._dome(t, xf * Vector3(0, 0, y + 0.004), xf.basis.z, r * (0.24 if face > 0 else 0.1), Color(0.1, 0.09, 0.095, 0.7), 14, 0.5, sd)


static func _brow(st: SurfaceTool, xf: Transform3D, sx: float, sd: float) -> void:
	FK.sweep(st, [xf * Vector3(sx * 0.56, 0.42, -0.02), xf * Vector3(sx * 0.42, 0.45, 0.09), xf * Vector3(sx * 0.18, 0.4, 0.17), xf * Vector3(sx * -0.12, 0.27, 0.19), xf * Vector3(sx * -0.36, 0.11, 0.15), xf * Vector3(sx * -0.5, 0.0, 0.09)],
			[Vector2(0.035, 0.05), Vector2(0.075, 0.09), Vector2(0.1, 0.115), Vector2(0.105, 0.115), Vector2(0.09, 0.1), Vector2(0.045, 0.06)], IRON, 9, sd, Vector3.UP)


# A furnace for a grin: fire between two brass lips, and teeth of bone that close across it.
static func _grin(k: Dictionary) -> void:
	var fire := FK.s(k, "hm_turn")
	var m := FK.s(k, "hp_metal")
	var p := FK.s(k, "hp_paint")
	var wide := 0.8
	var mid := func(u: float) -> float: return -0.5 + 0.42 * u * u                 # (its middle line, u -1 to 1 across)
	var tall := func(u: float) -> float: return 0.215 * pow(maxf(1.0 - pow(absf(u), 3.2), 0.0), 0.6) + 0.012
	var n := 20
	FK.sheet(fire, 3, n, func(i: int, j: int) -> Array:
		var u := -1.0 + 2.0 * j / n
		var v := i / 3.0
		return [_skin(u * wide, mid.call(u) + tall.call(u) * (v * 2.0 - 1.0), 0.022), Color(1.0, 0.4, 0.1, 0.5), Vector2(u * wide * 1.5, v)], false, SH.FIRE * 10.0 + 0.2)
	for sg: float in [-1.0, 1.0]:
		var pts := []
		var rad := []
		for j in n + 1:
			var u := -1.0 + 2.0 * j / n
			pts.append(_skin(u * wide, mid.call(u) + tall.call(u) * sg, 0.045))
			rad.append(lerpf(0.05, 0.034, u * u))
		FK.sweep(m, pts, rad, BRASS, 6, 0.2, Vector3.UP)
	for j in 19:   # upper ones and lower ones by turns, and the fire in the zigzag between them
		var u := -0.88 + 1.76 * j / 18.0
		var sg := 1.0 if j % 2 == 0 else -1.0
		var h: float = tall.call(u)
		var w := 0.088 * (1.0 - 0.3 * u * u)
		var y: float = mid.call(u)
		var a := u * wide
		var base := _skin(a, y + h * sg * 0.96, 0.045)
		var bend := _skin(a, y + h * sg * 0.1, 0.075)
		var tip := _skin(a, y - h * sg * 0.5, 0.062)
		var side := (_skin(a + 0.05, y, 0.0) - _skin(a - 0.05, y, 0.0)).normalized()
		FK.sweep(p, [base, base.lerp(bend, 0.5), bend, tip], [Vector2(w, 0.045), Vector2(w * 0.86, 0.045), Vector2(w * 0.5, 0.036), Vector2(0.008, 0.007)], [_by(BONE, 0.78), BONE, BONE, _by(BONE, 1.06)], 6, 0.05 * j, side)


# The two horns it smokes through: ringed at the root as a real one, banded with brass, hollow at the tip.
static func _chimneys(k: Dictionary) -> void:
	var m := FK.s(k, "hp_metal")
	for sx: float in [-1.0, 1.0]:
		var pts := []
		var rad := []
		var col := []
		for i in 35:
			var t := i / 27.0 * 0.62 if i <= 27 else lerpf(0.62, 1.0, (i - 27) / 7.0)
			pts.append(_chimney(sx, t))
			var ring := 0.5 + 0.5 * cos(i * TAU / 3.0)      # (a ridge every three steps)
			rad.append(_fat(t) * (1.0 + 0.055 * (ring - 0.5) * (1.0 - smoothstep(0.4, 0.64, t))))
			col.append(_by(Color(0.12, 0.09, 0.085, 0.42).lerp(Color(0.52, 0.37, 0.24, 0.5), smoothstep(0.12, 0.95, t)), 1.0 if t > 0.6 else lerpf(0.72, 1.1, ring)))
		FK.sweep(m, pts, rad, col, 14, 0.3, Vector3.BACK, false)
		for e: Array in [[0.035, 0.05, 0.07, 22], [0.66, 0.026, 0.055, 16]]:
			var way := (_chimney(sx, e[0] + 0.02) - _chimney(sx, e[0] - 0.02)).normalized()
			HP._ring(m, _face(way, _chimney(sx, e[0])), _fat(e[0]) + 0.004, Vector2(e[1], e[2]), BRASS, e[3], 4)
		var tip := _chimney(sx, 1.0)
		var up := (tip - _chimney(sx, 0.97)).normalized()
		_lathe(m, tip, [[_fat(1.0) - 0.004, -0.12, BRASS], [0.22, -0.055], [0.24, 0.015], [0.205, 0.065], [0.155, 0.045], [0.135, -0.1, COAL, true], [0.13, -0.2]], 20, up)
		FK.into(FK.s(k, "hm_turn"), Transform3D(F._aim(up), tip), func(t: SurfaceTool) -> void: FK.disc(t, 0.136, -0.13, Color(1.0, 0.4, 0.1, 0.5), 16, true, SH.THROAT * 10.0 + 0.3))


static func _chimney(sx: float, t: float) -> Vector3:
	return BOILER + Vector3(sx * (0.95 + 1.15 * sin(t * 2.2)), 0.66 + 2.92 * pow(maxf(t, 0.0), 1.25) - 0.25 * sin(t * PI), -0.25)


static func _fat(t: float) -> float:
	return lerpf(0.41, 0.165, pow(maxf(t, 0.0), 0.8))


# A face looking along z, upright as far as it can be.
static func _face(z: Vector3, at: Vector3) -> Transform3D:
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	return Transform3D(Basis(x, z.cross(x), z), at)


# Its name over the brows, on two brackets, a red lamp at either end.
static func _name(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var xf := _name_at()
	HP._bx(p, xf, Vector3(-1.0, -0.2, -0.035), Vector3(1.0, 0.2, 0.035), COAL, 0.012)
	F.mitred(m, 2.0, 0.4, [[0.0, 0.0, 0.5], [0.008, 0.02, 0.8], [0.03, 0.024, 0.9], [0.042, 0.0, 0.5]], BRASS, xf * Transform3D(Basis(), Vector3(0, 0, 0.035)))
	HP._word(k, "THE HORN MILL", xf, Vector3(0, 0, 0.036), 0.215, LETTER, 1.72)
	for sx: float in [-1.0, 1.0]:
		HP._bar(m, xf * Vector3(sx * 0.62, -0.1, -0.03), _at_skin(Vector3(sx * 0.36, 0.78, 0.5).normalized(), -0.03), 0.035, IRON, 8)
		for e: Array in [[1.0, Vector3(sx, 0, 0)]]:
			var at := xf * Vector3(sx * 1.0, 0, 0)
			var out := xf.basis.x * sx
			_lathe(m, at, [[0.0, -0.01, BRASS], [0.105, -0.01, null, true], [0.105, 0.03], [0.08, 0.045]], 16, out)
			FK.into(FK.s(k, "hm_turn"), Transform3D(F._aim(out), at), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.078, 0.04, _al(Color(0.75, 0.13, 0.07), 0.7)], [0.074, 0.09], [0.045, 0.125], [0.0, 0.135]], 14, SH.LAMP * 10.0 + 0.3))


static func _name_at() -> Transform3D:
	return _face(Vector3(0, 0.42, 0.9).normalized(), BOILER + Vector3(0, 1.0, 1.0))


# Behind: a fire door with the glow in its slits, a gauge, pipes up the tower with a valve in them.
static func _back(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var z := BOILER.z - EGG.z
	var xf := HP._on(Vector3.FORWARD, 0.0, Vector3(0, BOILER.y - 0.05, z - 0.02))
	_lathe(m, xf.origin, [[0.6, -0.3, IRON], [0.6, 0.03], [0.56, 0.06, null, true], [0.48, 0.06], [0.46, 0.03]], 30, Vector3.FORWARD)
	_lathe(p, xf.origin, [[0.45, 0.0, BLACK], [0.45, 0.08], [0.42, 0.105, null, true], [0.0, 0.125, null, true]], 30, Vector3.FORWARD)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		HP._dome(m, xf * Vector3(cos(a) * 0.52, sin(a) * 0.52, 0.06), xf.basis.z, 0.024, BRASS, 8)
	for j in 5:
		var x := -0.2 + 0.1 * j
		var h := 0.2 - absf(x) * 0.3
		var fire := FK.s(k, "hm_turn")
		FK.grp(fire, SH.FIRE * 10.0 + 0.5)
		var q := []
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append([xf * Vector3(x + e.x * 0.021, 0.08 + e.y * h, 0.128), Color(1.0, 0.4, 0.1, 0.5), Vector2(x * 2.0 + e.x * 0.02, e.y * 0.35 + 0.35)])
		FK.quad(fire, q[0], q[1], q[2], q[3], xf.basis.z)
	for sg: float in [-1.0, 1.0]:   # hinges, and the bar that keeps it shut
		HP._bx(m, xf, Vector3(-0.66, 0.24 * sg - 0.035, 0.075), Vector3(-0.3, 0.24 * sg + 0.035, 0.135), IRON, 0.008)
		var low := xf * Vector3(-0.62, 0.24 * sg - 0.06, 0.1)
		var high := xf * Vector3(-0.62, 0.24 * sg + 0.06, 0.1)
		HP._bar(m, low, high, 0.035, BRASS, 10)
		_plug(m, low, high, 0.035, BRASS, 10)
		_plug(m, high, low, 0.035, BRASS, 10)
	HP._bar(m, xf * Vector3(0.2, -0.27, 0.15), xf * Vector3(0.62, -0.27, 0.15), 0.024, BRASS, 8)
	_plug(m, xf * Vector3(0.2, -0.27, 0.15), xf * Vector3(0.62, -0.27, 0.15), 0.024, BRASS, 8)
	HP._dome(m, xf * Vector3(0.2, -0.27, 0.15), -xf.basis.x, 0.04, BRASS, 10, 0.9)
	# the gauge, and two pipes from the base to the boiler, one with a wheel to turn
	var g := _gauge()
	_lathe(m, g.origin, [[0.25, -0.12, IRON], [0.25, 0.02], [0.24, 0.05, BRASS, true], [0.21, 0.06], [0.19, 0.03]], 24, Vector3.FORWARD)
	_dial(k, g, 0.195, 0.034, SH.GAUGE)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.4
		var pts := _bent([Vector3(x, 1.76, -0.6), Vector3(x, 1.76, -0.84), Vector3(x, 3.92, -0.84), Vector3(x, 4.3, -1.22), Vector3(x, 5.1, -1.22), Vector3(x, 5.1, -0.4)], 0.2)
		FK.sweep(m, pts, pts.map(func(_p: Vector3) -> float: return 0.055), _al(BRASS, 0.75), 8, 0.3, Vector3.RIGHT, false)
		for y: float in [2.02, 3.62]:
			_lathe(m, Vector3(x, y, -0.84), [[0.05, 0.0, IRON], [0.085, 0.006], [0.085, 0.05], [0.05, 0.056]], 10)
		_lathe(m, Vector3(x, 5.1, -0.55), [[0.1, -0.02, IRON], [0.1, 0.065], [0.05, 0.075]], 10, Vector3.FORWARD)
		if sx < 0.0:
			HP._handwheel(k, HP._on(Vector3.FORWARD, 0.0, Vector3(x, 2.35, -0.895)), 0.13, Color(0.62, 0.1, 0.07, 0.3))


# Where its breath comes from: a ring of steam round the bell's rim, a column of smoke out of each chimney.
# A pipe's way from corner to corner, each corner bent round as a plumber would, `r` from it.
static func _bent(at: Array, r: float) -> Array:
	var out := [at[0]]
	for i in range(1, at.size() - 1):
		var a: Vector3 = at[i]
		var from := a + ((at[i - 1] as Vector3) - a).limit_length(r)
		var to := a + ((at[i + 1] as Vector3) - a).limit_length(r)
		for j in 4:
			out.append(from.lerp(a, j / 3.0).lerp(a.lerp(to, j / 3.0), j / 3.0))
	return out + [at[at.size() - 1]]


static func _puffs(k: Dictionary) -> void:
	var st := FK.s(k, "hm_steam")
	var from := []
	for i in 14:
		var a := TAU * i / 14.0
		var out := Vector3(sin(a), 0, cos(a))
		from.append([Vector3(0, BELL_AT.y - STROKE + 0.05, STAND) + out * (BELL + 0.02), out + Vector3(0, 0.12, 0), 0.34, 2, 0.0])
	for sx: float in [-1.0, 1.0]:
		var tip := _chimney(sx, 1.0)
		from.append([tip, (tip - _chimney(sx, 0.97)).normalized() + Vector3(0, 0.25, 0), 0.8, 14, 1.0])
	for i in from.size():
		var e: Array = from[i]
		var way: Vector3 = (e[1] as Vector3).normalized()
		for j: int in e[3]:
			FK.grp(st, float(e[4]) + fposmod((j + 0.5) / e[3] + 0.0377 * i, 0.999))
			var q := []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append([(e[0] as Vector3) + Vector3(c.x, c.y, 0) * 0.01, Color(way.x * 0.5 + 0.5, way.y * 0.5 + 0.5, way.z * 0.5 + 0.5, e[2]), c])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)


# ---------------------------------------------------------------- what moves

# The turntable, a great gear lying down, with its six heads.
static func table(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	_lathe(p, Vector3.ZERO, [[2.3, TOP + 0.035, DEEP], [2.5, TOP + 0.035], [2.5, TABLE - 0.04, null, true], [2.46, TABLE, RED, true], [0.86, TABLE, null, true]], 72)
	for i in TEETH:
		_tooth(m, Transform3D(Basis(Vector3.UP, TAU * i / TEETH), Vector3.ZERO), 0.2)
	for r: float in [2.4, 1.24]:
		_lathe(m, Vector3.ZERO, [[r + 0.022, TABLE - 0.002, BRASS], [r, TABLE + 0.013], [r - 0.022, TABLE - 0.002]], 60 if r > 2.0 else 40)
	for i in STANDS:
		var a := TAU * i / STANDS
		var b := Basis(Vector3.UP, a)
		var at := b * Vector3(0, 0, STAND)
		# between two stands: a brass seam, bolted down
		var seam := Transform3D(Basis(Vector3.UP, a + PI / STANDS), Vector3.ZERO)
		HP._bl(m, seam, Vector3(-0.03, TABLE - 0.01, 1.26), Vector3(0.03, TABLE + 0.0095, 2.378), BRASS, "YzZ")
		for z: float in [1.42, 1.82, 2.22]:
			HP._dome(m, seam * Vector3(0, TABLE + 0.009, z), Vector3.UP, 0.021, STEEL, 6)
		HP._letters(FK.s(k, "hp_dial"), str(i + 1), Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5), b * Vector3(0.58, TABLE, 2.06)), Vector3.ZERO, 0.2, LETTER)
		_lathe(m, at, [[0.36, TABLE, HEADS], [0.36, TABLE + 0.05], [0.28, TABLE + 0.1], [0.185, TABLE + 0.22], [0.21, PLATE - 0.1], [0.33, PLATE - 0.045], [0.33, PLATE - 0.01, null, true],
				[0.2, PLATE + 0.01, null, true], [0.125, PLATE + 0.07], [0.12, CROWN + 0.16]], 18)
		_lathe(m, at, [[0.322, PLATE - 0.05, BRASS], [0.353, PLATE - 0.028], [0.322, PLATE - 0.006]], 18)
		_lathe(m, at, [[0.352, TABLE + 0.014, BRASS], [0.383, TABLE + 0.03], [0.352, TABLE + 0.046]], 18)
		FK.into(m, Transform3D(b.scaled(Vector3.ONE * HEAD), at + Vector3(0, CROWN + 0.16 * HEAD, 0)), func(t: SurfaceTool) -> void:
			FK.egg(t, Vector3(0.105, 0.135, 0.12), HEADS, 9, 18, 0.3, func(d: Vector3) -> float: return -0.16 * maxf(-d.y, 0.0) * (1.0 - absf(d.z)) + 0.05 * maxf(d.z, 0.0) * maxf(-d.y, 0.0)))


# One tooth of the table: broader at its root, its outer edges broken. (No underside: the base hides it from everywhere.)
static func _tooth(st: SurfaceTool, xf: Transform3D, seed: float) -> void:
	var r0 := 2.485
	var r1 := 2.645
	var y0 := TOP + 0.045
	var y1 := TABLE - 0.045
	var c := 0.02
	var pt := func(x: float, y: float, z: float) -> Array: return [xf * Vector3(x, y, z), BRASS, Vector2(x, y + z)]
	var root := 0.095
	var tip := 0.07
	FK.grp(st, seed)
	FK.quad(st, pt.call(-tip, y0, r1), pt.call(tip, y0, r1), pt.call(tip, y1 - c, r1), pt.call(-tip, y1 - c, r1), xf.basis.z)
	FK.grp(st, seed)
	FK.quad(st, pt.call(-tip, y1 - c, r1), pt.call(tip, y1 - c, r1), pt.call(tip, y1, r1 - c), pt.call(-tip, y1, r1 - c), xf.basis * Vector3(0, 1, 1))
	FK.grp(st, seed)
	FK.quad(st, pt.call(-tip, y1, r1 - c), pt.call(tip, y1, r1 - c), pt.call(root, y1, r0), pt.call(-root, y1, r0), Vector3.UP)
	for sg: float in [-1.0, 1.0]:
		FK.grp(st, seed)
		FK.quad(st, pt.call(sg * root, y0, r0), pt.call(sg * tip, y0, r1), pt.call(sg * tip, y1 - c, r1), pt.call(sg * root, y1, r0), xf.basis * Vector3(sg, 0, 0.15))
		FK.tri(st, pt.call(sg * tip, y1 - c, r1), pt.call(sg * tip, y1, r1 - c), pt.call(sg * root, y1, r0), xf.basis * Vector3(sg, 0, 0.15))


# The bell, about the middle of its rim: open underneath and hollow, as a dryer at the hairdresser's; its neck reaches up into the boiler even at
# the bottom of the stroke.
static func ram(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var inner := _by(_al(STEEL, 0.2), 0.42)
	_lathe(m, Vector3.ZERO, [[0.2, 1.1, inner], [0.44, 0.98], [0.53, 0.8], [0.545, 0.03], [0.565, 0.0, _al(STEEL, 0.6), true], [0.62, 0.0, null, true], [0.635, 0.02, null, true], [0.635, 0.12, null, true], [BELL, 0.145, null, true], [BELL, 0.74, null, true],
			[0.5, 0.98, null, true], [0.34, 1.1, null, true], [0.24, 1.13, null, true], [0.24, 1.2, null, true], [0.17, 1.22, null, true], [0.17, 2.62]], 32)
	FK.into(FK.s(k, "hm_turn"), Transform3D(), func(t: SurfaceTool) -> void: FK.disc(t, 0.21, 1.095, Color(1.0, 0.45, 0.12, 0.5), 16, false, SH.INSIDE * 10.0 + 0.3))
	for e: Array in [[0.2, 0.05], [0.7, 0.045]]:
		_lathe(m, Vector3(0, e[0], 0), [[BELL - 0.006, -0.03, BRASS], [BELL + 0.018, -0.024], [BELL + 0.018, 0.024], [BELL - 0.006, 0.03]], 32)
		for i in 16:
			var a := TAU * (i + 0.5) / 16.0
			var out := Vector3(sin(a), 0, cos(a))
			HP._dome(m, out * (BELL + 0.017) + Vector3(0, e[0], 0), out, 0.016, STEEL, 6)
	_lathe(m, Vector3(0, 1.13, 0), [[0.236, 0.0, BRASS], [0.268, 0.032], [0.236, 0.065]], 24)
	# what it says to whoever is under it
	var xf := Transform3D(Basis(), Vector3(0, 0.45, BELL))
	HP._bx(p, xf, Vector3(-0.27, -0.085, -0.075), Vector3(0.27, 0.085, 0.02), COAL, 0.008)
	F.mitred(m, 0.524, 0.154, [[0.0, 0.0, 0.5], [0.004, 0.011, 0.7], [0.013, 0.011, 0.7], [0.017, 0.0, 0.5]], BRASS, xf * Transform3D(Basis(), Vector3(0, 0, 0.02)))
	HP._word(k, "HOLD STILL", xf, Vector3(0, 0, 0.0205), 0.075, LETTER, 0.44)


# ---------------------------------------------------------------- what is solid

# [[shape, where, is it glass], ...]: plain blocks with flat sides, never the drawing's own shapes.
static func solids() -> Array:
	var out := []
	var c := CRAWL.x * 0.5
	var ring := func(r: float, y: float) -> Array: return range(SIDES).map(func(s: int) -> Vector3: return _corner(s, r) + Vector3(0, y, 0))
	# the base, round the crawl, and the slab over it
	var foot := PackedVector2Array(range(SIDES).map(func(s: int) -> Vector2: return Vector2(_corner(s, FOOT).x, _corner(s, FOOT).z)))
	for r: Rect2 in [Rect2(-4, -4, 8, 4 - c), Rect2(-4, c, 4 - c, 4), Rect2(c, c, 4 - c, 4)]:
		var cut := Geometry2D.intersect_polygons(foot, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
		out.append(HP._hull(Array(cut[0]).map(func(v: Vector2) -> Vector3: return Vector3(v.x, 0, v.y)), Vector3(0, CRAWL.y, 0)))
	out.append(HP._hull(ring.call(FOOT, CRAWL.y), Vector3(0, TOP - CRAWL.y, 0)))
	# everything inside the railing: solid to whoever comes near, and the camera looks past. Over it a steep roof, so nobody stands in the air
	# there; the tower; and where the bell goes up and down
	# (its slopes are all steeper than anybody can stand on, the bell's too: they end under the tower's head and in the chin)
	var bell := []
	for e: Array in [[RAIL, 0.69], [4.4, 0.69], [5.15, 0.3]]:
		bell.append_array(range(8).map(func(i: int) -> Vector3: return Vector3(sin(TAU * (i + 0.5) / 8.0) * float(e[1]), e[0], STAND + cos(TAU * (i + 0.5) / 8.0) * float(e[1]))))
	for g: Array in [HP._hull(ring.call(RAIL_AT + 0.03, TOP), Vector3(0, RAIL + 0.03 - TOP, 0)), HP._hull(ring.call(RAIL_AT + 0.03, RAIL + 0.03) + ring.call(1.0, BOILER.y - 1.19)), HP._hull(bell)]:
		g.append(true)
		out.append(g)
	out.append(HP._hull(ring.call(TOWER, TOP), Vector3(0, 3.45, 0)))
	out.append(HP._hull(ring.call(1.06, BOILER.y - 1.2), Vector3(0, 0.16, 0)))
	# the boiler and its face, its name, its horns
	var egg := []
	for e: Array in [[-0.94, 0.34], [-0.55, 0.835], [0.0, 1.0], [0.55, 0.835], [0.94, 0.34]]:
		for i in 14:
			var a := TAU * i / 14.0
			egg.append(BOILER + Vector3(sin(a) * e[1], e[0], cos(a) * e[1]) * EGG)
	out.append(HP._hull(egg))
	var sign_ := _name_at()
	out.append(HP._hull([sign_ * Vector3(-1.0, -0.2, -0.035), sign_ * Vector3(1.0, -0.2, -0.035), sign_ * Vector3(1.0, 0.2, -0.035), sign_ * Vector3(-1.0, 0.2, -0.035)], sign_.basis.z * 0.07))
	for sx: float in [-1.0, 1.0]:
		var at := [0.0, 0.16, 0.34, 0.55, 0.78, 1.015]
		for i in at.size() - 1:
			var pts := []
			for t: float in [at[i], at[i + 1]]:
				var f := _face((_chimney(sx, t + 0.02) - _chimney(sx, t - 0.02)).normalized(), _chimney(sx, t))
				var r: float = _fat(minf(t, 1.0)) if t < 1.0 else 0.225
				for j in 8:
					pts.append(f * Vector3(cos(TAU * j / 8.0) * r, sin(TAU * j / 8.0) * r, 0))
			out.append(HP._hull(pts))
	return out
