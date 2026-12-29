# The title screen's live backdrop (Ted, Dec 10: the menu sat over "the most recently referenced map"): its own small
# world, drawn in a SubViewport behind the title menu (title_screen.gd). The chapel and the Demon Den face each other
# across a path at dusk, heaven's gold on one side and hell's embers on the other, Amari and Krampus (or whatever the
# player wears) in front. Since Dec 28 it is night there, and the lamps of a side come on while something of that side is pointed at in the
# menu (`want`; title_art.gd TITLE_AT_NIGHT: false brings the dusk back). Now and then the demon hops into a pumpkin disguise in a puff of smoke, wiggles, and pops
# back out with a taunt; the angel spreads her wings (open_wings.gd). The camera drifts slowly. tools/make_splash.gd poses
# the same set as a still.
extends Node3D

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const MapCache = preload("res://scripts/map_cache.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Backdrop = preload("res://scripts/backdrop.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Effects = preload("res://scripts/effects.gd")
const FrameProbe = preload("res://scripts/frame_probe.gd")
const OffMain = preload("res://scripts/off_main.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const OpenWings = preload("res://scripts/open_wings.gd")
const TitleArt = preload("res://scripts/title_art.gd")

var still := false                  # a still picture (make_splash): no drifting, no gags
var angel: Node3D
var demon: Node3D
var cam: Camera3D
var _ember: OmniLight3D
var _pumpkin: Node3D
var _prop_rng := RandomNumberGenerator.new()
var _t := 0.0
var _gag_at := 9.0
var _demon_away := false           # hiding as the pumpkin
var env: Environment
var want := Vector2.ZERO           # how much of heaven's lamps and of hell's should be on...
var _lit := Vector2.ONE            # ...and are (the loading screen ends with all of them lit)
var _lamps := []                   # [the light, how strong, its side (0 heaven, 1 hell)]
var _sun: DirectionalLight3D
# (framed as the opening pictures are, which the loading screen ends in: the camera looks a little high, for the logo's sake)
var _look_from := Vector3(0, 1.55, 11.0)
var _look_at := Vector3(0, 3.85, -6)

const ANGEL_SPOT := Vector3(-1.85, 0, 4.7)
const DEMON_SPOT := Vector3(1.7, 0, 5.5)
# Where the ground's top is (Ted, Dec 13: everyone on the title "walking in deep dirt - their feet and ankles mostly all
# get trimmed off", and "the church entryway floor flickers really badly"). The ground blocks used to sit ON y = 0, so
# their tops were 10 cm up: the bodies stood in them to the ankle, and the grass's top was exactly level with the
# chapel's porch floor and doorstep (both 0.1 high), two faces in one plane fighting at every distance. Now the path's
# top is y = 0 (where the bodies stand), the grass and cinders 1.5 cm lower, and the buildings sit on that.
const PATH_TOP := 0.0
const LAND_TOP := -0.015
const PATH_HALF := 2.5               # the earth path runs along z, x within this
const CHAPEL_AT := Vector3(-13.5, LAND_TOP, -13)
const CHAPEL_YAW := 32.0
const DEN_AT := Vector3(13.5, LAND_TOP, -13)
const DEN_YAW := -32.0

const NIGHT_SKY := """
shader_type sky;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * vn(p); p *= 2.03; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	float side = smoothstep(-0.5, 0.5, d.x);           // 0 heaven (left) .. 1 hell (right)
	vec3 col = mix(mix(vec3(0.045, 0.07, 0.165), vec3(0.006, 0.012, 0.045), pow(up, 0.5)), mix(vec3(0.12, 0.028, 0.032), vec3(0.018, 0.006, 0.02), pow(up, 0.5)), side);
	vec2 uv = d.xz / max(d.y + 0.25, 0.05);
	float c = smoothstep(0.42, 0.85, fbm(uv * 1.3 + vec2(3.1, 0.7)));
	col = mix(col, mix(vec3(0.10, 0.13, 0.22), vec3(0.09, 0.03, 0.035), side), c * 0.7 * smoothstep(0.0, 0.25, up));
	// the stars, fewer and fainter on hell's side
	vec2 g = d.xy / max(-d.z, 0.05) * 60.0;
	vec2 id = floor(g);
	float r = h21(id);
	float s = smoothstep(0.16, 0.0, length(fract(g) - 0.5 - (vec2(h21(id + 3.1), h21(id + 7.7)) - 0.5) * 0.6));
	col += vec3(0.9, 0.93, 1.0) * s * step(0.93, r) * (1.0 - c) * smoothstep(0.05, 0.3, up) * mix(1.0, 0.35, side) * (0.35 + 0.65 * h21(id + 1.3));
	COLOR = col;
}
"""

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
	var world := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/shader_ahead.gd").of(SKY_SHADER)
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
	preload("res://scripts/graphics.gd").close_holes(e)   # (a Radeon left holes in what stands here)
	world.environment = e
	env = e
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-22, -64, 0)    # low, from the chapel's side
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	_sun = sun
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
	if TitleArt.TITLE_AT_NIGHT and not still:
		night()
		light_lamps(_lit)
	if not still:
		_pumpkin = Node3D.new()   # (what he hides as is made when he does: _disguise. Dec 25: a pumpkin nobody ever saw, 0.2 s of every start)
		_pumpkin.visible = false
		add_child(_pumpkin)


# The set itself (ground, hills, chapel, Den), each part built on a worker thread (OffMain.run) and put in on the
# main thread, so the loading screen keeps moving while it is built (main's "title" startup step awaits this). (Dec 20:
# built here, the chapel and the Den held the loading screen still for 0.4 and 0.8 s each.)
func build_set() -> void:
	_beat_ms = Time.get_ticks_msec()
	var ground: Node3D = await OffMain.run(_make_ground, "title ground")
	add_child(ground)
	await _beat("ground")
	add_child(await OffMain.run(func(): return Backdrop.make("hills", 40.0, "splash", 0.0), "title hills"))
	await _beat("backdrop")
	var chapel: Node3D = await OffMain.run(_building.bind("chapel"), "title chapel")
	chapel.position = CHAPEL_AT
	chapel.rotation_degrees.y = CHAPEL_YAW
	add_child(chapel)
	await _beat("chapel")
	var den: Node3D = await OffMain.run(_building.bind("den"), "title den")
	den.position = DEN_AT
	den.rotation_degrees.y = DEN_YAW
	add_child(den)
	await _beat("den")



# (what it took to make is kept on disk as a map piece's is, and shared with the maps': Dec 25, two seconds and more of every start)
static func _building(kind: String) -> Node3D:
	return MapCache.piece({"type": "building", "kind": kind}, func(): return HollowBuildings.make(kind, 0))

# The ground under the set (off the main thread: not in the tree yet).
static func _make_ground() -> Node3D:
	var holder := Node3D.new()
	holder.name = "Ground"
	var base := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	base.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.3, 0.36, 0.24)
	base.material_override = bm
	base.position.y = LAND_TOP - 0.2   # (under the blocks' bottoms: never level with any face)
	holder.add_child(base)
	# (a block's position is its bottom: each is 0.1 thick, set so its top is PATH_TOP / LAND_TOP)
	for g in [["grass", Vector3(-30, LAND_TOP - 0.1, -20), Vector3(60, 0.1, 80)], ["hell_cinders", Vector3(30, LAND_TOP - 0.1, -20), Vector3(60, 0.1, 80)],
			["earth", Vector3(0, PATH_TOP - 0.1, -10), Vector3(PATH_HALF * 2.0, 0.1, 60)]]:
		var gb := GroundBlock.make(g[0], g[2])
		gb.position = g[1]
		holder.add_child(gb)
	return holder


