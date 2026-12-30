# The Great Press of the map Halo Works (halo_works_pieces.gd "hw_press"): three floors high, it stamps one halo at a stroke. A cast base with
# a crawl through it; on it four fluted columns and between them the die, open to the front and the back behind guard bars; a gallery on
# brackets round the works, where the gears turn in an arched window; on top the drum, two flywheels, a dome, and over the dome, of
# course, a halo.
#
# The script is also what works it: the node "Works" (halo_works_pieces.gd _works) carries it. stroke(), called by the press's power link
# (power_links.gd) each time its lever is switched either way: the ram comes down, thumps, rests, and goes up again in a burst of steam.
# Nothing else sets it off, ever, and it takes no notice of anybody. Every game plays its own stroke when the switch arrives; all of it
# follows from the seconds since then, so they all see the same.
#
# Origin: the bottom middle. Front +z. Its own gallery goes round it at GALLERY, open at both ends (-x, +x) where the catwalk's bridges arrive.
extends Node3D

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const WS = preload("res://scripts/well_done_shapes.gd")
const SH = preload("res://scripts/halo_works_press_shaders.gd")

const SIZE := Vector3(6.8, 9.6, 5.2)       # with its gallery
const FOOT := Vector2(4.4, 2.8)            # its base on the floor (x, z): 1.2 m high, with the crawl through it
const GALLERY := 4.0                       # the gallery's floor (its top): ring 1.2 m wide round a body 4.4 x 2.8, rail 1.05 m
const DOOR := 1.4                          # the gap in the rail at -x and +x, in the middle of the side
const CRAWL := Vector2(0.55, 0.85)         # demons only: right through the base along x, and out at the front in the middle
const RAM_AT := Vector3(0, 2.62, 0)        # the ram's origin at rest: the middle of its punch's face
const STROKE := 1.155                      # m it comes down
const VOICE_AT := Vector3(0, 2.6, 0)

const TOP := 1.2                           # the base's
const DIE := 1.46                          # the die's face
const BEAM := 3.45                         # what the columns carry: its underside
const WALL := Vector2(2.16, 1.36)          # half the works on the gallery, at their walls
const ROOF := 6.5
const COLUMN := Vector2(1.87, 1.07)        # a column's middle
const HALO_R := 0.36                       # the halo it strikes

const BLUE := Color(0.3, 0.42, 0.55, 1.0)
const DARK := Color(0.2, 0.29, 0.39, 1.0)
const NIGHT := Color(0.13, 0.19, 0.27, 1.0)
const CREAM := Color(0.93, 0.88, 0.77, 1.0)
const GOLD := Color(0.95, 0.71, 0.32, 0.55)
const IRON := Color(0.2, 0.2, 0.215, 0.25)
const STEEL := Color(0.78, 0.79, 0.81, 0.6)
const RED := Color(0.72, 0.18, 0.12, 1.0)
const INK := Color(0.1, 0.13, 0.18, 1.0)

# A stroke, in seconds.
const FALL := [0.15, 1.25]                 # the ram comes down, and strikes at the second: as in assets/sfx/great_press.ogg (tools/sound_lab/great_press.py)
const RISE := [1.85, 4.55]
const LONG := 5.2

var strokes := 0                           # how often it has begun (for the tests)
var stamping := false
var since := 0.0                           # seconds into the stroke
var _turning: ShaderMaterial               # this press's own copies: another one stands still meanwhile
var _steam: ShaderMaterial
var _cloud: MeshInstance3D
var _voice: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("great_press")
	set_process(false)


# Its link was switched, either way: one stroke. A stroke under way is never started over.
func stroke() -> void:
	if stamping:
		return
	stamping = true
	strokes += 1
	since = 0.0
	_own()
	set_process(true)
	if DisplayServer.get_name() == "headless":
		return
	if _voice == null:
		if not ResourceLoader.exists("res://assets/sfx/great_press.ogg"):
			return
		var sfx: GDScript = load("res://scripts/sfx.gd")
		_voice = AudioStreamPlayer3D.new()
		sfx.put(_voice, sfx.file("great_press"))
		_voice.unit_size = 9.0
		_voice.max_distance = 90.0
		_voice.volume_db = -9.0              # (as the museum's alarm bell: heard in the hall, softly next door, and no taunt is lost in it)
		add_child(_voice)
	_voice.play()


# The first time: copies of the two materials that change during a stroke.
func _own() -> void:
	if _turning != null or get_parent() == null:
		return
	var turning := get_parent().get_node_or_null(^"HpTurn") as MeshInstance3D
	if turning != null and turning.material_override is ShaderMaterial:
		_turning = turning.material_override.duplicate()
		turning.material_override = _turning
	_cloud = get_parent().get_node_or_null(^"HpSteam") as MeshInstance3D
	if _cloud != null and _cloud.material_override is ShaderMaterial:
		_steam = _cloud.material_override.duplicate()
		_cloud.material_override = _steam


func _process(delta: float) -> void:
	since += delta
	if since >= LONG:
		stamping = false
		since = 0.0
		set_process(false)
	_show(since)


# Everything as it is t seconds into a stroke (0: at rest).
func _show(t: float) -> void:
	var r: Node3D = null
	if get_parent() != null:
		r = get_parent().get_node_or_null(^"Ram") as Node3D
	if r != null:
		r.position = RAM_AT - Vector3(0.0, STROKE * down(t), 0.0)
	if _turning != null:
		_turning.set_shader_parameter("run", smoothstep(0.0, LONG, t))
		_turning.set_shader_parameter("press", pressure(t))
		_turning.set_shader_parameter("lamp", (0.55 + 0.45 * cos(t * TAU * 1.6)) * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(float(RISE[1]), RISE[1] + 0.4, t)))
		_turning.set_shader_parameter("hot", 0.0 if t < FALL[1] else exp(-(t - FALL[1]) * 0.75) * (1.0 - smoothstep(LONG - 1.2, LONG, t)))
	if _cloud != null:
		_cloud.visible = t > FALL[1] and t < FALL[1] + 3.2
		if _steam != null:
			_steam.set_shader_parameter("since", t - FALL[1])


# How far down the ram is, 0 to 1: gathering speed, then a shiver, a rest, and up without haste.
static func down(t: float) -> float:
	if t <= FALL[0] or t >= RISE[1]:
		return 0.0
	if t < FALL[1]:
		var u: float = (t - FALL[0]) / (FALL[1] - FALL[0])
		return 0.32 * u * u + 0.68 * pow(u, 5.0)
	var on: float = t - FALL[1]
	if t < RISE[0]:
		return 1.0 - 0.014 * exp(-on * 13.0) * absf(sin(on * 46.0))
	return 1.0 - smoothstep(float(RISE[0]), float(RISE[1]), t)


# What the gauges say, 0 to 1: it builds, jumps with the thump, and is let out.
static func pressure(t: float) -> float:
	if t < FALL[1]:
		return 0.72 * smoothstep(0.0, float(FALL[1]), t)
	var on: float = t - FALL[1]
	return (exp(-on * 0.95) * (1.0 + 0.06 * sin(on * 21.0) * exp(-on * 2.5)) - 0.28 * exp(-on * 30.0)) * (1.0 - smoothstep(LONG - 1.0, LONG, t))


static func owns(b: String) -> bool:
	return b.begins_with("hp_")


static func material(b: String) -> Material:
	return SH.material(b) if SH.owns(b) else FK.material(b)


static func materials() -> Array:
	return SH.materials()


static func dress(mi: MeshInstance3D, b: String) -> void:
	if b == "hp_steam":   # (only drawn during a stroke; its puffs go far from where the mesh has them)
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-2.6, 0.8, -3.0), Vector3(5.2, 9.6, 6.0))
	elif b in ["hp_dial", "hp_plate"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- what it is made of

static func _al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


static func _by(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


# A side of the machine: x to the right of whoever faces it, y up, z out of it; its face `dist` from the middle.
static func _on(dir: Vector3, dist := 0.0, at := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(dir), Vector3.UP, dir), dir * dist + at)


# Lying down: x right, y to the back, z up.
static func _flat_up(y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, y, 0))


# Overhead: x right, y to the front, z down.
static func _flat_down(y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0))


# A block between two corners in xf's space.
static func _bx(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, col: Color, bev := 0.006, rub := 0.0, ax := 0, seed := -1.0) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	F.board(st, xf * ((lo + hi) * 0.5), hi - lo, col, ax, bev, rub, xf.basis, seed)


# The same with sharp edges, for what is thin or far up; `no`: faces left out, those let into something ("x" right, "X" left, "y" top, "Y"
# underneath, "z" front, "Z" back).
static func _bl(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, col: Color, no := "Z", seed := 0.3) -> void:
	var c := (a + b) * 0.5
	var h := (b - a).abs() * 0.5
	for n in 3:
		for sg: float in [1.0, -1.0]:
			if ("xyz"[n] if sg > 0.0 else "XYZ"[n]) in no:
				continue
			var out := Vector3.ZERO
			out[n] = sg
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(n + 1) % 3] = h[(n + 1) % 3]
			v[(n + 2) % 3] = h[(n + 2) % 3]
			var m := c + out * h[n]
			FK.grp(st, seed)
			var q := []
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append([xf * (m + u * e.x + v * e.y), col, Vector2(u.length() * e.x, v.length() * e.y) + Vector2.ONE * seed])
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * out)


# A flat rectangle facing xf's z, less `hole`.
static func _rect(st: SurfaceTool, xf: Transform3D, r: Rect2, z: float, col: Color, hole := Rect2(), seed := 0.3) -> void:
	FK.grp(st, seed)
	for e: Rect2 in WS._less(r, hole):
		var q := []
		for p: Vector2 in [e.position, Vector2(e.end.x, e.position.y), e.end, Vector2(e.position.x, e.end.y)]:
			q.append([xf * Vector3(p.x, p.y, z), col, p])
		FK.quad(st, q[0], q[1], q[2], q[3], xf.basis.z)


static func _span(x0: float, x1: float, y0: float, y1: float) -> Rect2:
	return Rect2(minf(x0, x1), y0, absf(x1 - x0), y1 - y0)


# A moulding round all four sides of the machine: prof [[in from half's edge, height, alpha?, new group?], ...], up the outside.
static func _round(st: SurfaceTool, half: Vector2, prof: Array, col: Color, seed := 0.3) -> void:
	F.mitred(st, half.x * 2.0, half.y * 2.0, prof, col, _flat_up(), seed)


