# The Moon Priestess's blessing (Dec 22, one of the six new angels' own): "moon_crescent", open to every angel like the
# others; her matching set brings it (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts
# with it exactly as it does every other blessing; this file only draws it.
#  - in flight: a silver-blue crescent moon (~0.29 m), full and rounded, faint seas on its face, thrown like a boomerang:
#    banked over and turning flat about itself, in a soft moonlit haze;
#  - behind it (projectile.gd RIBBON_SHADER style 20): a night-blue band with a silver thread and stardust lying in it;
#    motes: small soft stars and specks of dust, sinking;
#  - where it lands: a moon stands over the spot and waxes, crescent to full, and fades; stardust drifts out of it and a
#    soft ring spreads over the surface.
# Nothing flashes: the moon takes half a second to fill and as long to fade, no star blinks. No per-instance uniforms
# (projectile.gd _plain_mat). Visual randomness: each throw's own generator. Sounds: blessing_sounds.gd _moon_*.
extends RefCounted

const HarpNote = preload("res://scripts/harp_note.gd")   # (its skin())
const SPIN := 8.5              # rad/s, flat about itself
const SILVER := Color("#dfe6ff")
const BLUE := Color("#9fb2ff")

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.1, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("moon", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), mesh(), material())
	p.call("_plain_sprite", sprite_mat(0, Color(BLUE.r, BLUE.g, BLUE.b, 0.3)), 0.62)


# Each frame: banked (its flat side turned part way up, back toward the thrower and out to the side, so it reads as a
# crescent from any of them), turning about itself, the bank rocking a little.
static func spin(p: Node3D, dir: Vector3) -> void:
	var t: float = p.get("_t")
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.BACK
	var up := side.cross(dir).normalized()
	var z := (up * 0.62 - dir * 0.5 + side * (0.6 + 0.08 * sin(t * 2.6))).normalized()
	var x := dir.slide(z).normalized()
	(p.get("_body") as Node3D).basis = Basis(x, z.cross(x), z) * Basis(Vector3.BACK, -t * SPIN)


static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var jit: Vector3 = p.call("_rand_dir") * 0.1
	var star := rng.randf() < 0.4
	P._fly(parent, P._quad(), sprite_mat(1 if star else 0, SILVER if star else BLUE, 1.3), at + jit, {"plain": true,
		"vel": p.call("_rand_dir") * 0.18 + Vector3(0, -0.12, 0), "drag": 1.2, "life": rng.randf_range(0.7, 1.1),
		"s0": rng.randf_range(0.07, 0.1) if star else rng.randf_range(0.035, 0.06), "s1": 0.025,
		"spin": rng.randf_range(-0.6, 0.6), "spin0": rng.randf() * TAU})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * 0.3
	P._fly(parent, q, sprite_mat(2, SILVER, 1.1), at, {"plain": true, "vel": Vector3(0, 0.1, 0), "life": 1.15,
		"s0": 0.72 if on_demon else 0.9, "s1": 0.86 if on_demon else 1.08, "par": [0.01, 1.0], "spin0": -0.4})
	P._fly(parent, q, sprite_mat(3, Color(BLUE.r, BLUE.g, BLUE.b, 0.7), 1.1, false), pos + n * 0.015, {"plain": true,
		"basis": flat, "life": 0.8, "s0": 0.25, "s1": 1.3})
	for i in int(12 * count) + 2:
		var star := rng.randf() < 0.5
		var out := _rdir(rng)
		P._fly(parent, q, sprite_mat(1 if star else 0, SILVER if star else BLUE, 1.3), at + out * 0.2, {"plain": true,
			"vel": (out + n * 0.3) * rng.randf_range(0.5, 1.1), "grav": 0.5, "drag": 1.8, "life": rng.randf_range(0.8, 1.2),
			"s0": rng.randf_range(0.09, 0.14) if star else rng.randf_range(0.05, 0.08), "s1": 0.03,
			"spin": rng.randf_range(-0.6, 0.6), "spin0": rng.randf() * TAU})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the crescent ----------------------------------

const R := 0.15                # its outer edge (m)
const R_IN := 0.125            # the bite out of it...
const D_IN := 0.055            # ...and how far over that sits
const SHIFT := 0.045           # (the whole thing moved over, so it turns about a point just inside it)


