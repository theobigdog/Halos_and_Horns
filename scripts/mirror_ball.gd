# The Disco Angel's blessing (Dec 22, one of the six new angels' own): "mirror_ball", open to every angel like the others;
# his matching set brings it (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it
# exactly as it does every other blessing; this file only draws it.
#  - in flight: a little mirror ball (~0.24 m) of square silver tiles tinted with soft pastels, a gold cap on top, turning
#    slowly; soft pastel spots of light drift round it;
#  - behind it (projectile.gd RIBBON_SHADER style 23): a faint lilac band with pastel spots lying in it; motes: the same
#    spots, drifting off;
#  - where it lands: it comes apart into its mirror tiles, which hang and sink, turning slowly; a pool of pastel spots
#    opens on the surface and fades.
# FLASHING IS A SAFETY MATTER, and a mirror ball is where it would happen: this one never glints. Each tile's shade is a
# smooth, gentle function of the way it faces in the world, with no highlight (specular off) and no glow over the bloom's
# threshold; the ball turns once in about eight seconds, the loose tiles about once in three; every spot keeps one
# brightness from the moment it appears until it fades out over half a second or more. No per-instance uniforms (projectile.gd
# _plain_mat). Visual randomness: each throw's own generator. Sounds: blessing_sounds.gd _disco_throw / _disco_impact.
extends RefCounted

const RollingPin = preload("res://scripts/rolling_pin.gd")   # (its _lathe)
const HarpNote = preload("res://scripts/harp_note.gd")       # (its skin)
const R := 0.12
const TURN := 0.8              # rad/s
const DRIFT := 0.9             # the spots' way round it, rad/s
const SPOTS := 7
const PASTELS := [Color("#ffb3dc"), Color("#b7e4ff"), Color("#c4f5d6"), Color("#ffeab0"), Color("#d5c2ff")]

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.0, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("disco", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), mesh(), material())
	p.call("_plain_sprite", sprite_mat(0, Color(1.0, 0.72, 0.92, 0.2)), 0.7)
	var extras: Array = p.get("_extras")
	for i in SPOTS:
		var c: Color = PASTELS[i % 5]
		extras.append(p.call("_plain_sprite", sprite_mat(1, Color(c.r, c.g, c.b, 0.8)), [0.075, 0.1, 0.06][i % 3]))


# Each frame: the ball turning slowly about its own tilted axis; the spots drifting round it, each on its own level.
static func spin(p: Node3D, _dir: Vector3) -> void:
	var t: float = p.get("_t")
	(p.get("_body") as Node3D).basis = Basis(Vector3.BACK, 0.22) * Basis(Vector3.UP, t * TURN)
	var extras: Array = p.get("_extras")
	for i in extras.size():
		var a := t * DRIFT + i * TAU * 0.382
		var y := 0.17 * sin(i * 2.4 + 0.6) + 0.02 * sin(t * 1.1 + i)
		(extras[i] as Node3D).position = Vector3(cos(a), 0.0, sin(a)) * (0.2 + 0.018 * (i % 4)) + Vector3(0, y, 0)