var _beat_ms := 0
const PARTS := 4
var parts_in := 0                  # how many of the set's parts are in (the loading screen's sunrise follows it)


# A point in a building's own frame (x across, z out of its front door) on the stage, and back.
static func from_chapel(x: float, z: float) -> Vector3:
	return CHAPEL_AT + Basis(Vector3.UP, deg_to_rad(CHAPEL_YAW)) * Vector3(x, 0.0, z)


static func from_den(x: float, z: float) -> Vector3:
	return DEN_AT + Basis(Vector3.UP, deg_to_rad(DEN_YAW)) * Vector3(x, 0.0, z)


static func in_chapel(p: Vector3) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(-CHAPEL_YAW)) * (p - CHAPEL_AT)


static func in_den(p: Vector3) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(-DEN_YAW)) * (p - DEN_AT)


# How high the walkable top is here (for the chase: out of the chapel's door, over the porch and step, along the path or
# the grass, up into the Den), eased over a few centimetres at each edge so a body steps rather than pops.
static func ground_y(p: Vector3) -> float:
	var h := lerpf(PATH_TOP, LAND_TOP, smoothstep(PATH_HALF - 0.1, PATH_HALF + 0.1, absf(p.x)))
	var c := in_chapel(p)
	if absf(c.x) < 3.6 and c.z > -6.5 and c.z < 7.3:   # (floor 0.15, porch and doorstep 0.1, then the ground)
		var floor_y := CHAPEL_AT.y + HollowBuildings.FLOOR
		h = lerpf(floor_y, CHAPEL_AT.y + 0.1, smoothstep(5.9, 6.1, c.z))
		h = lerpf(h, LAND_TOP, smoothstep(7.0, 7.2, c.z))
	var d := in_den(p)
	if absf(d.x) < 4.1 and d.z > -5.5 and d.z < 5.3:
		h = lerpf(DEN_AT.y + HollowBuildings.FLOOR, h, smoothstep(4.85, 5.15, d.z))
	return h


