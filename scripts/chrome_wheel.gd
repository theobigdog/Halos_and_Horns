# Heaven's Road Captain's blessing (Dec 22, one of the six new angels' own): "chrome_wheel", open to every angel like the
# others; his matching set brings it (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts
# with it exactly as it does every other blessing; this file only draws it.
#  - in flight: a small motorcycle wheel (~0.3 m), a fat black tyre with a thin white line on a chrome rim, laced chrome spokes, a hub and a brake
#    disc, no maker's name on it; it rolls through the air on its edge, steering a little from side to side;
#  - behind it (projectile.gd RIBBON_SHADER style 22): pale tyre smoke with its tread printed down the middle; motes: puffs of
#    smoke, the odd slow spark;
#  - where it lands: it drops flat and spins out, wobbling to a stop like a coin, in a puff of white smoke, a few sparks
#    coming off it and a ring of rubber left on the surface.
# Its chrome is painted by the way each part faces in the world, so it stays put while the wheel turns: nothing on it
# glints on and off. Nothing flashes. No per-instance uniforms (projectile.gd _plain_mat). Visual randomness: each throw's
# own generator. Sounds: blessing_sounds.gd _wheel_throw / _wheel_impact.
extends RefCounted

const RollingPin = preload("res://scripts/rolling_pin.gd")   # (its _lathe and flight frame)
const HarpNote = preload("res://scripts/harp_note.gd")       # (its tube)
const ROLL := 7.0              # rad/s (slow for its speed: the spokes stay spokes, never a flicker)
const SPIN_OUT := 1.15         # how long it spins where it lands (s)
const SMOKE := Color("#eceff4")
const SPARK := Color("#ffb35c")

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.0, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("wheel", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), mesh(), material())
	p.call("_plain_sprite", sprite_mat(0, Color(0.8, 0.86, 1.0, 0.16)), 0.6)


# Each frame: on its edge, rolling forward, turned partly side on so its spokes show, steering and leaning a little.
static func spin(p: Node3D, dir: Vector3) -> void:
	var t: float = p.get("_t")
	var f := RollingPin.frame(dir)
	(p.get("_body") as Node3D).basis = Basis(f.y, 0.45 + 0.2 * sin(t * 2.1)) * Basis(f.x, 0.16 * sin(t * 2.7 + 1.0)) * f \
			* Basis(Vector3.BACK, -t * ROLL) * Basis(Vector3.RIGHT, PI * 0.5)


static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var low := Vector3(0, -0.1, 0) + (p.call("_rand_dir") as Vector3) * 0.05
	if rng.randf() < 0.78:
		P._fly(parent, P._quad(), sprite_mat(1, Color(SMOKE.r, SMOKE.g, SMOKE.b, 0.4)), at + low, {"plain": true,
			"vel": p.call("_rand_dir") * 0.15 + Vector3(0, 0.12, 0), "drag": 1.4, "life": rng.randf_range(0.6, 0.9),
			"s0": rng.randf_range(0.1, 0.14), "s1": rng.randf_range(0.26, 0.36), "spin": rng.randf_range(-0.7, 0.7), "spin0": rng.randf() * TAU})
	else:
		_spark(p, parent, at + low, p.call("_rand_dir") * 0.5 + Vector3(0, 0.3, 0))


