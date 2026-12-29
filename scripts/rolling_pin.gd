# The Sugarwing Seraph's blessing (Ted, Dec 17: "please add a Rolling Pin Blessing"; she is the bakery's pastry-chef
# angel, tall/sugarwing_seraph.gd): "rolling_pin", open to every angel like the others; her matching set brings it
# (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it exactly as it does every
# other blessing; this file only draws it.
#  - in flight: a classic wooden rolling pin (~0.32 m: a smooth barrel with softly rounded ends and two turned handles,
#    each with a bead at its neck and a knob at its end), warm maple with its grain running along it, the barrel dusted
#    with flour; it tumbles end over end (cartoon fast) and rolls a little about its own length, a faint floury whirl
#    sweeping round both ends (WHIRL, a sprite turning with it);
#  - behind it (projectile.gd RIBBON_SHADER style 18): a soft band of flour, white blushing to her jacket's pink at its
#    edges and toward the tail, breaking into puffs, a few rainbow sprinkles tumbling in it; motes shed off it: puffs of
#    flour and the odd rainbow sprinkle (her wings' icing sprinkles);
#  - where it lands: a cartoon BONK: a puffy cartoon cloud outlined in pink with little impact dashes round it, a ring
#    over the surface, a burst of flour puffs rolling out, sprinkles scattering and a dusting of flour left lying there;
#    the pin bounces off end over end (as the acorn's halves fly in projectile.gd) and shrinks away.
# Nothing flashes: every glow is steady or fades over a third of a second or more. Visual randomness: each throw's own
# generator (projectile.gd _rng). Sounds: blessing_sounds.gd _pin_throw / _pin_impact.
extends RefCounted

const SPIN := 13.0             # rad/s end over end (~2 turns a second)
const ROLL := 5.0              # rad/s about its own length
const WHIRL := 0.36            # the whirl sprite's size (m): its arcs just past the handles' ends
const FLOUR := Color(0.97, 0.95, 0.91)
const PINK := Color(1.0, 0.62, 0.78)
# rainbow sprinkles (as on her wings' icing), as seen
const SPRINKLES := [Color("#ff6fae"), Color("#ffd84a"), Color("#5fdcae"), Color("#62b8ff"), Color("#b48cff"),
		Color("#ff9a3d"), Color("#fffaf0")]

# The barrel, [radius, y] (m) from its bottom end's middle up: flat ends whose edge rounds over into a barrel a hair
# fuller in the middle. The handles are turned: a short spindle out of the barrel's end, a bead, a neck, a grip
# swelling and easing again, a rounded knob. Drawn bottom handle, barrel, top handle (BARREL, HANDLE mirrored, HANDLE).
const BARREL := [[0.0, -0.095], [0.022, -0.095], [0.0272, -0.0937], [0.0294, -0.0908], [0.03, -0.087], [0.0304, -0.045],
		[0.0306, 0.0], [0.0304, 0.045], [0.03, 0.087], [0.0294, 0.0908], [0.0272, 0.0937], [0.022, 0.095], [0.0, 0.095]]
const HANDLE := [[0.0092, 0.0942], [0.0092, 0.0985], [0.0122, 0.1003], [0.0134, 0.1028], [0.0122, 0.1053],
		[0.0104, 0.1078], [0.0114, 0.1135], [0.0134, 0.1245], [0.0143, 0.1365], [0.0137, 0.1475], [0.0124, 0.1535],
		[0.0118, 0.1562], [0.0101, 0.159], [0.0068, 0.1606], [0.0, 0.1611]]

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
	var pin: MeshInstance3D = p.call("_mesh_child", body, mesh(), material())
	(p.get("_extras") as Array).append(pin)
	var whirl: MeshInstance3D = p.call("_mesh_child", body, _P()._quad(), sprite_mat(0, Color(1.0, 0.97, 0.95, 0.5), 1.3, false))
	whirl.scale = Vector3.ONE * WHIRL
	p.call("_glow_sprite", p, FLOUR, 0.5, 0.08)


# Its flight plane: X along the flight, Y up across it, Z to the side.
static func frame(dir: Vector3) -> Basis:
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.BACK
	return Basis(dir, side.cross(dir).normalized(), side)


# Each frame: end over end (the top end going forward over the top), the pin itself rolling about its own length.
static func spin(p: Node3D, dir: Vector3) -> void:
	var body: Node3D = p.get("_body")
	var t: float = p.get("_t")
	body.basis = frame(dir) * Basis(Vector3.BACK, -t * SPIN)
	var pin: Node3D = (p.get("_extras") as Array)[0]
	pin.basis = Basis(Vector3.UP, t * ROLL)