# A rivet, or any small dome.
static func _dome(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color, n := 8, h := 0.62, seed := 0.4) -> void:
	var b := F._aim(out)
	FK.grp(st, seed)
	var ring := func(j: int, f: float, y: float) -> Array:
		var a := TAU * (j % n) / n
		return [at + b * Vector3(cos(a) * r * f, y * r, sin(a) * r * f), col, Vector2(cos(a), sin(a)) * r * f]
	var tip := [at + b * Vector3(0, r * h, 0), col, Vector2.ZERO]
	if n <= 8:   # (a rivet: rounded by its smooth shading alone)
		for j in n:
			FK.tri(st, ring.call(j, 1.0, 0.0), ring.call(j + 1, 1.0, 0.0), tip, out)
		return
	for j in n:
		var side := b * Vector3(cos(TAU * (j + 0.5) / n), 0.5, sin(TAU * (j + 0.5) / n))
		FK.quad(st, ring.call(j, 1.0, 0.0), ring.call(j + 1, 1.0, 0.0), ring.call(j + 1, 0.68, h * 0.72), ring.call(j, 0.68, h * 0.72), side)
		FK.tri(st, ring.call(j, 0.68, h * 0.72), ring.call(j + 1, 0.68, h * 0.72), tip, out)


# Rivets from a to b, some `step` apart.
static func _rivets(st: SurfaceTool, a: Vector3, b: Vector3, out: Vector3, step: float, r: float, col: Color, n := 8) -> void:
	var m := maxi(roundi(a.distance_to(b) / step), 1)
	for i in m + 1:
		_dome(st, a.lerp(b, float(i) / m), out, r, col, n, 0.62, 0.05 + 0.07 * (i % 12))


# A round bar, its ends left open (they are let into something).
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 6, seed := 0.2) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var long := a.distance_to(b)
	FK.grp(st, seed)
	for j in n:
		var q := []
		var way := Vector3.ZERO
		for e: Array in [[j, 0.0], [j + 1, 0.0], [j + 1, 1.0], [j, 1.0]]:
			var t := TAU * (int(e[0]) % n) / n
			var o := u * cos(t) + v * sin(t)
			way += o
			q.append([a.lerp(b, e[1]) + o * r, col, Vector2(long * e[1], TAU * r * e[0] / n)])
		FK.quad(st, q[0], q[1], q[2], q[3], way)


# A ring standing in xf's x-y plane: big to the middle of its rim, which is r thick (r.x across, r.y along xf's z).
static func _ring(st: SurfaceTool, xf: Transform3D, big: float, r: Vector2, col: Color, n: int, m: int, seed := 0.3) -> void:
	FK.grp(st, seed)
	var pt := func(i: int, j: int) -> Array:
		var a := TAU * (i % n) / n
		var b := TAU * (j % m) / m
		var o := big + cos(b) * r.x
		return [xf * Vector3(cos(a) * o, sin(a) * o, sin(b) * r.y), col, Vector2(TAU * big * i / n, TAU * r.x * j / m)]
	for i in n:
		for j in m:
			var a := TAU * (i + 0.5) / n
			var b := TAU * (j + 0.5) / m
			FK.quad(st, pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1), xf.basis * Vector3(cos(a) * cos(b), sin(a) * cos(b), sin(b)))


# A flat strap along pts, `wide` along `side` and `thick` across: pts its middle line.
static func _strap(st: SurfaceTool, pts: Array, side: Vector3, wide: float, thick: float, col: Color, under := true, seed := 0.3) -> void:
	var m := pts.size()
	var up := []
	for i in m:
		var d: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		up.append(d.cross(side).normalized())
	for f in 4:   # (its two faces, its two edges)
		if f == 1 and not under:
			continue
		FK.grp(st, seed)
		var along := 0.0
		for i in m - 1:
			var next: float = along + (pts[i] as Vector3).distance_to(pts[i + 1])
			var q := []
			for e: Array in [[i, -1.0, along], [i, 1.0, along], [i + 1, 1.0, next], [i + 1, -1.0, next]]:
				var u: Vector3 = (up[e[0]] as Vector3) * thick * 0.5
				var s := side * wide * 0.5
				var o: Vector3 = (u if f == 0 else -u) + s * e[1] if f < 2 else (s if f == 2 else -s) + u * e[1]
				q.append([(pts[e[0]] as Vector3) + o, col, Vector2(e[2], float(e[1]) * (wide if f < 2 else thick) * 0.5)])
			var mid: Vector3 = (up[i] as Vector3) + up[i + 1]
			FK.quad(st, q[0], q[1], q[2], q[3], [mid, -mid, side, -side][f])
			along = next
	for i: int in [0, m - 1]:
		var u: Vector3 = (up[i] as Vector3) * thick * 0.5
		var s := side * wide * 0.5
		var c: Vector3 = pts[i]
		FK.grp(st, seed)
		FK.quad(st, [c - s - u, col, Vector2.ZERO], [c + s - u, col, Vector2(wide, 0)], [c + s + u, col, Vector2(wide, thick)], [c - s + u, col, Vector2(0, thick)], c - pts[1 if i == 0 else m - 2])


# A panel on a face, framed in a gold bead: its middle c, its size with the bead.
static func _panel(k: Dictionary, xf: Transform3D, c: Vector2, size: Vector2, col: Color, bead := 0.034, rim := GOLD) -> void:
	var at := xf * Transform3D(Basis(), Vector3(c.x, c.y, 0))
	F.mitred(FK.s(k, "hp_metal"), size.x, size.y, [[0.0, 0.0, 0.5], [bead * 0.12, 0.014, 0.7], [bead * 0.45, 0.021, 0.9], [bead * 0.8, 0.014, 0.7], [bead, 0.005, 0.5]], rim, at)
	var w := size * 0.5 - Vector2.ONE * bead
	# (a shade darker at its edge, against the bead)
	var st := FK.s(k, "hp_paint")
	var i := w - Vector2.ONE * minf(0.035, w.y * 0.4)
	FK.grp(st, fposmod(c.x * 1.7 + c.y * 3.1, 0.97))
	var pt := func(p: Vector2, a: float) -> Array: return [at * Vector3(p.x, p.y, 0.005), Color(col.r * a, col.g * a, col.b * a, 1.0), p]
	FK.quad(st, pt.call(-i, 1.0), pt.call(Vector2(i.x, -i.y), 1.0), pt.call(i, 1.0), pt.call(Vector2(-i.x, i.y), 1.0), xf.basis.z)
	for e: Array in [[-1, -1, 1, -1], [1, -1, 1, 1], [1, 1, -1, 1], [-1, 1, -1, -1]]:
		var s := Vector2(e[0], e[1])
		var t := Vector2(e[2], e[3])
		FK.quad(st, pt.call(w * s, 0.8), pt.call(w * t, 0.8), pt.call(i * t, 1.0), pt.call(i * s, 1.0), xf.basis.z)


static func _word(k: Dictionary, txt: String, xf: Transform3D, at: Vector3, h: float, col: Color, wide := 0.0) -> void:
	_letters(FK.s(k, "hp_dial"), txt, xf, at, h, col, wide)


# A word flat on a face, as Well Done's word(), its curves only as fine as a word this small needs; 2.5 mm in front of `at` (test_faces.gd
# takes less than 3 mm from what is behind it for the same plane).
static var _lines := {}
static func _letters(st: SurfaceTool, txt: String, xf: Transform3D, at: Vector3, h: float, col: Color, wide := 0.0) -> void:
	var w := _line(txt, 9.0 if h > 0.15 else 14.0)
	var cap: Rect2 = _line("H", 6.0)[0]
	var box: Rect2 = w[0]
	var k := h / cap.size.y
	if wide > 0.0:
		k = minf(k, wide / box.size.x)
	var mid := Vector2(box.get_center().x, cap.get_center().y)
	var pts: PackedVector2Array = w[1]
	FK.grp(st, 0.3)
	for i in range(0, pts.size(), 3):
		var q := []
		for j in 3:
			var p := (pts[i + j] - mid) * k
			q.append([xf * (at + Vector3(p.x, p.y, 0.0025)), col, p])
		FK.tri(st, q[0], q[1], q[2], xf.basis.z)


static func _line(txt: String, step: float) -> Array:
	var key := "%s %d" % [txt, step]
	if not _lines.has(key):
		var tm := TextMesh.new()
		tm.text = txt
		tm.depth = 0.0
		tm.font_size = 64
		tm.curve_step = step
		tm.font = load("res://assets/fonts/Inter-SemiBold.otf")
		var arr := tm.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var out := PackedVector2Array()
		var box := Rect2(v[0].x, v[0].y, 0.0, 0.0)
		for i: int in arr[Mesh.ARRAY_INDEX]:
			out.append(Vector2(v[i].x, v[i].y))
			box = box.expand(out[out.size() - 1])
		_lines[key] = [box, out]
	return _lines[key]


# A gauge: the i-th of SH.DIALS. Its needle turns with the pressure.
static func _dial(k: Dictionary, i: int, label := "") -> void:
	var r: float = SH.DIALS[i][2]
	var xf := _on(SH.DIALS[i][1], 0.0, SH.DIALS[i][0])
	var up := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	var n := 32 if r > 0.28 else 26
	FK.into(FK.s(k, "hp_metal"), up, func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 1.17, -0.02, GOLD], [r * 1.16, 0.025], [r * 1.07, 0.045], [r * 0.97, 0.016]], n, 0.3, Callable(), Callable(), 0.0, r))
	var face := FK.s(k, "hp_dial")
	FK.into(face, up, func(t: SurfaceTool) -> void: FK.disc(t, r * 0.985, 0.018, Color(0.96, 0.94, 0.87, 1.0), n))
	var span: float = SH.NEEDLE_SPAN[i]
	var way := func(f: float) -> Vector3:
		var a: float = SH.NEEDLE_FROM + span * f
		return Vector3(sin(a), cos(a), 0.0)
	var over := Vector3(0, 0, 0.0215)
	for j in 11:
		var big := j % 5 == 0 or j == 8
		var to: Vector3 = way.call(j / 10.0)
		var half := Vector3(to.y, -to.x, 0.0) * r * (0.016 if big else 0.008)
		var from := to * r * (0.72 if big else 0.8)
		var ink := INK if j < 8 else RED
		FK.grp(face)
		var q := []
		for o: Vector3 in [from - half, from + half, to * r * 0.88 + half, to * r * 0.88 - half]:
			q.append([xf * (o + over), ink, Vector2(o.x, o.y)])
		FK.quad(face, q[0], q[1], q[2], q[3], xf.basis.z)
	FK.grp(face)
	for j in 5:   # where nobody wants to see it
		var q := []
		for e: Array in [[j, 0.9], [j, 0.94], [j + 1, 0.94], [j + 1, 0.9]]:
			q.append([xf * ((way.call(0.8 + 0.2 * e[0] / 5.0) as Vector3) * r * e[1] + over), RED, Vector2.ZERO])
		FK.quad(face, q[0], q[1], q[2], q[3], xf.basis.z)
	if label != "":
		_word(k, label, xf, Vector3(0, -r * 0.42, 0.0195), r * 0.15, INK, r * 0.9)
	var st := FK.s(k, "hp_turn")
	var sd := (SH.NEEDLES + i) * 10.0 + 0.3
	var d: Vector3 = way.call(0.0)
	var s := Vector3(d.y, -d.x, 0.0) * r * 0.045
	var col := Color(0.16, 0.16, 0.18, 0.4)
	FK.grp(st, sd)
	for sg: float in [-1.0, 1.0]:   # (a ridge down its middle)
		for end: float in [0.8, -0.26]:
			FK.tri(st, [xf * (d * r * end + Vector3(0, 0, 0.026)), col, Vector2.ZERO], [xf * (s * sg + Vector3(0, 0, 0.026)), col, Vector2.ZERO], [xf * Vector3(0, 0, 0.034), col, Vector2.ZERO], xf.basis.z)
	_dome(st, xf * Vector3(0, 0, 0.024), xf.basis.z, r * 0.075 + 0.004, GOLD, 12, 0.7, sd)


