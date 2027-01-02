# The Valkyrie's blessing (Dec 31): "singing_bolt", open to every angel like the others; her matching set brings it
# (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it exactly as it does every other
# blessing; this file only draws it. The bolt off her lyre crossbow:
#  - in flight: a slim silver bolt with a tuning fork for a head, humming with blue light, three blue feathers behind;
#  - behind it (projectile.gd RIBBON_SHADER style 28): five fine lines of music on the air, note heads riding them; motes: notes
#    that float up;
#  - where it lands: rings of sound open on the surface and a handful of notes go up, one after another.
# Nothing flashes. No per-instance uniforms (projectile.gd _plain_mat). Visual randomness: each throw's own generator.
# Sounds: blessing_sounds.gd _sing_throw / _sing_impact.
extends RefCounted

const LONG := 0.46               # the bolt (m)
const BLUE := Color(0.45, 0.76, 1.0)
const PALE := Color(0.86, 0.95, 1.0)

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.0, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("sing", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), bolt_mesh(), bolt_mat())
	var glow: MeshInstance3D = p.call("_mesh_child", p, _P()._quad(), sprite_mat(0, Color(BLUE.r, BLUE.g, BLUE.b, 0.3), 1.0))
	glow.scale = Vector3.ONE * 0.5
	(p.get("_extras") as Array).append(glow)


# It flies point first, turning slowly about its own length.
static func spin(p: Node3D, dir: Vector3) -> void:
	if dir.length() < 0.01:
		return
	var up := Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.RIGHT
	(p.get("_body") as Node3D).basis = Basis.looking_at(dir, up) * Basis(Vector3.BACK, float(p.get("_t")) * 3.0)


static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var s := rng.randf_range(0.09, 0.14)
	var c := BLUE if rng.randf() < 0.6 else PALE
	P._fly(parent, P._quad(), sprite_mat(1 if rng.randf() < 0.65 else 2, Color(c.r, c.g, c.b, 1.0), 1.15), at + (p.call("_rand_dir") as Vector3) * 0.14, {"plain": true,
		"vel": p.call("_rand_dir") * 0.12 + Vector3(0, 0.35, 0), "drag": 1.0, "life": rng.randf_range(0.8, 1.2), "s0": s, "s1": s, "spin0": rng.randf_range(-0.2, 0.2)})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	P._fly(parent, q, sprite_mat(0, Color(BLUE.r, BLUE.g, BLUE.b, 0.45), 1.0), pos + n * 0.2, {"plain": true, "life": 0.6, "s0": 0.35, "s1": 0.8, "vel": n * 0.3})
	if not on_demon:
		P._fly(parent, q, sprite_mat(3, Color(BLUE.r, BLUE.g, BLUE.b, 1.0), 1.15, false), pos + n * 0.012, {"plain": true,
			"basis": P._flat_basis(n), "life": 1.5, "s0": 1.7, "s1": 1.7, "par": [0.02, 1.0], "spin0": rng.randf() * TAU})
	for i in int(11 * count) + 2:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1))
		d = d.normalized() if d.length() > 0.01 else Vector3.UP
		var s := rng.randf_range(0.11, 0.19)
		var c := BLUE if rng.randf() < 0.6 else PALE
		P._fly(parent, q, sprite_mat(1 + i % 2, Color(c.r, c.g, c.b, 1.0), 1.15), pos + n * 0.12 + d * 0.1, {"plain": true,
			"vel": (d * 0.8 + n * 0.5 + Vector3(0, 0.5, 0)) * rng.randf_range(0.6, 1.3), "drag": 1.5, "life": rng.randf_range(0.8, 1.4), "s0": s * 0.8, "s1": s,
			"spin0": rng.randf_range(-0.25, 0.25)})


# ---------------------------------- its shapes ----------------------------------

# A tube along `path`, `rad` at each point (the bolt's shaft, its fork). `tag`: what it is, for the shader (COLOR.r).
static func _tube(st: SurfaceTool, path: Array, rad: Array, sides: int, tag: float, at: int) -> int:
	for i in path.size():
		var a: Vector3 = path[maxi(i - 1, 0)]
		var b: Vector3 = path[mini(i + 1, path.size() - 1)]
		var along := (b - a).normalized()
		var s := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		var u := s.cross(along)
		for k in sides + 1:
			var g := TAU * k / sides
			var nn := s * cos(g) + u * sin(g)
			st.set_color(Color(tag, 0, 0))
			st.set_normal(nn)
			st.set_uv(Vector2(float(i) / (path.size() - 1), float(k) / sides))
			st.add_vertex((path[i] as Vector3) + nn * float(rad[i]))
	for i in path.size() - 1:
		for k in sides:
			var v := at + i * (sides + 1) + k
			for e in [v, v + sides + 1, v + 1, v + 1, v + sides + 1, v + sides + 2]:
				st.add_index(e)
	return at + path.size() * (sides + 1)


