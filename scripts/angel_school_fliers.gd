# The angel school's fliers upstairs, alive (Ted, Dec 14: "can the little cherubs and or clouds shoot them with
# arrows/lightning?... let them randomly circle about, and just within a certain radius, they stop for a second and
# shoot the demon and continue on like a [mindless] ghast... All just fun particle effects"). One of these per
# school, in a game only. It flies the school's own copy of the fliers' shader (angel_school_extras.gd) on clocks of
# its own: each flier speeds up and slows down at random and now and then hangs in the air, still on its loop (the
# loops are the ones checked clear of the walls, lamps and heads). When THIS screen's own player is a demon in plain
# demon form (not a prop, not invisible) upstairs in the classroom, a flier near it stops, turns, and the cherubs shoot
# a little gold arrow (one out of its trumpet), the clouds a small soft bolt of lightning; then it flies on.
#
# Looks only: no damage, nothing sent, nothing decided. And it only ever looks at its own player, so an angel's game
# never aims at anything: a disguised demon is never singled out on anyone's screen (CLAUDE.md's anti-cheat promise).
# No particles: the arrow is a mesh, the bolt a ribbon rebuilt per shot, the sparkle a MultiMesh moved by its shader.
# Nothing flashes: the bolt eases up over a quarter second and fades over more than half a second, never full white.
# Every number here is a first guess for the playtest.
extends Node3D

const Ways = preload("res://scripts/angel_school_ways.gd")
const Sfx = preload("res://scripts/sfx.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")

const RADIUS := 5.0          # how near a flier must be to take a shot (metres)
const COOLDOWN := [5.0, 9.0] # a flier's rest between shots (seconds)
const GAP := 1.1             # the whole room's least gap between two shots
const ROOM := [-2.52, 5.75, -4.75, 3.25, 3.5, 6.75]   # the upstairs classroom (building space: x, z, feet's y)
const SLOW := 0.35           # a shot's timeline: the flier slows to a stop by here...
const FIRE := 0.6            # ...shoots here...
const HOLD := 1.15           # ...turns back from here...
const DONE := 1.6            # ...and is flying on by here
const ARROW_SPEED := 8.0
const BOLT := [0.25, 0.25, 0.6]   # the bolt's ease up, hold and fade (seconds)

var _rng := RandomNumberGenerator.new()
var _main: Node = null
var _mats: Array = []        # this school's own copies of "ax_fly" / "ax_cloud"
var _ready_mats := false
var _clock := PackedFloat32Array([0, 0, 0, 0])
var _speed := PackedFloat32Array([1, 1, 1, 1])
var _want := PackedFloat32Array([1, 1, 1, 1])
var _wander := PackedFloat32Array([0, 0, 0, 0])   # time to the next change of pace
var _shot := PackedFloat32Array([-1, -1, -1, -1])  # time into a shot, -1 none
var _fired := [false, false, false, false]
var _cool := PackedFloat32Array([2, 3, 4, 5])
var _aim := Vector4.ZERO
var _rtime := 0.0
var _gap := 0.0
var _target := Vector3.ZERO  # (building space)
var _has_target := false
var _demo := false           # (a preview tool's pretend demon: demo())
var _fx: Array = []          # flying arrows, bolts, sparkles: [kind, node, age, ...]

static var _sounds := {}
static var _sounds_started := false
static var _arrow_mesh: ArrayMesh = null
static var _mat_cache := {}


func _ready() -> void:
	_rng.seed = 90210 + get_instance_id() % 1000
	for i in 4:
		_clock[i] = _rng.randf_range(0.0, 600.0)
		_wander[i] = _rng.randf_range(1.0, 4.0)
	_rtime = fmod(Time.get_ticks_msec() / 1000.0, 3600.0)
	var tree := get_tree()
	_main = tree.current_scene if tree != null else null
	if not _in_game():
		set_process(false)
		return
	_warm_sounds()


func _in_game() -> bool:
	return _main != null and "player" in _main and "mode" in _main and str(_main.get("mode")) != "menu"


