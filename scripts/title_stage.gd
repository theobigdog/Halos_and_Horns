# The title screen's live backdrop (Ted, Dec 10: the menu sat over "the most recently referenced map"): its own small
# world, drawn in a SubViewport behind the title menu (title_screen.gd). The chapel and the Demon Den face each other
# across a path at dusk, heaven's gold on one side and hell's embers on the other, Amari and Krampus (or whatever the
# player wears) in front. Now and then the demon hops into a pumpkin disguise in a puff of smoke, wiggles, and pops
# back out with a taunt; the angel cheers. The camera drifts slowly. tools/make_splash.gd poses the same set as a still.
extends Node3D

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Backdrop = preload("res://scripts/backdrop.gd")
const PropLib = preload("res://scripts/prop_library.gd")

var still := false                  # a still picture (make_splash): no drifting, no gags
var angel: Node3D
var demon: Node3D
var cam: Camera3D
var _ember: OmniLight3D
var _pumpkin: Node3D
var _prop_rng := RandomNumberGenerator.new()
var _puff: MeshInstance3D
var _t := 0.0
var _gag_at := 9.0
var _demon_away := false           # hiding as the pumpkin
# (the title screen's framing: the pair sits left of the menu panel, the Den peeks out beside it)
var _look_from := Vector3(0.5, 1.7, 11.0)
var _look_at := Vector3(2.0, 2.9, -6.0)

const ANGEL_SPOT := Vector3(-1.5, 0, 5.4)
const DEMON_SPOT := Vector3(1.6, 0, 5.7)

const SKY_SHADER := """
shader_type sky;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * vn(p); p *= 2.03; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, -0.2, 1.0);
	float side = smoothstep(-0.5, 0.5, d.x);           // 0 heaven (left) .. 1 hell (right)
	vec3 heaven_lo = vec3(1.0, 0.84, 0.58);
	vec3 heaven_hi = vec3(0.34, 0.52, 0.92);
	vec3 hell_lo = vec3(0.98, 0.34, 0.1);
	vec3 hell_hi = vec3(0.12, 0.03, 0.07);
	float t = pow(clamp(up, 0.0, 1.0), 0.5);
	vec3 col = mix(mix(heaven_lo, heaven_hi, t), mix(hell_lo, hell_hi, t), side);
	vec2 uv = d.xz / max(d.y + 0.25, 0.05);
	float c = smoothstep(0.42, 0.85, fbm(uv * 1.3 + vec2(3.1 + TIME * 0.006, 0.7 + TIME * 0.002)));
	vec3 cloud = mix(vec3(1.0, 0.94, 0.82), vec3(0.14, 0.05, 0.05), side);
	col = mix(col, cloud, c * 0.8 * smoothstep(0.0, 0.25, up));
	// god rays of a sort: a glow low over the chapel, an ember glow low over the Den
	col += vec3(1.0, 0.8, 0.45) * pow(max(dot(d, normalize(vec3(-0.75, 0.16, -0.6))), 0.0), 20.0) * 1.6;
	col += vec3(1.0, 0.22, 0.04) * pow(max(dot(d, normalize(vec3(0.8, 0.04, -0.6))), 0.0), 8.0) * 0.9;
	COLOR = col;
}
"""


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SKY_SHADER
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.76, 0.75)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 0.9
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_density = 0.005
	e.fog_sky_affect = 0.0
	e.fog_light_color = Color(0.8, 0.58, 0.5)
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-22, -64, 0)    # low, from the chapel's side
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	_ember = OmniLight3D.new()
	_ember.light_color = Color(1.0, 0.3, 0.07)
	_ember.light_energy = 3.2
	_ember.omni_range = 18.0
	_ember.light_specular = 0.0
	_ember.position = Vector3(8, 3.0, -2.0)
	add_child(_ember)
	var holy := OmniLight3D.new()
	holy.light_color = Color(1.0, 0.85, 0.55)
	holy.light_energy = 1.6
	holy.omni_range = 14.0
	holy.light_specular = 0.0
	holy.position = Vector3(-8, 3.0, -1.0)
	add_child(holy)

	cam = Camera3D.new()
	cam.fov = 52.0
	cam.near = 0.1
	cam.far = 500.0
	add_child(cam)
	cam.current = true
	_place_cam(0.0)
	if not still:
		_pumpkin = PropLib.make_visual("pumpkin")
		_pumpkin.visible = false
		add_child(_pumpkin)
		_puff = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radial_segments = 16   # (never Godot's default detail: CLAUDE.md, performance)
		sp.rings = 8
		_puff.mesh = sp
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.55, 0.32, 0.5, 0.0)
		mat.emission_enabled = true
		mat.emission = Color(0.9, 0.25, 0.1)
		mat.emission_energy_multiplier = 0.6
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff.material_override = mat
		_puff.visible = false
		add_child(_puff)


