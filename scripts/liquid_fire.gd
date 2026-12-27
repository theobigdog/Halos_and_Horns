# One puddle of Liquid Fire (Ted, Dec 17: "The demon pours out liquid fire wherever they're standing, or running. This
# leaves a puddle/trail of demon-fire"). main.gd decides where they go and who is standing in one; this is the look.
# The molten surface is noise measured in WORLD metres, so the puddles of a trail share one pattern and run together.
# Low flames lick up off it. On ground that is not one open plane (a stair, a kinked roof, a wall's top, the foot of a wall) it is drawn onto
# what is seen there (fire_lay.gd ONTO): on every tread, down the fronts of the steps and a little way over the last edge, its pattern running
# on over each fold as wide as it is on the flat. The flames stand where the ground is. No particles; materials and meshes are shared
# (per-puddle numbers are instance uniforms).
# Sounds are Hellfire's own (fire_sounds.gd: already made at start-up), so there is nothing new to synthesize.
extends Node3D

const Sfx = preload("res://scripts/sfx.gd")
const Effects = preload("res://scripts/effects.gd")
const Fire = preload("res://scripts/fire.gd")
const FireSounds = preload("res://scripts/fire_sounds.gd")
const Lay = preload("res://scripts/fire_lay.gd")
const Skills = preload("res://scripts/skills.gd")

const GROW := 0.35        # seconds to spread out
const COOL := 1.2         # ...and to crust over and go at the end
const LIGHT_EVERY := 4    # only every 4th puddle of a trail has a lamp and a voice
const SPREAD := 1.15      # (its ragged edge averages out at `radius`)
const CELL := 0.22        # m: how closely the ground is felt out (closer than two steps of a stair)
const FLAMES_UP := 0.85   # how high the flames go at most
const POUR_DB := -17.0
const BURN_DB := -21.0

var radius := 0.95
var life_time := 6.0
var serial := 0           # its place in the trail (0: where the pouring began)
var _age := 0.0
var _pool: MeshInstance3D
var _flames: MeshInstance3D
var _light: OmniLight3D
var _burn: AudioStreamPlayer3D
var _lay: RefCounted      # what it lies on (fire_lay.gd)
var _laid := false        # it is drawn onto that, not a disc

static var _cache := {}

# (whole-number hash: the fract/sin ones break along cell edges)
const MOLTEN := """
float h2(ivec2 p) {
	uint n = uint(p.x) * 1597334677u ^ uint(p.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}
float vn(vec2 x) {
	ivec2 i = ivec2(floor(x));
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + ivec2(1, 0)), f.x), mix(h2(i + ivec2(0, 1)), h2(i + ivec2(1, 1)), f.x), f.y);
}
// how far its edge is pushed about
float ragged(vec2 q) {
	return (vn(q * 2.3) - 0.5) * 0.42 + (vn(q * 6.1) - 0.5) * 0.12;
}
// slow currents, then bright seams where the crust parts
float heat(vec2 q, float t) {
	vec2 w = vec2(vn(q * 1.3 + vec2(t * 0.22, 0.0)), vn(q * 1.3 + vec2(7.3, -t * 0.19)));
	float f = vn(q * 2.1 + w * 2.2 + vec2(0.0, t * 0.16)) * 0.65 + vn(q * 5.3 + w * 3.1 - vec2(t * 0.3, 0.0)) * 0.35;
	float seam = 1.0 - smoothstep(0.0, 0.17, abs(f - 0.5));
	return 0.24 + 0.58 * seam + 0.5 * (f - 0.45);
}
vec3 glow(float hot) {
	vec3 c = mix(vec3(0.05, 0.008, 0.012), vec3(0.75, 0.04, 0.012), smoothstep(0.05, 0.35, hot));
	c = mix(c, vec3(2.0, 0.42, 0.03), smoothstep(0.35, 0.68, hot));
	return mix(c, vec3(2.7, 1.45, 0.3), smoothstep(0.75, 1.0, hot));
}
"""

