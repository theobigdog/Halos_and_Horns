# Righteous Chains (an angel's skill; Ted, Dec 31: "an aoe that sprouts little chains from the ground, slowing the demons significantly, but only for a
# few seconds"): one field of them. main.gd decides where; this is the look and the sound, and what slow_ground.gd asks who is standing in it. Every screen
# has its own, so a demon's own game slows it down at once, and the host (who has one too) lets nobody go faster through it.
#
# Golden chains, each with an open cuff at its end, shoot up out of the ground, the middle ones first, arch over and sway there till it is over; then
# they go back down. Where they stand, which way they bend and how they sway comes from the place alone, never from who is there: nothing of it points at a
# demon, and nobody is told whether it has hold of one. (What gives a demon away is running, slower than it would like.)
# One MultiMesh and one shader; no particles. All numbers are first guesses; how far, how long and how much are skills.gd's (CHAINS_...).
extends Node3D

const Sfx = preload("res://scripts/sfx.gd")
const Skills = preload("res://scripts/skills.gd")
const Effects = preload("res://scripts/effects.gd")
const SlowGround = preload("res://scripts/slow_ground.gd")

const WARN := 0.35         # s: the ground glows, and then they are out and count
const OUT := 0.28          # s one takes to come up
const BACK := 0.45         # ...and to go
const OVER := 1.8          # m over its ground that it still has hold of you: no jumping out of it (a jump is 1.2 m)
const UNDER := 1.0
const STEP := 1.4          # m higher or lower than its middle the ground may be and still grow some
const LINKS := 15
const TALL := 1.15         # m: the top of the arch
const SOUNDS := 28.0       # m: how far off it is heard

var radius := 3.5
var life_time := 4.0       # (from when they are out)
var age := 0.0
var holds := true          # (the Tutorial's hold nobody)
var _mat: ShaderMaterial
var _light: OmniLight3D
var _said := 0

static var _mesh: ArrayMesh
static var _shader: Shader

const CODE := """
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
uniform float age = 0.0;
uniform float ends = 4.0;
uniform float bright = 1.0;
varying float high;
varying float out_;
varying float on_ground;
void vertex() {
	float late = INSTANCE_CUSTOM.x;
	float own = INSTANCE_CUSTOM.y;
	float u = clamp((age - late) / 0.28, 0.0, 1.0);
	float back = clamp((age - ends - late * 0.5) / 0.45, 0.0, 1.0);
	// (out with a jerk, a little too far, then it hangs)
	float g = 1.0 - (1.0 - u) * (1.0 - u) * (1.0 - 2.2 * u);
	g = min(g, 1.12) * (1.0 - back * back);
	on_ground = COLOR.g;
	if (on_ground > 0.5) {
		out_ = smoothstep(0.0, 0.12, age - late + 0.16) * (1.0 - back);
		VERTEX.xz *= 0.5 + 0.5 * out_;
		high = 1.0;
	} else {
		float s = COLOR.r;
		float t = age * 2.3 + own * 6.2832;
		float w = s * s;
		vec3 sway = vec3(sin(t) * 0.13 + sin(t * 2.7 + 1.0) * 0.03, 0.0, cos(t * 0.83) * 0.10) * w;
		float shiver = exp(-max(age - late - 0.2, 0.0) * 3.0) * sin(age * 46.0 + own * 9.0) * 0.035 * s;
		VERTEX += sway + vec3(shiver, 0.0, -shiver);
		VERTEX.y -= (1.0 - g) * 1.5;
		high = VERTEX.y;
		out_ = g;
	}
}
void fragment() {
	if (on_ground > 0.5) {
		float d = length(UV - 0.5) * 2.0;
		float a = (1.0 - smoothstep(0.15, 1.0, d)) * out_;
		if (a < 0.02) { discard; }
		ALBEDO = vec3(1.0, 0.74, 0.3);
		EMISSION = vec3(1.0, 0.56, 0.12) * a * 1.1 * bright;
		ALPHA = a * 0.75;
	} else {
		if (high < 0.0 || out_ < 0.01) { discard; }
		ALBEDO = vec3(0.95, 0.70, 0.26);
		METALLIC = 0.75;
		ROUGHNESS = 0.28;
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		EMISSION = (vec3(0.34, 0.17, 0.015) + vec3(1.0, 0.72, 0.3) * rim * 0.4 + vec3(1.0, 0.55, 0.12) * (1.0 - smoothstep(0.0, 0.35, high)) * 0.8) * bright;
	}
}
"""


func _ready() -> void:
	if holds:
		SlowGround.fields.append(self)
	_sprout()
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.8, 0.45)
	_light.omni_range = radius * 1.7
	_light.light_energy = 0.0
	_light.position.y = 1.0
	_light.shadow_enabled = false
	add_child(_light)
	if Effects.quality == 0:
		_light.visible = false


func _exit_tree() -> void:
	SlowGround.fields.erase(self)


# The share of their speed it takes from somebody of this team whose feet are here.
func takes(role: String, feet: Vector3) -> float:
	if role != "demon" or age < WARN or age > WARN + life_time or not is_inside_tree():
		return 0.0
	var off := feet - global_position
	return Skills.chains_slow() if Vector2(off.x, off.z).length() <= radius and off.y < OVER and off.y > -UNDER else 0.0


func _process(delta: float) -> void:
	age += delta
	_mat.set_shader_parameter("age", age)
	_light.light_energy = 1.6 * smoothstep(0.0, WARN, age) * (1.0 - smoothstep(WARN + life_time, WARN + life_time + BACK, age))
	# (two rattles as they come up, one when they go)
	for i in 3:
		if _said == i and age >= [WARN * 0.5, WARN + 0.25, WARN + life_time][i]:
			_said = i + 1
			_rattle(["scale_chain_a", "scale_chain_b", "scale_chain_b"][i], [0.72, 0.9, 0.62][i], [3.0, 1.0, 0.0][i])
	if age > WARN + life_time + BACK + 0.4:
		queue_free()