var waits := Callable()            # title_screen.gd: true while the next part must wait (somebody waits for the map, or plays)

func _beat(what: String) -> void:
	parts_in += 1
	if not still:
		FirstDraw.hide(self)   # (what was just put in: title_screen.gd shows it all once the set stands)
	FrameProbe.note("")
	print("title stage: %s %d ms" % [what, Time.get_ticks_msec() - _beat_ms])
	await get_tree().process_frame
	while waits.is_valid() and waits.call():
		await get_tree().process_frame
	FrameProbe.note("title after " + what)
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


# The sun goes down, every lamp out. (What tools/make_splash.gd draws the opening pictures of, too.)
func night() -> void:
	(env.sky.sky_material as ShaderMaterial).shader = load("res://scripts/shader_ahead.gd").of(NIGHT_SKY)
	env.ambient_light_color = Color(0.42, 0.52, 0.95)
	env.ambient_light_energy = 0.17
	env.fog_light_color = Color(0.07, 0.08, 0.16)
	_sun.light_color = Color(0.55, 0.68, 1.0)   # (the moon)
	_sun.light_energy = 0.16
	for l in get_children():
		if l is OmniLight3D:
			l.visible = false
	# the chapel's door and windows spill gold, the Den's mouth and braziers spill embers
	var gold := Color(1.0, 0.72, 0.34)
	_lamp(0, from_chapel(0.0, 4.4) + Vector3.UP * 2.2, gold, 14.0, 12.0, true)
	_lamp(0, from_chapel(0.0, 9.4) + Vector3.UP * 1.7, gold, 4.4, 15.0)                           # (out over the grass)
	_lamp(0, from_chapel(0.0, 8.4) + Vector3.UP * 5.2, Color(1.0, 0.8, 0.46), 2.8, 10.0)          # (the rose window)
	_lamp(0, from_chapel(0.0, 5.4) + Vector3.UP * 10.2, Color(1.0, 0.76, 0.38), 9.0, 7.0, true)   # (under the bell)
	_lamp(1, from_den(0.0, 3.2) + Vector3.UP * 1.6, Color(1.0, 0.25, 0.05), 14.0, 11.0, true)
	_lamp(1, from_den(0.0, 8.4) + Vector3.UP * 1.3, Color(1.0, 0.27, 0.05), 7.0, 14.0)
	_lamp(1, from_den(-2.9, 6.4) + Vector3.UP * 2.0, Color(1.0, 0.42, 0.1), 5.0, 6.5)
	_lamp(1, from_den(2.9, 6.4) + Vector3.UP * 2.0, Color(1.0, 0.42, 0.1), 5.0, 6.5)
	_lamp(1, from_den(0.0, 8.0) + Vector3.UP * 5.4, Color(1.0, 0.34, 0.08), 4.0, 7.5)
	_lamp(0, ANGEL_SPOT + Vector3(0.1, 2.1, 0.7), Color(1.0, 0.84, 0.5), 1.8, 4.0)
	_lamp(1, DEMON_SPOT + Vector3(-0.45, 0.7, 0.8), Color(1.0, 0.36, 0.09), 1.6, 3.2)
	light_lamps(Vector2.ZERO)


