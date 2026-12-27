# The Stained-glass Saint's set bonus, on its wearer's screen only (set_bonuses.gd): a faint heat-haze shimmer, tinted
# like old glass, where the host says an invisible demon is near (rough places, sent a few times a second to that
# player alone). Each shimmer eases toward its newest place and fades out when no update has come for a moment.
# Looks only: a few camera-facing quads reading the screen behind them; no lights, no particles, fog off.
extends Node3D

const MAX := 6               # at most this many shown at once
const FADE_IN := 2.5         # alpha a second
const FADE_OUT := 1.6
const STALE := 0.45          # s without an update: it fades
const EASE := 6.0            # how fast a shimmer slides to its new place (1/s)
const SIZE := Vector2(1.0, 1.5)   # m (a demon is about 1.2 m tall)
const STRENGTH := 0.55       # how strong it gets at most: faint on purpose

const SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.0;
uniform float seed = 0.0;

void vertex() {
	// upright billboard: turn round the vertical toward the camera
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec3 fwd = normalize(vec3(to_cam.x, 0.0, to_cam.z) + vec3(1e-4, 0.0, 0.0));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
	vec3 world = MODEL_MATRIX[3].xyz + right * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;                       // -1..1, y down
	float body = 1.0 - smoothstep(0.55, 1.0, length(vec2(p.x * 1.15, p.y * 0.8)));
	float t = TIME * 1.3 + seed * 10.0;
	float wave = sin(p.y * 9.0 + t * 2.0) * 0.5 + sin(p.y * 17.0 - t * 2.7 + p.x * 3.0) * 0.5;
	vec2 off = vec2(wave * 0.006, sin(p.x * 11.0 + t) * 0.003) * body;
	vec3 behind = textureLod(screen_tex, SCREEN_UV + off, 0.0).rgb;
	// a soft glint of leaded-glass colour running up through it
	float band = fract(p.y * 0.5 + t * 0.15 + seed);
	vec3 glass = mix(vec3(0.55, 0.85, 1.0), vec3(1.0, 0.82, 0.45), smoothstep(0.2, 0.8, band));
	ALBEDO = mix(behind, behind * 0.9 + glass * 0.18, body);
	ALPHA = body * strength;
}
"""

static var _shader: Shader
static var _mesh: QuadMesh

var _items: Array = []       # [{node, at, target, alpha, seen}]


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY


static func _make_mesh() -> QuadMesh:
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = SIZE
		_mesh.center_offset = Vector3(0.0, SIZE.y * 0.5, 0.0)
	return _mesh


func _new_item() -> Dictionary:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("seed", randf())
	var mi := MeshInstance3D.new()
	mi.mesh = _make_mesh()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	add_child(mi)
	return {"node": mi, "mat": m, "at": Vector3.ZERO, "target": Vector3.ZERO, "alpha": 0.0, "seen": 0.0}


# The host's newest places: each goes to the nearest shimmer already showing, or a new one.
func set_points(points: PackedVector3Array) -> void:
	var taken := {}
	for pt in points:
		var best := -1
		var best_d := 3.0
		for i in _items.size():
			if taken.has(i):
				continue
			var d: float = (_items[i]["target"] as Vector3).distance_to(pt)
			if d < best_d:
				best_d = d
				best = i
		if best < 0:
			if _items.size() >= MAX:
				continue
			_items.append(_new_item())
			best = _items.size() - 1
			_items[best]["at"] = pt
		taken[best] = true
		_items[best]["target"] = pt
		_items[best]["seen"] = 0.0


func step(delta: float) -> void:
	for i in range(_items.size() - 1, -1, -1):
		var it: Dictionary = _items[i]
		it["seen"] += delta
		var live: bool = it["seen"] < STALE
		it["alpha"] = move_toward(it["alpha"], 1.0 if live else 0.0, (FADE_IN if live else FADE_OUT) * delta)
		it["at"] = (it["at"] as Vector3).lerp(it["target"], clampf(EASE * delta, 0.0, 1.0))
		var mi: MeshInstance3D = it["node"]
		mi.global_position = it["at"]
		(it["mat"] as ShaderMaterial).set_shader_parameter("strength", STRENGTH * float(it["alpha"]))
		mi.visible = it["alpha"] > 0.0
		if not live and it["alpha"] <= 0.0:
			mi.queue_free()
			_items.remove_at(i)


func shown() -> int:
	return _items.filter(func(it): return it["alpha"] > 0.0 or it["seen"] < STALE).size()
