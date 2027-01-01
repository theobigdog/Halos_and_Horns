# The Blessed Djinn's blessing (Dec 31): "arc_spark", open to every angel like the others; the djinn's matching set brings it
# (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it exactly as it does every other
# blessing; this file only draws it. A bit of a welder's work in the air:
#  - in flight: a small forged ring of brass, tumbling, with a bead of welding light held in its middle;
#  - behind it (projectile.gd RIBBON_SHADER style 27): the seam it leaves: white-blue, cooling to orange, laid in beads like a
#    weld; motes: sparks that arc away and fall;
#  - where it lands: a short weld seam on the surface, hot, cooling bead by bead, and a fan of sparks.
# Nothing flashes: the light swells in and cools away. No per-instance uniforms (projectile.gd _plain_mat). Visual randomness:
# each throw's own generator. Sounds: blessing_sounds.gd _arc_throw / _arc_impact.
extends RefCounted

const R := 0.115                 # the ring (m)
const SEG := 40                  # round it
const SIDES := 8                 # round its bar
const HOT := Color(0.72, 0.86, 1.0)
const WARM := Color(1.0, 0.56, 0.16)

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.0, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("arc", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), ring_mesh(), ring_mat())
	var extras: Array = p.get("_extras")
	# (the light in its middle: a hot point, and a soft glow round it)
	var glow: MeshInstance3D = p.call("_mesh_child", p, _P()._quad(), sprite_mat(0, Color(HOT.r, HOT.g, HOT.b, 0.5), 1.1))
	glow.scale = Vector3.ONE * 0.46
	var point: MeshInstance3D = p.call("_mesh_child", p, _P()._quad(), sprite_mat(1, Color(1, 1, 1, 1), 1.5))
	point.scale = Vector3.ONE * 0.17
	extras.append(glow)
	extras.append(point)


static func spin(p: Node3D, _dir: Vector3) -> void:
	var t: float = p.get("_t")
	(p.get("_body") as Node3D).basis = Basis(Vector3(0.3, 1.0, 0.2).normalized(), t * 7.0) * Basis(Vector3.RIGHT, 0.9 + 0.5 * sin(t * 3.1))


# A spark off it: white-hot, arcing away and falling as it cools.
static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var s := rng.randf_range(0.035, 0.07)
	P._fly(parent, P._quad(), sprite_mat(2, Color(1, 1, 1, 1), 1.4), at + (p.call("_rand_dir") as Vector3) * 0.05, {"plain": true,
		"vel": p.call("_rand_dir") * 1.1 + Vector3(0, 0.5, 0), "grav": 5.0, "life": rng.randf_range(0.35, 0.7), "s0": s, "s1": s * 0.6, "par": [0.02, 1.0]})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	P._fly(parent, q, sprite_mat(0, Color(HOT.r, HOT.g, HOT.b, 0.3), 1.1), pos + n * 0.2, {"plain": true, "life": 0.5, "s0": 0.35, "s1": 0.8, "vel": n * 0.3})
	if not on_demon:
		P._fly(parent, q, sprite_mat(3, Color(1, 1, 1, 1), 1.2, false), pos + n * 0.012, {"plain": true,
			"basis": P._flat_basis(n), "life": 1.9, "s0": 1.15, "s1": 1.15, "par": [0.02, 1.0], "spin0": rng.randf() * TAU})
	for i in int(20 * count) + 3:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		d = (d.normalized() if d.length() > 0.01 else Vector3.UP) + n * 1.1
		var s := rng.randf_range(0.04, 0.085)
		P._fly(parent, q, sprite_mat(2, Color(1, 1, 1, 1), 1.4), pos + n * 0.06, {"plain": true, "vel": d * rng.randf_range(0.9, 2.6),
			"grav": 6.5, "drag": 0.5, "life": rng.randf_range(0.45, 0.95), "s0": s, "s1": s * 0.6, "par": [0.02, 1.0]})


# ---------------------------------- its shapes ----------------------------------