# The bolt, along -z (its fork ahead).
static func bolt_mesh() -> Mesh:
	return _cached("bolt", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h := LONG * 0.5
		var at := _tube(st, [Vector3(0, 0, h), Vector3(0, 0, h - 0.01), Vector3(0, 0, h - 0.03), Vector3(0, 0, 0), Vector3(0, 0, -h + 0.17), Vector3(0, 0, -h + 0.145), Vector3(0, 0, -h + 0.13)],
				[0.001, 0.009, 0.0065, 0.0065, 0.0075, 0.013, 0.007], 10, 0.0, 0)
		for side in [-1.0, 1.0]:
			var path := []
			var rad := []
			for i in 9:
				var t := i / 8.0
				var bend := minf(t / 0.3, 1.0)
				path.append(Vector3(side * 0.024 * sin(bend * PI * 0.5), 0, -h + 0.136 - 0.02 * (1.0 - cos(bend * PI * 0.5)) - 0.118 * maxf(t - 0.3, 0.0) / 0.7))
				rad.append(0.0066 if i < 7 else (0.0056 if i == 7 else 0.0008))
			at = _tube(st, path, rad, 8, 1.0, at)
		# three feathers: a curved vane each, both sides drawn
		for f in 3:
			var g := TAU * f / 3.0
			var out := Vector3(cos(g), sin(g), 0)
			var flat := Vector3(-sin(g), cos(g), 0)
			for i in 7:
				var t := i / 6.0
				var high := 0.042 * pow(sin(PI * pow(t, 0.62)), 0.7) if i > 0 and i < 6 else 0.0
				for k in 2:
					st.set_color(Color(0.5, 0, 0))
					st.set_normal(flat)
					st.set_uv(Vector2(t, k))
					st.add_vertex(Vector3(0, 0, h - 0.02 - 0.13 * (1.0 - t) + 0.016 * k * (1.0 - t)) + out * (0.005 + high * k) + flat * 0.004 * sin(t * PI) * k)
			for i in 6:
				var v := at + i * 2
				for e in [v, v + 1, v + 2, v + 1, v + 3, v + 2]:
					st.add_index(e)
			at += 14
		return st.commit())


static func bolt_mat() -> ShaderMaterial:
	return _cached("bolt_mat", func():
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(BOLT_SHADER)
		return m)


# Silver with light humming along it; the fork glows most; the feathers are blue with pale shafts.
const BOLT_SHADER := """
shader_type spatial;
render_mode cull_disabled;
varying flat float what;
varying float along;
void vertex() {
	what = COLOR.r;
	along = VERTEX.z;
}
void fragment() {
	float hum = 0.5 + 0.5 * sin(along * 46.0 + TIME * 14.0);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (what > 0.3 && what < 0.7) {
		float barb = 0.5 + 0.5 * sin((UV.x * 1.6 + UV.y * 0.5) * 60.0);
		ALBEDO = mix(vec3(0.05, 0.2, 0.62), vec3(0.55, 0.8, 1.0), UV.y * 0.7) * (0.85 + 0.15 * barb);
		ROUGHNESS = 0.7;
		EMISSION = ALBEDO * 0.35;
	} else {
		ALBEDO = vec3(0.72, 0.78, 0.86);
		METALLIC = 0.6;
		ROUGHNESS = 0.3;
		EMISSION = vec3(0.16, 0.42, 0.85) * (what > 0.7 ? 0.9 + 0.5 * hum : 0.12 + 0.35 * hum * hum);
	}
}
"""

# Its sprites (projectile.gd PLAIN_SPRITE: `par` 0..1 is a spare number of each one's own).
const SHAPES := """
	if (shape == 1 || shape == 2) {
		// a note: one head with a stem and a flag, or two heads under one beam
		float px = fwidth(p.x) + 1e-4;
		float d = 9.0;
		int heads = shape;
		for (int i = 0; i < heads; i++) {
			vec2 at = heads == 1 ? vec2(-0.12, -0.5) : vec2(i == 0 ? -0.48 : 0.28, i == 0 ? -0.55 : -0.43);
			vec2 q = p - at;
			q = vec2(q.x * 0.94 + q.y * 0.34, q.y * 0.94 - q.x * 0.34);
			d = min(d, (length(q / vec2(0.24, 0.165)) - 1.0) * 0.165);
			float top = heads == 1 ? 0.62 : (i == 0 ? 0.5 : 0.62);
			vec2 s = vec2(p.x - at.x - 0.2, p.y - clamp(p.y, at.y + 0.05, top));
			d = min(d, length(s) - 0.035);
		}
		if (heads == 1) {
			float y = clamp((0.62 - p.y) / 0.62, 0.0, 1.0);
			float x = 0.08 + 0.34 * sin(y * 2.0) * (1.0 - 0.35 * y);
			d = min(d, max(abs(p.x - x) - 0.07 * (1.0 - y), max(p.y - 0.64, 0.02 - p.y)));
		} else {
			float beam = mix(0.5, 0.62, clamp((p.x + 0.28) / 0.76, 0.0, 1.0));
			d = min(d, max(abs(p.y - beam) - 0.07, max(-0.31 - p.x, p.x - 0.51)));
		}
		float body = 1.0 - smoothstep(-px, px, d);
		a = max(body, exp(-max(d, 0.0) * 11.0) * 0.28) * (1.0 - smoothstep(0.85, 1.0, max(abs(p.x), abs(p.y))));
		c = mix(c, vec3(1.0), body * 0.35);
	} else if (shape == 3) {
		// rings of sound opening on a surface, one after another (`par`: how far along)
		float px = fwidth(p.x) + 1e-4;
		float on = 0.0;
		for (int i = 0; i < 4; i++) {
			float k = clamp((par - 0.1 * float(i)) / 0.65, 0.0, 1.0);
			float rr = mix(0.05, 0.9 - 0.16 * float(i), 1.0 - pow(1.0 - k, 2.0));
			float w = max(0.014, px * 0.7);
			float d = abs(r - rr);
			on += ((1.0 - smoothstep(w, w + max(px, 0.01), d)) + exp(-d * d * 500.0) * 0.35) * smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.4, 1.0, k));
		}
		a = min(on, 1.0) * (1.0 - smoothstep(0.94, 1.0, r));
		c = mix(c, vec3(1.0), 0.2 * a);
	}
"""