# A mote shed behind it: a puff of flour (mostly), or a rainbow sprinkle tumbling down.
static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var jit: Vector3 = p.call("_rand_dir") * 0.06
	if rng.randf() < 0.66:
		P._fly(parent, P._quad(), P._sprite_mat(18, Color(FLOUR.r, FLOUR.g, FLOUR.b, 0.4), 1.0), at + jit * 2.0, {
			"vel": p.call("_rand_dir") * 0.2 + Vector3(0, -0.08, 0), "drag": 1.6, "life": rng.randf_range(0.6, 0.9),
			"s0": rng.randf_range(0.08, 0.12), "s1": rng.randf_range(0.24, 0.32), "spin": rng.randf_range(-0.6, 0.6)})
	else:
		P._fly(parent, P._quad(), sprite_mat(1, SPRINKLES[rng.randi() % SPRINKLES.size()], 1.1), at + jit, {
			"vel": p.call("_rand_dir") * 0.5, "grav": 4.0, "drag": 0.8, "life": rng.randf_range(0.5, 0.7),
			"s0": 0.035, "s1": 0.03, "spin": rng.randf_range(-9.0, 9.0), "spin0": rng.randf() * TAU})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * 0.06
	var vel: Vector3 = p.get("velocity")
	var dir := vel.normalized() if vel.length() > 0.01 else -n
	# BONK: the cartoon cloud with its dashes, a ring over the surface
	P._fly(parent, q, sprite_mat(2, Color(1, 1, 1, 1), 1.1), at + n * 0.22, {
		"life": 0.34, "s0": 0.4, "s1": 0.85, "spin": 0.0001, "spin0": rng.randf() * TAU})
	P._fly(parent, q, P._sprite_mat(3, Color(PINK.r, PINK.g, PINK.b, 0.7), 1.2, false), pos + n * 0.015, {
		"basis": flat, "life": 0.36, "s0": 0.15, "s1": 1.15})
	# flour puffs rolling out over the surface and up
	for i in int(5 * count) + 2:
		var a := TAU * i / (int(5 * count) + 2.0) + rng.randf_range(-0.4, 0.4)
		var out: Vector3 = flat.x * cos(a) + flat.y * sin(a)
		P._fly(parent, q, P._sprite_mat(18, Color(FLOUR.r, FLOUR.g, FLOUR.b, 0.6), 1.05), at + n * 0.08, {
			"vel": out * rng.randf_range(0.7, 1.2) + n * rng.randf_range(0.2, 0.5), "drag": 2.4,
			"life": rng.randf_range(0.75, 1.05), "s0": 0.18, "s1": rng.randf_range(0.55, 0.7), "spin": rng.randf_range(-0.6, 0.6)})
	# sprinkles scattering
	for i in int(9 * count) + 2:
		P._fly(parent, q, sprite_mat(1, SPRINKLES[rng.randi() % SPRINKLES.size()], 1.1), at + _rdir(rng) * 0.03, {
			"vel": (_rdir(rng) + n * 1.1).normalized() * rng.randf_range(1.4, 2.8), "grav": 9.8,
			"life": rng.randf_range(0.45, 0.65), "s0": 0.04, "s1": 0.035, "spin": rng.randf_range(-12.0, 12.0),
			"spin0": rng.randf() * TAU})
	# the pin bouncing off, tumbling end over end, and shrinking away
	var body: Node3D = p.get("_body")
	P._fly(parent, mesh(), material(), at + n * 0.1, {
		"vel": n * 3.2 + dir.slide(n) * 1.0 + _rdir(rng) * 0.4, "grav": 9.8, "life": 0.8, "s0": 1.0, "solid": true,
		"rot": Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), rng.randf_range(10, 14)),
		"basis": body.basis if is_instance_valid(body) else frame(dir)})
	if not on_demon:
		P._fly(parent, q, sprite_mat(3, Color(1, 1, 1, 0.85), 1.0, false), pos + n * 0.01, {
			"basis": flat, "life": 1.4, "s0": 0.5, "s1": 0.62, "spin": 0.0001, "spin0": rng.randf() * TAU})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the pin ----------------------------------

# One mesh, one surface, in metres along Y, its middle at the spin centre. UV2.x says what each part is (0 the barrel,
# 1 a handle). Barrel 20 sides (a facet 0.4 mm off the curve), handles 14. ~1,200 triangles.
static func mesh() -> Mesh:
	return _cached("mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var low := []
		for k in range(HANDLE.size() - 1, -1, -1):
			low.append([HANDLE[k][0], -HANDLE[k][1]])
		_lathe(st, low, 14, 1)
		_lathe(st, BARREL, 20, 0)
		_lathe(st, HANDLE, 14, 1)
		return st.commit())