# A valve's wheel on a face: its rim, spokes and stem.
static func _handwheel(k: Dictionary, xf: Transform3D, r: float, col: Color) -> void:
	var st := FK.s(k, "hp_metal")
	_ring(st, xf * Transform3D(Basis(), Vector3(0, 0, 0.036)), r, Vector2(0.013, 0.011), col, 20 if r > 0.15 else 16, 4)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		_bar(st, xf * Vector3(0, 0, 0.034), xf * Vector3(cos(a) * r, sin(a) * r, 0.036), 0.01, col, 5)
	_bar(st, xf * Vector3(0, 0, -0.01), xf * Vector3(0, 0, 0.034), 0.02, STEEL, 8)
	_dome(st, xf * Vector3(0, 0, 0.034), xf.basis.z, 0.03, col, 12, 0.5)


# ---------------------------------------------------------------- the machine

static func build(k: Dictionary) -> void:
	for part: Callable in parts():
		part.call(k)


static func parts() -> Array:
	return [_base, _crawl, _die, _columns, _cheeks, _cage, _beam, _gallery, _rails, _works_house, _gears, _crown, _flywheels, _puffs]


# The four sides of the works: [which way, how far out its wall is, half its length].
static func _sides() -> Array:
	return [[Vector3.BACK, WALL.y, WALL.x], [Vector3.FORWARD, WALL.y, WALL.x], [Vector3.RIGHT, WALL.x, WALL.y], [Vector3.LEFT, WALL.x, WALL.y]]


# The cast base: dark panels, straps riveted round its corners, an iron-framed mouth to the crawl at both ends and in front.
static func _base(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var c := CRAWL.x * 0.5
	for e: Array in _sides():
		var xf := _on(e[0], e[1])
		var half: float = e[2]
		var mouth: bool = e[0] != Vector3.FORWARD
		_rect(p, xf, Rect2(-half, 0.0, half * 2.0, 1.04), 0.0, BLUE, Rect2(-c, -0.1, c * 2.0, CRAWL.y + 0.1) if mouth else Rect2())
		var long: float = half + (0.036 if half > 2.0 else -0.012)   # (the skirting, the front's and the back's past the sides')
		for s: Array in ([[-long, -c - 0.09], [c + 0.09, long]] if mouth else [[-long, long]]):
			_bx(p, xf, Vector3(s[0], 0.0, -0.012), Vector3(s[1], 0.15, 0.036), _by(DARK, 0.85), 0.014)
		for sg: float in [-1.0, 1.0]:
			_bl(p, xf, Vector3(sg * (half + (0.01 if half > 2.0 else 0.005)), 0.15, -0.01), Vector3(sg * (half - 0.13), 1.0, 0.013), DARK)
			_rivets(m, xf * Vector3(sg * (half - 0.066), 0.24, 0.013), xf * Vector3(sg * (half - 0.066), 0.92, 0.013), xf.basis.z, 0.226, 0.02, GOLD)
		if half > 2.0:
			for x: float in ([-1.205, 1.205] if mouth else [-1.37, 0.0, 1.37]):
				_panel(k, xf, Vector2(x, 0.575), Vector2(1.5 if mouth else 1.24, 0.7), DARK)
		else:
			for sg: float in [-1.0, 1.0]:
				_panel(k, xf, Vector2(sg * 0.79, 0.575), Vector2(0.74, 0.7), DARK)
		if mouth:
			for sg: float in [-1.0, 1.0]:
				_bx(m, xf, Vector3(sg * c, 0.0, -0.02), Vector3(sg * (c + 0.085), CRAWL.y, 0.036), IRON, 0.01, 0.0, 1)
				_rivets(m, xf * Vector3(sg * (c + 0.042), 0.2, 0.036), xf * Vector3(sg * (c + 0.042), 0.79, 0.036), xf.basis.z, 0.2, 0.014, STEEL)
			_bx(m, xf, Vector3(-c - 0.085, CRAWL.y, -0.02), Vector3(c + 0.085, CRAWL.y + 0.085, 0.036), IRON, 0.01, 0.0)
			_word(k, "MIND YOUR HALO", xf, Vector3(0, CRAWL.y + 0.044, 0.038), 0.04, CREAM, 0.48)
	# the edge of its top: a gold bead under it, and a chamfer nobody stands on
	var full := FOOT * 0.5
	_round(m, full, [[0.04, 0.985, 0.5], [0.022, 0.99, 0.8], [0.014, 1.005, 0.9], [0.022, 1.02, 0.8], [0.04, 1.026, 0.5]], GOLD)
	_round(p, full, [[0.04, 1.026, 1.0], [0.0, 1.075, 0.4], [0.0, 1.155, 0.3, true], [0.045, TOP, 0.3, true], [0.1, TOP, 1.0, true]], BLUE)
	_rect(p, _flat_up(TOP), Rect2(-full.x + 0.1, -full.y + 0.1, FOOT.x - 0.2, FOOT.y - 0.2), 0.0, DARK)


# Inside the base: walls and a roof of painted plate, a rib here and there, three lamps.
static func _crawl(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var c := CRAWL.x * 0.5
	var h := CRAWL.y
	var end := WALL.x - 0.02
	var out := WALL.y - 0.02
	var col := Color(0.42, 0.5, 0.58, 1.0)
	_rect(p, _on(Vector3.BACK, -c), Rect2(-end, 0, end * 2.0, h), 0.0, col, Rect2(), 2.1)
	for sg: float in [-1.0, 1.0]:
		_rect(p, _on(Vector3.FORWARD, -c), _span(sg * c, sg * end, 0, h), 0.0, col, Rect2(), 2.2)
		_rect(p, _on(Vector3(-sg, 0, 0), -c), _span(sg * c, sg * out, 0, h), 0.0, col, Rect2(), 2.3)
	_rect(p, _flat_down(h), Rect2(-end, -c, end * 2.0, c * 2.0), 0.0, col, Rect2(), 2.4)
	_rect(p, _flat_down(h), Rect2(-c, c, c * 2.0, out - c), 0.0, col, Rect2(), 2.4)
	var rib := _by(col, 0.72)
	for x: float in [-1.7, -0.75, 0.75, 1.7]:
		for sg: float in [-1.0, 1.0]:
			_bl(p, Transform3D(), Vector3(x - 0.035, 0.0, sg * (c + 0.01)), Vector3(x + 0.035, h, sg * (c - 0.01)), rib, "yYz" if sg > 0.0 else "yYZ", 2.5)
		_bl(p, Transform3D(), Vector3(x - 0.034, h - 0.01, -c + 0.01), Vector3(x + 0.034, h + 0.01, c - 0.01), rib, "yzZ", 2.6)
	for x: float in [-1.25, 0.0, 1.25]:
		_dome(FK.s(k, "hp_dial"), Vector3(x, h, 0), Vector3.DOWN, 0.05, Color(1.0, 0.83, 0.5, 0.0), 12, 0.26)
		FK.into(FK.s(k, "hp_metal"), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, h, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.07, 0.0, GOLD], [0.066, 0.013], [0.047, 0.008]], 14))


static func _nozzle(sx: float, sz: float) -> Transform3D:
	return Transform3D(F._aim(Vector3(sx * 0.3, 0.6, sz * 0.7).normalized()), Vector3(sx * 0.95, TOP + 0.02, sz * 1.0))


# The bed and the die: a stepped drum, a ring-shaped recess in its face, and in it the halo last struck.
static func _die(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	_bx(p, Transform3D(), Vector3(-1.3, TOP - 0.02, -0.86), Vector3(1.3, TOP + 0.075, 0.86), BLUE, 0.012, 0.0, 0, 3.3)
	var b := TOP + 0.075
	var g := 0.054
	var prof := [[0.68, b, _al(STEEL, 0.35)], [0.68, b + 0.05], [0.65, b + 0.066, null, true], [0.6, b + 0.066, null, true], [0.6, DIE - 0.018, null, true], [0.585, DIE, null, true], [HALO_R + g, DIE, null, true]]
	for i in range(1, 7):
		var a := PI * i / 6.0
		prof.append([HALO_R + cos(a) * g, DIE - sin(a) * g * 0.9, _by(_al(STEEL, 0.8), 0.72), i == 1])
	for sx: float in [-1.0, 1.0]:   # what the steam comes out of (_puffs)
		for sz: float in [-1.0, 1.0]:
			FK.into(m, _nozzle(sx, sz), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.075, -0.06, IRON], [0.075, 0.02], [0.034, 0.045, null, true], [0.034, 0.14], [0.055, 0.2, GOLD, true], [0.0, 0.15, null, true]], 10))
	prof.append_array([[0.0, DIE, _al(STEEL, 0.35), true]])
	FK.turn(m, prof, 40, 0.2, Callable(), Callable(), 0.0, 1.2)
	FK.turn(m, [[0.597, b + 0.082, GOLD], [0.616, b + 0.104], [0.597, b + 0.126]], 40, 0.4)
	_ring(FK.s(k, "hp_turn"), _flat_up(DIE + 0.004), HALO_R, Vector2(0.043, 0.043), Color(1.0, 0.76, 0.34, 0.75), 32, 8, SH.HALO * 10.0 + 0.3)
	for i in 8:   # clamps, a bolt through each
		var xf := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 8.0), Vector3(0, b, 0))
		_bl(m, xf, Vector3(0.62, 0.05, -0.04), Vector3(0.78, 0.078, 0.04), IRON, "X")
		_bl(m, xf, Vector3(0.735, -0.01, -0.034), Vector3(0.775, 0.055, 0.034), IRON, "yY")
		_dome(m, xf * Vector3(0.705, 0.078, 0), Vector3.UP, 0.024, STEEL, 6, 0.8)