func _lamp(side: int, at: Vector3, color: Color, energy: float, reach: float, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.omni_range = reach
	l.light_specular = 0.1
	l.shadow_enabled = shadow
	add_child(l)
	_lamps.append([l, energy, side])


func light_lamps(how: Vector2) -> void:
	_lit = how
	for l in _lamps:
		var k: float = how[l[2]]
		l[0].light_energy = l[1] * k
		l[0].visible = k > 0.004


func _place_cam(t: float) -> void:
	if cam == null:
		return
	var drift := Vector3(sin(t * 0.05) * 0.3, sin(t * 0.083) * 0.12, sin(t * 0.037) * 0.4)   # (little sideways: she stands between two buttons)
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
		if angel.visible:
			OpenWings.prepare(angel)   # (long before it is played, a sliver a frame)
	if is_instance_valid(demon):
		demon.visible = _built(demon) and not _demon_away
	# (a slow, gentle breath: every part of it under 1 Hz. It was +-0.6 at up to ~1.6 Hz: flicker is a safety issue)
	_ember.light_energy = 3.0 + 0.35 * sin(_t * 2.2) * sin(_t * 1.3)
	if not _lamps.is_empty() and _lit != want:   # (slowly: they come up over half a second and more, and never flicker)
		light_lamps(Vector2(move_toward(_lit.x, want.x, delta * 1.6), move_toward(_lit.y, want.y, delta * 1.6)))
	if _t >= _gag_at and is_instance_valid(demon) and _built(demon):
		_gag_at = _t + 16.0
		_disguise()


static func _built(b: Node) -> bool:
	return not ("pending" in b) or str(b.get("pending")) == ""


func _act(body: Node3D, names: Array) -> void:
	if is_instance_valid(body) and body.has_method("play_first"):
		body.play_first(names, 1.6)


func _poof(at: Vector3) -> void:
	Effects.transform_poof(self, at, 1.1)


# The demon hides as a pumpkin, wiggles, and pops back out; the angel spreads her wings when it's found.
func _disguise() -> void:
	if not is_instance_valid(demon) or _pumpkin == null:
		return
	# Ted, Dec 11: a different classic prop each time, not always the pumpkin (own RNG: never the global one).
	var kinds: Array = PropLib.CLASSIC.keys()
	_prop_rng.randomize()
	var pick: String = kinds[_prop_rng.randi() % kinds.size()]
	var made = await OffMain.run(func(): return PropLib.make_visual(pick), "title disguise")
	if not made is Node3D:
		return
	var fresh: Node3D = made
	fresh.visible = false
	add_child(fresh)
	_pumpkin.queue_free()
	_pumpkin = fresh
	if DisplayServer.get_name() != "headless" and not FirstDraw.known("title disguise"):   # (its first time on this PC: a moment for the background to make what it is drawn with)
		await FirstDraw.settle(null, 5000, true)
		if not is_instance_valid(demon):
			return
		FirstDraw.now_known("title disguise")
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
	tw.tween_interval(0.3)   # (she stands through the first 0.3 s of it)
	tw.tween_callback(func(): OpenWings.play(angel))