var stands_off := 1.0      # (how far the ear is, against a round: the Tutorial's clips, skill_fx.gd)

func _rattle(what: String, pitch: float, db: float) -> void:
	var v := AudioStreamPlayer3D.new()
	Sfx.put(v, Sfx.file(what))
	v.pitch_scale = pitch
	v.volume_db = db
	v.unit_size = 7.0 * stands_off
	v.max_distance = SOUNDS * stands_off
	v.position.y = 0.6
	add_child(v)
	v.play()
	v.finished.connect(v.queue_free)


func _sprout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i((global_position * 20.0).round()))
	var many := roundi((11 if Effects.quality == 0 else 22) * clampf(radius * radius / 12.0, 0.5, 3.0))
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	var at: Array[Transform3D] = []
	var say: Array[Color] = []
	for i in many:
		var r := radius * sqrt((i + 0.5) / many) * 0.96
		var a := i * 2.39996 + rng.randf_range(-0.25, 0.25)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		var big := rng.randf_range(0.8, 1.12)
		var own := rng.randf()
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(global_position + p + Vector3.UP * (STEP + 0.05), global_position + p + Vector3.DOWN * STEP, 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.6:
				continue   # (off an edge, in a wall: none there)
			p.y = (hit["position"] as Vector3).y - global_position.y
		at.append(Transform3D(turn.scaled(Vector3.ONE * big), p))
		say.append(Color(0.06 + WARN * 0.75 * r / radius, own, 0.0, 0.0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = chain()
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_custom_data(i, say[i])
	_mat = material()
	_mat.set_shader_parameter("ends", WARN + life_time)
	var it := MultiMeshInstance3D.new()
	it.multimesh = mm
	it.material_override = _mat
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.custom_aabb = AABB(Vector3(-radius - 1.2, -STEP - 0.3, -radius - 1.2), Vector3(radius * 2.0 + 2.4, STEP * 2.0 + 2.0, radius * 2.0 + 2.4))
	add_child(it)


static func material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	return m


# One chain: links along an arch (every other one turned on its side), an open cuff hanging from the end, and a patch of light round its foot.
# COLOR: r how far along it (what sways the most), g 1 for the patch.
static func chain() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := Curve3D.new()
	way.bake_interval = 0.02
	way.add_point(Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(0, 0.5, -0.06))
	way.add_point(Vector3(0, TALL, 0.3), Vector3(0, 0.02, -0.26), Vector3(0, -0.02, 0.24))
	way.add_point(Vector3(0, 0.62, 0.66), Vector3(0, 0.3, 0.02), Vector3.ZERO)
	var long := way.get_baked_length()
	for i in LINKS:
		var d := long * (i + 0.5) / LINKS
		var p := way.sample_baked(d)
		var along := (way.sample_baked(minf(d + 0.03, long)) - way.sample_baked(maxf(d - 0.03, 0.0))).normalized()
		var side := Vector3.RIGHT
		var b := Basis(side, along, side.cross(along))
		b = b * Basis(Vector3.UP, PI * 0.5 * (i % 2) + 0.3)
		_ring(st, Transform3D(b, p), 0.034, 0.072, 0.0135, TAU, 10, 5, float(i) / LINKS)
	# (the cuff: a broad open ring)
	_ring(st, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, 0.62 - 0.115, 0.66)), 0.085, 0.085, 0.022, TAU * 0.8, 12, 6, 1.0, -PI * 0.5 + TAU * 0.1)
	# (the light it comes out of)
	for k in 10:
		for c: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * k / 10.0), Vector2.from_angle(TAU * (k + 1) / 10.0)]:
			st.set_color(Color(0, 1, 0))
			st.set_uv(c * 0.5 + Vector2(0.5, 0.5))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(c.x * 0.3, 0.025, c.y * 0.3))
	_mesh = st.commit()
	return _mesh


# An oval ring `wide` by `high` (half of each) of wire `thick`, in the plane of `t`'s x and y, or so much of one, beginning at `from`.
static func _ring(st: SurfaceTool, t: Transform3D, wide: float, high: float, thick: float, much: float, around: int, sides: int, along: float, from := 0.0) -> void:
	var rows := []
	for i in around + 1:
		var a := from + much * i / around
		var c := Vector3(cos(a) * wide, sin(a) * high, 0.0)
		var outward := Vector3(cos(a) * high, sin(a) * wide, 0.0).normalized()
		var row := []
		for j in sides + 1:
			var b := TAU * j / sides
			var n := outward * cos(b) + Vector3.BACK * sin(b)
			row.append([t * (c + n * thick), (t.basis * n).normalized()])
		rows.append(row)
	for i in around:
		for j in sides:
			for v: Array in [rows[i][j], rows[i + 1][j + 1], rows[i + 1][j], rows[i][j], rows[i][j + 1], rows[i + 1][j + 1]]:
				st.set_color(Color(along, 0, 0))
				st.set_uv(Vector2.ZERO)
				st.set_normal(v[1])
				st.add_vertex(v[0])


# (fx_warmup.gd: one of them, once, where nobody sees it)
static func warm_node() -> Node3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = chain()
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	mm.set_instance_custom_data(0, Color(0.0, 0.5, 0.0, 0.0))
	var it := MultiMeshInstance3D.new()
	it.multimesh = mm
	var m := material()
	m.set_shader_parameter("age", 1.0)
	it.material_override = m
	it.scale = Vector3.ONE * 0.002
	return it