static func _flute(v: float, a: float) -> float:
	return 1.0 - 0.075 * absf(sin(a * 6.0)) * smoothstep(0.0, 0.05, v) * (1.0 - smoothstep(0.97, 1.0, v))


# Four fluted columns with a collar of feathers.
static func _columns(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := Vector3(sx * COLUMN.x, 0, sz * COLUMN.y)
			_bx(p, Transform3D(Basis(), at), Vector3(-0.28, TOP - 0.02, -0.28), Vector3(0.28, TOP + 0.09, 0.28), DARK, 0.012)
			_bx(p, Transform3D(Basis(), at), Vector3(-0.283, BEAM - 0.075, -0.283), Vector3(0.283, BEAM + 0.02, 0.283), DARK, 0.012)
			var seed := 0.2 + 0.1 * sx + 0.05 * sz
			FK.into(m, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
				var y := TOP + 0.09
				FK.turn(t, [[0.258, y, GOLD], [0.278, y + 0.02], [0.276, y + 0.046], [0.24, y + 0.066]], 26, seed, Callable(), Callable(), 0.0, 0.1)
				FK.turn(t, [[0.2, 2.98, GOLD], [0.228, 3.015], [0.19, 3.05]], 24, seed, Callable(), Callable(), 0.0, 0.1))
			FK.into(p, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
				var y := TOP + 0.15
				FK.turn(t, [[0.25, y, BLUE], [0.228, y + 0.075]], 24, seed)
				FK.turn(t, [[0.232, y + 0.06, _by(BLUE, 0.96)], [0.232, y + 0.1], [0.208, 2.97], [0.208, 2.995]], 48, seed, _flute)
				FK.turn(t, [[0.2, 3.03, DARK], [0.2, 3.13], [0.222, 3.27], [0.268, 3.38]], 22, seed))
			for i in 8:   # feathers, their tips curling out under the corner
				var b := Basis(Vector3.UP, TAU * (i + 0.5) / 8.0)
				FK.sweep(m, [at + b * Vector3(0.198, 2.998, 0), at + b * Vector3(0.222, 3.2, 0), at + b * Vector3(0.262, 3.31, 0), at + b * Vector3(0.3, 3.335, 0)],
						[Vector2(0.034, 0.012), Vector2(0.074, 0.02), Vector2(0.064, 0.018), Vector2(0.002, 0.002)], _al(GOLD, 0.45), 4, 0.1 * i, b.z, false)


# The two walls between the columns: the ram's rails inside, a panel outside.
static func _cheeks(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	for sg: float in [-1.0, 1.0]:
		var dir := Vector3(sg, 0, 0)
		var xf := _on(dir, 1.97)
		var hz := 0.86
		_rect(p, xf, Rect2(-hz, TOP, hz * 2.0, BEAM - TOP), 0.0, BLUE)
		_rect(p, _on(-dir, -1.5), Rect2(-hz, TOP, hz * 2.0, BEAM - TOP), 0.0, _by(CREAM, 0.9), Rect2(), 3.3)
		for e: float in [-1.0, 1.0]:
			_rect(p, _on(Vector3(0, 0, e), hz), _span(sg * 1.5 * e, sg * 1.97 * e, TOP, BEAM), 0.0, _by(BLUE, 0.85))
		# the weathering at its foot, too steep to stand on
		var foot := [Vector3(sg * 2.155, TOP, 0.8), Vector3(sg * 1.97, TOP + 0.33, 0.8), Vector3(sg * 1.97, TOP, 0.8)]
		FK.grp(p, 0.4)
		var back_ := Vector3(0, 0, -1.6)
		FK.quad(p, [foot[0], DARK, Vector2(0.8, 0)], [foot[0] + back_, DARK, Vector2(-0.8, 0)], [foot[1] + back_, DARK, Vector2(-0.8, 0.37)], [foot[1], DARK, Vector2(0.8, 0.37)], Vector3(sg, 0.6, 0))
		for e: float in [0.0, 1.0]:
			FK.grp(p, 0.4)
			FK.tri(p, [foot[0] + back_ * e, DARK, Vector2.ZERO], [foot[1] + back_ * e, DARK, Vector2(0.2, 0.3)], [foot[2] + back_ * e, DARK, Vector2(0.2, 0)], Vector3(0, 0, 1.0 - 2.0 * e))
		_rivets(m, Vector3(sg * 2.075, TOP + 0.143, -0.66), Vector3(sg * 2.075, TOP + 0.143, 0.66), Vector3(sg * 0.33, 0.185, 0).normalized(), 0.22, 0.018, GOLD)
		_bl(m, xf, Vector3(-0.83, TOP + 0.31, -0.01), Vector3(0.83, TOP + 0.35, 0.02), GOLD)
		# rails for the ram
		_bx(m, Transform3D(), Vector3(sg * 1.52, TOP + 0.06, -0.13), Vector3(sg * 1.405, BEAM + 0.02, 0.13), STEEL, 0.012, 0.0, 1)
		for e: float in [-1.0, 1.0]:
			_bl(p, Transform3D(), Vector3(sg * 1.52, TOP + 0.05, e * 0.12), Vector3(sg * 1.465, BEAM + 0.02, e * 0.24), DARK, "y")
			_rivets(m, Vector3(sg * 1.465, TOP + 0.3, e * 0.186), Vector3(sg * 1.465, BEAM - 0.15, e * 0.186), -dir, 0.37, 0.018, STEEL, 6)
		# outside: a panel, two pipes, and on one side a gauge, on the other the day's count
		_panel(k, xf, Vector2(0, 2.44), Vector2(1.24, 1.56), CREAM)
		for e: float in [-1.0, 1.0]:
			_bar(m, Vector3(sg * 1.985, TOP + 0.2, e * 0.72), Vector3(sg * 1.985, BEAM, e * 0.72), 0.045, GOLD, 14)
			for y: float in [1.75, 2.44, 3.13]:
				_bl(m, Transform3D(), Vector3(sg * 1.96, y - 0.03, e * 0.655), Vector3(sg * 2.036, y + 0.03, e * 0.785), IRON, "X" if sg > 0.0 else "x")
	_dial(k, 4, "GRACE")
	var r := _on(Vector3.RIGHT, 1.976)
	for x: float in [-0.3, 0.3]:
		_handwheel(k, r * Transform3D(Basis(), Vector3(x, 1.98, 0.02)), 0.13, IRON)
	_bar(m, r * Vector3(-0.44, 1.98, 0.0), r * Vector3(0.44, 1.98, 0.0), 0.03, GOLD, 10)
	for sg: float in [-1.0, 1.0]:
		_dome(m, r * Vector3(sg * 0.44, 1.98, 0.0), Vector3(0, 0, -sg), 0.034, IRON, 12)
	_bar(m, r * Vector3(0, 1.98, 0.0), r * Vector3(0, 2.4, 0.0), 0.03, GOLD, 10)
	_word(k, "LET IT OUT GENTLY", r, Vector3(0, 1.76, 0.002), 0.045, INK, 0.9)
	var l := _on(Vector3.LEFT, 1.976)
	_word(k, "HALOS TODAY", l, Vector3(0, 2.94, 0.002), 0.09, INK, 0.96)
	_word(k, "4096", l, Vector3(0, 2.68, 0.002), 0.2, INK)
	_word(k, "ROUND ONES", l, Vector3(0, 2.27, 0.002), 0.09, INK, 0.96)
	_word(k, "4093", l, Vector3(0, 2.01, 0.002), 0.2, RED)


# The guard: bars across the front and the back of the die, closed at the ends, so that nobody is ever under the ram.
static func _cage(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var x := 1.53
	var z := 1.318
	for sg: float in [-1.0, 1.0]:
		var xf := _on(Vector3(0, 0, sg))
		_bl(p, xf, Vector3(-x - 0.02, TOP - 0.02, z - 0.022), Vector3(x + 0.02, TOP + 0.05, z + 0.022), DARK, "")
		_bl(p, xf, Vector3(-x - 0.02, BEAM - 0.05, z - 0.022), Vector3(x + 0.02, BEAM + 0.02, z + 0.022), DARK, "")
		for y: float in [1.95, 2.72]:
			_bl(p, xf, Vector3(-x, y - 0.016, z - 0.008), Vector3(x, y + 0.016, z + 0.012), DARK, "xX")
		for i in 25:
			var bx := -x + 2.0 * x * i / 24.0
			if i in [0, 7, 17, 24]:   # (posts, and the gate in the middle)
				_bl(p, xf, Vector3(bx - 0.018, TOP + 0.04, z - 0.018), Vector3(bx + 0.018, BEAM - 0.04, z + 0.018), DARK, "yY")
			else:
				_bar(m, xf * Vector3(bx, TOP + 0.04, z), xf * Vector3(bx, BEAM - 0.04, z), 0.009, STEEL, 5)
		for e: float in [-1.0, 1.0]:
			for y: float in [TOP + 0.015, 1.95, 2.72, BEAM - 0.02]:
				_bl(p, xf, Vector3(e * (x - 0.01), y - 0.014, 0.845), Vector3(e * (x + 0.01), y + 0.014, z - 0.015), DARK, "zZ")
			for i in 3:
				_bar(m, xf * Vector3(e * x, TOP, 0.96 + 0.115 * i), xf * Vector3(e * x, BEAM, 0.96 + 0.115 * i), 0.009, STEEL, 5)
		var hinge := -x + 2.0 * x * 7.0 / 24.0
		for y: float in [1.55, 2.35, 3.1]:   # the gate's hinges
			_bar(m, xf * Vector3(hinge, y - 0.05, z + 0.022), xf * Vector3(hinge, y + 0.05, z + 0.022), 0.014, GOLD, 8)
			for e: float in [-1.0, 1.0]:
				_dome(m, xf * Vector3(hinge, y + 0.05 * e, z + 0.022), Vector3(0, e, 0), 0.014, GOLD, 8)
		_bl(m, xf, Vector3(0.58, 2.24, z + 0.004), Vector3(0.69, 2.42, z + 0.034), GOLD)
		_bl(FK.s(k, "hp_dial"), xf, Vector3(0.8, 2.95, z + 0.004), Vector3(1.4, 3.23, z + 0.016), Color(0.95, 0.92, 0.84, 1.0), "")
		_word(k, "KEEP WINGS", xf, Vector3(1.1, 3.14, z + 0.0175), 0.062, RED, 0.5)
		_word(k, "CLEAR", xf, Vector3(1.1, 3.035, z + 0.0175), 0.062, RED, 0.5)


# What the columns carry, up to the gallery: glands for the ram's rods and lamps under it, a line of gold letters round it.
static func _beam(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	_rect(p, _flat_down(BEAM), Rect2(-WALL.x, -WALL.y, WALL.x * 2.0, WALL.y * 2.0), 0.0, _by(BLUE, 0.9), Rect2(), 3.3)
	for e: Array in _sides():
		var xf := _on(e[0], e[1])
		_rect(p, xf, Rect2(-float(e[2]), BEAM, float(e[2]) * 2.0, 0.42), 0.0, NIGHT)
		if e[2] > 2.0:
			_word(k, "ONE STROKE, ONE HALO", xf, Vector3(0, 3.655, 0.002), 0.13, Color(0.95, 0.74, 0.36, 1.0), 1.5)
			for sg: float in [-1.0, 1.0]:
				_lamp(k, xf * Transform3D(Basis(), Vector3(sg * 1.44, 3.655, 0)), 0.06)
	_round(m, FOOT * 0.5, [[0.045, BEAM + 0.012, 0.5], [0.018, BEAM + 0.02, 0.8], [0.01, BEAM + 0.035, 0.9], [0.018, BEAM + 0.05, 0.8], [0.045, BEAM + 0.056, 0.5]], GOLD)
	var over := Basis(Vector3.RIGHT, PI)
	for e: Array in [[0.0, 0.13], [-0.85, 0.06], [0.85, 0.06]]:
		var r: float = e[1]
		FK.into(m, Transform3D(over, Vector3(e[0], BEAM, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[r * 1.9, 0.0, GOLD], [r * 1.9, 0.022], [r * 1.8, 0.03, null, true], [r * 1.12, 0.03, null, true], [r * 1.02, 0.0, null, true]], 20 if r > 0.1 else 12, 0.3, Callable(), Callable(), 0.0, 0.2))
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-0.95, 0.95]:
			FK.into(FK.s(k, "hp_dial"), Transform3D(over, Vector3(x, BEAM, z)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.085, 0.0, Color(1.0, 0.9, 0.68, 0.0)], [0.068, 0.04], [0.0, 0.056]], 10))
			FK.into(m, Transform3D(over, Vector3(x, BEAM, z)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.125, 0.0, GOLD], [0.118, 0.026], [0.082, 0.014]], 12))