static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var c: Color = PASTELS[rng.randi() % 5]
	P._fly(parent, P._quad(), sprite_mat(1, Color(c.r, c.g, c.b, 0.7)), at + (p.call("_rand_dir") as Vector3) * 0.12, {"plain": true,
		"vel": p.call("_rand_dir") * 0.15, "drag": 1.0, "life": rng.randf_range(0.7, 1.0), "s0": rng.randf_range(0.05, 0.08),
		"s1": rng.randf_range(0.06, 0.09), "spin0": 0.0})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * 0.14
	var tiles := int(20 * count) + 4
	for i in tiles:
		# (from where it sat on the ball, outward: spread evenly round it)
		var y := 1.0 - 2.0 * (i + 0.5) / tiles
		var a := i * 2.39996 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		P._fly(parent, tile_mesh(i % 5), material(), at + d * R * 0.8, {"solid": true,
			"vel": (d + n * 0.5) * rng.randf_range(0.8, 1.7), "grav": 1.5, "drag": 1.7, "life": rng.randf_range(1.0, 1.4),
			"s0": rng.randf_range(0.85, 1.2), "rot": _rdir(rng) * rng.randf_range(1.4, 2.2),
			"basis": Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)})
	for i in int(7 * count) + 2:
		var c: Color = PASTELS[i % 5]
		P._fly(parent, q, sprite_mat(1, Color(c.r, c.g, c.b, 0.75)), at + _rdir(rng) * 0.12, {"plain": true,
			"vel": (_rdir(rng) + n * 0.4) * rng.randf_range(0.4, 0.9), "drag": 1.5, "life": rng.randf_range(0.9, 1.3),
			"s0": rng.randf_range(0.07, 0.11), "s1": 0.12, "spin0": 0.0})
	if not on_demon:
		P._fly(parent, q, sprite_mat(2, Color(1, 1, 1, 0.75), 1.0, false), pos + n * 0.012, {"plain": true,
			"basis": flat, "life": 1.6, "s0": 1.1, "s1": 1.35, "par": [0.02, 1.0], "spin": 0.35, "spin0": rng.randf() * TAU})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the ball ----------------------------------

# UV2.x: 0 the tiled ball, 1 gold (the cap and its loop), 10..14 a loose tile of that pastel. ~1,300 triangles.
static func mesh() -> Mesh:
	return _cached("mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := []
		for k in 19:
			var a := -PI * 0.5 + PI * k / 18.0
			prof.append([maxf(cos(a) * R, 0.0), sin(a) * R])
		RollingPin._lathe(st, prof, 30, 0)
		RollingPin._lathe(st, [[0.03, R - 0.006], [0.031, R - 0.001], [0.029, R + 0.004], [0.012, R + 0.007], [0.009, R + 0.012],
				[0.0, R + 0.013]], 18, 1)
		var loop := []
		for k in 13:
			var a := TAU * k / 12.0
			loop.append(Vector3(cos(a) * 0.011, R + 0.022 + sin(a) * 0.011, 0.0))
		HarpNote.tube(st, loop, func(_u: float) -> Vector2: return Vector2.ONE * 0.0032, 8, 1)
		return st.commit())


# A loose tile: a small square of mirror with a little thickness, its face along Z.
static func tile_mesh(tint: int) -> Mesh:
	return _cached("tile_%d" % tint, func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h := 0.02
		var z := 0.004
		for d: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]:
			var u := Vector3(d.z, d.x, d.y).abs()
			var v := Vector3(d.y, d.z, d.x).abs()
			var size := Vector3(h, h, z)
			var rows := []
			for i in 2:
				var row := []
				for j in 2:
					row.append([(d + u * (i * 2.0 - 1.0) + v * (j * 2.0 - 1.0)) * size, d])
				rows.append(row)
			HarpNote.skin(st, rows, 10 + tint)
		return st.commit())


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(BALL_SHADER)
		m.shader = s
		return m)