static func _spark(p: Node3D, parent: Node, at: Vector3, vel: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	P._fly(parent, P._quad(), sprite_mat(2, SPARK, 1.5), at, {"plain": true, "vel": vel, "grav": 6.0, "drag": 0.6,
		"life": rng.randf_range(0.4, 0.6), "s0": rng.randf_range(0.065, 0.095), "s1": 0.025, "spin0": 0.0})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var vel: Vector3 = p.get("velocity")
	var slide := vel.normalized().slide(n) * 0.22 if vel.length() > 0.01 else Vector3.ZERO
	_spin_out(parent, pos, n, slide, flat, rng.randf() * TAU)
	if not on_demon:
		P._fly(parent, q, sprite_mat(3, Color(0.06, 0.06, 0.065, 0.8), 1.0, false), pos + slide + n * 0.01, {"plain": true,
			"basis": flat, "life": 2.2, "s0": 0.52, "s1": 0.52, "par": [0.05, 1.0], "spin0": rng.randf() * TAU})
	var puffs := int(6 * count) + 2
	for i in puffs:
		var a := TAU * i / puffs + rng.randf_range(-0.35, 0.35)
		var out := flat.x * cos(a) + flat.y * sin(a)
		P._fly(parent, q, sprite_mat(1, Color(SMOKE.r, SMOKE.g, SMOKE.b, 0.62)), pos + n * 0.09 + out * 0.12, {"plain": true,
			"vel": out * rng.randf_range(0.5, 0.95) + n * rng.randf_range(0.15, 0.45), "drag": 2.0, "life": rng.randf_range(0.8, 1.15),
			"s0": 0.2, "s1": rng.randf_range(0.52, 0.7), "spin": rng.randf_range(-0.6, 0.6), "spin0": rng.randf() * TAU})
	for i in int(5 * count) + 1:
		var a := rng.randf() * TAU
		_spark(p, parent, pos + n * 0.06, (flat.x * cos(a) + flat.y * sin(a)) * rng.randf_range(1.2, 2.4) + n * rng.randf_range(1.0, 2.2))


# The wheel dropping flat and spinning down on the surface, wobbling lower and lower as a coin does, then shrinking away.
static func _spin_out(parent: Node, pos: Vector3, n: Vector3, slide: Vector3, flat: Basis, start: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var lie := Basis(flat.x, n, flat.x.cross(n))   # (the wheel's axle, its Y, along the surface's normal)
	var step := func(u: float) -> void:
		var t := u * SPIN_OUT
		var ease_out := (1.0 - exp(-t * 2.4)) / 2.4
		var lean := 0.95 * exp(-t * 3.6)
		var way := start + 15.0 * ease_out             # which way it leans, going round
		var ax := lie * Vector3(cos(way), 0.0, sin(way))
		var b := Basis(ax.normalized(), lean) * lie * Basis(Vector3.UP, start + 17.0 * ease_out)
		var s := 1.0 - smoothstep(0.8, 1.0, u)
		mi.global_transform = Transform3D(b.scaled(Vector3.ONE * maxf(s, 0.001)),
				pos + n * (0.028 + 0.14 * sin(lean)) * maxf(s, 0.2) + slide * (1.0 - exp(-t * 3.0)))
	step.call(0.0)
	var tw := mi.create_tween()
	tw.tween_method(step, 0.0, 1.0, SPIN_OUT)
	tw.tween_callback(mi.queue_free)


# ---------------------------------- the wheel ----------------------------------

const SPOKES := 9              # pairs a side


# One mesh, its axle along Y. UV2.x: 0 chrome, 1 tyre, 2 brake disc. ~2,500 triangles.
static func mesh() -> Mesh:
	return _cached("mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# the tyre: a fat ring, a little squared off, its seam hidden under the rim
		var ty := []
		for k in 11:
			var a := PI + TAU * k / 10.0
			var c := cos(a)
			var s := sin(a)
			ty.append([0.1265 + 0.0235 * signf(c) * pow(absf(c), 0.8), 0.0265 * signf(s) * pow(absf(s), 0.8)])
		RollingPin._lathe(st, ty, 36, 1)
		# the rim: a chrome hoop with a lip each side
		var rim := []
		for k in 9:
			var a := PI + TAU * k / 8.0
			rim.append([0.1055 + 0.0065 * cos(a), 0.0205 * sin(a)])
		RollingPin._lathe(st, rim, 36, 0)
		# the hub: a barrel with a flange each end and an axle cap
		RollingPin._lathe(st, [[0.0, -0.034], [0.006, -0.034], [0.0085, -0.032], [0.0085, -0.0255], [0.021, -0.025], [0.0225, -0.0235],
				[0.0225, -0.0195], [0.013, -0.016], [0.012, 0.0], [0.013, 0.016], [0.0225, 0.0195], [0.0225, 0.0235], [0.021, 0.025],
				[0.0085, 0.0255], [0.0085, 0.032], [0.006, 0.034], [0.0, 0.034]], 16, 0)
		# the brake disc, one side
		RollingPin._lathe(st, [[0.024, 0.0275], [0.024, 0.0262], [0.052, 0.0262], [0.053, 0.0275], [0.052, 0.0288], [0.024, 0.0288],
				[0.024, 0.0275]], 24, 2)
		# laced spokes: each side's pairs lean opposite ways and cross
		for side in [-1.0, 1.0]:
			for i in SPOKES:
				for lean in [-1.0, 1.0]:
					var a: float = TAU * (i + (0.25 if side > 0.0 else 0.0)) / SPOKES
					var b: float = a + lean * 0.62
					HarpNote.tube(st, [Vector3(cos(b) * 0.02, side * (0.0215 - 0.002 * lean), sin(b) * 0.02),
							Vector3(cos(a + lean * 0.09) * 0.101, side * 0.006, sin(a + lean * 0.09) * 0.101)],
							func(_u: float) -> Vector2: return Vector2.ONE * 0.0026, 6, 0, false)
		return st.commit())


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(WHEEL_SHADER)
		m.shader = s
		return m)


# Chrome painted as a sky and a road seen in it (by the reflected direction in the world: a metallic surface here would
# mirror a flat sky), soft-edged; black rubber with a cut tread that fades to its average when small; a brushed disc.
const WHEEL_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
varying flat float part;
varying vec3 lp;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void vertex() {
	part = UV2.x + 0.5;
	lp = VERTEX;
}
void fragment() {
	int k = int(part);
	vec3 n = normalize(NORMAL);
	vec3 rf = (INV_VIEW_MATRIX * vec4(reflect(-normalize(VIEW), n), 0.0)).xyz;
	vec3 c;
	float glow = 0.3;
	if (k == 1) {
		vec2 d = normalize(lp.xz);
		float ang = atan(d.y, d.x) * 26.0 / 6.2832 + abs(lp.y) * 42.0;
		float cut = smoothstep(0.6, 0.78, abs(fract(ang) - 0.5) * 2.0);
		cut = mix(cut, 0.3, smoothstep(0.15, 0.5, length(fwidth(d)) * 5.0));
		cut *= smoothstep(0.137, 0.142, length(lp.xz));
		c = mix(vec3(0.17, 0.17, 0.18), vec3(0.05, 0.05, 0.055), cut);
		float rr = length(lp.xz);   // a thin white line round each wall
		float px = max(fwidth(rr), 0.0004);
		c = mix(c, vec3(0.86, 0.86, 0.84), (1.0 - smoothstep(0.0016, 0.0016 + px, abs(rr - 0.1235))) * 0.9 * min(1.0, 0.003 / px));
		c += vec3(0.1, 0.11, 0.13) * pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 3.0);
		ROUGHNESS = 0.75;
		glow = 0.12;
	} else {
		float y = rf.y;
		vec3 sky = mix(vec3(0.8, 0.87, 0.96), vec3(0.97, 0.98, 1.0), smoothstep(0.15, 0.8, y));
		vec3 road = mix(vec3(0.3, 0.32, 0.37), vec3(0.66, 0.67, 0.7), smoothstep(0.0, 0.75, -y));
		c = mix(road, sky, smoothstep(-0.12, 0.2, y));
		if (k == 2) {
			c = mix(vec3(0.58, 0.6, 0.64), c, 0.35);
		}
		ROUGHNESS = 0.3;
	}
	vec3 l = L(c);
	ALBEDO = l * (1.0 - glow * 0.7);
	EMISSION = l * glow;
	SPECULAR = 0.35;
}
"""

const SHAPES := """
	if (shape == 1) {
		// a puff of smoke, lit from above
		float n = vnoise(p * 2.1 + 5.0) * 0.6 + vnoise(p * 4.6 + 17.0) * 0.4;
		a = (1.0 - smoothstep(0.35, 0.95, r + (0.5 - n) * 0.5)) * (0.65 + 0.35 * n);
		c *= 0.82 + 0.2 * n;
	} else if (shape == 2) {
		a = exp(-r * r * 7.0) * (1.0 - smoothstep(0.8, 1.0, r));
		c = mix(c, vec3(1.0, 0.9, 0.65), exp(-r * r * 26.0));
	} else if (shape == 3) {
		// the ring of rubber it leaves, laid down round and round as it spins (`par`), the tread broken into it; it wears away
		// at its edges
		float d = (r - 0.7) / 0.13;
		float n = vnoise(p * 9.0 + 3.0);
		float tr = smoothstep(0.1, 0.5, abs(fract(ang / 6.2832 * 34.0 + abs(d) * 0.6) - 0.5) * 2.0);
		tr = mix(tr, 0.6, smoothstep(0.2, 0.6, length(fwidth(p)) * 8.0));
		a = exp(-d * d * d * d) * (0.5 + 0.5 * tr) * smoothstep(0.2, 0.55, n + 0.25);
		a *= 1.0 - smoothstep(par * 9.0 - 0.3, par * 9.0, ang / 6.2832 + 0.5);
	}
"""
