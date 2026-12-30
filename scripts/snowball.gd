# The Snow Angel's blessing (Dec 22, one of the six new angels' own): "snowball", open to every angel like the others; her
# matching set brings it (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it
# exactly as it does every other blessing; this file only draws it.
#  - in flight: a snowball packed by hand (~0.23 m), a little lumpy, with the dents mittens leave, tumbling lazily;
#  - behind it (projectile.gd RIBBON_SHADER style 24): powder blowing off it, white going ice blue, loose flakes in it;
#    motes: six-pointed snowflakes drifting down, puffs of powder;
#  - where it lands: it bursts in a puff of powder, lumps and flakes, and leaves a patch of snow with a snow angel in it (head
#    away from the thrower, or up on a wall), which fades.
# Nothing flashes or glows. No per-instance uniforms (projectile.gd _plain_mat). Visual randomness: each throw's own
# generator. Sounds: blessing_sounds.gd _snow_throw / _snow_impact.
extends RefCounted

const RollingPin = preload("res://scripts/rolling_pin.gd")   # (its flight frame)
const HarpNote = preload("res://scripts/harp_note.gd")       # (its skin)
const R := 0.108
const SNOW := Color("#f4f9ff")
const ICE := Color("#a9e2ff")

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.0, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("snow", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), mesh(), material())
	p.call("_plain_sprite", sprite_mat(0, Color(ICE.r, ICE.g, ICE.b, 0.24)), 0.55)


static func spin(p: Node3D, dir: Vector3) -> void:
	var t: float = p.get("_t")
	(p.get("_body") as Node3D).basis = RollingPin.frame(dir) * Basis(Vector3.BACK, -t * 4.5) * Basis(Vector3.UP, t * 1.3)


static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var jit: Vector3 = p.call("_rand_dir") * 0.08
	if rng.randf() < 0.55:
		P._fly(parent, P._quad(), sprite_mat(1, SNOW, 1.05), at + jit, {"plain": true,
			"vel": p.call("_rand_dir") * 0.25 + Vector3(0, -0.15, 0), "drag": 1.0, "life": rng.randf_range(0.8, 1.2),
			"s0": rng.randf_range(0.055, 0.09), "s1": 0.045, "sway": 0.05, "spin": rng.randf_range(-1.2, 1.2), "spin0": rng.randf() * TAU})
	else:
		P._fly(parent, P._quad(), sprite_mat(2, Color(SNOW.r, SNOW.g, SNOW.b, 0.45)), at + jit, {"plain": true,
			"vel": p.call("_rand_dir") * 0.15 + Vector3(0, -0.1, 0), "drag": 1.4, "life": rng.randf_range(0.6, 0.85),
			"s0": rng.randf_range(0.08, 0.12), "s1": rng.randf_range(0.2, 0.28), "spin": rng.randf_range(-0.6, 0.6), "spin0": rng.randf() * TAU})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * 0.08
	P._fly(parent, q, sprite_mat(2, Color(SNOW.r, SNOW.g, SNOW.b, 0.7)), pos + n * 0.16, {"plain": true, "life": 0.6, "s0": 0.35, "s1": 0.95,
		"spin": 0.2, "spin0": rng.randf() * TAU})
	var puffs := int(6 * count) + 2
	for i in puffs:
		var a := TAU * i / puffs + rng.randf_range(-0.4, 0.4)
		var out := flat.x * cos(a) + flat.y * sin(a)
		P._fly(parent, q, sprite_mat(2, Color(SNOW.r, SNOW.g, SNOW.b, 0.55)), at, {"plain": true,
			"vel": out * rng.randf_range(0.7, 1.3) + n * rng.randf_range(0.3, 0.8), "grav": 0.6, "drag": 2.3, "life": rng.randf_range(0.65, 0.95),
			"s0": 0.16, "s1": rng.randf_range(0.42, 0.58), "spin": rng.randf_range(-0.6, 0.6), "spin0": rng.randf() * TAU})
	for i in int(8 * count) + 2:
		P._fly(parent, mesh(true), material(), at + _rdir(rng) * 0.05, {"solid": true,
			"vel": (_rdir(rng) + n * 1.2).normalized() * rng.randf_range(1.2, 2.6), "grav": 9.8, "life": rng.randf_range(0.45, 0.65),
			"s0": rng.randf_range(0.14, 0.32), "rot": _rdir(rng) * 6.0, "basis": Basis.from_euler(_rdir(rng) * 3.0)})
	for i in int(8 * count) + 2:
		P._fly(parent, q, sprite_mat(1, SNOW, 1.05), at + _rdir(rng) * 0.08, {"plain": true,
			"vel": (_rdir(rng) + n * 0.8) * rng.randf_range(0.6, 1.5), "grav": 0.9, "drag": 1.8, "life": rng.randf_range(0.9, 1.4),
			"s0": rng.randf_range(0.07, 0.11), "s1": 0.05, "sway": 0.05, "spin": rng.randf_range(-1.2, 1.2), "spin0": rng.randf() * TAU})
	if not on_demon:
		# (head up on a wall; on a floor, its head away from whoever threw it, so they see it the right way up)
		var vel: Vector3 = p.get("velocity")
		var y := Vector3.UP.slide(n) if absf(n.y) < 0.7 else vel.slide(n)
		y = y.normalized() if y.length() > 0.05 else flat.y
		P._fly(parent, q, sprite_mat(3, Color(1, 1, 1, 0.96), 1.0, false), pos + n * 0.012, {"plain": true,
			"basis": Basis(y.cross(n), y, n), "life": 2.4, "s0": 1.0, "s1": 1.0, "par": [0.02, 1.0], "spin0": 0.0})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the snowball ----------------------------------