# This school's own materials for its fliers (found where HollowBuildings and Perf put the dressing's surfaces).
func _take_materials() -> void:
	_ready_mats = true
	var b := get_parent()
	if b == null:
		return
	var swap := {}
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if not (m is ShaderMaterial) or not ((m as ShaderMaterial).get_shader_parameter("fly") == true):
				continue
			if not swap.has(m):
				var dup := (m as ShaderMaterial).duplicate() as ShaderMaterial
				dup.set_shader_parameter("own_clock", true)
				swap[m] = dup
				_mats.append(dup)
			mi.set_surface_override_material(s, swap[m])


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	if not _ready_mats:
		_take_materials()
	_rtime = fmod(_rtime + delta, 3600.0)
	if not _demo:
		_has_target = _find_target()
	_gap = maxf(_gap - delta, 0.0)
	var aims := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		_cool[i] = maxf(_cool[i] - delta, 0.0)
		if _shot[i] >= 0.0:
			aims[i] = _step_shot(i, delta)
		else:
			_wander_step(i, delta)
			if _has_target and _cool[i] <= 0.0 and _gap <= 0.0 and flier_at(i).distance_to(_chest()) < RADIUS:
				_shot[i] = 0.0
				_fired[i] = false
				_gap = GAP
		_clock[i] = fmod(_clock[i] + delta * _speed[i], 3600.0)
	_aim = Vector4(aims[0], aims[1], aims[2], aims[3])
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("fclock", Vector4(_clock[0], _clock[1], _clock[2], _clock[3]))
		m.set_shader_parameter("rclock", _rtime)
		m.set_shader_parameter("aim", _aim)
		m.set_shader_parameter("target", _chest())
	_step_fx(delta)


# Pace: now and then a new speed for a while (0.55 to 1.45 of its usual), or a hover of a second or two.
func _wander_step(i: int, delta: float) -> void:
	_wander[i] -= delta
	if _wander[i] <= 0.0:
		if _rng.randf() < 0.18:
			_want[i] = 0.0
			_wander[i] = _rng.randf_range(0.8, 1.8)
		else:
			_want[i] = _rng.randf_range(0.55, 1.45)
			_wander[i] = _rng.randf_range(2.5, 6.0)
	_speed[i] = move_toward(_speed[i], _want[i], delta * 0.6)


# One shot's moment: slow to a stop, turn to face the demon, shoot, hold, turn back, fly on. Returns the turn (0..1).
func _step_shot(i: int, delta: float) -> float:
	var t := _shot[i] + delta
	_shot[i] = t
	if t < SLOW:
		_speed[i] = move_toward(_speed[i], 0.0, delta * 4.0)
	elif t < HOLD:
		_speed[i] = 0.0
	else:
		_speed[i] = move_toward(_speed[i], 1.0, delta * 2.5)
	if not _fired[i] and t >= FIRE:
		_fired[i] = true
		if _has_target:   # (gone into a prop or vanished meanwhile: no shot)
			_shoot(i)
	if t >= DONE:
		_shot[i] = -1.0
		_cool[i] = _rng.randf_range(COOLDOWN[0], COOLDOWN[1])
		_want[i] = 1.0
		return 0.0
	var up := smoothstep(0.1, 0.5, t)
	var down := 1.0 - smoothstep(HOLD, DONE - 0.05, t)
	return minf(up, down)


# This screen's own player, if it's a demon in plain demon form upstairs in this school: its chest in building space.
# Never anyone else (an angel's screen never aims at a thing), never a prop, never while invisible.
func _find_target() -> bool:
	if _main == null:
		return false
	var st = _main.get("state")
	if st == null or not (int(st) == 1 or int(st) == 2):   # (main.State: HIDING, HUNTING)
		return false
	var p = _main.get("player")
	if p == null or not is_instance_valid(p) or not (p is Node3D) or not (p as Node3D).is_inside_tree() or not (p as Node3D).visible:
		return false
	if str(p.get("role")) != "demon" or str(p.get("possessed_type")) != "" or float(p.get("vanish_time")) > 0.0:
		return false
	var h = p.get("_form_height")
	var feet: Vector3 = global_transform.affine_inverse() * (p as Node3D).global_position
	if feet.x < ROOM[0] or feet.x > ROOM[1] or feet.z < ROOM[2] or feet.z > ROOM[3] or feet.y < ROOM[4] or feet.y > ROOM[5]:
		return false
	_target = feet + Vector3.UP * (0.62 * (float(h) if h != null else 1.2))
	return true


func _chest() -> Vector3:
	return _target


# Where flier i is now (building space), as its shader draws it.
func flier_at(i: int) -> Vector3:
	return Ways.path_at(i, _clock[i])


# ---------------------------------------------------------------- the shots

