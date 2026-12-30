# The Rainbow Keeper's blessing (Ted, Dec 17: "Please add a new Blessing for the Rainbow Keeper... We could also mix
# things up and make her projectiles the multi-colored bubbles too?"): "rainbow_bubble", open to every angel like the
# others; her matching set brings it (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts
# with it exactly as it does every other blessing; this file only draws it.
#  - in flight: a soap bubble about 0.3 m across, its skin a thin film of swirling rainbow bands in her six colours
#    (rainbow_keeper_head.gd RAINBOW_CODE, softened as a soap film softens them), the colour strongest toward its rim and
#    the middle nearly clear, the film thinning to clear at the top as a real bubble's does, a bright window caught on
#    it and a smaller glint opposite; it wobbles as it flies (squashing and stretching, its skin rippling), with three
#    tiny bubbles circling and trailing it;
#  - behind it (projectile.gd RIBBON_SHADER style 17): a soft pastel band of her rainbow, the colours side by side
#    across it, wavering, little bubble rings drifting in it; motes shed off it: tiny bubbles drifting away and up, the
#    odd pastel twinkle;
#  - where it lands: it pops: a ring of the film flicking outward and tearing, a spray of droplets and a few
#    mini-bubbles, a flat ring over the surface and a rainbow sheen left lying on it that fades away over a second.
# Nothing flashes: every glow is steady or fades over a third of a second or more. Visual randomness: each throw's own
# generator (projectile.gd _rng). Sounds: blessing_sounds.gd _bubble_throw / _bubble_impact.
extends RefCounted

const R := 0.15                # the bubble's radius (m): 0.3 m across
const ORBIT := 0.24            # how far out its three tiny bubbles circle (m)
const MINT := Color("#7af0c8")
# her six colours, as seen (RAINBOW_CODE's stops), for sprites coloured one at a time
const STOPS := [Color(0.93, 0.11, 0.13), Color(1.0, 0.54, 0.13), Color(1.0, 0.83, 0.16), Color(0.32, 0.8, 0.36),
		Color(0.17, 0.6, 1.0), Color(0.6, 0.34, 0.96)]

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	var body: Node3D = p.get("_body")
	p.call("_mesh_child", body, mesh(), material())
	# a faint pale halo so it still reads at a distance (the film itself is mostly clear)
	p.call("_glow_sprite", p, Color(0.9, 1.0, 0.97), 0.55, 0.1)
	var extras: Array = p.get("_extras")
	for i in 3:
		var b: MeshInstance3D = p.call("_mesh_child", p, _P()._quad(), sprite_mat(0, Color(1, 1, 1, 1), 1.25))
		b.scale = Vector3.ONE * [0.05, 0.062, 0.04][i]   # (the quad is the bubble's width / 0.86)
		b.set_instance_shader_parameter("spin", i * 2.1)
		extras.append(b)


# Its flight frame: X along the flight, Y up across it, Z to the side.
static func frame(dir: Vector3) -> Basis:
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.BACK
	return Basis(dir, side.cross(dir).normalized(), side)


# Each frame: the bubble wobbles (stretching along its flight and squeezing across it, then back, two wobbles out of
# step so it never settles into a beat) and turns slowly; its three tiny bubbles circle it on tilted orbits a little
# behind it, as if it were towing them.
static func spin(p: Node3D, dir: Vector3) -> void:
	var t: float = p.get("_t")
	var body: Node3D = p.get("_body")
	var a := 0.07 * sin(t * 11.0) + 0.035 * sin(t * 17.3 + 1.1)
	var b := 0.04 * sin(t * 8.3 + 0.4)
	var f := frame(dir)
	body.basis = f * Basis.from_scale(Vector3(1.0 + a, 1.0 - a * 0.6 + b, 1.0 - a * 0.6 - b)) * Basis(Vector3.UP, t * 0.9)
	var extras: Array = p.get("_extras")
	for i in 3:
		var m: Node3D = extras[i]
		var ang := t * (4.2 + i * 1.1) * (1.0 if i != 1 else -1.0) + i * TAU / 3.0
		var tilt := Basis(f.x, 0.5 + 0.6 * i)
		var r := ORBIT * (0.9 + 0.12 * i)
		m.position = tilt * (f.y * cos(ang) + f.z * sin(ang)) * r - f.x * (0.07 + 0.04 * i)
		m.set_instance_shader_parameter("spin", t * 0.6 + i * 2.1)