# The tiles: rows round the ball, fewer toward its ends so they stay square, each one flat (its own middle's facing),
# silver with a soft pastel over it, a grey line between them that fades to the average when small. How bright a tile is
# runs smoothly from 0.72 to 0.98 with how far up it faces in the world, and nothing else: no highlight, no sparkle.
const BALL_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_disabled;
varying flat float part;
varying vec3 lp;
varying mat3 rot;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float hh(ivec2 c) {
	uvec2 u = uvec2(c + ivec2(65536));
	uint h = (u.x * 1597334677u) ^ (u.y * 3812015801u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h) / 4294967295.0;
}
vec3 pastel(int i) {
	vec3 s[5] = vec3[5](vec3(1.0, 0.7, 0.86), vec3(0.72, 0.89, 1.0), vec3(0.77, 0.96, 0.84), vec3(1.0, 0.92, 0.69), vec3(0.84, 0.76, 1.0));
	return s[clamp(i, 0, 4)];
}
void vertex() {
	part = UV2.x + 0.5;
	lp = VERTEX;
	rot = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
}
void fragment() {
	int k = int(part);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 tint = vec3(1.0);
	float gap = 0.0;
	if (k == 0) {
		const float ROWS = 13.0;
		vec3 d = normalize(lp);
		float la = asin(clamp(d.y, -1.0, 1.0)) / 3.14159 * ROWS + ROWS * 0.5;
		float row = clamp(floor(la), 0.0, ROWS - 1.0);
		float mid = (row + 0.5 - ROWS * 0.5) / ROWS * 3.14159;
		float n = max(floor(26.0 * cos(mid) + 0.5), 3.0);
		float lo = (atan(d.z, d.x) / 6.2832 + 0.5) * n;
		float cl = min(floor(lo), n - 1.0);
		float am = ((cl + 0.5) / n - 0.5) * 6.2832;
		nw = rot * vec3(cos(am) * cos(mid), sin(mid), sin(am) * cos(mid));
		tint = pastel(int(hh(ivec2(int(row), int(cl))) * 4.999));
		vec2 e = vec2(0.5 - abs(fract(la) - 0.5), (0.5 - abs(fract(lo) - 0.5)) * cos(asin(clamp(d.y, -1.0, 1.0))) / max(cos(mid), 0.1));
		float px = max(length(fwidth(d)) * 4.2, 1e-4);
		gap = 1.0 - smoothstep(0.05, 0.05 + max(px, 0.05), min(e.x, e.y));
		gap = mix(gap, 0.15, smoothstep(0.25, 0.7, px));
	} else if (k >= 10) {
		tint = pastel(k - 10);
	}
	float up = 0.5 + 0.5 * dot(nw, normalize(vec3(0.35, 0.8, 0.45)));
	vec3 c;
	if (k == 1) {
		c = mix(vec3(0.72, 0.47, 0.15), vec3(1.0, 0.83, 0.42), up);
	} else {
		c = mix(vec3(0.72, 0.74, 0.79), vec3(0.98, 0.985, 1.0), up);
		c *= mix(vec3(1.0), tint, 0.62);
		c = mix(c, vec3(0.36, 0.34, 0.44), gap * 0.8);
	}
	vec3 l = L(c);
	ALBEDO = l * 0.45;
	EMISSION = l * 0.55;
	ROUGHNESS = 1.0;
}
"""

const SHAPES := """
	if (shape == 1) {
		// a spot of light, soft at its edge
		a = 1.0 - smoothstep(0.35, 0.95, r);
	} else if (shape == 2) {
		// the pool of spots a mirror ball throws, on a surface: rings of soft pastel spots opening out from its middle in the first
		// third (`par`); each keeps its brightness
		float open = 0.35 + 0.65 * (1.0 - pow(1.0 - min(par / 0.45, 1.0), 2.0));
		float rr = r / open;
		float ring = floor(rr * 4.0);
		float m = 3.0 + ring * 5.0;
		float w = (ang / 6.2832 + 0.5 + ring * 0.13) * m;
		float i = mod(floor(w), m);
		vec2 f = vec2((fract(w) - 0.5) * 6.2832 * (ring + 0.5) / m, fract(rr * 4.0) - 0.5);
		vec3 s[5] = vec3[5](vec3(1.0, 0.7, 0.86), vec3(0.72, 0.89, 1.0), vec3(0.77, 0.96, 0.84), vec3(1.0, 0.92, 0.69), vec3(0.84, 0.76, 1.0));
		c = L(s[int(hh(vec2(ring + 3.0, i)) * 4.999)]) * col.rgb;
		a = (1.0 - smoothstep(0.14, 0.42, length(f))) * (1.0 - smoothstep(0.6, 1.0, rr)) * step(ring, 3.5) * smoothstep(0.0, 0.12, par);
	}
"""