# Round in section all the way along, thickest in the middle, both horns drawn to a point. ~900 triangles.
static func mesh() -> Mesh:
	return _cached("mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hx := (R * R - R_IN * R_IN + D_IN * D_IN) / (2.0 * D_IN)
		var hy := sqrt(R * R - hx * hx)
		var a0 := atan2(hy, hx)
		var b0 := atan2(hy, hx - D_IN)
		var rows := []
		for i in 45:
			var u := i / 44.0
			var a := lerpf(a0, TAU - a0, u)
			var b := lerpf(b0, TAU - b0, u)
			var o := Vector3(cos(a) * R, sin(a) * R, 0.0)
			var e := Vector3(D_IN + cos(b) * R_IN, sin(b) * R_IN, 0.0)
			var mid := (o + e) * 0.5 + Vector3(SHIFT, 0.0, 0.0)
			var hw := maxf(o.distance_to(e) * 0.5, 0.0004)
			var th := minf(hw * 0.75, 0.026)
			var x := Vector3(cos(a), sin(a), 0.0)
			var row := []
			for j in 13:
				var c := TAU * j / 12.0
				row.append([mid + x * cos(c) * hw + Vector3.BACK * sin(c) * th,
						(x * cos(c) * th + Vector3.BACK * sin(c) * hw).normalized()])
			rows.append(row)
		HarpNote.skin(st, rows)
		return st.commit())


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(MOON_SHADER)
		m.shader = s
		return m)


# Moonstone, colours as seen: silver on its face going blue where it turns away, a few soft darker seas (fixed places on
# it, both sides the same), lit mostly by itself so it is the same moon in sun and shade.
const MOON_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
varying vec3 lp;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float sea(vec2 p, vec2 at, float r) { return 1.0 - smoothstep(r * 0.6, r, length(p - at)); }
void vertex() { lp = VERTEX; }
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 c = mix(vec3(0.38, 0.48, 0.94), vec3(0.89, 0.93, 1.0), smoothstep(0.1, 0.8, ndv));
	float s = max(max(sea(lp.xy, vec2(-0.062, 0.018), 0.017), sea(lp.xy, vec2(-0.071, -0.028), 0.012)),
			max(sea(lp.xy, vec2(-0.035, 0.068), 0.011), max(sea(lp.xy, vec2(-0.042, -0.068), 0.014), sea(lp.xy, vec2(-0.085, 0.048), 0.007))));
	c = mix(c, vec3(0.62, 0.7, 0.95), s * 0.6);
	vec3 l = L(c);
	ALBEDO = l * 0.6;
	EMISSION = l * 0.5;
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
}
"""

const SHAPES := """
	if (shape == 1) {
		// a small soft star, four points
		vec2 q = abs(p);
		a = exp(-(q.x * q.y) * 60.0) * pow(1.0 - min(r, 1.0), 1.6) + exp(-r * r * 40.0) * 0.6;
	} else if (shape == 2) {
		// the moon waxing (`par` 0..1 is its life): its dark side faintly there from the start, the lit side growing across it
		// to full by the middle, then all of it fading; a haze round it as bright as it is full
		float full = smoothstep(0.0, 0.5, par);
		float gone = 1.0 - smoothstep(0.6, 1.0, par);
		vec2 m = p / 0.62;
		float d = length(m);
		float disc = 1.0 - smoothstep(0.97, 1.0 + fwidth(d), d);
		float edge = mix(0.8, -1.05, full) * sqrt(max(1.0 - m.y * m.y, 0.0));   // where the light stops, across it
		float lit = smoothstep(-0.05, 0.05, m.x - edge);
		// (its seas: a few soft round patches running into each other)
		vec3 sp[7] = vec3[7](vec3(-0.34, 0.36, 0.3), vec3(0.02, 0.48, 0.2), vec3(-0.5, -0.02, 0.24), vec3(0.3, 0.22, 0.24),
				vec3(0.5, -0.06, 0.16), vec3(-0.16, -0.5, 0.17), vec3(0.24, -0.42, 0.11));
		float seas = 0.0;
		for (int i = 0; i < 7; i++) {
			seas += 1.0 - smoothstep(sp[i].z * 0.45, sp[i].z * 1.15, length(m - sp[i].xy));
		}
		seas = min(seas, 1.0) * 0.62;
		vec3 face = L(mix(vec3(0.93, 0.95, 1.0), vec3(0.68, 0.75, 0.97), seas));
		face *= 0.72 + 0.28 * sqrt(max(1.0 - d * d, 0.0));
		c = mix(L(vec3(0.2, 0.25, 0.5)), face, lit);
		float haze = exp(-pow(max(d - 1.0, 0.0) * 3.6, 1.2)) * (1.0 - smoothstep(0.75, 1.0, r)) * 0.4 * (0.25 + 0.75 * full);
		c = mix(L(vec3(0.6, 0.69, 1.0)), c, disc);
		a = max(disc * mix(0.45, 0.96, lit), haze * (1.0 - disc)) * smoothstep(0.0, 0.08, par) * gone;
	} else if (shape == 3) {
		float d = (r - 0.8) * 7.0;
		a = exp(-d * d) + (1.0 - smoothstep(0.0, 0.8, r)) * 0.18;
	}
"""