# A mote shed behind it: a tiny bubble drifting off and up (mostly), or a pastel twinkle.
static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var jit: Vector3 = p.call("_rand_dir") * 0.08
	if rng.randf() < 0.72:
		var s := rng.randf_range(0.05, 0.095)
		P._fly(parent, P._quad(), sprite_mat(0, Color(1, 1, 1, 1), 1.25), at + jit * 2.0, {
			"vel": p.call("_rand_dir") * 0.22 + Vector3(0, 0.22, 0), "drag": 1.4, "life": rng.randf_range(0.8, 1.2),
			"s0": s, "s1": s * 1.15, "sway": 0.05, "spin": rng.randf_range(-0.8, 0.8), "spin0": rng.randf() * TAU})
	else:
		var c: Color = STOPS[rng.randi() % 6].lerp(Color.WHITE, 0.4)
		P._fly(parent, P._quad(), P._sprite_mat(1, c, 1.8), at + jit, {
			"vel": p.call("_rand_dir") * 0.25, "drag": 1.8, "life": rng.randf_range(0.35, 0.5),
			"s0": rng.randf_range(0.07, 0.1), "s1": 0.015, "spin": rng.randf_range(-3.0, 3.0)})


# ---------------------------------- where it lands ----------------------------------

# It pops: the film's ring flicking out and tearing, a flat ring over the surface, droplets sprayed, mini-bubbles
# floating up from the spot, and (not on a demon) a rainbow sheen left on the surface, fading over a second.
static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * R * 0.8
	P._fly(parent, q, sprite_mat(1, Color(1, 1, 1, 0.95), 1.35), at, {
		"life": 0.32, "s0": R * 2.3, "s1": R * 6.0, "spin": 0.0001, "spin0": rng.randf() * TAU})
	P._fly(parent, q, P._sprite_mat(3, Color(MINT.r, MINT.g, MINT.b, 0.55), 1.3, false), pos + n * 0.02, {
		"basis": flat, "life": 0.4, "s0": 0.2, "s1": 1.1})
	for i in int(8 * count) + 2:
		P._fly(parent, q, P._sprite_mat(4, Color(0.86, 0.95, 1.0, 0.8), 1.3), at + _rdir(rng) * R * 0.7, {
			"vel": (_rdir(rng) + n * 0.8).normalized() * rng.randf_range(1.4, 2.8), "grav": 9.8,
			"life": rng.randf_range(0.3, 0.5), "s0": rng.randf_range(0.05, 0.08), "s1": 0.03})
	for i in int(5 * count) + 1:
		var s := rng.randf_range(0.05, 0.11)
		P._fly(parent, q, sprite_mat(0, Color(1, 1, 1, 1), 1.25), at + _rdir(rng) * R * 0.6, {
			"vel": n * 0.35 + Vector3(0, 0.3, 0) + _rdir(rng) * 0.6, "drag": 2.0, "life": rng.randf_range(0.8, 1.3),
			"s0": s, "s1": s * 1.1, "sway": 0.04, "spin": rng.randf_range(-0.8, 0.8), "spin0": rng.randf() * TAU})
	if not on_demon:
		P._fly(parent, q, sprite_mat(2, Color(1, 1, 1, 0.9), 1.15, false), pos + n * 0.012, {
			"basis": flat, "life": 1.0, "s0": 0.55, "s1": 0.8, "spin": 0.0001, "spin0": rng.randf() * TAU})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the bubble ----------------------------------

# A sphere of radius R, 24 sides by 12 rings (a facet stands 0.6 mm off the curve: round). ~600 triangles.
static func mesh() -> Mesh:
	return _cached("mesh", func():
		var s := SphereMesh.new()
		s.radius = R
		s.height = R * 2.0
		s.radial_segments = 24
		s.rings = 12
		return s)