# A warning lamp on a face: red glass in a gold collar. It flashes while the ram moves.
static func _lamp(k: Dictionary, xf: Transform3D, r: float) -> void:
	var up := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	FK.into(FK.s(k, "hp_metal"), up, func(t: SurfaceTool) -> void: FK.turn(t, [[r * 1.45, 0.0, GOLD], [r * 1.36, r * 0.3], [r * 0.97, r * 0.2]], 18))
	FK.into(FK.s(k, "hp_turn"), up, func(t: SurfaceTool) -> void: FK.turn(t, [[r, 0.0, _al(RED, 0.7)], [r * 0.88, r * 0.55], [r * 0.5, r * 0.88], [0.0, r]], 16, SH.LAMP * 10.0 + 0.3))


# The gallery: chequered plate, a fascia with a gold band, brackets with a halo in each spandrel, joists under the floor.
static func _gallery(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var full := Vector2(SIZE.x, SIZE.z) * 0.5
	var y := GALLERY
	_round(p, full, [[0.09, y - 0.15, 1.0], [0.09, y - 0.2, 0.6, true], [0.014, y - 0.2, 0.4, true], [0.014, y - 0.02, 0.3, true], [0.034, y, 0.2, true], [0.08, y, 0.7, true]], BLUE)
	_round(m, full, [[0.018, y - 0.125, 0.5], [0.004, y - 0.12, 0.8], [0.0, y - 0.1, 0.9], [0.004, y - 0.08, 0.8], [0.018, y - 0.075, 0.5]], GOLD)
	var plate := FK.s(k, "hp_plate")
	var o := full - Vector2.ONE * 0.08
	var i := WALL
	for r: Rect2 in [Rect2(-o.x, i.y, o.x * 2.0, o.y - i.y), Rect2(-o.x, -o.y, o.x * 2.0, o.y - i.y), Rect2(-o.x, -i.y, o.x - i.x, i.y * 2.0), Rect2(i.x, -i.y, o.x - i.x, i.y * 2.0)]:
		_rect(plate, _flat_up(y), r, 0.0, Color(0.4, 0.45, 0.51, 1.0))
		_rect(p, _flat_down(y - 0.15), r, 0.0, _by(CREAM, 0.94))
	# a bracket under each joist: [where on the wall, which way, its foot]
	var at := []
	for sg: float in [-1.0, 1.0]:
		for x: float in [-COLUMN.x, -1.0, 1.0, COLUMN.x]:
			at.append([Vector3(x, 0, sg * WALL.y), Vector3(0, 0, sg), 3.29 if absf(x) > 1.5 else 3.5])
		for z: float in [-COLUMN.y, COLUMN.y]:
			at.append([Vector3(sg * WALL.x, 0, z), Vector3(sg, 0, 0), 3.29])
	var high := y - 0.21
	for e: Array in at:
		var xf := _on(e[1], 0.0, e[0])
		var low: float = e[2]
		var far := 1.08
		_bl(p, xf, Vector3(-0.032, high, -0.01), Vector3(0.032, y - 0.14, full.x - WALL.x - 0.085), DARK, "yzZ")
		_bl(p, xf, Vector3(-0.045, low - 0.03, -0.01), Vector3(0.045, high + 0.004, 0.034), DARK, "yZ")
		var pts := []
		for j in 7:
			var a := PI * 0.5 * j / 6.0
			pts.append(xf * Vector3(0, low + 0.02 + (high - 0.015 - low - 0.02) * sin(a), 0.034 + (far - 0.034) * (1.0 - cos(a))))
		_strap(p, pts, xf.basis.x, 0.06, 0.036, BLUE)
		var r := (high - low) * 0.235
		_ring(m, xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, high - r - 0.014, 0.034 + r + 0.014)), r, Vector2(0.017, 0.017), GOLD, 18, 3)
	for sx: float in [-1.0, 1.0]:   # a joist to each corner
		for sz: float in [-1.0, 1.0]:
			var a := Vector3(sx * WALL.x, 0, sz * WALL.y)
			var b := Vector3(sx * (full.x - 0.09), 0, sz * (full.y - 0.09))
			_bl(p, _on((b - a).normalized(), 0.0, a), Vector3(-0.032, high + 0.004, -0.02), Vector3(0.032, y - 0.14, a.distance_to(b)), DARK, "yzZ")


# The rail: gold to lean on, two bars under it, a halo in every bay, and at the openings a taller post with one over it.
static func _rails(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var h := Vector2(SIZE.x, SIZE.z) * 0.5 - Vector2.ONE * 0.045
	var y := GALLERY
	var d := DOOR * 0.5 + 0.03
	for sg: float in [-1.0, 1.0]:
		for e: Array in [[1.024, 0.026, 8, GOLD], [0.55, 0.013, 4, STEEL], [0.15, 0.013, 4, STEEL]]:
			var pts: Array = [Vector3(h.x, y + e[0], sg * d)]
			for j in 4:
				var a := PI * 0.5 * j / 3.0
				pts.append(Vector3(h.x - 0.12 + 0.12 * cos(a), y + e[0], sg * (h.y - 0.12 + 0.12 * sin(a))))
			for j in 4:
				var a := PI * 0.5 * j / 3.0
				pts.append(Vector3(-h.x + 0.12 - 0.12 * sin(a), y + e[0], sg * (h.y - 0.12 + 0.12 * cos(a))))
			pts.append(Vector3(-h.x, y + e[0], sg * d))
			var r := []
			r.resize(pts.size())
			r.fill(e[1])
			FK.sweep(m, pts, r, e[3], e[2], 0.3, Vector3.UP)
		for x: float in [-2.24, -1.12, 0.0, 1.12, 2.24]:
			_post(k, Vector3(x, y, sg * h.y))
		for sx: float in [-1.0, 1.0]:
			_post(k, Vector3(sx * h.x, y, sg * 1.62))
			_post(k, Vector3(sx * (h.x - 0.036), y, sg * (h.y - 0.036)))
			# the opening's post: a halo over it
			var at := Vector3(sx * h.x, y, sg * d)
			_bl(p, Transform3D(Basis(), at), Vector3(-0.034, -0.01, -0.034), Vector3(0.034, 1.09, 0.034), DARK, "yY")
			_bl(m, Transform3D(Basis(), at), Vector3(-0.043, -0.01, -0.043), Vector3(0.043, 0.05, 0.043), GOLD, "")
			_bl(m, Transform3D(Basis(), at), Vector3(-0.043, 1.07, -0.043), Vector3(0.043, 1.1, 0.043), GOLD, "")
			_dome(m, at + Vector3(0, 1.1, 0), Vector3.UP, 0.036, GOLD, 12, 0.95)
			_ring(m, _flat_up(y + 1.17).translated(Vector3(at.x, 0, at.z)), 0.036, Vector2(0.007, 0.007), _al(GOLD, 0.8), 16, 4)
			_ring(m, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * h.x, y + 0.786, sg * 1.175)), 0.218, Vector2(0.012, 0.011), GOLD, 21, 3)
		for j in 4:
			_ring(m, Transform3D(Basis(), Vector3(-1.68 + 1.12 * j, y + 0.786, sg * h.y)), 0.218, Vector2(0.012, 0.011), GOLD, 21, 3)


static func _post(k: Dictionary, at: Vector3) -> void:
	var xf := Transform3D(Basis(), at)
	_bl(FK.s(k, "hp_paint"), xf, Vector3(-0.02, -0.01, -0.02), Vector3(0.02, 1.005, 0.02), DARK, "yY")
	_bl(FK.s(k, "hp_metal"), xf, Vector3(-0.038, -0.01, -0.038), Vector3(0.038, 0.014, 0.038), IRON, "")