# The set itself (ground, hills, chapel, Den), a piece per frame or two, so the loading screen keeps moving while it's
# built (main's "title" startup step awaits this).
func build_set() -> void:
	_beat_ms = Time.get_ticks_msec()
	var base := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	base.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.3, 0.36, 0.24)
	base.material_override = bm
	base.position.y = -0.02
	add_child(base)
	for g in [["grass", Vector3(-30, 0, -20), Vector3(60, 0.1, 80)], ["hell_cinders", Vector3(30, 0, -20), Vector3(60, 0.1, 80)],
			["earth", Vector3(0, 0.005, -10), Vector3(5, 0.1, 60)]]:
		var gb := GroundBlock.make(g[0], g[2])
		gb.position = g[1]
		add_child(gb)
	await _beat("ground")
	add_child(Backdrop.make("hills", 40.0, "splash", 0.0))
	await _beat("backdrop")
	var chapel := HollowBuildings.make("chapel", 0)
	chapel.position = Vector3(-13.5, 0, -13)
	chapel.rotation_degrees.y = 32
	add_child(chapel)
	await _beat("chapel")
	var den := HollowBuildings.make("den", 0)
	den.position = Vector3(13.5, 0, -13)
	den.rotation_degrees.y = -32
	add_child(den)
	await _beat("den")


var _beat_ms := 0


func _beat(what: String) -> void:
	print("title stage: %s %d ms" % [what, Time.get_ticks_msec() - _beat_ms])
	await get_tree().process_frame
	_beat_ms = Time.get_ticks_msec()


# The two characters, placed (the title screen hands in Bodies.make() rigs, make_splash finished bodies).
func put_bodies(a: Node3D, d: Node3D) -> void:
	for old in [angel, demon]:
		if is_instance_valid(old):
			old.queue_free()
	angel = a
	demon = d
	angel.position = ANGEL_SPOT
	angel.rotation_degrees.y = 180 + 30      # (bodies face -Z: turned toward us and the demon)
	demon.position = DEMON_SPOT
	demon.rotation_degrees.y = 180 - 34
	add_child(angel)
	add_child(demon)


func frame_for_splash() -> void:
	_look_from = Vector3(0, 1.55, 11.0)
	_look_at = Vector3(0, 3.3, -6)
	_place_cam(0.0)


func _place_cam(t: float) -> void:
	if cam == null:
		return
	var drift := Vector3(sin(t * 0.05) * 1.1, sin(t * 0.083) * 0.18, sin(t * 0.037) * 0.5)
	cam.position = _look_from + drift
	cam.look_at(_look_at + Vector3(drift.x * 0.35, 0, 0))


func _process(delta: float) -> void:
	if still:
		return
	_t += delta
	_place_cam(_t)
	# a body still being built (Bodies.make hands out a stand-in capsule) stays out of sight until it's ready
	if is_instance_valid(angel):
		angel.visible = _built(angel)
	if is_instance_valid(demon):
		demon.visible = _built(demon) and not _demon_away
	_ember.light_energy = 3.0 + 0.6 * sin(_t * 7.0) * sin(_t * 3.3)
	if _t >= _gag_at and is_instance_valid(demon) and _built(demon):
		_gag_at = _t + 16.0
		_disguise()


static func _built(b: Node) -> bool:
	return not ("pending" in b) or str(b.get("pending")) == ""


func _act(body: Node3D, names: Array) -> void:
	if is_instance_valid(body) and body.has_method("play_first"):
		body.play_first(names, 1.6)


func _poof(at: Vector3) -> void:
	_puff.position = at + Vector3(0, 0.7, 0)
	_puff.scale = Vector3.ONE * 0.2
	_puff.visible = true
	var mat: StandardMaterial3D = _puff.material_override
	mat.albedo_color.a = 0.85
	var tw := create_tween().set_parallel()
	tw.tween_property(_puff, "scale", Vector3.ONE * 1.9, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(func(): _puff.visible = false)


# The demon hides as a pumpkin, wiggles, and pops back out; the angel cheers when it's found.
func _disguise() -> void:
	if not is_instance_valid(demon) or _pumpkin == null:
		return
	# Ted, Dec 11: a different classic prop each time, not always the pumpkin (own RNG: never the global one).
	var kinds: Array = PropLib.CLASSIC.keys()
	_prop_rng.randomize()
	var pick: String = kinds[_prop_rng.randi() % kinds.size()]
	var fresh := PropLib.make_visual(pick)
	fresh.visible = false
	add_child(fresh)
	_pumpkin.queue_free()
	_pumpkin = fresh
	var tw := create_tween()
	tw.tween_callback(func():
		_poof(DEMON_SPOT)
		_demon_away = true
		_pumpkin.position = DEMON_SPOT
		_pumpkin.rotation_degrees.y = 20
		_pumpkin.scale = Vector3(1.3, 0.6, 1.3)
		_pumpkin.visible = true)
	tw.tween_property(_pumpkin, "scale", Vector3.ONE * 1.15, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.2)
	for k in 3:   # (a little hop: "nothing to see here")
		tw.tween_property(_pumpkin, "position:y", 0.35, 0.14).set_ease(Tween.EASE_OUT)
		tw.tween_property(_pumpkin, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.6)
	tw.tween_callback(func():
		_poof(DEMON_SPOT)
		_pumpkin.visible = false
		_demon_away = false
		_act(demon, ["Taunt", "Interact", "Cheer"]))
	tw.tween_interval(0.6)
	tw.tween_callback(func(): _act(angel, ["Cheer", "Spellcast_Raise"]))
