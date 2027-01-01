# How a round begins to be seen (Ted, Dec 31): as the hunt begins the angels fall out of the sky onto the spot where they waited, each down a shaft of
# light; and as they are let out to hide, the demons climb up out of the ground.
#   the angels: the decider lifts them (net_game.gd _set_phase, main.gd _start_hunting) and tells everybody where (fx "descend"). From there it is a fall
#     like any other, with the keys theirs. Somebody under a roof stays where they are, and under a low sky it is a shorter way.
#   the demons: only how their body is drawn, on the screens that may see them (their own team's: character_rig.gd emerge). Nothing is sent, and they
#     can run off at once.
extends RefCounted

const Effects = preload("res://scripts/effects.gd")

const SKY := 24.0            # m up. First guesses, all of these
const LEAST := 5.0           # m: less room than this over them, and they don't fall at all
const UNDER_LID := 3.0       # m left under the map's ceiling
const ROOM := 0.45           # m: as wide as the way down has to be clear
const SHAFT := 0.55          # m, half as wide as the light
const SOON := 0.35           # s before they touch down that the light goes
const CLIMB := 0.95          # s out of the ground

static var off := false      # (tests that measure from where a round puts them)
static var _light: ShaderMaterial
static var _tube: CylinderMesh

const LIGHT := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 hue : source_color = vec3(1.0, 0.86, 0.5);
uniform float shown = 1.0;
varying float side;
void vertex() {
	side = abs(dot(normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)));
}
void fragment() {
	float rays = 0.75 + 0.25 * sin(UV.x * 50.3 + TIME * 1.3) * sin(UV.x * 31.4 - TIME * 0.9);
	float ends = smoothstep(0.0, 0.25, UV.y) * (0.55 + 0.45 * UV.y);
	ALBEDO = hue * 0.55 * shown * rays * ends * pow(max(side, 0.0), 1.6);   // (at the very edge it comes out below 0: black specks, each in a blaze)
}
"""


# How far up over these feet an angel may start (0: not at all). `ray`: main.gd _ray; `lid`: how high the map goes.
static func height_over(feet: Vector3, lid: float, ray: Callable, ignore: Array) -> float:
	var up := minf(SKY, lid - UNDER_LID - feet.y)
	for off_by: Vector3 in [Vector3.ZERO, Vector3(ROOM, 0, 0), Vector3(-ROOM, 0, 0), Vector3(0, 0, ROOM), Vector3(0, 0, -ROOM)]:
		if up < LEAST:
			return 0.0
		var hit: Dictionary = ray.call(feet + off_by + Vector3.UP * 0.6, feet + off_by + Vector3.UP * (up + 2.2), ignore)
		if not hit.is_empty():
			return 0.0   # (a roof, a branch: they'd land on it and not where they belong)
	return up


static func fall_time(up: float, gravity: float) -> float:
	return sqrt(2.0 * up / maxf(gravity, 0.1))


# Everybody: the light an angel comes down, from `feet` to `up` over it, for as long as that takes; and the landing.
static func descend(parent: Node, feet: Vector3, up: float, seconds: float, landed: Callable) -> void:
	var mi := shaft()
	mi.scale = Vector3(SHAFT, up + 2.0, SHAFT)
	parent.add_child(mi)
	mi.global_position = feet + Vector3.UP * (up + 2.0) * 0.5
	var mat: ShaderMaterial = mi.material_override.duplicate()
	mi.material_override = mat
	mat.set_shader_parameter("shown", 0.0)
	var t := mi.create_tween()
	t.tween_property(mat, "shader_parameter/shown", 1.0, 0.15)
	t.tween_interval(maxf(seconds - SOON - 0.15, 0.1))
	t.tween_callback(func(): Effects.flash(parent, feet + Vector3.UP * 0.4, Color(1.0, 0.9, 0.6), 1.6, 0.3))
	t.tween_property(mat, "shader_parameter/shown", 0.0, SOON + 0.25)
	t.tween_callback(mi.queue_free)
	var t2 := mi.create_tween()
	t2.tween_interval(maxf(seconds, 0.05))
	t2.tween_callback(func():
		Effects.dust(parent, feet + Vector3.UP * 0.1, 0.9)
		Effects.shockwave(parent, feet + Vector3.UP * 0.08, Color(1.0, 0.88, 0.5, 0.8), 1.8, 0.4)
		landed.call())


static func shaft() -> MeshInstance3D:
	if _light == null:
		_light = ShaderMaterial.new()
		_light.shader = load("res://scripts/shader_ahead.gd").of(LIGHT)
		_tube = CylinderMesh.new()
		_tube.top_radius = 1.0
		_tube.bottom_radius = 1.0
		_tube.height = 1.0
		_tube.cap_top = false
		_tube.cap_bottom = false
		_tube.radial_segments = 24
		_tube.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = "Shaft"
	mi.mesh = _tube
	mi.material_override = _light
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# A demon comes up out of the ground, on a screen that may see it: its body (character_rig.gd) and the earth it breaks.
static func climb(body: Node, parent: Node, feet: Vector3) -> void:
	if off or body == null or not is_instance_valid(body) or not body.has_method("emerge"):
		return
	body.emerge(CLIMB)
	Effects.dust(parent, feet + Vector3.UP * 0.05, 0.8)
	Effects.smoke(parent, feet + Vector3.UP * 0.15, Color(0.16, 0.06, 0.05), 0.9, 1.2)
	Effects.burst(parent, feet + Vector3.UP * 0.1, Color(1.0, 0.4, 0.1), 12, 2.4, 0.7, -5.0)
	Effects.scorch(parent, feet + Vector3.UP * 0.03, 0.75, 3.0)


static func warm_node() -> Node3D:
	var n := shaft()
	n.scale = Vector3.ONE * 0.004
	n.extra_cull_margin = 4.0
	return n