func _shoot(i: int) -> void:
	var cherub: bool = float(Ways.PATHS[i][13]) > 0.5
	var from := flier_at(i)
	var to := _chest()
	var dir := (to - from).normalized()
	if cherub:
		var start := from + dir * 0.14 + Vector3.UP * 0.05
		var a := MeshInstance3D.new()
		a.mesh = arrow_mesh()
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(a)
		var dist := start.distance_to(to)
		_fx.append({"kind": "arrow", "node": a, "age": 0.0, "from": start, "to": to, "life": maxf(dist / ARROW_SPEED, 0.18), "arc": 0.08 * dist})
		_play("toot" if i == 1 else "twang", start)
	else:
		var start := from + Vector3.DOWN * 0.07
		var b := MeshInstance3D.new()
		b.mesh = _bolt_mesh(start, to)
		var m := (bolt_material() as ShaderMaterial).duplicate() as ShaderMaterial
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_fx.append({"kind": "bolt", "node": b, "age": 0.0, "mat": m, "to": to})
		_play("zap", start)


func _step_fx(delta: float) -> void:
	for f: Dictionary in _fx.duplicate():
		f["age"] = float(f["age"]) + delta
		var age: float = f["age"]
		var n: Node3D = f["node"]
		match f["kind"]:
			"arrow":
				var u := clampf(age / float(f["life"]), 0.0, 1.0)
				var p := _arc(f, u)
				var ahead := _arc(f, minf(u + 0.02, 1.0)) - p
				if ahead.length() < 0.0001:
					ahead = (f["to"] as Vector3) - (f["from"] as Vector3)
				n.position = p
				n.basis = _facing(ahead.normalized()).scaled(Vector3.ONE * 1.4)   # (31 cm: readable across the room)
				if u >= 1.0:
					_sparkle(f["to"], Color(1.0, 0.85, 0.4))
					_play("ting", f["to"])
					_end(f)
			"bolt":
				var e := smoothstep(0.0, BOLT[0], age) * (1.0 - smoothstep(BOLT[0] + BOLT[1], BOLT[0] + BOLT[1] + BOLT[2], age))
				(f["mat"] as ShaderMaterial).set_shader_parameter("glow", e)
				if not f.has("hit") and age > BOLT[0]:
					f["hit"] = true
					_sparkle(f["to"], Color(0.7, 0.85, 1.0))
				if age > BOLT[0] + BOLT[1] + BOLT[2]:
					_end(f)
			"sparkle":
				(f["mat"] as ShaderMaterial).set_shader_parameter("age", age)
				if age > 0.9:
					_end(f)


func _end(f: Dictionary) -> void:
	_fx.erase(f)
	if is_instance_valid(f["node"]):
		(f["node"] as Node).queue_free()


func _arc(f: Dictionary, u: float) -> Vector3:
	return (f["from"] as Vector3).lerp(f["to"], u) + Vector3.UP * sin(u * PI) * float(f["arc"])


static func _facing(fwd: Vector3) -> Basis:
	var side := fwd.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	return Basis(side, (-fwd).cross(side).normalized(), -fwd)   # (the arrow's tip is its -z)


