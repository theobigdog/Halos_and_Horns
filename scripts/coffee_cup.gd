# The Night-shift Guardian's blessing (Dec 22, one of the six new angels' own): "coffee_cup", open to every angel like the
# others; his matching set brings it (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts
# with it exactly as it does every other blessing; this file only draws it.
#  - in flight: his own cup (tall/night_guardian_cup.gd's shape and night_guardian.gd's colours, plain, no mark on it): red
#    waxed paper with a ribbed sleeve and a white lid, tumbling end over end;
#  - behind it (projectile.gd RIBBON_SHADER style 21): two wisps of steam winding round each other, drops of coffee strung
#    along them; motes: puffs of steam rising, brown drops falling;
#  - where it lands: the lid pops off and spins away, the empty cup bounces, coffee splashes up in a crown and lies there
#    in a splat for a while, steam curling off it.
# Nothing flashes or glows. No per-instance uniforms (projectile.gd _plain_mat). Visual randomness: each throw's own
# generator. Sounds: blessing_sounds.gd _coffee_throw / _coffee_impact.
extends RefCounted

const RollingPin = preload("res://scripts/rolling_pin.gd")   # (its _lathe and flight frame)
const SPIN := 8.0              # rad/s end over end
const COFFEE := Color("#5a2f16")
const STEAM := Color("#dfe2ea")
const MID := 0.016             # (the cup's middle, up from the hand's on his own)

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.0, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("coffee", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), mesh(0), material())
	p.call("_plain_sprite", sprite_mat(1, Color(STEAM.r, STEAM.g, STEAM.b, 0.28)), 0.42)


# Each frame: end over end (its lid going forward over the top), not quite straight, and rolling a little about itself.
static func spin(p: Node3D, dir: Vector3) -> void:
	var t: float = p.get("_t")
	(p.get("_body") as Node3D).basis = RollingPin.frame(dir) * Basis(Vector3.RIGHT, 0.4 + 0.2 * sin(t * 2.3)) \
			* Basis(Vector3.BACK, -t * SPIN) * Basis(Vector3.UP, t * 1.7)


static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var jit: Vector3 = p.call("_rand_dir") * 0.05
	if rng.randf() < 0.55:
		P._fly(parent, P._quad(), sprite_mat(1, Color(STEAM.r, STEAM.g, STEAM.b, 0.4)), at + jit, {"plain": true,
			"vel": p.call("_rand_dir") * 0.12 + Vector3(0, 0.45, 0), "drag": 1.1, "life": rng.randf_range(0.7, 1.0),
			"s0": rng.randf_range(0.08, 0.12), "s1": rng.randf_range(0.24, 0.32), "sway": 0.03,
			"spin": rng.randf_range(-0.7, 0.7), "spin0": rng.randf() * TAU})
	else:
		var v: Vector3 = p.get("velocity")
		P._fly(parent, P._quad(), sprite_mat(2, COFFEE), at + jit, {"plain": true,
			"vel": p.call("_rand_dir") * 0.5 + v * 0.05 + Vector3(0, 0.4, 0), "grav": 9.0, "life": rng.randf_range(0.4, 0.6),
			"s0": rng.randf_range(0.03, 0.055), "s1": 0.028, "spin": 0.0, "spin0": 0.0})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * 0.06
	var body: Node3D = p.get("_body")
	var turn := body.basis if is_instance_valid(body) else Basis()
	# the lid pops off, flipping; the cup bounces away the other way, empty
	var away := flat.x.rotated(n, rng.randf() * TAU)
	P._fly(parent, mesh(2), material(), at + n * 0.12, {"solid": true, "vel": n * 3.3 + away * 0.8, "grav": 8.5, "life": 0.95,
		"s0": 1.0, "rot": Vector3(rng.randf_range(7, 10), rng.randf_range(-3, 3), rng.randf_range(-4, 4)), "basis": Basis(flat.x, n, flat.x.cross(n))})
	P._fly(parent, mesh(1), material(), at + n * 0.08, {"solid": true, "vel": n * 1.9 - away * 1.1, "grav": 9.0, "life": 0.75,
		"s0": 1.0, "rot": Vector3(rng.randf_range(-4, 4), rng.randf_range(-3, 3), rng.randf_range(5, 8)), "basis": turn})
	# the splash: a crown of coffee standing up off the surface, drops thrown out of it
	# (it stands on the surface, so it is left out when that is looked at square: the splat and the drops say it all)
	var stand: Array = P._stand(parent, n)
	if stand[2] > 0.6:
		P._fly(parent, q, sprite_mat(3, COFFEE), pos + stand[1] * 0.3, {"plain": true, "life": 0.5, "s0": 0.8, "s1": 0.92, "par": [0.05, 1.0],
			"spin0": stand[0]})
	var drops := int(14 * count) + 2
	for i in drops:
		var a := TAU * i / drops + rng.randf_range(-0.25, 0.25)
		var out := flat.x * cos(a) + flat.y * sin(a)
		P._fly(parent, q, sprite_mat(2, COFFEE), at, {"plain": true,
			"vel": out * rng.randf_range(0.8, 2.2) + n * rng.randf_range(1.4, 3.2), "grav": 9.8, "life": rng.randf_range(0.45, 0.7),
			"s0": rng.randf_range(0.045, 0.09), "s1": 0.03, "spin0": 0.0})
	if not on_demon:
		P._fly(parent, q, sprite_mat(4, Color(COFFEE.r, COFFEE.g, COFFEE.b, 0.94), 1.0, false), pos + n * 0.012, {"plain": true,
			"basis": flat, "life": 3.0, "s0": 0.85, "s1": 1.05, "par": [0.05, 1.0], "spin0": rng.randf() * TAU})
	for i in 3:
		P._fly(parent, q, sprite_mat(1, Color(STEAM.r, STEAM.g, STEAM.b, 0.45)), at + n * 0.12 + _rdir(rng) * 0.1, {"plain": true,
			"vel": n * 0.25 + Vector3(0, 0.5, 0) + _rdir(rng) * 0.12, "drag": 1.0, "life": rng.randf_range(1.0, 1.4),
			"s0": 0.22, "s1": 0.7, "sway": 0.03, "spin": rng.randf_range(-0.5, 0.5), "spin0": rng.randf() * TAU})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the cup ----------------------------------