# How far its skin stands from the middle, along `d`: broad packed lumps and three pressed dents.
static func _reach(d: Vector3) -> float:
	var h := 0.03 * sin(d.x * 4.1 + 1.0) * sin(d.y * 3.7 + 0.5) + 0.03 * sin(d.z * 6.3 + d.x * 3.0) + 0.018 * sin(d.y * 11.0 + d.z * 7.0) * sin(d.x * 9.0)
	for dent: Vector3 in [Vector3(0.7, 0.5, 0.5), Vector3(-0.6, 0.2, 0.77), Vector3(-0.1, -0.8, -0.6)]:
		h -= 0.1 * exp(-(1.0 - d.dot(dent.normalized())) * 16.0)
	return R * (1.0 + h)


# ~1,200 triangles (~170 for the `crumb`s it breaks into). UV2.y: how hollow it is there (0 on a lump, 1 in a dent).
static func mesh(crumb := false) -> Mesh:
	return _cached("mesh_%s" % crumb, func():
		var ni := 7 if crumb else 20
		var nj := 12 if crumb else 32
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var at := func(th: float, ph: float) -> Vector3:
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			return d * _reach(d)
		var rows := []
		for i in ni + 1:
			var row := []
			for j in nj + 1:
				var th := PI * i / float(ni)
				var ph := TAU * (j % nj) / float(nj)
				var pt: Vector3 = at.call(th, ph)
				var d := pt.normalized()
				var nn: Vector3 = d
				if i > 0 and i < ni:
					nn = (at.call(th, ph + 0.03) - at.call(th, ph - 0.03)).cross(at.call(th + 0.03, ph) - at.call(th - 0.03, ph)).normalized()
					nn = nn if nn.dot(d) > 0.0 else -nn
				row.append([pt, nn, clampf((1.0 - pt.length() / R) * 9.0 + 0.1, 0.0, 1.0)])
			rows.append(row)
		HarpNote.skin(st, rows)
		return st.commit())


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(SNOW_SHADER)
		m.shader = s
		return m)