# A little gold arrow, 22 cm: a shaft, a heart for a head (it is the angel school), white fletching. Its tip at -z.
static func arrow_mesh() -> ArrayMesh:
	if _arrow_mesh != null:
		return _arrow_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gold := Color(0.95, 0.76, 0.32)
	var white := Color(0.98, 0.97, 0.93)
	var pink := Color(0.98, 0.45, 0.6)
	var sides := 5
	for k in sides:   # the shaft
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := Vector3(cos(a0), sin(a0), 0) * 0.0035
		var p1 := Vector3(cos(a1), sin(a1), 0) * 0.0035
		_tri(st, p0 + Vector3(0, 0, -0.1), p1 + Vector3(0, 0, -0.1), p1 + Vector3(0, 0, 0.12), gold)
		_tri(st, p0 + Vector3(0, 0, -0.1), p1 + Vector3(0, 0, 0.12), p0 + Vector3(0, 0, 0.12), gold)
	# the heart: two lobes and a point, as a flat diamond-ish shape in both planes
	for pl: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		var o := Vector3(0, 0, -0.1)
		var pts := [o + Vector3(0, 0, -0.04), o + pl * 0.012 + Vector3(0, 0, -0.004), o + pl * 0.018 + Vector3(0, 0, 0.008),
				o + pl * 0.009 + Vector3(0, 0, 0.012), o + Vector3(0, 0, 0.004), o - pl * 0.009 + Vector3(0, 0, 0.012),
				o - pl * 0.018 + Vector3(0, 0, 0.008), o - pl * 0.012 + Vector3(0, 0, -0.004)]
		for j in range(1, pts.size() - 1):
			_tri(st, pts[0], pts[j], pts[j + 1], pink)
			_tri(st, pts[0], pts[j + 1], pts[j], pink)
	# the fletching: three white vanes
	for k in 3:
		var a := TAU * k / 3.0
		var d := Vector3(cos(a), sin(a), 0)
		var q := [Vector3(0, 0, 0.07), Vector3(0, 0, 0.12), d * 0.016 + Vector3(0, 0, 0.125), d * 0.012 + Vector3(0, 0, 0.08)]
		_tri(st, q[0], q[1], q[2], white)
		_tri(st, q[0], q[2], q[3], white)
		_tri(st, q[0], q[2], q[1], white)
		_tri(st, q[0], q[3], q[2], white)
	st.generate_normals()
	_arrow_mesh = st.commit()
	_arrow_mesh.surface_set_material(0, arrow_material())
	return _arrow_mesh


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for p: Vector3 in [a, b, c]:
		st.set_color(col)
		st.add_vertex(p)