# A smooth solid of revolution about Y ([radius, y] from the bottom up), faces outward (as herald_dagger.gd's).
static func _lathe(st: SurfaceTool, prof: Array, n: int, part: int) -> void:
	var nr := []
	for k in prof.size():
		var a: Array = prof[maxi(k - 1, 0)]
		var b: Array = prof[mini(k + 1, prof.size() - 1)]
		var d := Vector2(b[0] - a[0], b[1] - a[1]).normalized()
		nr.append(Vector2(d.y, -d.x))
	for k in prof.size() - 1:
		for i in n:
			var q := []
			for c in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				var ang: float = TAU * c[1] / n
				var pr: Array = prof[c[0]]
				var nn: Vector2 = nr[c[0]]
				q.append([Vector3(cos(ang) * pr[0], pr[1], sin(ang) * pr[0]),
						Vector3(cos(ang) * nn.x, nn.y, sin(ang) * nn.x).normalized()])
			for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var face: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0])
				if face.length() < 1e-12:
					continue
				var out: Vector3 = t[0][1] + t[1][1] + t[2][1]
				for v in ([t[0], t[2], t[1]] if face.dot(out) > 0.0 else t):
					st.set_normal(v[1])
					st.set_uv2(Vector2(part, 0))
					st.add_vertex(v[0])


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(WOOD_SHADER)
		m.shader = s
		return m)


# shape 0 the floury whirl of it turning end over end (turning with it), 1 a sprinkle, 2 the cartoon bonk cloud,
# 3 a dusting of flour lying on a surface.
static func sprite_mat(shape: int, c: Color, boost: float, face_cam := true) -> ShaderMaterial:
	return _cached("sprite_%d_%s_%.2f_%s" % [shape, c.to_html(), boost, face_cam], func():
		var m := ShaderMaterial.new()
		m.shader = _cached("sprite_shader", func():
			var s: Shader = load("res://scripts/shader_ahead.gd").of(SPRITE_SHADER)
			return s)
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("boost", boost)
		m.set_shader_parameter("shape", shape)
		m.set_shader_parameter("face_cam", face_cam)
		return m)