# Packed snow, colours as seen: white, blue in its hollows and where it turns from the light, a fine grain that fades to
# its average when small (so it never sparkles), a little light of its own (snow glows through).
const SNOW_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_disabled;
varying float hollow;
varying vec3 lp;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float h3(ivec3 c) {
	uvec3 u = uvec3(c + ivec3(4096));
	uint h = (u.x * 1597334677u) ^ (u.y * 3812015801u) ^ (u.z * 2798796415u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h) / 4294967295.0;
}
float n3(vec3 x) {
	ivec3 i = ivec3(floor(x));
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(h3(i), h3(i + ivec3(0, 1, 0)), h3(i + ivec3(0, 0, 1)), h3(i + ivec3(0, 1, 1)));
	vec4 b = vec4(h3(i + ivec3(1, 0, 0)), h3(i + ivec3(1, 1, 0)), h3(i + ivec3(1, 0, 1)), h3(i + ivec3(1, 1, 1)));
	vec4 m = mix(a, b, f.x);
	return mix(mix(m.x, m.y, f.y), mix(m.z, m.w, f.y), f.z);
}
void vertex() {
	hollow = UV2.y;
	lp = VERTEX;
}
void fragment() {
	float small = smoothstep(0.25, 0.8, length(fwidth(lp)) * 260.0);
	float g = mix(n3(lp * 260.0), 0.5, small) * 0.6 + n3(lp * 70.0) * 0.4;
	vec3 c = mix(vec3(0.97, 0.985, 1.0), vec3(0.72, 0.86, 0.98), clamp(hollow * 0.7 + (g - 0.5) * 0.35, 0.0, 1.0));
	float up = 0.5 + 0.5 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	c *= mix(vec3(0.84, 0.91, 0.99), vec3(1.0), smoothstep(0.0, 0.7, up));
	vec3 l = L(c);
	ALBEDO = l * 0.6;
	EMISSION = l * 0.42;
	ROUGHNESS = 1.0;
}
"""

const SHAPES := """
	if (shape == 1) {
		// a six-pointed flake: six arms with a pair of side branches each; too small to draw, a soft white dot
		float s = 1.0472;
		float aa = abs(mod(ang + s * 0.5, s) - s * 0.5);
		vec2 q = r * vec2(cos(aa), sin(aa));
		float w = 0.05;
		float d = q.y;
		for (int i = 0; i < 2; i++) {
			vec2 b = q - vec2(0.38 + 0.26 * float(i), 0.0);
			float along = clamp(dot(b, vec2(0.5, 0.866)), 0.0, 0.26 - 0.08 * float(i));
			d = min(d, length(b - along * vec2(0.5, 0.866)));
		}
		float px = fwidth(p.x) * 1.2;
		float line = (1.0 - smoothstep(w, w + max(px, 0.03), d)) * (1.0 - smoothstep(0.85, 0.92, r));
		a = mix(line, (1.0 - smoothstep(0.2, 0.9, r)) * 0.7, smoothstep(0.08, 0.25, px));
	} else if (shape == 2) {
		// a puff of powder
		float n = vnoise(p * 2.3 + 9.0) * 0.55 + vnoise(p * 6.0 + 21.0) * 0.45;
		a = (1.0 - smoothstep(0.3, 0.95, r + (0.5 - n) * 0.55)) * (0.6 + 0.4 * n);
		c = mix(L(vec3(0.76, 0.88, 0.99)), c, smoothstep(0.25, 0.65, n + p.y * 0.15));
	} else if (shape == 3) {
		// a patch of snow with a snow angel lying in it: a round head, a body, the wings swept by two arms and the skirt swept by
		// two legs, pressed in (blue) with a pushed-up rim (white); it comes up in the first tenth of its life (`par`)
		float n = vnoise(p * 5.0 + 2.0) * 0.6 + vnoise(p * 13.0 + 9.0) * 0.4;
		float patch = 1.0 - smoothstep(0.72, 0.9, r + (0.5 - n) * 0.3);
		vec2 q = vec2(abs(p.x), p.y);
		float d = length(q - vec2(0.0, 0.47)) - 0.115;                                     // head
		vec2 b = q - vec2(0.0, clamp(q.y, -0.12, 0.24));
		d = min(d, length(b) - 0.115);                                                     // body
		vec2 w = q - vec2(0.05, 0.22);                                                     // a wing: a sector from the shoulder
		float wa = atan(w.y, w.x);
		float reach = 0.55 + 0.018 * sin(wa * 17.0);
		float wing = max(length(w) - reach, (abs(wa - 0.12) - 0.62) * length(w));
		d = min(d, wing);
		vec2 k = q - vec2(0.0, 0.12);                                                      // the skirt
		float ka = atan(k.x, -k.y);
		d = min(d, max(length(k) - 0.76 - 0.015 * sin(ka * 15.0), (abs(ka) - 0.5) * length(k)));
		float in_it = 1.0 - smoothstep(-0.03, 0.012, d);
		float rim = exp(-pow(abs((d - 0.028) * 38.0), 2.0));
		float sweep = 0.5 + 0.5 * sin(length(w) * 34.0) * step(d, wing + 0.001);           // the strokes the arms left
		vec3 deep = mix(vec3(0.52, 0.73, 0.94), vec3(0.64, 0.82, 0.97), clamp(n * 0.7 + sweep * 0.3, 0.0, 1.0));
		vec3 top = mix(vec3(0.86, 0.93, 0.99), vec3(0.96, 0.985, 1.0), n);
		c = L(mix(mix(top, vec3(1.0), rim), deep, in_it));
		a = patch * smoothstep(0.0, 0.08, par);
	}
"""
