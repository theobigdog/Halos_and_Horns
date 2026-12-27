# The pickle's slime trail (playtest, Nov 26: "a faint slime trail behind it, that fades away after a second
# or two"). Anyone shaped like the pickle prop who is moving along the ground leaves glossy green smears
# that fade out. Only when they move: a pickle standing still (a real one, or a demon keeping still) leaves
# nothing, so it can't give a hidden demon away; a pickle sliding about is a giveaway already.
# Each screen draws its own from what it shows (no network traffic), like snow_tracks.gd. A fixed pool of
# flat quads, reused oldest-first, so it never piles up.
# The cheese grater uses the same trail with its own picture (Dec 3: "leave shreds as you run around"):
# set `shape_type` and `shader_code` before adding it.
extends Node3D

const PropLib = preload("res://scripts/prop_library.gd")

const FADE := 2.0          # seconds a smear takes to fade away
const STEP := 0.22         # m between smears (each is longer, so they overlap into one streak)
const POOL := 48
const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
instance uniform float fade = 1.0;   // 1 = fresh, 0 = gone
varying vec2 lp;
float h(vec2 p) {   // (a whole-number hash: never the sin hash for anything on a lattice)
	uvec2 q = uvec2(ivec2(floor(p * 64.0)) + 1048576);
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n) * (1.0 / 4294967295.0);
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { lp = VERTEX.xz * 4.0; }   // -1..1 across the quad
void fragment() {
	// a soft-edged, lumpy smear, wider in the middle, with a few glistening drops
	vec2 q = lp;
	float r = length(q) + (n2(lp * 9.0) - 0.5) * 0.35;
	float body = smoothstep(1.0, 0.45, r) * (0.75 + 0.25 * n2(lp * 3.0));
	float drops = smoothstep(0.78, 0.9, n2(lp * 14.0 + 7.0)) * smoothstep(1.3, 0.9, r);
	float a = max(body * 0.42, drops * 0.6) * fade;
	if (a < 0.01) discard;
	ALBEDO = mix(vec3(0.16, 0.34, 0.05), vec3(0.36, 0.6, 0.12), n2(lp * 5.0));
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	METALLIC = 0.0;
	ALPHA = a;
}
"""

# Cheese shreds: a scatter of little yellow slivers, each turned its own way, matt with a waxy edge. They
# don't fade out, they get fewer (each sliver has its own moment to go).
const CHEESE_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
instance uniform float fade = 1.0;
varying vec2 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { lp = VERTEX.xz * 4.0; }
void fragment() {
	vec2 g = lp * 3.2;
	vec2 cell = floor(g);
	float best = 0.0;
	float tone = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = cell + vec2(float(x), float(y));
		float r = h(c);
		if (r > 0.55 || h(c + 3.1) > fade) continue;   // (empty cell, or this sliver has gone)
		vec2 at = c + vec2(h(c + 1.7), h(c + 2.3));
		float a = h(c + 5.9) * 6.283;
		vec2 d = g - at;
		vec2 q = vec2(cos(a) * d.x + sin(a) * d.y, -sin(a) * d.x + cos(a) * d.y);
		float s = smoothstep(0.1, 0.06, abs(q.y)) * smoothstep(0.55, 0.45, abs(q.x));
		if (s > best) { best = s; tone = abs(q.y) * 10.0; }
	}
	float edge = smoothstep(1.0, 0.75, length(lp));
	float alpha = best * edge;
	if (alpha < 0.05) discard;
	ALBEDO = mix(vec3(1.0, 0.72, 0.16), vec3(0.85, 0.55, 0.08), tone);
	ROUGHNESS = 0.55;
	ALPHA = alpha;
}
"""

var shape_type := "pickle"     # (whose trail it is: a prop's base type)
var shader_code := SHADER
var fade_time := FADE
var _quads := []           # MeshInstance3D pool
var _born := []            # when each was laid (seconds), -100 = free
var _next := 0
var _clock := 0.0
var _tick := 0.0
var _last := {}            # node id -> where it last left a smear


func _ready() -> void:
	var mat := ShaderMaterial.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(shader_code)
	mat.shader = sh
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.5, 0.5)
	for i in POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = plane
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_quads.append(mi)
		_born.append(-100.0)


static func is_pickle(n: Node) -> bool:
	return is_shaped(n, "pickle")


static func is_shaped(n: Node, type: String) -> bool:
	for field in ["possessed_type", "form", "prop_type"]:
		var v = n.get(field)
		if v != null and str(v) != "" and PropLib.base_type(str(v)) == type:
			return true
	return false


func _process(delta: float) -> void:
	_clock += delta
	for i in POOL:
		if _born[i] < 0.0:
			continue
		var f: float = 1.0 - (_clock - _born[i]) / fade_time
		if f <= 0.0:
			_born[i] = -100.0
			_quads[i].visible = false
		else:
			_quads[i].set_instance_shader_parameter("fade", f)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.05
	var walkers := {}   # (players and remote players, plus practice bots; once each)
	for n in get_tree().get_nodes_in_group("snow_walker") + get_tree().get_nodes_in_group("demon"):
		walkers[n] = true
	for n in walkers:
		var w := n as Node3D
		if w == null or not w.is_visible_in_tree() or not is_shaped(w, shape_type):
			continue
		if w.get("_vanished") == true or float(w.get("vanish_time") if w.get("vanish_time") != null else 0.0) > 0.0:
			continue   # invisible: no slime either
		var p := w.global_position
		var key := w.get_instance_id()
		if not _last.has(key):
			_last[key] = p
			continue
		var from: Vector3 = _last[key]
		if Vector2(p.x - from.x, p.z - from.z).length() < STEP:
			if absf(p.y - from.y) > 1.0:
				_last[key] = p   # (teleported, fell or flew: start again from here)
			continue
		_last[key] = p
		_lay(from, p, w)


# A smear between where it was and where it is now, on whatever is under it.
# Only while it's actually down on something (Ted, Nov 26: a flying pickle left slime hanging in the air;
# the ray also used to stop on the pickle's own body): its feet must be within a few cm of what's under it.
const ON_GROUND := 0.12


func _lay(from: Vector3, to: Vector3, w: Node3D) -> void:
	if w is CharacterBody3D and not (w as CharacterBody3D).is_on_floor():
		return
	var mid := (from + to) * 0.5
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(mid + Vector3.UP * 0.3, mid + Vector3.DOWN * 0.6, 1)
	if w is CollisionObject3D:
		q.exclude = [(w as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		return   # in the air (or on a wall): nothing to smear on
	var gap: float = minf(from.y, to.y) - (hit["position"] as Vector3).y
	if gap > ON_GROUND or gap < -0.3:
		return   # off the ground (flying, jumping, or a bump it's passing over)
	var mi: MeshInstance3D = _quads[_next]
	_born[_next] = _clock
	_next = (_next + 1) % POOL
	var dir := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	var up: Vector3 = hit["normal"]
	var side := up.cross(dir).normalized()
	var fwd := side.cross(up).normalized()
	var length := clampf(Vector2(to.x - from.x, to.z - from.z).length() * 4.5, 1.2, 2.4)
	mi.global_transform = Transform3D(Basis(side * 0.8, up, fwd * length), (hit["position"] as Vector3) + up * 0.012)
	mi.set_instance_shader_parameter("fade", 1.0)
	mi.visible = true