# The wood, colours as seen, made linear once. Warm maple: pale honey with darker late-wood lines running along the
# pin, wandering a little round it as turned grain does, fine fibres along it; the handles a touch warmer and smoother
# (polished by hands). Flour dusts the barrel in soft patches, most of it toward the middle, with specks. Seen too
# small to draw, the fine grain and specks fade to their average so nothing glitters. Everything measured in metres
# on the pin (its own position), so the pattern is seamless all round.
const WOOD_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
varying flat float part;
varying vec3 lp;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float hh(vec2 c) {
	uvec2 u = uvec2(ivec2(c) + ivec2(65536));
	uint h = (u.x * 1597334677u) ^ (u.y * 3812015801u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h) / 4294967295.0;
}
float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	part = UV2.x + 0.5;
	lp = VERTEX;
}
void fragment() {
	float ang = atan(lp.z, lp.x);
	float y = lp.y;
	float tiny = smoothstep(0.3, 0.9, fwidth(y) * 220.0);
	float wob = vnoise(vec2(lp.x * 70.0 + y * 9.0, lp.z * 70.0 - y * 6.0)) * 2.6 + sin(y * 19.0 + lp.x * 40.0) * 0.5;
	float late = smoothstep(0.62, 0.95, abs(sin(ang * 4.0 + wob)));
	float fib = vnoise(vec2(lp.x * 900.0 + lp.z * 300.0, y * 60.0)) * vnoise(vec2(lp.z * 700.0, y * 45.0 + 3.0));
	late = mix(late, 0.22, tiny);
	fib = mix(fib, 0.25, tiny);
	vec3 c = mix(vec3(0.9, 0.7, 0.47), vec3(0.72, 0.48, 0.27), late * 0.75);
	c *= 0.93 + 0.14 * fib;
	float rough = 0.55;
	if (int(part) == 1) {
		c *= vec3(0.93, 0.88, 0.82);
		rough = 0.38;
	} else {
		float patch = vnoise(vec2(lp.x * 55.0 + lp.z * 21.0, y * 48.0)) * 0.65 + vnoise(vec2(lp.z * 140.0 - lp.x * 37.0, y * 130.0)) * 0.35;
		float mid = 1.0 - smoothstep(0.035, 0.09, abs(y));
		float flour = smoothstep(0.56, 0.84, patch + mid * 0.14) * (0.35 + 0.45 * mid);   // (a light dusting: most of the maple shows)
		float speck = step(0.86, hh(floor(vec2(ang * 60.0 + 400.0, y * 700.0 + 400.0)))) * (1.0 - tiny) * 0.6;
		flour = clamp(flour + speck, 0.0, 0.9);
		c = mix(c, vec3(0.97, 0.95, 0.91), flour);
		rough = mix(rough, 0.95, flour);
	}
	ALBEDO = L(c);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	RIM = 0.12;
	RIM_TINT = 0.5;
}
"""

# Its sprites (as projectile.gd SPRITE_SHADER, with `fade` and `spin` set by Projectile._fly).
const SPRITE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float boost = 1.5;
uniform int shape = 0;
uniform bool face_cam = true;
instance uniform float fade = 1.0;
instance uniform float spin = 0.0;

float hh(vec2 c) {
	uvec2 u = uvec2(ivec2(c) + ivec2(65536));
	uint h = (u.x * 1597334677u) ^ (u.y * 3812015801u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h) / 4294967295.0;
}
float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}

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
	float cs = cos(spin);
	float sn = sin(spin);
	vec2 pr = vec2(cs * p.x - sn * p.y, sn * p.x + cs * p.y);
	float r = length(p);
	float a = 0.0;
	vec3 c = col.rgb;
	if (shape == 0) {
		// the floury whirl of a pin turning end over end (the quad turns with it: its ends at +y and -y, the top end
		// moving toward +x): a faint swept fan and a soft arc trailing each end, gone well before the next half turn
		float ang = atan(p.y, p.x);
		float d1 = mod(ang - 1.5708, 6.2832);
		float d2 = mod(ang + 1.5708, 6.2832);
		float band = smoothstep(0.55, 0.75, r) * (1.0 - smoothstep(0.88, 0.98, r));
		float fan = band * (exp(-d1 * 2.4) + exp(-d2 * 2.4)) * 0.3;
		float arc = exp(-pow(abs((r - 0.86) * 15.0), 2.0)) * (exp(-d1 * 1.7) + exp(-d2 * 1.7)) * 0.5;
		a = fan + arc;
	} else if (shape == 1) {
		// a sprinkle: a little rounded rod (turned by `spin`), a pale streak of shine along it
		float d = length(vec2(max(abs(pr.x) - 0.42, 0.0), pr.y)) - 0.2;
		a = 1.0 - smoothstep(-0.05, 0.05, d);
		c = mix(c, vec3(1.0), 0.45 * (1.0 - smoothstep(0.0, 0.08, abs(pr.y - 0.07))) * step(abs(pr.x), 0.4));
	} else if (shape == 2) {
		// BONK: a puffy cartoon cloud (scalloped all round, `spin` fixed for each turns it), cream inside going clear
		// toward its middle, outlined in her pink, and six short impact dashes standing out round it
		float ang = atan(pr.y, pr.x);
		float rs = 0.5 + 0.1 * abs(sin(ang * 4.5));
		float d = r - rs;
		float edge = 1.0 - smoothstep(0.022, 0.05, abs(d + 0.03));
		float fill = (1.0 - smoothstep(-0.03, 0.0, d)) * (0.35 + 0.45 * smoothstep(0.1, 0.5, r));
		float k = abs(fract(ang * 6.0 / 6.2832 + 0.5) - 0.5) / 6.0 * 6.2832;
		float dash = (1.0 - smoothstep(0.025, 0.05, k * r)) * smoothstep(0.7, 0.74, r) * (1.0 - smoothstep(0.86, 0.9, r));
		a = max(max(edge, dash), fill);
		c = mix(vec3(1.0, 0.98, 0.94), vec3(0.97, 0.34, 0.58), max(edge, dash));
		c = pow(max(c, vec3(0.0)), vec3(2.2));
		a *= 1.0 - smoothstep(0.94, 1.0, r);
	} else {
		// a dusting of flour lying on a surface: a soft powdery patch with a ragged edge (`spin` picks its shape),
		// thicker in clumps, specks scattered round it
		float ang = atan(pr.y, pr.x);
		float rad = 0.5 + 0.1 * (0.5 * sin(ang * 3.0 + spin * 2.0) + 0.3 * sin(ang * 7.0 - spin) + 0.2 * sin(ang * 5.0 + spin * 4.0));
		float body = (1.0 - smoothstep(rad - 0.28, rad, r)) * (0.5 + 0.5 * vnoise(p * 9.0 + spin * 3.0));
		float speck = step(0.8, vnoise(p * 26.0 + spin * 7.0)) * (1.0 - smoothstep(0.65, 0.92, r)) * 0.7;
		a = max(body, speck) * 0.8;
		c = pow(vec3(0.97, 0.95, 0.91), vec3(2.2));
	}
	ALBEDO = c * boost;
	ALPHA = clamp(a * col.a * fade, 0.0, 1.0);
}
"""