# Its radius at height y (night_guardian_cup.gd cup_r).
static func _r(y: float) -> float:
	return lerpf(0.0435, 0.058, clampf((y + MID + 0.092) / 0.192, 0.0, 1.0))


# 0 all of it, 1 the cup with its lid off (coffee clinging inside), 2 the lid (its rim's height at 0). UV2.x: 0 red card,
# 1 the ribbed sleeve, 2 lid, 3 coffee, 4 the lid's sip hole. ~1,000 triangles.
static func mesh(which: int) -> Mesh:
	return _cached("mesh_%d" % which, func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var foot := -0.092 - MID
		var rim := 0.1 - MID
		if which != 2:
			var s0 := -0.05 - MID
			var s1 := 0.052 - MID
			RollingPin._lathe(st, [[0.0, foot + 0.004], [0.0395, foot + 0.004]], 26, 0)
			RollingPin._lathe(st, [[0.0395, foot + 0.004], [0.0405, foot], [0.0435, foot + 0.001], [_r(s0), s0]], 26, 0)
			RollingPin._lathe(st, [[_r(s0), s0], [_r(s0) + 0.0028, s0 + 0.001]], 26, 1)
			RollingPin._lathe(st, [[_r(s0) + 0.0028, s0 + 0.001], [_r(s1) + 0.0028, s1]], 26, 1)
			RollingPin._lathe(st, [[_r(s1) + 0.0028, s1], [_r(s1), s1 + 0.001]], 26, 1)
			RollingPin._lathe(st, [[_r(s1), s1], [0.058, rim]], 26, 0)
		if which == 1:
			RollingPin._lathe(st, [[0.058, rim], [0.0585, rim + 0.002], [0.056, rim + 0.002], [0.0555, rim]], 26, 2)
			RollingPin._lathe(st, [[0.0555, rim], [0.054, rim - 0.03]], 26, 2)
			RollingPin._lathe(st, [[0.054, rim - 0.03], [0.0, rim - 0.03]], 26, 3)
		else:
			var y := 0.0 if which == 2 else rim
			var r := 0.058
			RollingPin._lathe(st, [[r, y - 0.006], [r + 0.0042, y - 0.004], [r + 0.005, y + 0.001], [r + 0.0034, y + 0.006],
					[r - 0.002, y + 0.0075]], 26, 2)
			RollingPin._lathe(st, [[r - 0.002, y + 0.0075], [r - 0.0055, y + 0.02], [r - 0.0085, y + 0.024], [r - 0.0125, y + 0.0232],
					[r - 0.0155, y + 0.0185]], 26, 2)
			RollingPin._lathe(st, [[r - 0.0155, y + 0.0185], [0.0, y + 0.0185]], 26, 2)
			# the sip hole: a small dark oval standing a hair proud of the lid's top
			var hole := []
			for k in 13:
				var a := TAU * k / 12.0
				hole.append([Vector3(-0.033 + cos(a) * 0.0055, y + 0.0195, sin(a) * 0.009), Vector3.UP])
			var mid := hole.map(func(_v): return [Vector3(-0.033, y + 0.0195, 0.0), Vector3.UP])
			load("res://scripts/harp_note.gd").skin(st, [mid, hole], 4)
			if which == 2:   # (its underside, seen as it flips)
				RollingPin._lathe(st, [[0.0, y + 0.012], [r - 0.006, y + 0.012]], 26, 2)
				RollingPin._lathe(st, [[r - 0.006, y + 0.012], [r, y - 0.006]], 26, 2)
		return st.commit())


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(CUP_SHADER)
		m.shader = s
		return m)