# The works on the gallery: box columns at the corners, cream panels, the arched window for the gears, a frieze with the name.
static func _works_house(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var y0 := GALLERY + 0.15
	var y1 := 5.97
	_round(p, FOOT * 0.5, [[0.0, GALLERY - 0.01, 0.8], [0.0, y0 - 0.03, 0.5], [0.02, y0, 0.3, true], [0.045, y0, 0.6, true]], _by(DARK, 0.85))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_bx(p, Transform3D(), Vector3(sx * 1.85, y0 - 0.02, sz * 1.05), Vector3(sx * 2.194, y1, sz * 1.394), DARK, 0.012, 0.0, 1)
	for e: Array in _sides():
		var xf := _on(e[0], e[1])
		var half: float = e[2]
		if e[0] != Vector3.BACK:
			_rect(p, xf, Rect2(-half, y0 - 0.02, half * 2.0, y1 - y0 + 0.03), 0.0, BLUE)
		for sg: float in [-1.0, 1.0]:   # the corners' rivets
			for x: float in [half - 0.255, half - 0.02]:
				_rivets(m, xf * Vector3(sg * x, y0 + 0.13, 0.034), xf * Vector3(sg * x, y1 - 0.13, 0.034), xf.basis.z, 0.5, 0.02, GOLD)
		# the frieze, and the name on it
		_rect(p, xf, Rect2(-half - 0.01, y1 + 0.03, half * 2.0 + 0.02, 0.37), 0.01, NIGHT)
		if half > 2.0:
			_word(k, "THE GREAT PRESS", xf, Vector3(0, 6.185, 0.012), 0.225, Color(0.97, 0.76, 0.38, 1.0))
			for sg: float in [-1.0, 1.0]:
				_lamp(k, xf * Transform3D(Basis(), Vector3(sg * 1.86, 6.185, 0.01)), 0.075)
		else:
			_word(k, "HALO WORKS", xf, Vector3(0, 6.185, 0.012), 0.19, Color(0.97, 0.76, 0.38, 1.0))
	var g := FOOT * 0.5
	_round(m, g, [[0.045, y1 - 0.02, 0.5], [0.0, y1 - 0.012, 0.8], [-0.012, y1 + 0.01, 0.9], [0.0, y1 + 0.032, 0.8], [0.035, y1 + 0.042, 0.5]], GOLD)
	_round(p, g, [[0.035, 6.36, 0.8], [0.0, 6.385, 0.5], [-0.012, 6.41, 0.4], [-0.012, 6.425, 0.4, true], [-0.05, 6.425, 0.4, true], [-0.05, ROOF, 0.4, true], [-0.03, ROOF, 0.6, true]], BLUE)
	# front: the window, with a panel each side
	var front := _on(Vector3.BACK, WALL.y)
	_window(k, front, y0 - 0.02, y1 + 0.01)
	for sg: float in [-1.0, 1.0]:
		_panel(k, front, Vector2(sg * 1.41, 5.06), Vector2(0.72, 1.62), CREAM)
		_bar(m, front * Vector3(sg * 1.41, 4.14, 0.012), front * Vector3(sg * 1.41, 4.85, 0.012), 0.022, GOLD, 8)
		_dome(m, front * Vector3(sg * 1.41, 4.85, 0.012), Vector3.UP, 0.03, IRON, 12)
		_ring(m, front * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sg * 1.41, 4.6, 0.012)), 0.022, Vector2(0.014, 0.03), IRON, 10, 3)
	_dial(k, 3, "GRACE")
	_word(k, "PLENTY", front, Vector3(-1.41, 4.97, 0.007), 0.06, INK, 0.5)
	_handwheel(k, front * Transform3D(Basis(), Vector3(1.41, 5.34, 0.006)), 0.2, IRON)
	_word(k, "STEAM", front, Vector3(1.41, 4.97, 0.007), 0.06, INK, 0.5)
	# back: the big gauge over its pipes and valves
	var back := _on(Vector3.FORWARD, WALL.y)
	_panel(k, back, Vector2(0, 5.06), Vector2(2.2, 1.62), CREAM)
	_dial(k, 2, "GRACE")
	for sg: float in [-1.0, 1.0]:
		var bend := P.soften([back * Vector3(sg * 1.46, 5.97, 0.0), back * Vector3(sg * 1.46, 4.53, 0.0), back * Vector3(0.0, 4.53, 0.0)], 0.12, 3)
		var r := []
		r.resize(bend.size())
		r.fill(0.042)
		FK.sweep(m, bend, r, GOLD, 10, 0.3, Vector3.BACK, false)
		_handwheel(k, back * Transform3D(Basis(), Vector3(sg * 0.66, 4.53, 0.03)), 0.11, _al(RED, 0.3) if sg > 0.0 else IRON)
		_ring(m, back * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sg * 1.46, 5.3, 0.0)), 0.04, Vector2(0.014, 0.035), IRON, 10, 3)
		_ring(m, back * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sg * 0.3, 4.53, 0.0)), 0.04, Vector2(0.014, 0.035), IRON, 10, 3)
		_word(k, "LESS" if sg > 0.0 else "MORE", back, Vector3(sg * 0.66, 4.72, 0.007), 0.05, INK)
	# the two ends, where the bridges arrive: a winged halo
	for sg: float in [-1.0, 1.0]:
		var xf := _on(Vector3(sg, 0, 0), WALL.x)
		_panel(k, xf, Vector2(0, 5.06), Vector2(1.94, 1.62), CREAM)
		_wings(k, xf * Transform3D(Basis(), Vector3(0, 5.1, 0.005)))


# A halo between two wings, in gold, flat on a face.
static func _wings(k: Dictionary, xf: Transform3D) -> void:
	var m := FK.s(k, "hp_metal")
	_ring(m, xf * Transform3D(Basis(), Vector3(0, 0, 0.012)), 0.22, Vector2(0.032, 0.022), _al(GOLD, 0.8), 24, 6)
	for sg: float in [-1.0, 1.0]:
		for i in 7:
			var f := i / 6.0
			var a := lerpf(0.62, -0.42, f)
			var long := lerpf(0.66, 0.26, f * f * 0.8 + f * 0.2)
			var root_ := Vector3(sg * (0.262 + 0.012 * sin(f * PI)), lerpf(0.12, -0.13, f), 0.008)
			var tip := root_ + Vector3(sg * cos(a) * long, sin(a) * long, 0.0)
			var mid := root_.lerp(tip, 0.5) + Vector3(0, 0.05 * long / 0.6, 0)
			FK.sweep(m, [xf * root_, xf * (root_.lerp(mid, 0.55) + Vector3(0, 0.012, 0.004)), xf * (mid.lerp(tip, 0.4) + Vector3(0, 0.02, 0.004)), xf * tip],
					[Vector2(0.02, 0.014), Vector2(0.041, 0.021), Vector2(0.042, 0.02), Vector2(0.006, 0.008)], _al(GOLD, 0.5 + 0.05 * i), 4, 0.12 * i, xf.basis.y, false)


# The arched window in the front wall, and the niche behind it. Half its width, its sill, where its arch springs.
const NICHE := Vector3(0.88, 4.42, 5.0)
static func _window(k: Dictionary, xf: Transform3D, y0: float, y1: float) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var half := NICHE.x
	var n := 24
	_rect(p, xf, Rect2(-WALL.x, y0, WALL.x - half, y1 - y0), 0.0, BLUE)
	_rect(p, xf, Rect2(half, y0, WALL.x - half, y1 - y0), 0.0, BLUE)
	_rect(p, xf, Rect2(-half, y0, half * 2.0, NICHE.y - y0), 0.0, BLUE)
	var line := [Vector2(-half, NICHE.y), Vector2(-half, NICHE.z)]
	for i in range(1, n + 1):
		var a := PI - PI * i / n
		line.append(Vector2(cos(a) * half, NICHE.z + sin(a) * half))
	line.append(Vector2(half, NICHE.y))
	FK.grp(p, 0.3)
	for i in range(1, n + 1):
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		FK.quad(p, [xf * Vector3(a.x, a.y, 0), BLUE, a], [xf * Vector3(b.x, b.y, 0), BLUE, b], [xf * Vector3(b.x, y1, 0), BLUE, Vector2(b.x, y1)], [xf * Vector3(a.x, y1, 0), BLUE, Vector2(a.x, y1)], xf.basis.z)
	var deep := 0.34
	for i in line.size():   # (its reveal: a jamb, the arch, the other jamb, the sill)
		var a: Vector2 = line[i]
		var b: Vector2 = line[(i + 1) % line.size()]
		if i <= 1 or i > n:
			FK.grp(p, 0.5)
		var mid := Vector2(0, NICHE.z) - (a + b) * 0.5
		FK.quad(p, [xf * Vector3(a.x, a.y, 0), DARK, Vector2(0, a.y)], [xf * Vector3(b.x, b.y, 0), DARK, Vector2(0, b.y)], [xf * Vector3(b.x, b.y, -deep), NIGHT, Vector2(deep, b.y)], [xf * Vector3(a.x, a.y, -deep), NIGHT, Vector2(deep, a.y)], xf.basis * Vector3(mid.x, mid.y, 0))
	_rect(p, xf, Rect2(-half - 0.02, NICHE.y - 0.02, half * 2.0 + 0.04, NICHE.z + half - NICHE.y + 0.04), -deep, _by(CREAM, 0.62))
	# a gold band round it, a sill, and bars before the gears
	var o := half + 0.024
	var pts := [xf * Vector3(-o, NICHE.y - 0.01, 0.014), xf * Vector3(-o, NICHE.z, 0.014)]
	for i in range(1, n + 1):
		var a := PI - PI * i / n
		pts.append(xf * Vector3(cos(a) * o, NICHE.z + sin(a) * o, 0.014))
	pts.append(xf * Vector3(o, NICHE.y - 0.01, 0.014))
	_strap(m, pts, xf.basis.z, 0.05, 0.056, GOLD)
	_bl(m, xf, Vector3(-half - 0.09, NICHE.y - 0.06, -0.02), Vector3(half + 0.09, NICHE.y + 0.004, 0.046), GOLD)
	for i in 9:
		var x := -half + 2.0 * half * (i + 1) / 10.0
		_bar(m, xf * Vector3(x, NICHE.y, 0.0), xf * Vector3(x, NICHE.z + sqrt(half * half - x * x) + 0.01, 0.0), 0.009, _al(GOLD, 0.8), 6)
	# the plates the gears' shafts run in
	for e: Array in [[SH.A_AT, 0.2], [SH.B_AT, 0.14]]:
		var c: Vector3 = e[0]
		var r: float = e[1]
		FK.into(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x, c.y, WALL.y - deep)), func(t: SurfaceTool) -> void: FK.turn(t, [[r, 0.0, IRON], [r * 0.95, 0.03], [0.05, 0.035, null, true], [0.05, 0.1, null, true]], 20))