# The ring: a hammered bar, a little thicker and thinner as it goes round (UV: x round the ring, y round the bar).
static func ring_mesh() -> Mesh:
	return _cached("ring", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in SEG + 1:
			var a := TAU * i / SEG
			var out := Vector3(cos(a), sin(a), 0.0)
			var w := 0.0165 * (1.0 + 0.16 * sin(a * 5.0) + 0.1 * sin(a * 11.0))
			for k in SIDES + 1:
				var b := TAU * k / SIDES
				var nn := (out * cos(b) + Vector3.BACK * sin(b)).normalized()
				st.set_normal(nn)
				st.set_uv(Vector2(float(i) / SEG, float(k) / SIDES))
				st.add_vertex(out * R + Vector3(nn.x * w, nn.y * w, nn.z * w * 1.5))
		var row := SIDES + 1
		for i in SEG:
			for k in SIDES:
				var a := i * row + k
				for v in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
					st.add_index(v)
		return st.commit())


static func ring_mat() -> ShaderMaterial:
	return _cached("ring_mat", func():
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(RING_SHADER)
		return m)


# Brass, lit by the point in its middle: its inside glows, its outside takes the light of the day.
const RING_SHADER := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 lp;
varying vec3 ln;
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	float inner = smoothstep(0.1, 0.95, -dot(normalize(vec3(lp.xy, 0.0)), normalize(ln)));
	float beat = 0.9 + 0.1 * sin(TIME * 9.0);
	float bump = sin(UV.x * 88.0) * sin(UV.y * 12.566 + UV.x * 31.0);
	ALBEDO = mix(vec3(0.5, 0.29, 0.075), vec3(0.78, 0.53, 0.2), 0.5 + 0.5 * bump);
	METALLIC = 0.75;
	ROUGHNESS = 0.38;
	EMISSION = vec3(0.45, 0.72, 1.1) * inner * beat + vec3(0.16, 0.07, 0.015);
}
"""

# Its sprites (projectile.gd PLAIN_SPRITE: `par` 0..1 is a spare number of each one's own: here its age).
const SHAPES := """
	if (shape == 1) {
		// the arc: a white point with a blue skin, its edge alive
		float rr = r * (1.0 + 0.12 * sin(ang * 5.0 + TIME * 13.0) + 0.08 * sin(ang * 9.0 - TIME * 17.0));
		a = 1.0 - smoothstep(0.35, 0.9, rr);
		c = mix(vec3(1.0, 1.0, 1.0), vec3(0.25, 0.5, 1.0), smoothstep(0.15, 0.75, rr));
	} else if (shape == 2) {
		// a spark: white, yellow, orange, dull red as it cools
		a = exp(-r * r * 9.0) * 0.6 + exp(-r * r * 40.0);
		a *= 1.0 - smoothstep(0.8, 1.0, r);
		c = mix(vec3(1.0, 0.93, 0.75), vec3(1.0, 0.5, 0.1), smoothstep(0.05, 0.45, par));
		c = mix(c, vec3(0.6, 0.09, 0.02), smoothstep(0.45, 1.0, par));
	} else if (shape == 3) {
		// a weld seam on the surface, laid from left to right in overlapping beads, each cooling from the moment it was laid
		float u = (p.x + 0.8) / 1.6;
		float laid = clamp(par * 3.2, 0.0, 1.0);
		float bow = 0.05 * sin(p.x * 3.0);
		float k = (p.x + 0.8) * 9.0;
		float across = (p.y - bow) / 0.12;
		float ripple = fract(k + across * across * 0.55);
		float wide = 1.0 - smoothstep(0.82, 1.0, abs(across) + 0.1 * vnoise(vec2(k * 1.7, 3.0)));
		float here = smoothstep(0.0, 0.03, u) * (1.0 - smoothstep(laid - 0.02, laid + 0.01, u)) * (1.0 - smoothstep(0.97, 1.0, u));
		float cool = clamp((par - u / 3.2) * 1.7, 0.0, 1.0);
		vec3 hot = mix(vec3(0.85, 0.94, 1.0), vec3(1.0, 0.55, 0.12), smoothstep(0.0, 0.3, cool));
		hot = mix(hot, vec3(0.4, 0.06, 0.02), smoothstep(0.3, 0.8, cool));
		c = hot * (0.55 + 0.45 * smoothstep(0.0, 0.5, ripple));
		float halo = exp(-across * across * 0.45) * 0.16 * (1.0 - smoothstep(0.1, 0.6, cool)) * (1.0 - smoothstep(0.7, 1.0, abs(p.y)));
		a = max(wide, halo) * here * (1.0 - smoothstep(0.75, 1.0, par));
	}
"""