# Waxed red card, a deeper ribbed sleeve, a white lid (night_guardian.gd's "cup", "cup_dark", "lid" and "hole"), colours as
# seen. The ribs fade to their average when too small to draw. A touch of its own light keeps the red red in shade.
const CUP_SHADER := """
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
	vec3 c = vec3(0.84, 0.13, 0.155);
	float rough = 0.42;
	if (k == 1) {
		vec2 d = normalize(lp.xz);
		float ang = atan(d.y, d.x) * 22.0;
		float rb = mix(0.5 + 0.5 * cos(ang), 0.5, smoothstep(0.9, 2.2, length(fwidth(d)) * 22.0));
		c = mix(vec3(0.5, 0.06, 0.09), vec3(0.84, 0.13, 0.155), 0.1 + 0.5 * rb);
		rough = 0.8;
	} else if (k == 2) {
		c = vec3(0.93, 0.925, 0.91);
		rough = 0.35;
	} else if (k == 3) {
		c = vec3(0.3, 0.16, 0.08);
		rough = 0.15;
	} else if (k == 4) {
		c = vec3(0.16, 0.1, 0.08);
	}
	ALBEDO = L(c);
	EMISSION = L(c) * (k == 2 ? 0.25 : 0.14);
	ROUGHNESS = rough;
	SPECULAR = 0.45;
}
"""

const SHAPES := """
	if (shape == 1) {
		// a soft puff of steam, gone well before the sprite's edge
		float n = vnoise(p * 2.1 + 3.0) * 0.6 + vnoise(p * 4.6 + 11.0) * 0.4;
		a = (1.0 - smoothstep(0.1, 0.9, r + (0.5 - n) * 0.6)) * (0.6 + 0.5 * n) * (1.0 - smoothstep(0.75, 0.98, r));
	} else if (shape == 2) {
		// a drop of coffee, a dab of light on it
		float d = r;
		a = 1.0 - smoothstep(0.62, 0.74, d);
		c = mix(c * (0.75 + 0.5 * smoothstep(-0.6, 0.6, p.y)), L(vec3(0.95, 0.86, 0.76)), (1.0 - smoothstep(0.1, 0.2, length(p - vec2(-0.2, 0.26)))) * 0.8);
	} else if (shape == 3) {
		// the splash standing up off the surface (the sprite's lower part is the surface): a sheet of coffee with a crown of
		// tongues, each ending in a bead, rising and thinning (`par` 0..1)
		float up = 1.0 - pow(max(1.0 - par, 0.0), 2.5);
		vec2 q = p - vec2(0.0, -0.75);
		float spread = 0.4 + 0.42 * up;
		float x = q.x / (spread * (0.55 + 0.75 * q.y));      // (narrow at its foot, opening like a flower)
		float w = x * 3.5;
		float i = clamp(floor(w + 0.5), -3.0, 3.0);
		float tall = (0.62 + 0.3 * hh(vec2(i, 3.0))) * up * (1.0 - 0.055 * i * i);
		float f = abs(w - i);
		float top = max(0.34 * up * (1.0 - x * x), tall * (1.0 - smoothstep(0.02, 0.42, f)));
		a = (1.0 - smoothstep(-0.02, 0.02, q.y - top)) * smoothstep(0.0, 0.05, q.y);
		float bx = i / 3.5 * spread * (0.55 + 0.75 * (tall + 0.05));
		a = max(a, (1.0 - smoothstep(0.045, 0.065, length(q - vec2(bx, tall + 0.05)))) * step(abs(i), 3.0));
		c *= 0.8 + 0.9 * smoothstep(0.1, 0.9, q.y);
	} else if (shape == 4) {
		// the splat left lying there: a pool with long fingers, drops flung past them, a darker drying edge; it spreads in the
		// first tenth of its life
		float sp = 0.45 + 0.55 * smoothstep(0.0, 0.12, par);
		float rr = r / sp;
		float edge = 0.4 + 0.07 * sin(ang * 3.0 + 1.0) + 0.05 * sin(ang * 5.0 + 2.6);
		float w = ang / 6.2832 * 13.0;
		float i = floor(w);
		float k = hh(vec2(mod(i, 13.0) + 20.0, 5.0));
		float f = abs(fract(w) - 0.5) * 2.0;
		edge += (0.12 + 0.3 * k) * (1.0 - smoothstep(0.1, 0.65, f));
		float pool = 1.0 - smoothstep(edge - 0.025, edge, rr);
		float dd = length(vec2((fract(w) - 0.5) / 13.0 * 6.2832 * rr, rr - (edge + 0.1)));
		pool = max(pool, (1.0 - smoothstep(0.028, 0.045, dd)) * step(0.35, k));
		float ring = smoothstep(edge - 0.1, edge - 0.03, rr);
		c *= mix(1.0, 0.62, ring);
		c = mix(c, L(vec3(0.85, 0.72, 0.6)), (1.0 - smoothstep(0.03, 0.07, length((p / sp - vec2(-0.12, 0.17)) * vec2(0.45, 1.0)))) * 0.4);
		a = pool * (1.0 - smoothstep(0.96, 1.0, r));
	}
"""