# Two gears that mesh, 30 teeth in gold and 18 in steel, their spokes painted: they turn with the ram, 3 to 5 as their teeth have it.
static func _gears(k: Dictionary) -> void:
	var st := FK.s(k, "hp_turn")
	var lean := atan2(SH.B_AT.y - SH.A_AT.y, SH.B_AT.x - SH.A_AT.x)
	_gear(st, SH.A_AT, 0.45, 30, lean, 6, GOLD, SH.GEAR_A * 10.0 + 0.3)
	_gear(st, SH.B_AT, 0.27, 18, lean + PI + PI / 18.0, 3, STEEL, SH.GEAR_B * 10.0 + 0.3)


# A gear, facing the front: r where its teeth meet the other's, a tooth at the angle `from`.
static func _gear(st: SurfaceTool, at: Vector3, r: float, teeth: int, from: float, spokes: int, col: Color, seed: float) -> void:
	var z0 := 1.085
	var z1 := 1.165
	var step := TAU / teeth
	var ri := r - 0.095
	var line := []
	for i in teeth:
		var a := from + step * i
		for e: Array in [[-0.26, r - 0.03], [-0.1, r + 0.024], [0.1, r + 0.024], [0.26, r - 0.03]]:
			line.append([a + step * e[0], e[1]])
	var pt := func(e: Array, rr: float, z: float) -> Array:
		return [at + Vector3(cos(e[0]) * rr, sin(e[0]) * rr, z), col, Vector2(float(e[0]) * r, z + rr)]
	var m := line.size()
	FK.grp(st, seed)
	for i in m:
		var a: Array = line[i]
		var b: Array = line[(i + 1) % m]
		FK.quad(st, pt.call(a, a[1], z1), pt.call(b, b[1], z1), pt.call(b, ri, z1), pt.call(a, ri, z1), Vector3.BACK)
	for i in m:
		var a: Array = line[i]
		var b: Array = line[(i + 1) % m]
		FK.grp(st, seed)
		var q := [pt.call(a, a[1], z0), pt.call(b, b[1], z0), pt.call(b, b[1], z1), pt.call(a, a[1], z1)]
		var d: Vector3 = (q[1][0] as Vector3) - q[0][0]
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3(d.y, -d.x, 0))
	FK.grp(st, seed)
	for i in range(0, m, 2):
		var a: Array = line[i]
		var b: Array = line[(i + 2) % m]
		FK.quad(st, pt.call(a, ri, z0), pt.call(b, ri, z0), pt.call(b, ri, z1), pt.call(a, ri, z1), Vector3(-cos(a[0]), -sin(a[0]), 0))
	for i in spokes:
		var bas := Basis(Vector3.BACK, from + TAU * i / spokes)
		_bl(st, Transform3D(bas, at + Vector3(0, 0, 1.125)), Vector3(ri * 0.24, -0.027, -0.022), Vector3(ri * 1.02, 0.027, 0.022), BLUE, "xXZ", seed)
	FK.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 0, 1.085)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 0.24, 0.0, GOLD], [r * 0.21, 0.1], [0.045, 0.1, null, true], [0.04, 0.12, STEEL, true], [0.0, 0.128]], 18, seed, Callable(), Callable(), 0.0, 0.3))


# The drum's section, front to back: [z, y].
static func _hood() -> Array:
	var out := [[1.0, 7.08], [0.845, 7.3], [0.72, 7.5], [0.655, 7.66]]
	for i in range(1, 16):
		var a := PI * i / 16.0
		out.append([cos(a) * 0.65, 7.66 + sin(a) * 0.65])
	for i in 4:
		out.append([-float(out[3 - i][0]), out[3 - i][1]])
	return out


# On top: a steep roof, the drum with a clock of a gauge front and back, the cylinder under its dome, and the crest.
static func _crown(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	_round(p, FOOT * 0.5, [[-0.03, ROOF, 0.6], [0.4, 7.08, 0.9], [0.5, 7.08, 1.0, true]], DARK)
	for sx: float in [-1.0, 1.0]:   # a gold cover over each hip
		for sz: float in [-1.0, 1.0]:
			FK.sweep(m, [Vector3(sx * 2.225, ROOF + 0.006, sz * 1.425), Vector3(sx * 1.8, 7.085, sz * 1.0)], [0.026, 0.026], GOLD, 6, 0.2, Vector3.RIGHT, false)
	_round(m, FOOT * 0.5, [[-0.034, ROOF - 0.004, 0.5], [-0.038, ROOF + 0.012, 0.8], [-0.03, ROOF + 0.03, 0.9], [-0.002, ROOF + 0.034, 0.5]], GOLD)
	_round(m, FOOT * 0.5, [[0.385, 7.05, 0.5], [0.372, 7.062, 0.8], [0.376, 7.09, 0.9], [0.41, 7.1, 0.6], [0.41, 7.07, 0.5]], GOLD)
	var hood := _hood()
	var x1 := 1.76
	F.run(p, hood, -x1, x1, BLUE, Transform3D(), true, 0.4)
	for x: float in [-1.68, -0.98, 0.98, 1.68]:
		var pts := []
		for i in hood.size():
			var a: Array = hood[maxi(i - 1, 0)]
			var b: Array = hood[mini(i + 1, hood.size() - 1)]
			var d := Vector2(float(b[0]) - a[0], float(b[1]) - a[1]).normalized()
			pts.append(Vector3(x, float(hood[i][1]) - d.x * 0.004, float(hood[i][0]) + d.y * 0.004))
		_strap(m, pts, Vector3.LEFT, 0.09, 0.03, GOLD, false)
		for i in range(1, hood.size() - 1, 3):
			var out: Vector3 = ((pts[i + 1] as Vector3) - pts[i - 1]).normalized().cross(Vector3.RIGHT)
			if out.dot((pts[i] as Vector3) - Vector3(x, 7.4, 0)) < 0.0:
				out = -out
			_dome(m, (pts[i] as Vector3) + out * 0.015, out, 0.018, _al(GOLD, 0.8), 8)
	# the two big gauges, each on a drum of its own
	for i in 2:
		FK.into(p, _on(SH.DIALS[i][1], 0.0, SH.DIALS[i][0]) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.42, -0.4, DARK], [0.42, -0.02], [0.37, -0.005, _al(DARK, 0.6), true]], 34, 0.3))
		_dial(k, i, "GRACE")
	# the cylinder, lagged in cream, and its dome
	FK.turn(m, [[0.64, 7.98, GOLD], [0.64, 8.34], [0.625, 8.355, null, true], [0.54, 8.355, null, true]], 38, 0.2, Callable(), Callable(), 0.0, 0.3)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		_dome(m, Vector3(cos(a) * 0.595, 8.355, sin(a) * 0.595), Vector3.UP, 0.024, STEEL, 6, 0.8)
	FK.turn(p, [[0.555, 8.35, CREAM], [0.555, 8.72]], 38, 0.6)
	FK.turn(m, [[0.54, 8.7, GOLD], [0.588, 8.725], [0.588, 8.765], [0.54, 8.79]], 38, 0.4, Callable(), Callable(), 0.0, 0.1)
	FK.turn(p, FK.curve([[0.55, 8.78, BLUE], [0.47, 8.94], [0.25, 9.06], [0.0, 9.09]], 2), 38, 0.2)
	FK.turn(m, [[0.08, 9.06, GOLD], [0.036, 9.115], [0.046, 9.15], [0.03, 9.18], [0.0, 9.19]], 14, 0.2)
	# a dome wants a halo: two thin stays, and it seems to float. It glows as the one in the die does
	for sx: float in [-1.0, 1.0]:
		var o := Vector3(sx, 0, 0)
		_bar(m, o * 0.5 + Vector3(0, 8.86, 0), o * 0.52 + Vector3(0, 9.46, 0), 0.0105, _al(GOLD, 0.8), 6)
	_ring(FK.s(k, "hp_turn"), _flat_up(9.5), 0.52, Vector2(0.058, 0.05), Color(1.0, 0.76, 0.34, 0.75), 40, 8, SH.HALO * 10.0 + 0.6)
	# steam pipes, up the drum and into the cylinder
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var path := P.soften([Vector3(sx * 0.72, 7.52, sz * 0.6), Vector3(sx * 0.72, 7.52, sz * 0.86), Vector3(sx * 0.72, 8.53, sz * 0.86), Vector3(sx * 0.3, 8.53, sz * 0.36)], 0.17, 3)
			var r := []
			r.resize(path.size())
			r.fill(0.055)
			FK.sweep(m, path, r, GOLD, 9, 0.3, Vector3.RIGHT, false)
			for y: float in [7.86]:
				_ring(m, _flat_up(y).translated(Vector3(sx * 0.72, 0, sz * 0.86)), 0.055, Vector2(0.02, 0.026), IRON, 12, 3)
	# whistles on the drum's back
	for sx: float in [-1.0, 1.0]:
		FK.into(m, Transform3D(Basis(), Vector3(sx * 1.32, 8.29, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.1, 0.0, IRON], [0.092, 0.04], [0.038, 0.05, null, true], [0.036, 0.13, null, true], [0.066, 0.155, _al(GOLD, 0.8), true], [0.05, 0.18], [0.068, 0.205, null, true], [0.068, 0.36], [0.05, 0.395], [0.0, 0.43]], 14, 0.3, Callable(), Callable(), 0.0, 0.5))


# The two flywheels, each a halo with spokes; the pits they turn in; their shaft.
static func _flywheels(k: Dictionary) -> void:
	var st := FK.s(k, "hp_turn")
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var sd := SH.WHEELS * 10.0 + 0.3
	for sg: float in [-1.0, 1.0]:
		var axle := Basis(Vector3.BACK, -PI * 0.5 * sg)   # (the lathe's y, turned to look out)
		FK.into(st, Transform3D(axle, Vector3(sg * 1.95, SH.WHEEL_Y, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.965, -0.09, GOLD], [1.05, -0.08, null, true], [1.05, 0.08, null, true], [0.965, 0.09, null, true]], 44, sd, Callable(), Callable(), 0.0, 0.3)
			FK.turn(t, [[0.965, 0.09, BLUE], [0.95, 0.055], [0.87, 0.045, null, true], [0.87, -0.045, null, true], [0.965, -0.09, null, true]], 44, sd, Callable(), Callable(), 0.0, 0.3)
			FK.turn(t, [[0.17, -0.1, GOLD], [0.16, 0.085], [0.095, 0.095, null, true], [0.075, 0.13, null, true], [0.0, 0.142]], 24, sd, Callable(), Callable(), 0.0, 0.3)
			for i in 8:
				var b := Basis(Vector3.UP, TAU * i / 8.0)
				FK.sweep(t, [b * Vector3(0.14, 0, 0), b * Vector3(0.4, 0, 0.055), b * Vector3(0.66, 0, 0.055), b * Vector3(0.885, 0, 0)], [Vector2(0.05, 0.034), Vector2(0.036, 0.026), Vector2(0.036, 0.026), Vector2(0.052, 0.034)], CREAM, 6, sd, b.z, false))
		# the pit's curb, let into the roof
		_bx(p, Transform3D(), Vector3(sg * 1.79, ROOF + 0.02, -0.9), Vector3(sg * 2.115, 7.0, 0.9), DARK, 0.014, 0.0, 2)
		_rect(p, _flat_up(7.005), _span(sg * 1.835, sg * 2.065, -0.86, 0.86), 0.0, Color(0.035, 0.045, 0.06, 1.0))
		_bl(m, Transform3D(), Vector3(sg * 2.09, 6.93, -0.915), Vector3(sg * 2.13, 7.012, 0.915), GOLD, "")
		_rivets(m, Vector3(sg * 2.115, 6.78, -0.8), Vector3(sg * 2.115, 6.78, 0.8), Vector3(sg, 0, 0), 0.2, 0.019, GOLD, 8)
		# the bearing it runs in
		FK.into(m, Transform3D(axle, Vector3(sg * 1.75, SH.WHEEL_Y, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.34, 0.0, IRON], [0.33, 0.035], [0.18, 0.04, GOLD, true], [0.17, 0.095, null, true]], 26))