const POOL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;
instance uniform float grow = 1.0;
instance uniform float cool = 0.0;     // 0 molten .. 1 crusted over and gone
varying vec3 wp;
MOLTEN
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 q = wp.xz;
	float edge = length(UV * 2.0 - 1.0) * 1.22 + ragged(q);
	ALBEDO = glow(clamp(heat(q, TIME) - cool * 0.85, 0.0, 1.0));
	ALPHA = (1.0 - smoothstep(grow * 0.9, grow, edge)) * 0.96 * (1.0 - smoothstep(0.45, 1.0, cool));
}
"""

# The same on ground that is not one open plane: a box, and what is seen through it is painted over where the ground is this puddle's.
const LAID_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, blend_mix, fog_disabled, shadows_disabled;
instance uniform float grow = 1.0;
instance uniform float cool = 0.0;
uniform float up_to = 0.6;     // how high and how low it goes on a slope, where no step ends it
uniform float down_to = 0.5;
ONTO
MOLTEN
void fragment() {
	vec3 p = lay_seen(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec2 d = p.xz - lay_at.xz;
	float y = p.y - lay_at.y;
	float r = length(d);
	vec4 c = lay_cell(d);
	bool filled = false;
	if (y < c.x - 0.015 || r > lay_reach) {
		// seen through a crack between two slabs, over level ground: the puddle fills it, and what is seen is its surface
		vec3 ray = p - CAMERA_POSITION_WORLD;
		vec3 s = p;
		vec4 there = c;
		float high = lay_at.y;
		for (int i = 0; i < 2 && ray.y < -0.001; i++) {
			s = CAMERA_POSITION_WORLD + ray * min((high - CAMERA_POSITION_WORLD.y) / ray.y, 1.0);
			there = lay_cell(s.xz - lay_at.xz);
			high = lay_at.y + (there.x < 90.0 ? there.x : 0.0);
		}
		vec2 ds = s.xz - lay_at.xz;
		if (ray.y < -0.001 && s.y > p.y + 0.01 && abs(s.y - high) < 0.02 && abs(there.y - there.x) < 0.06 && length(ds) < min(lay_way(ds) - 0.08, lay_reach)) {
			filled = true;
			p = s;
			c = there;
			d = ds;
			y = p.y - lay_at.y;
			r = length(d);
		}
	}
	if (r > lay_reach || y > c.y + 0.09 || y < c.x - 0.25) {
		discard;
	}
	vec3 way = p - CAMERA_POSITION_WORLD;
	vec2 q = p.xz;
	vec2 q2 = q;
	float over = 0.0;      // 0 the pattern at q .. 1 at q2
	float far = r;
	float gone = 0.0;
	float w = r < lay_least - 0.12 ? lay_reach : lay_way(d);
	vec3 n = vec3(0.0, 1.0, 0.0);
	if (!filled && (lay_steps > 0.5 || abs(y - c.x) > 0.02)) {
		vec4 faces = lay_faces(p, SCREEN_UV, 1.0 / VIEWPORT_SIZE, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
		n = faces.xyz;
		// the pixels along a fold belong to the tread beside it
		float by = c.y - c.x > 0.12 ? 0.03 + length(way) * 0.0015 : 0.008 + length(way) * 0.002;
		if (faces.w > 0.5 && r < w + 0.03 && min(abs(y - c.x), abs(y - c.y)) < by) {
			n = vec3(0.0, 1.0, 0.0);
		} else if (abs(n.y) <= 0.45 && r < w + 0.03 && c.y - c.x < 0.12 && y > c.x - (r > w - 0.1 ? 0.02 : 0.06)) {
			// a lip of a few centimeters in the ground is no front of a step: a hand higher it is over, where a wall or a step goes on
			vec3 up = vec3(p.x, lay_at.y + c.y + 0.13, p.z);
			vec4 at = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(up, 1.0));
			vec3 q3 = lay_seen(at.xy / at.w * 0.5 + 0.5, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
			if (distance(q3, CAMERA_POSITION_WORLD) > distance(up, CAMERA_POSITION_WORLD) + 0.05) {
				n = vec3(0.0, 1.0, 0.0);
			}
		}
	}
	if (abs(n.y) > 0.45) {
		// (between two level treads nothing else is this puddle's: not the sloping top of the wall beside them)
		if (y < c.x - 0.06 || (dot(c.zw, c.zw) > 0.5 && (abs(n.y) < 0.9 || (y > c.x + 0.07 && y < c.y - 0.07)))) {
			discard;
		}
		if (lay_steps < 0.5) {   // (it lies 3 cm over the ground, as the disc on open ground does: the two run into each other)
			q += way.xz * 0.03 / min(way.y, -0.15 * length(way));
			far = length(q - lay_at.xz);
			q2 = q;
		}
		// (a slope goes on past where it still burns: there it runs out as it does at its rim)
		far = max(far, (1.0 - smoothstep(0.93, 0.985, abs(n.y))) * (y > 0.0 ? y / up_to : -y / down_to) * lay_reach * 0.87);
		// round a corner it does not get
		gone = smoothstep(0.0, 0.14, r - w + (vn(q * 5.0) - 0.5) * 0.1);
	} else {
		// something upright: the front of a step, or the edge it runs over
		vec2 f = normalize(n.xz);
		vec4 a = lay_cell(d + f * 0.012);
		vec4 b = lay_cell(d - f * 0.012);
		float lo = min(a.x, b.x);
		float hi = max(a.y, b.y);
		vec2 fall = a.zw + b.zw;
		if (hi - lo > 0.05 && y > lo - 0.03 && y < hi + 0.03 && r < w + 0.05 && dot(f, fall) > 0.6 * length(fall)) {
			// (as if the tread above went on down it, and the one below up it: the pattern neither breaks at a fold nor is drawn out)
			q = p.xz + f * (hi - y);
			q2 = p.xz - f * (y - lo);
			over = smoothstep(0.2, 0.8, (hi - y) / (hi - lo));
		} else if (dot(f, d) > 0.0 && r > w - 0.1) {
			float laps = 0.03 + 0.13 * vn(vec2(dot(p.xz, vec2(-f.y, f.x)) * 4.7, 3.7));
			float top = y > lo + 0.03 ? hi : lo;
			if (y > top + 0.03) {
				discard;
			}
			q = p.xz + f * (top - y);
			q2 = q;
			gone = smoothstep(0.7, 1.0, (top - y) / laps);
			far += (top - y);
		} else {
			discard;
		}
	}
	float edge = far / lay_reach * 1.22 + ragged(q);
	float hot = heat(q, TIME);
	if (over > 0.0) {
		edge = mix(edge, far / lay_reach * 1.22 + ragged(q2), over);
		hot = mix(hot, heat(q2, TIME), over);
	}
	ALBEDO = glow(clamp(hot - cool * 0.85, 0.0, 1.0));
	ALPHA = (1.0 - smoothstep(grow * 0.9, grow, edge)) * (1.0 - gone) * 0.96 * (1.0 - smoothstep(0.45, 1.0, cool));
	LIGHT_VERTEX = vec3(0.0, 0.0, 1e4);   // (out of reach of every decal)
}
"""