# Two passes on the one mesh: its far side first (the film seen through the bubble, fainter), then its near side, so
# the near side is always drawn over the far one whatever the camera does.
static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var front := ShaderMaterial.new()
		var fs: Shader = load("res://scripts/shader_ahead.gd").of(FILM_SHADER.replace("$CULL", "cull_back").replace("$KEEPER", KEEPER_CODE))
		front.shader = fs
		front.set_shader_parameter("r", R)
		front.set_shader_parameter("far_side", false)
		var back := ShaderMaterial.new()
		var bs: Shader = load("res://scripts/shader_ahead.gd").of(FILM_SHADER.replace("$CULL", "cull_front").replace("$KEEPER", KEEPER_CODE))
		back.shader = bs
		back.set_shader_parameter("r", R)
		back.set_shader_parameter("far_side", true)
		back.next_pass = front
		return back)


# shape 0 a tiny bubble, 1 the film tearing as it pops (a ring), 2 a rainbow sheen lying on a surface.
static func sprite_mat(shape: int, c: Color, boost: float, face_cam := true) -> ShaderMaterial:
	return _cached("sprite_%d_%s_%.2f_%s" % [shape, c.to_html(), boost, face_cam], func():
		var m := ShaderMaterial.new()
		m.shader = _cached("sprite_shader", func():
			var s: Shader = load("res://scripts/shader_ahead.gd").of(SPRITE_SHADER.replace("$KEEPER", KEEPER_CODE))
			return s)
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("boost", boost)
		m.set_shader_parameter("shape", shape)
		m.set_shader_parameter("face_cam", face_cam)
		return m)


# Her rainbow going round and round (a soap film's colours repeat with its thickness), as seen: h 0 cherry red, 1/6
# tangerine, 2/6 sunshine, 3/6 grass, 4/6 azure, 5/6 violet, and on round to red again. The stops are
# rainbow_keeper_head.gd RAINBOW_CODE's. (projectile.gd's RIBBON_SHADER carries the same six as `keeper`.)
const KEEPER_CODE := """
vec3 keeper(float h) {
	vec3 s[6] = vec3[6](vec3(0.93, 0.11, 0.13), vec3(1.0, 0.54, 0.13), vec3(1.0, 0.83, 0.16), vec3(0.32, 0.8, 0.36),
			vec3(0.17, 0.6, 1.0), vec3(0.6, 0.34, 0.96));
	float t = fract(h) * 6.0;
	int i = int(t) % 6;
	return mix(s[i], s[(i + 1) % 6], smoothstep(0.0, 1.0, fract(t)));
}
"""