# The steam: puffs folded up in four nozzles by the die and in the two whistles. [where, which way, how far, how many]
static func _puffs(k: Dictionary) -> void:
	var st := FK.s(k, "hp_steam")
	var from := []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			from.append([_nozzle(sx, sz) * Vector3(0, 0.2, 0), _nozzle(sx, sz).basis.y, 0.6, 13])
		from.append([Vector3(sx * 1.32, 8.7, 0), Vector3(sx * 0.3, 0.9, 0.1 * sx), 0.5, 11])
	for i in from.size():
		var e: Array = from[i]
		var way: Vector3 = (e[1] as Vector3).normalized()
		for j: int in e[3]:
			FK.grp(st, fposmod((j + 0.5) / e[3] + 0.0137 * i, 0.999))
			var q := []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append([(e[0] as Vector3) + Vector3(c.x, c.y, 0) * 0.01, Color(way.x * 0.5 + 0.5, way.y * 0.5 + 0.5, way.z * 0.5 + 0.5, e[2]), c])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)


# ---------------------------------------------------------------- the ram

# About its own origin, the middle of the punch's face; its rods reach up into the works even at the bottom of the stroke.
static func ram(k: Dictionary) -> void:
	var p := FK.s(k, "hp_paint")
	var m := FK.s(k, "hp_metal")
	var g := 0.054
	# the punch: the die's recess again, upside down
	var prof := [[0.0, 0.0, _al(STEEL, 0.4)], [HALO_R - g, 0.0, null, true]]
	for i in range(1, 7):
		var a := PI - PI * i / 6.0
		prof.append([HALO_R + cos(a) * g, sin(a) * g * 0.9, _by(_al(STEEL, 0.8), 0.75), i == 1])
	prof.append_array([[0.55, 0.0, _al(STEEL, 0.4), true], [0.57, 0.02, null, true], [0.57, 0.12, null, true], [0.62, 0.13, null, true], [0.62, 0.27]])
	FK.turn(m, prof, 40, 0.2, Callable(), Callable(), 0.0, 1.2)
	FK.turn(m, [[0.614, 0.16, GOLD], [0.64, 0.19], [0.614, 0.22]], 40, 0.4)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		_dome(m, Vector3(cos(a) * 0.569, 0.075, sin(a) * 0.569), Vector3(cos(a), 0, sin(a)), 0.021, IRON, 8, 0.9)
	# the slide
	var y0 := 0.26
	var y1 := 0.68
	_bx(p, Transform3D(), Vector3(-1.33, y0, -0.62), Vector3(1.33, y1, 0.62), BLUE, 0.03)
	_bx(p, Transform3D(), Vector3(-0.8, y1 - 0.01, -0.5), Vector3(0.8, y1 + 0.055, 0.5), DARK, 0.012)
	for sg: float in [-1.0, 1.0]:
		var xf := _on(Vector3(0, 0, sg), 0.62)
		_panel(k, xf, Vector2(0, 0.47), Vector2(1.9, 0.3), DARK, 0.028)
		_letters(m, "GENTLY", xf, Vector3(0, 0.468, 0.0075), 0.15, Color(0.97, 0.9, 0.74, 0.2))
		for e: float in [-1.0, 1.0]:
			for x: float in [1.06, 1.23]:
				_rivets(m, xf * Vector3(e * x, 0.36, 0), xf * Vector3(e * x, 0.58, 0), xf.basis.z, 0.11, 0.02, GOLD)
			# shoes that run on the rails, one each side of either
			_bl(m, Transform3D(), Vector3(sg * 1.31, y0 + 0.03, e * 0.142), Vector3(sg * 1.445, y1 - 0.03, e * 0.3), _al(GOLD, 0.35), "X" if sg > 0.0 else "x")
	# its rods
	_bar(m, Vector3(0, y1 + 0.04, 0), Vector3(0, 2.05, 0), 0.13, _al(STEEL, 0.9), 24)
	FK.turn(m, [[0.21, y1 + 0.05, GOLD], [0.2, y1 + 0.08], [0.125, y1 + 0.085, null, true]], 24, 0.3)
	for sg: float in [-1.0, 1.0]:
		_bar(m, Vector3(sg * 0.85, y1 - 0.01, 0), Vector3(sg * 0.85, 2.05, 0), 0.06, _al(STEEL, 0.9), 16)
		FK.into(m, Transform3D(Basis(), Vector3(sg * 0.85, y1, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.1, -0.005, IRON], [0.095, 0.072], [0.055, 0.078, null, true]], 16))


# ---------------------------------------------------------------- what is solid

# [[shape, where, is it glass], ...]
static func solids() -> Array:
	var out := []
	var hx := FOOT.x * 0.5
	var hz := FOOT.y * 0.5
	var c := CRAWL.x * 0.5
	out.append(_box(-hx, hx, 0.0, CRAWL.y, -hz, -c))
	out.append(_box(-hx, -c, 0.0, CRAWL.y, c, hz))
	out.append(_box(c, hx, 0.0, CRAWL.y, c, hz))
	out.append(_box(-hx + 0.02, hx - 0.02, CRAWL.y, TOP, -hz + 0.02, hz - 0.02))
	# the columns, the walls between them with their sloping foot, the beam
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var y := CylinderShape3D.new()
			y.radius = 0.24
			y.height = BEAM - TOP
			out.append([y, Vector3(sx * COLUMN.x, (TOP + BEAM) * 0.5, sz * COLUMN.y)])
		out.append(_box(sx * 1.5, sx * 2.0, TOP, BEAM, -0.86, 0.86))
		out.append(_hull([Vector3(2.16 * sx, TOP, 0.8), Vector3(1.98 * sx, TOP + 0.33, 0.8), Vector3(1.9 * sx, TOP, 0.8)], Vector3(0, 0, -1.6)))
	out.append(_box(-WALL.x, WALL.x, BEAM, GALLERY - 0.2, -WALL.y, WALL.y))
	# the guard round the die, all of it: solid to whoever comes near, and the camera looks past
	var guard := _box(-1.55, 1.55, TOP, BEAM, -1.34, 1.34)
	guard.append(true)
	out.append(guard)
	# the gallery and its rail
	var full := Vector2(SIZE.x, SIZE.z) * 0.5
	out.append(_box(-full.x, full.x, GALLERY - 0.2, GALLERY, -full.y, full.y))
	for e: Array in [[1.05, 0.055], [0.565, 0.03], [0.165, 0.03]]:
		var y1: float = GALLERY + e[0]
		var y0: float = y1 - e[1]
		for sg: float in [-1.0, 1.0]:
			out.append(_box(-full.x + 0.015, full.x - 0.015, y0, y1, sg * (full.y - 0.075), sg * (full.y - 0.015)))
			for sx: float in [-1.0, 1.0]:
				out.append(_box(sx * (full.x - 0.075), sx * (full.x - 0.015), y0, y1, sg * DOOR * 0.5, sg * (full.y - 0.075)))
	# the works, their roof, and what stands on it
	out.append(_box(-hx, hx, GALLERY, ROOF, -hz, hz))
	var roof := []
	for sz: float in [-1.0, 1.0]:
		roof.append_array([Vector3(2.23, ROOF, 1.43 * sz), Vector3(-2.23, ROOF, 1.43 * sz), Vector3(1.8, 7.08, 1.0 * sz), Vector3(-1.8, 7.08, 1.0 * sz)])
	out.append(_hull(roof))
	var drum := []
	for e: Array in _hood():
		drum.append(Vector3(-1.76, e[1], e[0]))
	out.append(_hull(drum, Vector3(3.52, 0, 0)))
	for sx: float in [-1.0, 1.0]:
		var wheel := []
		for i in 24:
			var a := TAU * i / 24.0
			wheel.append(Vector3(sx * 1.79, SH.WHEEL_Y + cos(a) * 1.05, sin(a) * 1.05))
		for z: float in [-0.9, 0.9]:   # (and the pit it turns in)
			wheel.append_array([Vector3(sx * 1.79, 6.6, z), Vector3(sx * 1.79, 7.0, z)])
		out.append(_hull(wheel, Vector3(sx * 0.3, 0, 0)))
	var clock := []
	for i in 16:
		clock.append(SH.DIALS[1][0] + Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0.0) * 0.41)
	out.append(_hull(clock, SH.DIALS[0][0] - SH.DIALS[1][0]))
	var up := CylinderShape3D.new()
	up.radius = 0.6
	up.height = 0.8
	out.append([up, Vector3(0, 8.4, 0)])
	var dome := []
	for i in 16:
		var a := TAU * i / 16.0
		for e: Array in [[0.56, 8.78], [0.43, 8.98], [0.25, 9.06]]:
			dome.append(Vector3(cos(a) * e[0], e[1], sin(a) * e[0]))
	dome.append(Vector3(0, 9.19, 0))
	out.append(_hull(dome))
	var crest := CylinderShape3D.new()
	crest.radius = 0.575
	crest.height = 0.1
	out.append([crest, Vector3(0, 9.5, 0)])
	return out


static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5]


# What these points span, and the same again moved by `on`.
static func _hull(pts: Array, on := Vector3.ZERO) -> Array:
	var all := PackedVector3Array()
	for p: Vector3 in pts:
		all.append(p)
		if on != Vector3.ZERO:
			all.append(p + on)
	var mid := Vector3.ZERO
	for p in all:
		mid += p / all.size()
	for i in all.size():
		all[i] -= mid
	var c := ConvexPolygonShape3D.new()
	c.points = all
	return [c, mid]