# Low flames standing on the puddle (Fire._quads: each quad's random numbers are in its colour).
const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;
instance uniform float seed = 0.0;
instance uniform float fade = 0.0;
// where each of them stands (y: how high) and how much room is over it (w); w 0: wherever its own numbers put it, on flat ground
instance uniform vec4 s0 = vec4(0.0);
instance uniform vec4 s1 = vec4(0.0);
instance uniform vec4 s2 = vec4(0.0);
instance uniform vec4 s3 = vec4(0.0);
instance uniform vec4 s4 = vec4(0.0);
instance uniform vec4 s5 = vec4(0.0);
instance uniform vec4 s6 = vec4(0.0);
varying vec2 uvv;
varying float sd;
varying float ph;
NOISE
void vertex() {
	float s = COLOR.r;
	float ang = COLOR.g * 6.2831853 + seed * 3.0;
	float p = fract(TIME * (0.6 + s * 0.5) + s * 7.31 + seed);
	float r = sqrt(COLOR.b) * 0.72;
	vec3 right = transpose(mat3(MODEL_MATRIX)) * INV_VIEW_MATRIX[0].xyz;
	right.y = 0.0;
	right = normalize(right + vec3(1e-4, 0.0, 0.0));
	float grow = sin(3.14159 * p) * (1.0 - fade);
	float sway = sin(TIME * 5.0 + s * 40.0 + UV.y * 3.0) * 0.07 * UV.y;
	int one = VERTEX_ID / 6;
	vec4 put = one == 0 ? s0 : one == 1 ? s1 : one == 2 ? s2 : one == 3 ? s3 : one == 4 ? s4 : one == 5 ? s5 : s6;
	vec3 foot = vec3(cos(ang) * r, 0.0, sin(ang) * r);
	float high = (0.34 + s * 0.42) * grow;
	if (put.w > 0.0) {
		foot = put.xyz;
		high = min(high, max(put.w - 0.06, 0.0));
	}
	VERTEX = foot + right * ((UV.x - 0.5) * (0.3 + s * 0.2) + sway) + vec3(0.0, UV.y * high, 0.0);
	uvv = UV;
	sd = s;
	ph = p;
}
void fragment() {
	float y = uvv.y;
	float prof = pow(1.0 - y, 1.1) * (0.55 + 0.45 * smoothstep(0.0, 0.3, y));
	float f = vnoise(vec3(uvv.x * 4.0, y * 3.0 - TIME * 4.0, sd * 17.0));
	float f2 = vnoise(vec3(uvv.x * 9.0, y * 6.0 - TIME * 6.5, sd * 5.0));
	float d = abs(uvv.x - 0.5 + (f - 0.5) * 0.75 * y) * 2.0 / max(prof, 0.001);
	float k = (1.0 - d) * 0.85 + (f2 - 0.5) * (0.4 + 0.9 * y) - y * 0.1;   // (torn at the tip, or they stand there like cones)
	ALBEDO = fire_ramp(0.42 + k * 0.5 - y * 0.2 - ph * 0.1);
	ALPHA = smoothstep(0.0, 0.6, k) * (1.0 - smoothstep(0.55, 1.0, ph)) * smoothstep(0.0, 0.2, y) * (1.0 - fade) * 0.9;
}
"""


static func _mat(key: String) -> ShaderMaterial:
	if not _cache.has(key):
		var code: String = FLAME_SHADER.replace("NOISE", Fire.NOISE) if key == "flame" else (POOL_SHADER if key == "pool" else LAID_SHADER).replace("MOLTEN", MOLTEN).replace("ONTO", Lay.ONTO)
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.render_priority = 1 if key == "flame" else 0
		_cache[key] = m
	return _cache[key]


static func _disc() -> PlaneMesh:
	if not _cache.has("disc"):
		var p := PlaneMesh.new()
		p.size = Vector2(2, 2)
		_cache["disc"] = p
	return _cache["disc"]


static func _part(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _flame_mesh() -> ArrayMesh:
	var n: int = [3, 5, 7][clampi(Effects.quality, 0, 2)]
	return Fire._quads("pour%d" % n, n, 1313, AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 1.2, 2.4)))


func _ready() -> void:
	_pool = _part(_disc(), _mat("pool"))
	_flames = _part(_flame_mesh(), _mat("flame"))
	_flames.set_instance_shader_parameter("seed", fposmod(global_position.x * 1.7 + global_position.z * 2.9, 7.0))
	add_child(_pool)
	add_child(_flames)
	_lay = ground(self, global_position, radius)
	_laid = _lay.found and not _lay.plane
	if _laid:
		_pool.mesh = Fire._box()
		_pool.material_override = _lay.lay_down(_mat("laid"))
		var high: Vector2 = _lay.heights()
		_pool.scale = Vector3(_lay.reach * 2.0, high.y - high.x + 0.4, _lay.reach * 2.0)
	else:
		basis = Fire._basis_up(_lay.normal if _lay.found and _lay.normal.y > 0.4 else Vector3.UP if _lay.found else _normal())
	if _lay.bumpy():
		_stand_flames()
	# (each a hair higher than the one before, so a trail's puddles never fight over a pixel)
	_pool.position.y = (_lay.heights().x + _lay.heights().y) * 0.5 - 0.05 if _laid else 0.03 + 0.002 * float(serial % 6)
	_flames.position.y = 0.03
	if serial % LIGHT_EVERY == 0:
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.4, 0.12)
		_light.omni_range = 4.0
		_light.light_specular = 0.0
		_light.light_volumetric_fog_energy = 0.0
		_light.position.y = 0.6
		add_child(_light)
		_burn = _voice(FireSounds.burn(), BURN_DB)
	if serial == 0:
		_voice(FireSounds.ignite(), POUR_DB).pitch_scale = 0.8
	_update()


func _voice(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.unit_size = 6.0
	v.max_distance = 45.0
	v.volume_db = db
	Sfx.put(v, stream)
	add_child(v)
	v.play()
	return v


# Each flame on a spot of real ground, straight up, no higher than there is room.
func _stand_flames() -> void:
	_flames.basis = basis.inverse()
	var arr := _flames.mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var seed: float = fposmod(global_position.x * 1.7 + global_position.z * 2.9, 7.0)
	var taken := []
	for i in mini(colors.size() / 6, 7):
		var c := colors[i * 6]
		var ang := c.g * TAU + seed * 3.0
		var r := sqrt(c.b) * 0.72 * radius
		var g: Vector4 = _lay.ground(cos(ang) * r, sin(ang) * r, taken)
		_flames.set_instance_shader_parameter("s%d" % i, Vector4(g.x / radius, g.y, g.z / radius, maxf(g.w, 0.01)))
	_flames.extra_cull_margin = 1.0


func _normal() -> Vector3:
	var at := global_position
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.5))
	var n: Vector3 = hit.get("normal", Vector3.UP)
	return n.normalized() if n.y > 0.4 else Vector3.UP


func _update() -> void:
	var g := clampf(_age / GROW, 0.0, 1.0)
	var cool := clampf(1.0 - (life_time - _age) / COOL, 0.0, 1.0)
	if not _laid:
		_pool.scale = Vector3(radius, 1.0, radius) * SPREAD
	_pool.set_instance_shader_parameter("grow", lerpf(0.3, 1.0, 1.0 - (1.0 - g) * (1.0 - g)))
	_pool.set_instance_shader_parameter("cool", cool)
	_flames.scale = Vector3(radius, 1.0, radius) * (1.0 if _lay.bumpy() else lerpf(0.4, 1.0, g))
	_flames.set_instance_shader_parameter("fade", maxf(cool, 1.0 - g))
	if _light:
		var t := Time.get_ticks_msec() * 0.001 + serial
		_light.light_energy = (1.1 + 0.15 * sin(t * 9.0) + 0.1 * sin(t * 23.0)) * g * (1.0 - cool)
		_burn.volume_db = BURN_DB + linear_to_db(maxf(1.0 - cool, 0.01))


func _process(delta: float) -> void:
	_age += delta
	if _age >= life_time:
		queue_free()
		return
	_update()


# What a puddle poured at `spot` lies on.
static func ground(world: Node3D, spot: Vector3, r: float) -> RefCounted:
	var n := clampi(ceili(r * SPREAD / CELL), 5, 9) * 2
	return Lay.of(world.get_world_3d(), spot, r * SPREAD, -0.5, Skills.POUR_REACH_UP, FLAMES_UP, n, true)


# Do feet there burn in it? (main.gd's: how far and how high it reaches it has asked already.)
static func burns(world: Node3D, spot: Vector3, r: float, feet: Vector3) -> bool:
	return ground(world, spot, r).burns(feet)


# fx_warmup.gd: the shaders, tiny, as they are drawn in a game.
static func warm_node() -> Node3D:
	var n := Node3D.new()
	n.add_child(_part(Fire._box(), Fire.mark_material()))   # (Hellfire's scorch where the ground is not one open plane)
	n.add_child(_part(Fire._box(), _mat("laid")))
	n.add_child(_part(_disc(), _mat("pool")))
	n.add_child(_part(_flame_mesh(), _mat("flame")))
	n.scale = Vector3.ONE * 0.002
	return n