# The bolt: a jagged line from the cloud to the demon, a ribbon each way across it (so it shows from any side),
# kinked at random (its own numbers), the soft core in the shader. UV.x along, UV.y across (-1..1).
func _bolt_mesh(a: Vector3, b: Vector3) -> ArrayMesh:
	var n := 9
	var pts := [a]
	var d := b - a
	var side := d.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var side2 := d.cross(side).normalized()
	for k in range(1, n):
		var u := float(k) / n
		var off := 0.09 * sin(u * PI) * minf(d.length() / 3.0, 1.0)
		pts.append(a + d * u + side * _rng.randf_range(-off, off) + side2 * _rng.randf_range(-off, off))
	pts.append(b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for across: Vector3 in [side, side2]:
		for k in n:
			var p0: Vector3 = pts[k]
			var p1: Vector3 = pts[k + 1]
			var w0 := 0.045 * (1.0 - 0.5 * float(k) / n)
			var w1 := 0.045 * (1.0 - 0.5 * float(k + 1) / n)
			var q := [[p0 - across * w0, Vector2(float(k) / n, -1)], [p1 - across * w1, Vector2(float(k + 1) / n, -1)],
					[p1 + across * w1, Vector2(float(k + 1) / n, 1)], [p0 + across * w0, Vector2(float(k) / n, 1)]]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				for e: int in t:
					st.set_uv(q[e][1])
					st.add_vertex(q[e][0])
	return st.commit()


# A burst of little stars where a shot lands: a MultiMesh of eight billboards flown out and faded by the shader.
func _sparkle(at: Vector3, col: Color) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.06
	mm.mesh = q
	mm.instance_count = 8
	for k in 8:
		var dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 1.0), _rng.randf_range(-1, 1)).normalized()
		mm.set_instance_transform(k, Transform3D.IDENTITY)
		mm.set_instance_custom_data(k, Color(dir.x * 0.5 + 0.5, dir.y * 0.5 + 0.5, dir.z * 0.5 + 0.5, _rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := (sparkle_material() as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("tint", col)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	mi.position = at
	add_child(mi)
	_fx.append({"kind": "sparkle", "node": mi, "age": 0.0, "mat": m})


# ---------------------------------------------------------------- materials (fx_warmup.gd draws each once)

static func materials() -> Array:
	return [arrow_material(), bolt_material(), sparkle_material()]


static func _shader_mat(key: String, code: String) -> ShaderMaterial:
	if not _mat_cache.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		var m := ShaderMaterial.new()
		m.shader = sh
		_mat_cache[key] = m
	return _mat_cache[key]


static func arrow_material() -> Material:
	return _shader_mat("arrow", """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	bool gold = COLOR.b < 0.5;
	ALBEDO = c;
	METALLIC = gold ? 0.7 : 0.0;
	ROUGHNESS = gold ? 0.3 : 0.7;
	EMISSION = c * 0.25;
}
""")


static func bolt_material() -> Material:
	return _shader_mat("bolt", """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float glow = 0.0;   // (0..1, eased by the watch: never a sudden flash)
void fragment() {
	float x = abs(UV.y);
	float core = exp(-x * x * 9.0);
	float hot = exp(-x * x * 60.0);
	vec3 c = vec3(0.55, 0.7, 1.0) * core * 0.7 + vec3(0.9, 0.95, 1.0) * hot * 0.4;
	ALBEDO = c * glow;
}
""")


static func sparkle_material() -> Material:
	return _shader_mat("sparkle", """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform float age = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.4);
varying float fade;
void vertex() {
	vec3 dir = INSTANCE_CUSTOM.rgb * 2.0 - 1.0;
	float k = INSTANCE_CUSTOM.a;
	float t = clamp(age / 0.9, 0.0, 1.0);
	vec3 at = dir * (1.0 - pow(1.0 - t, 2.0)) * (0.25 + 0.15 * k) + vec3(0.0, -0.1 * t * t, 0.0);
	vec3 cx = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 cy = normalize(INV_VIEW_MATRIX[1].xyz);
	float s = (1.0 - t) * (0.6 + 0.5 * k);
	VERTEX = at + (cx * VERTEX.x + cy * VERTEX.y) * s;
	fade = (1.0 - t) * smoothstep(0.0, 0.08, age);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float star = max(exp(-abs(p.x) * 14.0) * exp(-abs(p.y) * 3.0), exp(-abs(p.y) * 14.0) * exp(-abs(p.x) * 3.0));
	float a = (star + exp(-r * r * 12.0) * 0.6) * fade;
	ALBEDO = tint * a * 0.7;
}
""")


# ---------------------------------------------------------------- sounds (quiet; made once, off the main thread)

func _warm_sounds() -> void:
	if _sounds_started:
		return
	_sounds_started = true
	BgTasks.add(func():
		var made := {
			"twang": Sfx.tone([[392.0, 0.5], [784.0, 0.15]], 0.3, 0.07, 0.004, 3.0, 0.35, 0.92),
			"toot": Sfx.tone([[523.0, 0.45], [1046.0, 0.2], [1569.0, 0.08]], 0.32, 0.06, 0.03, 6.0, 0.15, 1.04),
			"ting": Sfx.tone([[1318.0, 0.45], [1975.0, 0.2]], 0.45, 0.05, 0.006, 4.0),
			"zap": _make_zap(),
		}
		_store_sounds.call_deferred(made), "angel school flier sounds")


static func _store_sounds(made: Dictionary) -> void:
	_sounds.merge(made)


# A soft electric fizz: crackling noise under a gentle swell and fade, low-passed (no sharp crack).
static func _make_zap() -> AudioStreamWAV:
	var rate := Sfx.RATE
	var n := int(rate * 0.6)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7070
	var lp := 0.0
	var lp2 := 0.0
	var spark := 0.0
	for i in n:
		var t := float(i) / rate
		var env := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.25, 0.6, t))
		if rng.randf() < 0.004:
			spark = 1.0
		spark *= 0.993
		var w := rng.randf_range(-1.0, 1.0) * (0.35 + 0.65 * spark)
		lp += (w - lp) * 0.25
		lp2 += (lp - lp2) * 0.35
		var hum := sin(TAU * 120.0 * t) * 0.15
		data.encode_s16(i * 2, int(clampf((lp2 * 1.6 + hum) * env * 0.11, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _play(name: String, at: Vector3) -> void:
	if not _sounds.has(name):
		return   # (not made yet: a silent shot)
	var p := AudioStreamPlayer3D.new()
	p.stream = _sounds[name]
	p.bus = Sfx.BUS if AudioServer.get_bus_index(Sfx.BUS) != -1 else "Master"
	p.volume_db = -6.0
	p.unit_size = 3.0
	p.max_distance = 18.0
	p.position = at
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


# ---------------------------------------------------------------- for preview tools

# A pretend demon at `at` (building space), the clocks set to `t0`: the tool then steps the watch with demo_step().
func demo(at: Vector3, t0 := 20.0) -> void:
	_demo = true
	_has_target = true
	_target = at
	set_process(false)
	_take_materials()
	for i in 4:
		_clock[i] = t0
		_cool[i] = [1.2, 0.0, 2.4, 0.6][i]   # (a cherub first, then the other, then the clouds)
		_speed[i] = 1.0


func demo_step(dt: float) -> void:
	_process(dt)