# The film. Its thickness is a slow swirl over the bubble (two warped waves turning with time), thicker toward the
# bottom where the soap drains; its colour is her rainbow by that thickness and by how slant we see it (a film's
# colours shift toward its rim), softened toward white. Seen face on it is nearly clear; toward the rim it thickens to
# colour (Fresnel). Where it is thinnest it goes clear. The near side carries the reflections: a four-paned window high
# on one side and a small round glint low on the other, fixed to the view (reflections stay put as the bubble turns).
# Unshaded (a soap film shows what it reflects, not the sun on it), so it reads the same in shade and sun.
const FILM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, $CULL, shadows_disabled;
uniform float r = 0.15;
uniform bool far_side = false;
varying vec3 op;
$KEEPER
void vertex() {
	op = VERTEX / r;
	float ph = MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z * 2.3;
	VERTEX += NORMAL * r * 0.02 * sin(TIME * 9.0 + op.y * 4.0 + op.x * 3.0 + ph);
}
void fragment() {
	vec3 d = normalize(op);
	float ndv = min(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.0);     // (a hair over 1 by rounding, and pow() below is no number)
	float fr = pow(1.0 - ndv, 1.8);
	float th = 0.5 + 0.3 * sin(3.0 * d.x + 2.0 * d.y + TIME * 1.3 + 1.5 * sin(4.0 * d.z - TIME * 0.9))
			+ 0.2 * sin(5.0 * d.y - 3.0 * d.z + TIME * 0.7 + sin(3.0 * d.x + TIME * 0.5)) - 0.32 * d.y;
	vec3 film = mix(keeper(th * 0.95 + fr * 0.4), vec3(1.0), 0.22);
	float thin = smoothstep(0.02, 0.28, th);
	float a = (0.07 + 0.78 * fr) * mix(0.3, 1.0, thin);
	vec3 c = film;
	if (far_side) {
		a *= 0.5;
	} else {
		vec2 q = NORMAL.xy;
		vec2 w0 = vec2(-0.4, 0.44);
		float box = length(max(abs(q - w0) - vec2(0.1, 0.075), vec2(0.0))) - 0.035;
		float win = 1.0 - smoothstep(-0.01, 0.015, box);
		float bars = max(1.0 - smoothstep(0.006, 0.014, abs(q.x - w0.x)), 1.0 - smoothstep(0.006, 0.014, abs(q.y - w0.y)));
		win *= 1.0 - 0.8 * bars * (1.0 - smoothstep(0.03, 0.08, fwidth(q.x) * 4.0));
		float glint = (1.0 - smoothstep(0.03, 0.065, length(q - vec2(0.36, -0.38)))) * 0.75;
		float hi = max(win * 0.95, glint);
		c = mix(c, vec3(1.0), hi);
		a = max(a, hi);
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * 1.2;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

# Its sprites (as projectile.gd SPRITE_SHADER, with `fade` and `spin` set by Projectile._fly). Colours are her rainbow
# (as seen, made linear here once), tinted by `col`.
const SPRITE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float boost = 1.5;
uniform int shape = 0;
uniform bool face_cam = true;
instance uniform float fade = 1.0;
instance uniform float spin = 0.0;
$KEEPER
void vertex() {
	if (face_cam) {
		mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = mv * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
				vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
				vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(p);
	float ang = atan(p.y, p.x);
	float a = 0.0;
	vec3 c = vec3(1.0);
	if (shape == 0) {
		// a tiny bubble: a thin rim of her rainbow going round it (turned by `spin`), a faint fill, a white glint
		// high on one side (fixed to the view, as the big one's)
		float rim = exp(-pow(abs((r - 0.8) * 10.0), 2.0));
		float fill = 0.1 * (1.0 - smoothstep(0.72, 0.86, r));
		float hl = 1.0 - smoothstep(0.1, 0.2, length(p - vec2(-0.34, 0.36)));
		c = mix(mix(keeper(ang / 6.2832 + spin * 0.15), vec3(1.0), 0.3), vec3(1.0), hl);
		a = rim * 0.9 + fill + hl * 0.9;
	} else if (shape == 1) {
		// the film tearing as it pops: a thin ring of her rainbow breaking into arcs (`spin`, fixed for each pop, picks
		// where it tears), soft flecks just outside it
		float brk = 0.55 * sin(ang * 5.0 + spin * 3.0) + 0.45 * sin(ang * 9.0 - spin * 2.0);
		float keep = smoothstep(-0.35, 0.15, brk);
		float ring = exp(-pow(abs((r - 0.78) * 13.0), 2.0)) * keep;
		float fl = exp(-pow(abs((r - 0.9) * 22.0), 2.0)) * smoothstep(0.55, 0.85, sin(ang * 17.0 + spin * 5.0)) * 0.7;
		c = mix(keeper(ang / 6.2832 + spin * 0.2), vec3(1.0), 0.25);
		a = (ring + fl) * (1.0 - smoothstep(0.92, 1.0, r));
	} else {
		// a rainbow sheen left lying on a surface (the film's soap): soft rings of her colours, swirled and slowly
		// turning, fading out toward its edge
		float h = r * 1.4 + 0.22 * sin(ang * 3.0 + TIME * 1.2 + r * 4.0 + spin) + TIME * 0.12;
		c = mix(keeper(h), vec3(1.0), 0.32);
		a = (1.0 - smoothstep(0.35, 0.95, r)) * (0.32 + 0.14 * sin(h * 12.566));
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * col.rgb * boost;
	ALPHA = clamp(a * col.a * fade, 0.0, 1.0);
}
"""
