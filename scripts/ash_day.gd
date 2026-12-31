# The "Ash daylight" scenery (backdrop kind "ash_day"; Ted, Dec 22: he picked the picture L_bone_swamp_3 "as-is"). A burnt
# country in broad daylight: broken ash ground carries on from the map's floor past the walls, strewn with chunky slabs,
# lava winding through it in cracks and channels with orange flame-grass along them; then ruined towers of stacked blocks
# (one with a fire burning in its broken top), craggy stumps of layered rock, big craggy hills with dead broken trunks,
# clumps of thin burnt trees, and pale mountains. Everything fades into a bright warm-grey haze with distance: nothing
# goes black. The sky turns pale and overcast (Graphics.set_scenery_ash; main.gd sets it).
# Looks only: nothing collides, nothing casts a shadow. Laid out from `rng` alone, so every screen sees the same place.
# Every size and number here is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const Surfaces = preload("res://scripts/surfaces.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const AshRock = preload("res://scripts/ash_rock.gd")
const AshGround = preload("res://scripts/ash_ground.gd")
const FlameGrass = preload("res://scripts/flame_grass.gd")
const MultiFill = preload("res://scripts/multi_fill.gd")

# ---- where things are (metres past the walls' outer faces, half + 1.5) ----
const WALL := 1.5                 # the walls' outer faces are this far past half
const JOIN := 1.6                 # the floor's own ground carries on this far past the walls before the ash starts
const FLAT := 2.5                 # the ground stays level this far, then breaks up...
const BROKEN := 13.0              # ...and is fully broken here
const LAND := 175.0               # the broken ground runs out to here; past it only the mountains
const RISE := 9.0                 # m the land has climbed at its far edge (so you look onto it, not along it)
const TOWER_AT := [25.0, 33.0, 50.0, 74.0]       # each tower's distance; the second one burns
const TOWER_H := [19.0, 24.0, 25.0, 26.0]        # ...and height
const TOWER_W := [5.4, 6.0, 6.6, 7.4]            # ...and width of its shaft
const FIRE_TOWER := 1
const HILLS_AT := [56.0, 80.0]
const STUMPS := 6
const STUMPS_NEAR := 16.0
const STUMPS_FAR := 72.0
const TREES := 112                # thin burnt trees (Low: TREES_LOW)
const TREES_LOW := 48
const TREES_PLAIN := 18.0         # past here they are the plainer kind
const SLABS := 240                # loose and piled slabs (Low: SLABS_LOW)
const SLABS_LOW := 90
const SLABS_TO := 46.0            # the slabs thin out to here
const TUFTS := 720                # tufts of flame-grass (Low: TUFTS_LOW)
const TUFTS_LOW := 440
const GRASS_TO := 62.0            # the flame-grass stands up to here; further out it is only the ground's colour
# ---- lava seams: the zero line of a noise, as a texture for the ground's shader ----
const SEAM_FREQ := 0.017          # about one seam every 1 / this metres
const SEAM_CORE := 0.045          # noise value the molten middle reaches
const SEAM_GRASS := 0.17          # ...and the flame-grass band
const SEAM_TEX := 512
# ---- colours, as seen close by (sRGB); the haze pales them with distance ----
const STONE := Color("5f5755")    # slabs' tops
const STONE_WARM := Color("62524a")
const TOWER := Color("6a5348")    # the towers' warm masonry
const CRAG := Color("50453f")     # stumps and hills
const BARK := Color("3b322f")     # burnt trunks
const ASH := Color("564b47")      # the ground
const ASH_DARK := Color("3f3633")
const FLOOR_GRAIN := 0.86         # how much the floor's grain darkens its colour (on average)
const HAZE_K := 1.0               # the scenery's share of the map's own fog density...
const HAZE_FLAME := 0.45          # ...the flames' and lava's (they shine through it: still orange far out)...
const HAZE_FAR := 1.6             # ...and the mountains'


static func _low() -> bool:
	return Graphics.quality <= 0


const COMMON := """
shader_type spatial;
render_mode specular_disabled%MODES%;
uniform float detail = 1.0;
uniform vec3 haze = vec3(0.8, 0.78, 0.77);   // (as seen; Backdrop.Haze keeps it the fog's colour)
uniform float haze_density = 0.005;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;   // (the same stone the pieces on the island are made of)
varying vec3 wp;
float hv(vec3 p) {
	uvec3 u = uvec3(ivec3(floor(p)) + 65536);
	uint h = u.x * 1597334677u ^ u.y * 3812015801u ^ u.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hv(i), hv(i + vec3(1, 0, 0)), f.x), mix(hv(i + vec3(0, 1, 0)), hv(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hv(i + vec3(0, 0, 1)), hv(i + vec3(1, 0, 1)), f.x), mix(hv(i + vec3(0, 1, 1)), hv(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}
// The grain of the stone, laid on from three sides, in tiles of 1 / s metres: how light (about 0), and how much it turns the
// surface `n` (world).
float stone(vec3 p, vec3 n, float s, inout vec3 turn, float much) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 a = texture(grain, p.zy * s).rgb - 0.5;
	vec3 b = texture(grain, p.xz * s + 0.37).rgb - 0.5;
	vec3 c = texture(grain, p.xy * s + 0.71).rgb - 0.5;
	turn += (vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z) * much;
	return a.z * w.x + b.z * w.y + c.z * w.z;
}
// the haze: thicker near the ground, so everything stands in a pale mist
vec4 mist(float dist, float y) {
	return vec4(lin(haze), 1.0 - exp(-haze_density * dist * (1.0 + 0.8 * smoothstep(45.0, 110.0, dist) * exp(-max(y, 0.0) * 0.14))));
}
"""

# Rock, masonry, slabs: in the vertex colour, with the stone's grain on it (1 - COLOR.a glows). UV2.y > 0 marks a wall of stones: UV.x is
# metres round it, UV.y 0..1 up the course, UV2 = (the course's number, its height); the stones' joints and their own
# shades are drawn from those. Undersides are a warm brown. Joints finer than a pixel fade out.
const ROCK_SHADER := """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = COLOR.rgb;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (UV2.y > 0.0) {
		float cu = floor(UV2.x + 0.5);
		float raw = step(cu, 0.0);       // 1: layered rock, long uneven beds with upright cracks; 0: laid stones
		float len = max(UV2.y * mix(1.9, 2.4, raw), 1.2);
		float x = UV.x / len + hv(vec3(cu, 3.0, 1.0)) * 5.0;
		float i = floor(x);
		float j0 = (hv(vec3(i, cu, 7.0)) - 0.5) * 0.5;
		float j1 = (hv(vec3(i + 1.0, cu, 7.0)) - 0.5) * 0.5;
		float f = x - i;
		float id = f < j0 ? i - 1.0 : (f > 1.0 + j1 ? i + 1.0 : i);
		float dx = min(abs(f - j0), abs(f - 1.0 - j1)) * len;
		float dy = min(UV.y, 1.0 - UV.y) * UV2.y;
		float px = length(fwidth(wp));
		float joint = 1.0 - smoothstep(0.03, 0.09 + px, min(dx, dy));
		float show = 1.0 - smoothstep(0.12, 0.5, px);
		c *= 0.92 + 0.16 * hv(vec3(id, cu, 11.0));
		c *= 1.0 - mix(0.38, 0.24, raw) * joint * show;
		c *= 1.0 - 0.26 * raw * smoothstep(0.5, 0.72, n3(vec3(UV.x * 1.1, wp.y * 0.13, 3.0)));
	}
	vec3 turned = wn;
	float light = stone(wp, wn, 0.21, turned, 0.9);
	if (detail > 0.5) {
		light += stone(wp + 3.7, wn, 0.77, turned, 0.8) * 0.7;
		c *= 0.88 + 0.24 * n3(wp * vec3(0.7, 1.1, 0.7));
	}
	c *= clamp(1.0 + light * 0.95, 0.4, 1.7);
	// ash on what faces up, rust and scorch under what overhangs
	c = mix(c, vec3(0.50, 0.475, 0.46), smoothstep(0.45, 0.95, turned.y + light * 0.6) * 0.38 * COLOR.a);
	c = mix(c, vec3(0.33, 0.2, 0.15), (1.0 - smoothstep(-0.6, -0.15, wn.y)) * 0.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(turned, 0.0)).xyz);
	float glow = 1.0 - COLOR.a;
	ALBEDO = lin(c) * (1.0 - glow);
	EMISSION = lin(vec3(0.98, 0.42, 0.14)) * glow;
	ROUGHNESS = 1.0;
	FOG = mist(length(VERTEX), wp.y);
}
"""

# The ground: broken plates of ash stone, and by the seams (`seam`: the noise whose zero line they are; `gaps`: where
# they close over) a molten middle in a band of orange flame-grass. Everything finer than a pixel fades to its average.
const GROUND_SHADER := AshGround.MOLTEN + """
uniform sampler2D seam : filter_linear_mipmap, repeat_disable;
uniform sampler2D gaps : filter_linear_mipmap, repeat_disable;
uniform float span = 512.0;      // metres the two textures cover
uniform float core = 0.045;
uniform float grass = 0.17;
uniform float half_size = 37.0;  // the walls' outer faces
uniform vec3 floor_col = vec3(0.42, 0.38, 0.36);
uniform vec3 ash = vec3(0.435, 0.385, 0.357);
uniform vec3 dark = vec3(0.29, 0.25, 0.235);
uniform float flame_haze = 0.45;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wp.xz;
	float d = max(abs(p.x), abs(p.y)) - half_size;
	float px = length(fwidth(p));
	float n1 = n3(vec3(p * 0.16, 1.0));
	vec3 c = mix(dark, ash, 0.35 + 0.65 * n1);
	// plates: a cell pattern, each its own shade, dark joints between
	if (detail > 0.5) {
		vec2 q = p * vec2(0.42, 0.5) + (vec2(n3(vec3(p * 0.22, 4.0)), n3(vec3(p * 0.22, 9.0))) - 0.5) * 2.2;
		vec2 i0 = floor(q);
		vec2 f0 = fract(q);
		float d1 = 9.0;
		float d2 = 9.0;
		vec2 best = vec2(0.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = vec2(float(i), float(j));
				vec2 o = vec2(hv(vec3(i0 + g, 1.0)), hv(vec3(i0 + g, 2.0))) * 0.8 + 0.1;
				float dd = length(g + o - f0);
				if (dd < d1) { d2 = d1; d1 = dd; best = i0 + g; } else if (dd < d2) { d2 = dd; }
			}
		}
		float show = (1.0 - smoothstep(0.25, 0.9, px)) * smoothstep(0.2, 1.8, d);
		c *= mix(1.0, 0.78 + 0.44 * hv(vec3(best, 5.0)), show);
		c *= 1.0 - 0.4 * show * (1.0 - smoothstep(0.01, 0.05 + px * 0.7, d2 - d1));
	} else {   // (Low: rows of uneven flags instead, a few hashes)
		vec2 q = p * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * vec2(0.4, 0.55) + n1 * 1.7;
		float row = floor(q.y);
		float x = q.x + hv(vec3(row, 5.0, 2.0)) * 4.0;
		float show = (1.0 - smoothstep(0.25, 0.9, px)) * smoothstep(0.2, 1.8, d);
		c *= mix(1.0, 0.8 + 0.4 * hv(vec3(floor(x), row, 5.0)), show);
		vec2 e = min(fract(vec2(x, q.y)), 1.0 - fract(vec2(x, q.y)));
		c *= 1.0 - 0.35 * show * (1.0 - smoothstep(0.01, 0.05 + px * 0.5, min(e.x, e.y)));
	}
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 g1 = texture(grain, p * 0.17).rgb - 0.5;
	vec3 g2 = texture(grain, p * 0.71 + 0.3).rgb - 0.5;
	float worn = smoothstep(0.3, 3.5, d);
	c *= mix(1.0, clamp(1.0 + g1.b * 0.9 + g2.b * 0.75, 0.4, 1.7), worn);
	wn += vec3(g1.x + g2.x, 0.0, g1.y + g2.y) * 0.8 * worn;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	c = mix(floor_col, c, worn);
	// where it breaks off it is bedded rock (the plates are laid from above: down a cliff they would run into stripes)
	// (by the slope of the triangle itself: the rounded normals lie nearly flat on a ridge)
	vec3 lie = normalize(cross(dFdx(wp), dFdy(wp)));
	lie *= lie.y < 0.0 ? -1.0 : 1.0;
	float steep = (1.0 - smoothstep(0.62, 0.84, lie.y)) * worn;
	if (steep > 0.0) {
		vec3 rn = lie;
		float s1 = stone(wp, lie, 0.34, rn, 1.3);
		float s2 = stone(wp, lie, 1.3, rn, 0.9);
		float bed = wp.y * 1.7 + (n3(vec3(p * 0.4, 11.0)) - 0.5) * 1.6 + s1 * 0.5;
		float in_bed = min(fract(bed), 1.0 - fract(bed));
		vec3 r = mix(vec3(0.27, 0.255, 0.25), vec3(0.40, 0.37, 0.355), hv(vec3(floor(bed), 3.0, 5.0))) * clamp(1.0 + s1 * 1.5 + s2 * 1.1, 0.3, 1.8);
		r *= 1.0 - 0.6 * (1.0 - smoothstep(0.02, 0.10 + px, in_bed));
		c = mix(c, r, steep);
		NORMAL = normalize((VIEW_MATRIX * vec4(mix(wn, rn, steep), 0.0)).xyz);
	}
	// the seams
	vec2 uv = p / span + 0.5;
	float v = abs(textureLod(seam, uv, 0.0).r * 2.0 - 1.0);
	float open = smoothstep(0.36, 0.48, texture(gaps, uv).r) * smoothstep(3.0, 9.0, d) * (1.0 - smoothstep(110.0, 165.0, d));
	float rag = (n3(vec3(p * 0.55, 2.0)) - 0.5) * 0.09;
	if (detail > 0.5) {
		rag += (n3(vec3(p * 2.3, 6.0)) - 0.5) * 0.07 * (1.0 - smoothstep(0.2, 0.8, px));
	}
	float soft = 0.006 + px * 0.03;
	float g = (1.0 - smoothstep(grass - soft, grass + soft, v + rag + (1.0 - open) * 0.3)) * step(0.001, open);
	float m = (1.0 - smoothstep(core - soft, core + soft * 2.0, v + rag * 0.35 + (1.0 - open) * 0.12)) * step(0.001, open);
	float scorch = (1.0 - smoothstep(grass, grass + 0.1, v + rag)) * open;
	c = mix(c, vec3(0.3, 0.19, 0.155), scorch * 0.55);
	// the burning grass, as it is from too far off to see its blades: embers thick on black ground
	float lick = n3(vec3(p * 1.1, 3.0));
	float fine = n3(vec3(p * 5.3, 7.0));
	float glow = (0.20 + 0.50 * smoothstep(0.25, 0.75, lick)) * mix(1.0, 0.35 + 1.1 * fine, 1.0 - smoothstep(0.1, 0.5, px));
	// the molten middle: the lava on the island, in bigger plates
	float heat = 0.0;
	float crust = 0.0;
	float lift = 0.0;
	float light = 0.5;
	if (m > 0.0) {
		molten(p * 0.6, px * 0.6, heat, crust, lift, light);
	}
	float h = max(g, m);
	vec3 cc = vec3(0.028, 0.022, 0.021) * (0.5 + light);
	ALBEDO = mix(mix(lin(c), vec3(0.02, 0.014, 0.012), g * 0.8), cc, m);
	EMISSION = mix(heat_color(glow) * g, heat_color(heat), m);
	h *= mix(0.6, 1.0 - crust * 0.4, m);
	ROUGHNESS = 1.0;
	FOG = mist(length(VERTEX) * mix(1.0, flame_haze, h), wp.y);
}
"""

# A tuft of flame-grass: a few blades, swaying a little. INSTANCE_CUSTOM: its own clock, its shade. UV: across, how far up;
# UV2.x: the blade's own number.
const GRASS_SHADER := FlameGrass.LOOK + """
varying float up;
varying float shade;
varying float own;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = UV.y;
	shade = INSTANCE_CUSTOM.y;
	own = UV2.x;
	float sway = sin(TIME * 1.3 + INSTANCE_CUSTOM.x * 6.28 + own * 2.0) * 0.07 + sin(TIME * 0.7 + o.x * 0.2) * 0.06;
	VERTEX.x += sway * up * up;
}
void fragment() {
	// (as flame_grass.gd's: black at the foot, red where it catches, gold at the point; some of it burnt out)
	float fan = smoothstep(0.25, 0.8, n3(vec3(wp.xz * 0.5 + vec2(TIME * 0.3, 0.0), TIME * 0.15)));
	float px = length(fwidth(wp));
	float edge = smoothstep(0.3, 1.0, abs(UV.x)) * (1.0 - smoothstep(0.01, 0.05, px));
	float heat = smoothstep(0.0, 0.95, up) * (0.62 + 0.22 * fan + 0.18 * fract(own * 7.0 + shade)) + edge * 0.16;
	heat *= mix(1.0, 0.42, step(0.78, fract(own * 3.0 + shade * 5.0)) * (1.0 - smoothstep(0.04, 0.12, px)));
	ALBEDO = mix(vec3(0.018, 0.012, 0.010), vec3(0.06, 0.05, 0.045), up);
	EMISSION = burning(heat);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	FOG = mist(length(VERTEX), wp.y);
}
"""

static var _shaders := {}


static func _mat(key: String, code: String, haze, k: float, modes := "") -> ShaderMaterial:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(COMMON.replace("%MODES%", modes) + code)
		_shaders[key] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[key]
	m.set_shader_parameter("detail", 0.0 if _low() else 1.0)
	m.set_shader_parameter("grain", AshRock.texture("grain"))
	if code.begins_with(FlameGrass.LOOK):
		for i in 4:
			m.set_shader_parameter(["catching", "body", "tip", "gold"][i], FlameGrass.COLORS[0][i])
	haze.mats.append([m, k])
	return m


# ---------------------------------------------------------------- flat-shaded triangles

class Geo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	# One triangle wound to face `out` (Godot's front faces go clockwise), its own flat normal.
	func tri(a: Vector3, b: Vector3, d: Vector3, out: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, ud := Vector2.ZERO, course := Vector2.ZERO) -> void:
		var nr := (b - a).cross(d - a)
		if nr.length_squared() < 1e-10:
			return
		nr = nr.normalized()
		if nr.dot(out) > 0.0:
			v.append(a); v.append(d); v.append(b)
			uv.append(ua); uv.append(ud); uv.append(ub)
		else:
			nr = -nr
			v.append(a); v.append(b); v.append(d)
			uv.append(ua); uv.append(ub); uv.append(ud)
		for k in 3:
			n.append(nr)
			c.append(col)
			uv2.append(course)

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, out: Vector3, col: Color) -> void:
		tri(a, b, d, out, col)
		tri(a, d, e, out, col)

	func node(parent: Node3D, name: String, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = name
		mi.mesh = mesh()
		mi.material_override = mat
		parent.add_child(mi)
		return mi

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		var m := ArrayMesh.new()
		if v.size() > 0:
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


# A colour a little lighter or darker by the dice.
static func _vary(c: Color, rng: RandomNumberGenerator, by := 0.08) -> Color:
	var k := 1.0 + rng.randf_range(-by, by)
	return Color(c.r * k, c.g * k, c.b * k, c.a)


# ---------------------------------------------------------------- the place

# What the pieces need to stand on the land: its height, its seams, how far past the wall a spot is.
class Land:
	var wall := 38.5
	var isle = null   # (a map that isn't square: ash_isle.gd's outline. The land then begins at the river's far bank)
	var y0 := 0.0
	var seam: FastNoiseLite
	var gaps: FastNoiseLite
	var rough: FastNoiseLite
	var knob: FastNoiseLite
	var rows := []    # the ground's rings as built, inside to outside: [points, the angle its first one is at]

	func past(x: float, z: float) -> float:
		return maxf(absf(x), absf(z)) - wall if isle == null else isle.past_far(x, z)

	# How far out the land begins in the direction `d`.
	func start(d: Vector2) -> float:
		return wall / maxf(absf(d.x), absf(d.y)) if isle == null else isle.far(d.angle())

	# How high the river's far bank stands, metres over the island's floor.
	func bank(a: float) -> float:
		var v := rough.get_noise_2d(cos(a) * 60.0 + 900.0, sin(a) * 60.0) * 1.6 + 0.45
		return 0.9 + 3.6 * floorf(clampf(v, 0.0, 1.0) * 4.0) / 4.0

	# 0 in the middle of a seam (1 and more away from it, or where it has closed over)
	func seam_at(x: float, z: float) -> float:
		return absf(seam.get_noise_2d(x, z)) + (1.0 - smoothstep(0.36, 0.48, gaps.get_noise_2d(x, z) * 0.5 + 0.5)) * 0.3

	func h(x: float, z: float) -> float:
		var d := past(x, z)
		var broken := smoothstep(FLAT, BROKEN, d)
		var up := y0
		if isle != null:   # (level with the cliff's top, easing down to the land's own height behind it)
			up += (bank(atan2(z, x)) - 0.1) * (1.0 - smoothstep(6.0, 40.0, d)) * smoothstep(0.3, 1.6, d)
		if broken <= 0.0:
			return up
		var base := RISE * smoothstep(0.0, 1.0, d / LAND * 1.1) + 0.02 * maxf(d - BROKEN, 0.0)
		var r := rough.get_noise_2d(x, z)
		var b := 0.35 + r * 1.9 * (0.55 + 0.45 * smoothstep(10.0, 60.0, d)) + absf(knob.get_noise_2d(x, z)) * 0.9
		b = lerpf(b, floorf(b / 0.7) * 0.7, 0.55)   # (ledges)
		var s := seam_at(x, z)
		b = lerpf(b, -0.35, smoothstep(0.2, 0.06, s))   # (the seams lie in shallow channels)
		return up + (base + b) * broken


	# How high the ground as built is at a spot (its triangles cut across the bumps, more so on Low), so things stand on it.
	func on(x: float, z: float) -> float:
		var r := Vector2(x, z).length()
		var a := atan2(z, x)
		var lo := 0
		var hi := rows.size() - 1
		if hi < 1 or _ring(lo, a).x >= r or _ring(hi, a).x <= r:
			return h(x, z)
		while hi - lo > 1:
			var m := (lo + hi) / 2
			if _ring(m, a).x <= r:
				lo = m
			else:
				hi = m
		var p := _ring(lo, a)
		var q := _ring(hi, a)
		return lerpf(p.y, q.y, (r - p.x) / maxf(q.x - p.x, 0.001))

	# Ring i in the direction `a`: how far out it is, and how high.
	func _ring(i: int, a: float) -> Vector2:
		var pts: Array = rows[i][0]
		var t := fposmod(a - float(rows[i][1]), TAU) / TAU * pts.size()
		var j := int(t) % pts.size()
		var p: Vector3 = (pts[j] as Vector3).lerp(pts[(j + 1) % pts.size()], t - floorf(t))
		return Vector2(Vector2(p.x, p.z).length(), p.y)


static func build(n: Node3D, half: float, rng: RandomNumberGenerator, ground: Color, hole: float, B, edge: RefCounted = null) -> void:
	var low := _low()
	var s := rng.randi()
	var haze = B.Haze.new()
	haze.name = "Haze"
	n.add_child(haze)
	var land := Land.new()
	land.wall = half + WALL
	var Isle = null
	if edge != null:   # (a map that isn't square: an island in a river of lava)
		Isle = load("res://scripts/ash_isle.gd")
		land.isle = Isle.Isle.new(edge)
		land.wall = land.isle.mid + Isle.RIVER - WALL
	land.y0 = 0.0 if hole <= 0.0 else -0.05
	land.seam = B._noise(s + 1, SEAM_FREQ, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	land.gaps = B._noise(s + 2, 0.028, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	land.rough = B._noise(s + 3, 0.05, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	land.knob = B._noise(s + 4, 0.16, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 1)
	var rock := _mat("rock", ROCK_SHADER, haze, HAZE_K, ", cull_disabled")
	if land.isle == null:
		_ground(n, half, s, land, ground, hole, low, B, haze)
	else:
		_ground_past_river(n, land, low, haze)
		Isle.build(n, land.isle, s, land, ground, low, haze, B)
	# the big things first, each with its own share of the horizon, then what fills between them
	var taken := []   # [Vector2, radius] nothing else stands in
	var a0 := rng.randf() * TAU
	var towers := Geo.new()
	var tower_at := []
	var order := [0, 2, 1, 3]   # (near and far by turns round the map)
	for k in 4:
		var i: int = order[k]
		var own := _dice(s + 1000 + i)   # (each piece's shape has its own dice: Low, with fewer stones, stands in the same places)
		var at := _spot(a0 + TAU * k / 4.0 + rng.randf_range(-0.22, 0.22), TOWER_AT[i], land)
		taken.append([Vector2(at.x, at.z), float(TOWER_W[i]) * 1.6])
		tower_at.append(at)
		var top := _tower(towers, at, TOWER_H[i], TOWER_W[i], own, s + 100 + i, i == FIRE_TOWER, low, B)
		if i == FIRE_TOWER:
			n.set_meta("fire_tower_at", at)
			_tower_fire(n, top, TOWER_W[i])
	n.set_meta("tower_at", tower_at)
	towers.node(n, "Towers", rock)
	var crags := Geo.new()
	for k in HILLS_AT.size():
		var at := _spot(a0 + TAU * (0.125 + 0.5 * k) + rng.randf_range(-0.15, 0.15), HILLS_AT[k], land)
		taken.append([Vector2(at.x, at.z), 24.0])
		_hill(crags, at, 1.0 + 0.12 * k, _dice(s + 1100 + k), s + 200 + k * 10, low, B)
	for k in STUMPS:
		var at := Vector3.ZERO
		var h := 0.0
		for tries in 30:
			var past := rng.randf_range(STUMPS_NEAR, STUMPS_FAR)
			h = rng.randf_range(9.0, 15.0) + past * 0.07
			at = _spot(TAU * (k + rng.randf_range(0.1, 0.9)) / STUMPS + a0, past, land)
			if _free(taken, at, h * 0.45):
				break
		taken.append([Vector2(at.x, at.z), h * 0.45])
		_stump(crags, at - Vector3(0, 0.8, 0), h, h * rng.randf_range(0.34, 0.46), _dice(s + 1200 + k), s + 300 + k, low, B)
	crags.node(n, "Stumps", rock)
	_slabs(n, _dice(s + 1300), land, taken, low, rock)
	_trees(n, _dice(s + 1400), land, taken, low, haze)
	_flame_grass(n, _dice(s + 1500), land, taken, low, haze)
	_mountains(n, half, s, land, low, B, haze)


static func _dice(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


# The spot `past` metres past the walls in the direction `a`.
static func _spot(a: float, past: float, land: Land) -> Vector3:
	var d := Vector2(cos(a), sin(a))
	var p := d * (land.start(d) * 0.5 + land.wall * 0.62 + past)
	# (between the square's outline and a circle: the corners aren't pushed far out; never nearer than `past` on a side)
	while land.past(p.x, p.y) < past * 0.8:
		p += d * 2.0
	return Vector3(p.x, land.h(p.x, p.y), p.y)


static func _free(taken: Array, at: Vector3, r: float) -> bool:
	for t: Array in taken:
		if (t[0] as Vector2).distance_to(Vector2(at.x, at.z)) < float(t[1]) + r:
			return false
	return true


# The land from the floor's edge out: a strip in the floor's own ground, then rings of flat-shaded ash.
static func _ground(n: Node3D, half: float, s: int, land: Land, ground: Color, hole: float, low: bool, B, haze) -> void:
	var around := 72 if low else 88
	var radial := 18 if low else 25
	var sq := half + 1.0 if hole <= 0.0 else hole
	var inner := land.wall + JOIN
	var strip := Geo.new()
	var geo := Geo.new()
	var prev := []
	var dirs := []
	for j in around:
		var a := TAU * j / around
		var d := Vector2(cos(a), sin(a))
		dirs.append(d)
		var q := d / maxf(absf(d.x), absf(d.y))
		prev.append(Vector3(q.x * inner, land.y0, q.y * inner))
	for j in around:
		var q0: Vector3 = prev[j] / inner
		var q1: Vector3 = prev[(j + 1) % around] / inner
		q0.y = 0.0
		q1.y = 0.0
		var y := Vector3(0, land.y0, 0)
		strip.quad(q0 * sq + y, q1 * sq + y, q1 * inner + y, q0 * inner + y, Vector3.UP, Color.WHITE)
	land.rows.append([prev, 0.0])
	for i in range(1, radial + 1):
		var t := float(i) / radial
		var row := []
		var turned := 0.0
		for j in around:
			# rings close together near the walls; square there, round far out
			var d: Vector2 = dirs[j]
			var sqr := inner / maxf(absf(d.x), absf(d.y))
			var far := lerpf(sqr, inner * 1.2, smoothstep(0.2, 1.0, t)) + (LAND + 10.0) * pow(t, 1.75)
			var turn := (0.5 if i % 2 == 1 else 0.0) * TAU / around if i > 1 else 0.0
			var p := d.rotated(turn) * far
			if turn != 0.0 and t < 0.2:   # (a turned corner would cut inside the square's own)
				p = d * far
			else:
				turned = turn
			row.append(Vector3(p.x, land.h(p.x, p.y), p.y))
		for j in around:
			var j1 := (j + 1) % around
			if (i + j) % 2 == 0:
				geo.tri(prev[j], prev[j1], row[j1], Vector3.UP, Color.WHITE)
				geo.tri(prev[j], row[j1], row[j], Vector3.UP, Color.WHITE)
			else:
				geo.tri(prev[j], prev[j1], row[j], Vector3.UP, Color.WHITE)
				geo.tri(prev[j1], row[j1], row[j], Vector3.UP, Color.WHITE)
		prev = row
		land.rows.append([row, turned])
	strip.node(n, "GroundJoin", floor_mat(ground))
	var m := _ground_mat("ground", GROUND_SHADER, land, haze)
	m.set_shader_parameter("half_size", land.wall)
	m.set_shader_parameter("floor_col", Vector3(ground.r, ground.g, ground.b) * FLOOR_GRAIN)
	geo.node(n, "Ground", m)


# The floor's own ground, its pattern carried on.
static func floor_mat(ground: Color) -> StandardMaterial3D:
	var tm := StandardMaterial3D.new()
	tm.albedo_color = ground
	Surfaces.apply(tm, "ground")
	tm.uv1_world_triplanar = true
	return tm


# The same land behind a river's far bank (a map that isn't square): it begins under the cliff's stones, in its own ash.
static func _ground_past_river(n: Node3D, land: Land, low: bool, haze) -> void:
	var around := 120 if low else 220
	var radial := 20 if low else 34
	var geo := Geo.new()
	var prev := []
	for j in around:
		var e: Vector2 = land.isle.far_at(TAU * j / around, 0.8)
		prev.append(Vector3(e.x, -0.6, e.y))
	land.rows.append([prev, 0.0])
	for i in range(1, radial + 1):
		var t := float(i) / radial
		var turn := (0.5 if i % 2 == 1 else 0.0) * TAU / around if t >= 0.2 else 0.0
		var row := []
		for j in around:
			var a := TAU * j / around + turn
			var from: float = land.isle.far(a) + 0.8
			var far := lerpf(from, (land.wall + JOIN) * 1.2, smoothstep(0.2, 1.0, t)) + (LAND + 10.0) * pow(t, 1.75)
			var p := Vector2.from_angle(a) * far
			row.append(Vector3(p.x, land.h(p.x, p.y), p.y))
		for j in around:
			var j1 := (j + 1) % around
			if (i + j) % 2 == 0:
				geo.tri(prev[j], prev[j1], row[j1], Vector3.UP, Color.WHITE)
				geo.tri(prev[j], row[j1], row[j], Vector3.UP, Color.WHITE)
			else:
				geo.tri(prev[j], prev[j1], row[j], Vector3.UP, Color.WHITE)
				geo.tri(prev[j1], row[j1], row[j], Vector3.UP, Color.WHITE)
		prev = row
		land.rows.append([row, turn])
	var Isle = load("res://scripts/ash_isle.gd")
	# (Windows checks this file out with \r\n line ends: with the \r left in, the floor_col line was never found and stayed)
	var code: String = Isle.OUTLINE + GROUND_SHADER.replace("\r", "").replace("float d = max(abs(p.x), abs(p.y)) - half_size;", "vec2 bank = lines(p).ba;\n	float d = (length(p) - bank.r) * bank.g;") \
			.replace("	c = mix(floor_col, c, worn);\n", "").replace("float worn = smoothstep(0.3, 3.5, d);", "float worn = 1.0;")   # (no floor to run into)
	var m := _ground_mat("ground_isle", code, land, haze)
	m.set_shader_parameter("outline", land.isle.texture())
	m.set_shader_parameter("outline_mid", land.isle.mid)
	geo.node(n, "Ground", m)


static func _ground_mat(key: String, code: String, land: Land, haze) -> ShaderMaterial:
	var m := _mat(key, code, haze, HAZE_K)
	var span := (land.wall * 1.2 + LAND + 20.0) * 2.0
	m.set_shader_parameter("seam", _noise_tex(land.seam, span))
	m.set_shader_parameter("gaps", _noise_tex(land.gaps, span))
	m.set_shader_parameter("span", span)
	m.set_shader_parameter("core", SEAM_CORE)
	m.set_shader_parameter("grass", SEAM_GRASS)
	m.set_shader_parameter("flame_haze", HAZE_FLAME)
	m.set_shader_parameter("ash", Vector3(ASH.r, ASH.g, ASH.b))
	m.set_shader_parameter("dark", Vector3(ASH_DARK.r, ASH_DARK.g, ASH_DARK.b))
	return m


# A noise as a picture `span` metres across, centred on the map (0.5 is the noise's zero).
static func _noise_tex(src: FastNoiseLite, span: float) -> ImageTexture:
	var f: FastNoiseLite = src.duplicate()
	f.frequency = src.frequency * span / SEAM_TEX
	f.offset = Vector3(-SEAM_TEX * 0.5, -SEAM_TEX * 0.5, 0)
	var img := f.get_image(SEAM_TEX, SEAM_TEX, false, false, false)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- slabs

# A chunky slab: an uneven polygon of stone, its top edge chamfered lighter, its sides darker, tilted by `bs`.
static func _slab(g: Geo, c: Vector3, bs: Basis, rx: float, rz: float, th: float, rng: RandomNumberGenerator, col: Color, fine: bool) -> void:
	var sides := rng.randi_range(5, 7)
	var turn := rng.randf() * TAU
	var top := []
	var rim := []
	var foot := []
	for i in sides:
		var a := turn + TAU * (i + rng.randf_range(-0.28, 0.28)) / sides
		var r := rng.randf_range(0.8, 1.08)
		var p := Vector3(cos(a) * rx * r, 0, sin(a) * rz * r)
		var ch := minf(0.12, th * 0.25) if fine else 0.0
		top.append(c + bs * (p * (1.0 - ch / maxf(minf(rx, rz), 0.2)) + Vector3(0, th * 0.5, 0)))
		rim.append(c + bs * (p + Vector3(0, th * 0.5 - ch, 0)))
		foot.append(c + bs * (p * rng.randf_range(0.82, 0.98) + Vector3(0, -th * 0.5, 0)))
	var up := bs.y
	var tc := _vary(col, rng, 0.1)
	for i in range(1, sides - 1):
		g.tri(top[0], top[i], top[i + 1], up, tc)
	for i in sides:
		var i1 := (i + 1) % sides
		var out: Vector3 = (rim[i] + rim[i1]) * 0.5 - c
		var sc := _vary(Color(col.r * 0.7, col.g * 0.66, col.b * 0.65), rng, 0.12)
		if fine:
			g.quad(top[i], top[i1], rim[i1], rim[i], out + up * th, tc.lightened(0.1))
		g.quad(rim[i], rim[i1], foot[i1], foot[i], out - up * out.dot(up), sc)


# Slabs lying about, laid in low broad ledges, and tumbled in heaps: most of them near the walls, thinning out; a leaning
# shard here and there.
static func _slabs(n: Node3D, rng: RandomNumberGenerator, land: Land, taken: Array, low: bool, rock: Material) -> void:
	var g := Geo.new()
	var left := SLABS_LOW if low else SLABS
	var guard := 0
	while left > 0 and guard < 4000:
		guard += 1
		var a := rng.randf() * TAU
		var past := 4.2 + (SLABS_TO - 4.2) * pow(rng.randf(), 3.2)
		var d := Vector2(cos(a), sin(a))
		var p := d * (land.start(d) + past)
		if land.seam_at(p.x, p.y) < SEAM_GRASS * 0.8 or land.past(p.x, p.y) < 3.4:
			continue
		var at := Vector3(p.x, land.on(p.x, p.y), p.y)
		if not _free(taken, at, -2.0):
			continue
		var fine := past < 14.0 and not low
		var grow := 1.0 + past * 0.014
		var col := STONE.lerp(STONE_WARM, rng.randf() * 0.7)
		var kind := rng.randf()
		if kind < 0.07:   # a shard standing up, leaning
			var size := rng.randf_range(0.9, 1.7) * grow
			var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.6, 1.05))
			_slab(g, at + Vector3(0, size * 0.45, 0), bs, size * 0.4, size * 1.25, size * 0.3, rng, col.darkened(0.2), fine)
			left -= 1
		elif kind < 0.62:   # a heap: chunky blocks tumbled on one another, each tipped its own way, highest in the middle
			var many := rng.randi_range(5, 11)
			var wide := rng.randf_range(1.6, 3.4) * grow
			for k in many:
				var t := sqrt((k + 0.2) / many)
				var b := k * 2.4 + rng.randf() * 0.7
				var o := Vector3(cos(b), 0, sin(b)) * wide * t
				var size := rng.randf_range(0.7, 1.35) * grow * (1.15 - 0.3 * t)
				var c := at + o
				if land.past(c.x, c.z) < size * 1.2 + 0.4:   # (nothing pokes in through the walls)
					continue
				c.y = land.on(c.x, c.z) + (1.0 - t) * wide * 0.24 + size * 0.08
				var tip := Basis(Vector3(-sin(b), 0, cos(b)), -rng.randf_range(-0.1, 0.55)) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
				_slab(g, c, tip * Basis(Vector3.UP, rng.randf() * TAU), size, size * rng.randf_range(0.6, 0.9), size * rng.randf_range(0.6, 1.0), rng, _vary(col, rng), fine)
			left -= many
		else:   # a ledge: two or three broad slabs, each set well back on the one below
			var size := rng.randf_range(1.5, 2.9) * grow
			if past < size * 1.2 + 0.4:
				continue
			var many := rng.randi_range(1, 3)
			var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(0.1, 1)).normalized(), rng.randf_range(0.03, 0.16))
			var back := Vector3(d.x, 0, d.y).rotated(Vector3.UP, rng.randf_range(-0.7, 0.7))
			var y := 0.0
			var off := Vector3.ZERO
			for k in many:
				var th := size * rng.randf_range(0.26, 0.4)
				_slab(g, at + off + Vector3(0, y + th * 0.25, 0), lean * Basis(Vector3.UP, rng.randf() * TAU), size, size * rng.randf_range(0.55, 0.9), th, rng, _vary(col, rng), fine)
				y += th * 0.75
				off += back * size * rng.randf_range(0.45, 0.8)
				size *= rng.randf_range(0.7, 0.95)
			left -= many
	g.node(n, "Slabs", rock)


# ---------------------------------------------------------------- layered rock

# A stack of rock layers: `radius` (Callable: height share 0..1, angle -> metres) at `sides` angles, each layer jutting
# out or set back a little from the one below, its corners uneven. UVs carry the stones (ROCK_SHADER).
static func _layers(g: Geo, at: Vector3, h: float, count: int, sides: int, radius: Callable, lean: Vector3, col: Color, rng: RandomNumberGenerator, jut := 0.1, broken := 0.0) -> void:
	var prev := []
	var y := 0.0
	var turn := rng.randf() * TAU
	var ths := []
	var sum := 0.0
	for l in count:
		ths.append(rng.randf_range(0.7, 1.3))
		sum += ths[l]
	for l in count:
		var th: float = ths[l] * h / sum
		var t0 := minf(y / h, 1.0)
		var t1 := minf((y + th) / h, 1.0)
		var bottom := []
		var top := []
		var step := rng.randf_range(-jut, jut)
		turn += rng.randf_range(-0.5, 0.5) * TAU / sides * 0.35
		for i in sides:
			var a := turn + TAU * i / sides
			var k := 1.0 + step + rng.randf_range(-jut, jut) * 0.7
			var d := Vector3(cos(a), 0, sin(a))
			var r0: float = radius.call(t0, a)
			var r1: float = radius.call(t1, a)
			bottom.append(at + lean * t0 * t0 + d * r0 * k + Vector3(0, y, 0))
			top.append(at + lean * t1 * t1 + d * lerpf(r0, r1, 0.8) * k * rng.randf_range(0.96, 1.0) + Vector3(0, y + th + (0.0 if l < count - 1 else rng.randf_range(-0.6, 1.0) * broken), 0))
		var lc := _vary(col, rng, 0.07)
		var course := Vector2(-float(rng.randi_range(1, 4000)), th)   # (below 0: raw rock, not laid stones)
		var round := 0.0
		for i in sides:
			var i1 := (i + 1) % sides
			var w: float = (bottom[i] as Vector3).distance_to(bottom[i1])
			var out: Vector3 = (bottom[i] + bottom[i1]) * 0.5 - at
			out.y = 0.0
			var fc := _vary(lc, rng, 0.06)
			var u0 := Vector2(round, 0)
			var u1 := Vector2(round + w, 0)
			var u2 := Vector2(round + w, 1)
			var u3 := Vector2(round, 1)
			g.tri(bottom[i], bottom[i1], top[i1], out, fc, u0, u1, u2, course)
			g.tri(bottom[i], top[i1], top[i], out, fc, u0, u2, u3, course)
			round += w
			if l > 0:   # the ledge between this layer and the one below (facing up or down)
				var shelf: float = ((prev[i] as Vector3) - at).length() - ((bottom[i] as Vector3) - at).length()
				g.quad(prev[i], prev[i1], bottom[i1], bottom[i], Vector3(0, 1.0 if shelf > 0.0 else -1.0, 0), fc.lightened(0.05))
		prev = top
		y += th
	var mid := Vector3.ZERO
	for p: Vector3 in prev:
		mid += p / sides
	mid.y = at.y + h - broken * 0.3
	for i in sides:
		g.tri(prev[i], prev[(i + 1) % sides], mid, Vector3.UP, col)


# A limb of dead wood or a horn of rock: a tapering tube bending toward `bend`, `sides` round, ending blunt or in a splinter.
static func _limb(g: Geo, from: Vector3, dir: Vector3, length: float, r0: float, r1: float, bend: Vector3, segs: int, sides: int, col: Color, rng: RandomNumberGenerator) -> Array:
	var path := [from]
	var d := dir.normalized()
	for i in segs:
		path.append(path[i] + d * (length / segs))
		d = (d + bend / segs + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.16).normalized()
	var prev := []
	for i in segs + 1:
		var t := float(i) / segs
		var ax: Vector3 = (path[mini(i + 1, segs)] - path[maxi(i - 1, 0)]).normalized()
		var side := ax.cross(Vector3(0.31, 0.12, 0.94)).normalized()
		var side2 := ax.cross(side)
		var r := lerpf(r0, r1, pow(t, 0.8))
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(path[i] + (side * cos(a) + side2 * sin(a)) * r)
		if i > 0:
			var mid: Vector3 = (path[i] + path[i - 1]) * 0.5
			for k in sides:
				var k1 := (k + 1) % sides
				g.quad(prev[k], prev[k1], ring[k1], ring[k], (prev[k] + ring[k1]) * 0.5 - mid, _vary(col, rng, 0.08))
		prev = ring
	var tip: Vector3 = path[segs] + (path[segs] - path[segs - 1]).normalized() * r1 * 2.5
	for k in sides:
		g.tri(prev[k], prev[(k + 1) % sides], tip, (prev[k] + prev[(k + 1) % sides]) * 0.5 - path[segs - 1], col)
	return path


# A craggy stump, as in the picture: a wide skirt of layered rock, a narrower broken shoulder standing off to one side on
# it, a leaning neck above that (on some with a broken block of stone on it), shards of rock leaning on its foot and claws
# of dead branches on the shoulder.
static func _stump(g: Geo, at: Vector3, h: float, r: float, rng: RandomNumberGenerator, s: int, low: bool, B) -> void:
	var wob: FastNoiseLite = B._noise(s, 0.8, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var side := Vector3(1, 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
	var lean := side * h * rng.randf_range(0.04, 0.1)
	var col := _vary(CRAG, rng, 0.06)
	_spire(g, at, h * rng.randf_range(0.42, 0.55), r, 0.46, 1.5, side * h * 0.03, 3 if low else 5, 8 if low else 9, col, rng, wob)
	var mid := at + side * r * 0.14
	_spire(g, mid, h * rng.randf_range(0.68, 0.8), r * 0.56, 0.5, 1.2, lean * 0.6, 5 if low else 8, 7 if low else 8, col, rng, wob)
	var neck := r * rng.randf_range(0.2, 0.26)
	_spire(g, mid + Vector3(0, h * 0.5, 0) + lean * 0.3, h * 0.5, neck * 1.25, 0.62, 1.0, lean, 3 if low else 4, 6, col, rng, wob)
	if rng.randf() < 0.45:   # (the block on top)
		_block(g, mid + lean * 1.3 + Vector3(0, h * 1.02, 0), Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)), Vector3(neck * 1.05, h * rng.randf_range(0.05, 0.08), neck * 0.9), col, rng)
	for k in 3 if low else 5:   # shards leaning on the foot
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var ln := h * rng.randf_range(0.16, 0.36)
		_limb(g, at + d * r * rng.randf_range(0.7, 1.05), Vector3.UP - d * rng.randf_range(-0.25, 0.45), ln, ln * 0.2, ln * 0.04, Vector3.ZERO, 1, 4, col, rng)
	_claw(g, mid - side * r * 0.3 + Vector3(0, h * 0.36, 0), -side, h * 0.17, 2 if low else 4, rng)
	_claw(g, mid + side * r * 0.22 + lean * 0.4 + Vector3(0, h * 0.62, 0), side, h * 0.12, 2 if low else 3, rng)


# One part of a crag: layers of rock drawn in from `r` to `neck` of it, with deep upright ribs, its top broken off uneven.
static func _spire(g: Geo, at: Vector3, h: float, r: float, neck: float, sweep: float, lean: Vector3, count: int, sides: int, col: Color, rng: RandomNumberGenerator, wob: FastNoiseLite) -> void:
	var ph := rng.randf() * TAU
	var ribs := rng.randf_range(2.5, 4.0)
	var radius := func(t: float, a: float) -> float:
		var prof := neck + (1.0 - neck) * pow(1.0 - t, sweep)
		var rib := absf(sin(a * ribs + ph + t * 0.7)) - 0.6
		return r * prof * (1.0 + 0.34 * (1.0 - 0.5 * t) * rib + 0.4 * wob.get_noise_2d(cos(a) * 1.5 + t * 2.2, sin(a) * 1.5 + ph))
	_layers(g, at, h, count, sides, radius, lean, col, rng, 0.08, h * 0.12)


# A claw of broken branches and rock thorns growing from one spot, turned up.
static func _claw(g: Geo, at: Vector3, out: Vector3, size: float, count: int, rng: RandomNumberGenerator) -> void:
	for k in count:
		var d := (out.rotated(Vector3.UP, rng.randf_range(-1.0, 1.0)) * rng.randf_range(0.5, 1.1) + Vector3.UP * rng.randf_range(0.2, 0.7)).normalized()
		var ln := size * rng.randf_range(0.7, 1.4)
		_limb(g, at, d, ln, ln * 0.13, ln * 0.02, Vector3.UP * 1.1, 2, 3, CRAG.lerp(BARK, 0.6), rng)


# A great craggy hill: a tall trunk-like spire and a broader broken one side by side on sweeping skirts of layered rock,
# dead trunks and thorns standing on their shoulders.
static func _hill(g: Geo, at: Vector3, k: float, rng: RandomNumberGenerator, s: int, low: bool, B) -> void:
	var across := Vector3(-at.z, 0, at.x).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
	# [where along it, height, foot radius, neck share, how sharply it sweeps in, layers]
	var parts := [[0.0, 34.0, 17.0, 0.17, 2.5, 17], [3.0, 17.0, 21.0, 0.34, 1.7, 8], [14.0, 23.0, 13.0, 0.36, 1.8, 11], [-15.0, 15.0, 14.0, 0.26, 1.9, 7], [27.0, 9.0, 12.0, 0.3, 1.5, 4]]
	for i in parts.size():
		var pt: Array = parts[i]
		var h: float = pt[1] * k
		var r: float = pt[2] * k
		var wob: FastNoiseLite = B._noise(s + i, 0.7, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
		var base := at + across * float(pt[0]) * k + Vector3(rng.randf_range(-3, 3), -1.5, rng.randf_range(-3, 3))
		var lean := across * rng.randf_range(-0.12, 0.12) * h
		var layers: int = pt[5]
		_spire(g, base, h, r, pt[3], pt[4], lean, layers * 2 / 3 if low else layers, 7 if low else 11, _vary(CRAG, rng, 0.05), rng, wob)
		if i == 1:   # (the broad skirt under the rest)
			continue
		var tr: float = r * float(pt[3])
		# what stands on its broken top: a dead trunk, and horns of rock round it
		_dead_tree(g, base + lean + Vector3(0, h * 0.94, 0), h * rng.randf_range(0.2, 0.3), h * 0.022, rng, true)
		_claw(g, base + lean * 0.85 + across * tr * 0.7 + Vector3(0, h * 0.86, 0), across, h * 0.14, 2, rng)
		_claw(g, base + lean * 0.4 - across * tr * 1.5 + Vector3(0, h * 0.55, 0), -across, h * 0.15, 2 if low else 3, rng)
		_claw(g, base + lean * 0.2 + across * r * 0.5 + Vector3(0, h * 0.24, 0), across, h * 0.12, 1 if low else 3, rng)


# ---------------------------------------------------------------- towers

# A ruined tower: a square shaft of stacked blocks on a spill of rubble, drawn in a little as it goes up, then stepping
# out to a wide crown whose top is broken: slabs of wall left standing, blunt stubs at the corners. Returns where a
# fire would burn in it.
static func _tower(g: Geo, at: Vector3, h: float, w: float, rng: RandomNumberGenerator, s: int, fire: bool, low: bool, B) -> Vector3:
	var face := atan2(-at.z, -at.x) + rng.randf_range(-0.35, 0.35)
	var bs := Basis(Vector3.UP, -face)   # (its +x side looks at the map)
	var foot := at - Vector3(0, 1.2, 0)
	var course := 2.6 if low else 1.95
	var shaft := h * 0.68
	var y := 0.0
	var hw := w * 0.5
	var width := func(yy: float) -> float:   # half width at a height
		var t := yy / shaft
		return hw * (1.16 - 0.3 * smoothstep(0.0, 0.75, t) + 0.14 * smoothstep(0.86, 1.0, t))
	while y < shaft:
		var ch := minf(course * rng.randf_range(0.8, 1.2), shaft - y + 0.01)
		_course(g, foot, bs, y, ch, width.call(y), 2 if low else 3, rng, TOWER)
		y += ch
		if shaft - y < 0.4:
			break
	# (a solid core behind the stones, so no light shows between them)
	for f in 4:
		var fb := bs * Basis(Vector3.UP, PI * 0.5 * f)
		var c := hw * 0.72
		g.quad(foot + fb * Vector3(c * 1.3, 0, -c * 1.3), foot + fb * Vector3(c * 1.3, 0, c * 1.3), foot + fb * Vector3(c, h * 0.74, c), foot + fb * Vector3(c, h * 0.74, -c), fb.x, TOWER.darkened(0.14))
	# the crown: three steps out, a cornice
	var cw := hw * 1.06
	for k in 3:
		cw += hw * 0.09
		var ch: float = h * [0.028, 0.032, 0.05][k]
		_course(g, foot, bs, y, ch, cw, 3 if k < 2 and not low else 2, rng, _vary(TOWER, rng, 0.05))
		y += ch
	var deck := y
	g.quad(foot + bs * Vector3(-cw, y - 0.05, -cw), foot + bs * Vector3(cw, y - 0.05, -cw), foot + bs * Vector3(cw, y - 0.05, cw), foot + bs * Vector3(-cw, y - 0.05, cw), Vector3.UP, TOWER.darkened(0.2))
	# what's left of the top: a few tall broken slabs of wall standing close together at the back (the fire burns against
	# them), low broken wall at the sides, next to nothing in front
	var left := h * 0.29
	for k in 4:
		var z := (k - 1.5) * cw * 0.4
		var hh: float = left * [0.62, 1.0, 0.88, 0.5][k] * rng.randf_range(0.85, 1.12)
		_block(g, foot + bs * Vector3(-cw * rng.randf_range(0.4, 0.62), deck + hh * 0.5 - 0.1, z), bs * Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06)) * Basis(Vector3.BACK, rng.randf_range(-0.04, 0.08)),
				Vector3(cw * 0.2, hh * 0.5, cw * rng.randf_range(0.19, 0.24)), _vary(TOWER, rng, 0.06), rng)
	for k in 6:
		var z := (1.0 if k % 2 == 0 else -1.0) * cw * 0.82
		var hh := left * rng.randf_range(0.16, 0.5) * (1.0 - 0.2 * (k / 2))
		_block(g, foot + bs * Vector3(cw * (-0.62 + 0.52 * (k / 2)), deck + hh * 0.5 - 0.1, z), bs * Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), Vector3(cw * rng.randf_range(0.2, 0.27), hh * 0.5, cw * 0.15), _vary(TOWER, rng, 0.06), rng)
	if fire:   # (glowing rubble heaped under the fire, so it stands clear of the cornice)
		for k in 7:
			var b := k * 2.4
			var q := foot + bs * Vector3(cw * 0.18 + cos(b) * cw * 0.12 * sqrt(k), deck + h * (0.02 - 0.003 * k), sin(b) * cw * 0.16 * sqrt(k))
			var coal := TOWER.darkened(0.2)
			coal.a = 0.35
			_block(g, q, Basis(Vector3.UP, b) * Basis(Vector3.RIGHT, 0.3), Vector3(cw * 0.2, h * 0.022, cw * 0.17), coal, rng)
	for k in 4:   # blunt stubs at the corners, one or two of them gone
		if rng.randf() < 0.25:
			continue
		var a := PI * 0.25 + PI * 0.5 * k
		var c := foot + bs * Vector3(cos(a) * cw * 1.2, deck - 0.2, sin(a) * cw * 1.2)
		_limb(g, c, Vector3.UP + bs * Vector3(cos(a), 0, sin(a)) * 0.12, left * rng.randf_range(0.32, 0.6), hw * 0.2, hw * 0.09, Vector3.ZERO, 2, 4, TOWER.darkened(0.08), rng)
	# rubble round the foot: a low skirt of layered rock and a smaller broken spur beside it
	var wob: FastNoiseLite = B._noise(s, 0.9, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var sk := h * 0.24
	_layers(g, foot, sk, 3 if low else 5, 9 if low else 13, func(t: float, a: float) -> float:
		return hw * (1.45 + 0.85 * pow(1.0 - t, 1.6)) * (1.0 + 0.3 * wob.get_noise_2d(cos(a) * 1.7, sin(a) * 1.7 + t)), Vector3.ZERO, TOWER.lerp(CRAG, 0.5), rng, 0.1)
	var side := bs * Vector3(rng.randf_range(-0.2, 0.5), 0, 1.0 if rng.randf() < 0.5 else -1.0) * w * 1.05
	_stump(g, foot + side, h * rng.randf_range(0.36, 0.5), w * 0.55, rng, s + 7, true, B)
	return foot + bs * Vector3(cw * 0.18, deck + h * 0.035, 0)


# One course of a square tower: `blocks` stones to a side, each its own length, set in or out a little; the corners
# overlap by turns.
static func _course(g: Geo, foot: Vector3, bs: Basis, y: float, ch: float, hw: float, blocks: int, rng: RandomNumberGenerator, col: Color) -> void:
	for f in 4:
		var fb := bs * Basis(Vector3.UP, PI * 0.5 * f)
		var cuts := [-1.0]
		for k in blocks - 1:
			cuts.append(-1.0 + 2.0 * (k + 1.0 + rng.randf_range(-0.3, 0.3)) / blocks)
		cuts.append(1.0)
		for k in blocks:
			var out := hw * rng.randf_range(-0.035, 0.05) + (hw * 0.06 if rng.randf() < 0.14 else (-hw * 0.07 if rng.randf() < 0.1 else 0.0))
			var z0: float = cuts[k] * hw
			var z1: float = cuts[k + 1] * hw
			var depth := hw * 0.35
			var c := foot + fb * Vector3(hw + out - depth * 0.5, y + ch * 0.5, (z0 + z1) * 0.5)
			_block(g, c, fb, Vector3(depth * 0.5, ch * 0.5, (z1 - z0) * 0.5 - 0.02), _vary(col, rng, 0.06), rng, true, k == 0, k == blocks - 1, out > hw * 0.01 or blocks == 2)


# A roughly squared stone. `wall`: only its front, top, bottom edge and ends (it stands in a wall).
static func _block(g: Geo, c: Vector3, bs: Basis, hs: Vector3, col: Color, rng: RandomNumberGenerator, wall := false, end0 := true, end1 := true, under := true) -> void:
	var p := []
	for i in 8:
		var j := Vector3(rng.randf_range(0.9, 1.0), rng.randf_range(0.9, 1.0), rng.randf_range(0.93, 1.0))
		p.append(c + bs * (Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1) * hs * j))
	g.quad(p[1], p[3], p[7], p[5], bs.x, col)
	g.quad(p[2], p[3], p[7], p[6], bs.y, col.lightened(0.06))
	if end1:
		g.quad(p[4], p[5], p[7], p[6], bs.z, col)
	if end0:
		g.quad(p[0], p[1], p[3], p[2], -bs.z, col)
	if not wall:
		g.quad(p[0], p[2], p[6], p[4], -bs.x, col)
	elif under:
		g.quad(p[0], p[1], p[5], p[4], -bs.y, col.darkened(0.2))


# The fire in the burning tower's top: a heap of big flames (FlameFX, the game's one fire).
static func _tower_fire(n: Node3D, at: Vector3, w: float) -> void:
	var st := FlameFX.begin()
	FlameFX.bed(st, at + Vector3(0, -0.2, 0), w * 0.42, w * 0.42, w * 1.15, 0.3, {"n": 9, "embers": 0.8, "wild": 1.0})
	var mi: MeshInstance3D = FlameFX.commit(st, "hell", "TowerFire")
	if mi != null:
		n.add_child(mi)


# ---------------------------------------------------------------- burnt trees

# A thin burnt tree: a bare bent trunk, broken off at the top, with a few broken branches turned up like thorns.
static func _dead_tree(g: Geo, at: Vector3, h: float, r: float, rng: RandomNumberGenerator, low: bool) -> void:
	var segs := 3 if low else 4
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * 0.22
	var path := _limb(g, at, Vector3.UP + lean, h, r, r * 0.22, -lean * 1.4 + Vector3.UP * 0.2, segs, 4, BARK, rng)
	var arms := rng.randi_range(2, 3) if low else rng.randi_range(3, 4)
	for k in arms:
		var t := rng.randf_range(0.38, 0.93)
		var i := mini(int(t * segs), segs - 1)
		var from: Vector3 = (path[i] as Vector3).lerp(path[i + 1], t * segs - i)
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), rng.randf_range(0.3, 0.9), sin(a))
		var ln := h * rng.randf_range(0.12, 0.27) * (1.25 - t * 0.6)
		var arm := _limb(g, from, d, ln, r * lerpf(0.6, 0.32, t), r * 0.07, Vector3.UP * rng.randf_range(0.5, 1.4), 2, 3, BARK, rng)
		if not low and rng.randf() < 0.35:
			_limb(g, arm[1], d.rotated(Vector3.UP, rng.randf_range(-1.2, 1.2)) + Vector3.UP * 0.4, ln * 0.5, r * 0.2, r * 0.05, Vector3.UP, 1, 3, BARK, rng)


static func _trees(n: Node3D, rng: RandomNumberGenerator, land: Land, taken: Array, low: bool, haze) -> void:
	var count := TREES_LOW if low else TREES
	var spots := [[], [], [], [], [], []]   # four kinds near by, two plainer ones past TREES_PLAIN
	var near := 0
	var got := 0
	var guard := 0
	while got < count and guard < 600:
		guard += 1
		# a clump: 2 to 7 of them near one another, one taller than the rest
		var past := lerpf(12.0, 95.0, rng.randf())
		var c := _spot(rng.randf() * TAU, past, land)
		var many := rng.randi_range(2, 7)
		for k in many:
			var p := c + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * (2.0 + many * 0.9)
			if land.past(p.x, p.z) < 10.0 or land.seam_at(p.x, p.z) < SEAM_CORE * 1.5 or not _free(taken, p, 0.0) or got >= count:
				continue
			p.y = land.on(p.x, p.z) - 0.3
			var h := rng.randf_range(5.5, 10.0) if k > 0 else rng.randf_range(10.0, 16.0)
			var kind := 4 + got % 2 if past > TREES_PLAIN else near % 4
			near += 1 if kind < 4 else 0
			spots[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * rng.randf_range(0.85, 1.2), h, h)), p))
			got += 1
	var holder := Node3D.new()
	holder.name = "BurntTrees"
	n.add_child(holder)
	var mat := _mat("rock", ROCK_SHADER, haze, HAZE_K, ", cull_disabled")
	for k in spots.size():
		if spots[k].is_empty():
			continue
		var g := Geo.new()
		_dead_tree(g, Vector3.ZERO, 1.0, rng.randf_range(0.036, 0.055), rng, low or k >= 4)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = g.mesh()
		mm.instance_count = spots[k].size()
		var put_in := MultiFill.of(mm)
		for i in spots[k].size():
			put_in.set_instance_transform(i, spots[k][i])
		put_in.done()
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Trees%d" % k
		mmi.multimesh = mm
		mmi.material_override = mat
		holder.add_child(mmi)


# ---------------------------------------------------------------- flame-grass

# Flame-grass along the seams: tufts of flat orange blades, knee-high by the walls, taller in patches out in the middle
# distance (a low wall of flame, as in the picture).
static func _flame_grass(n: Node3D, rng: RandomNumberGenerator, land: Land, taken: Array, low: bool, haze) -> void:
	var count := TUFTS_LOW if low else TUFTS
	var xf := []
	var guard := 0
	while xf.size() < count and guard < 30000:
		guard += 1
		var a := rng.randf() * TAU
		var d := Vector2(cos(a), sin(a))
		var past := 5.0 + (GRASS_TO - 5.0) * pow(rng.randf(), 1.25)
		var p := d * (land.start(d) + past)
		var s := land.seam_at(p.x, p.y)
		if s > SEAM_GRASS * 0.95 or s < SEAM_CORE * 0.7:
			continue
		var at := Vector3(p.x, land.on(p.x, p.y) - 0.06, p.y)
		if not _free(taken, at, -2.5):
			continue
		var tall := smoothstep(-0.08, 0.25, land.rough.get_noise_2d(p.x * 0.5 + 400.0, p.y * 0.5))
		var h := rng.randf_range(0.4, 0.75) * (1.0 + 2.0 * tall * smoothstep(8.0, 22.0, past)) * (1.0 + past * 0.008)
		var w := (0.8 + 0.5 * h) * (1.0 + past * 0.012) * (1.25 if low else 1.0)
		xf.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, h, w)), at), Color(rng.randf(), rng.randf(), 0, 0)])
	if xf.is_empty():
		return
	tufts(n, "FlameGrass", xf, rng, 4 if low else 7, haze)


# Tufts of flame-grass, `blades` to each, one at every [place, INSTANCE_CUSTOM] of `xf`.
static func tufts(n: Node3D, called: String, xf: Array, rng: RandomNumberGenerator, blades: int, haze) -> void:
	var g := Geo.new()
	for k in blades:   # blades: three-cornered, spread over a metre, the middle ones tallest
		var a := rng.randf() * TAU
		var c := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
		var side := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.06, 0.12)
		var h := lerpf(1.0, 0.5, c.length() / 0.7) * rng.randf_range(0.75, 1.05)
		c.y = -0.25   # (rooted under the ground)
		var tip := c * 1.25 + Vector3(rng.randf_range(-0.15, 0.15), h + 0.31, rng.randf_range(-0.15, 0.15))
		var u := rng.randf()
		g.tri(c - side, c + side, tip, Vector3(side.z, 0, -side.x), Color.WHITE, Vector2(-1, 0), Vector2(1, 0), Vector2(0, h), Vector2(u, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = g.mesh()
	mm.instance_count = xf.size()
	var put_in := MultiFill.of(mm)
	for i in xf.size():
		put_in.set_instance_transform(i, xf[i][0])
		put_in.set_instance_custom_data(i, xf[i][1])
	put_in.done()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = called
	mmi.multimesh = mm
	mmi.material_override = _mat("grass", GRASS_SHADER, haze, HAZE_FLAME, ", cull_disabled, shadows_disabled")
	n.add_child(mmi)


# ---------------------------------------------------------------- the mountains

# Two ridges of pale mountains round the horizon, the far one higher, all but lost in the haze.
static func _mountains(n: Node3D, half: float, s: int, land: Land, low: bool, B, haze) -> void:
	var g := Geo.new()
	var around := 72 if low else 120
	var ridge: FastNoiseLite = B._noise(s + 61, 1.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4)
	var from := half + LAND
	for k in 2:
		var r0: float = from + [15.0, 170.0][k]
		var deep: float = [110.0, 160.0][k]
		var tall: float = [34.0, 84.0][k]
		var rows := []
		for i in 4:
			var t := i / 3.0
			var row := []
			for j in around:
				var a := TAU * (j + 0.5 * (i % 2)) / around
				var v := 0.5
				for q: Array in [[-1.6, 0.13], [0.0, 0.24], [1.6, 0.13]]:   # (rounded shoulders, not lone pyramids)
					var b := a + TAU * float(q[0]) / around
					v += ridge.get_noise_2d(cos(b) * 2.7 + 9.0 * k, sin(b) * 2.7) * float(q[1]) * 1.15
				var pk := smoothstep(0.1, 0.95, v)
				var nz := ridge.get_noise_2d(cos(a) * 14.0 + 30.0 * i, sin(a) * 14.0 + 40.0 * k) * 0.4
				var y := land.y0 - 3.0 + tall * (0.12 + pk) * pow(t, 1.2) * (1.0 + nz) + (RISE if i > 0 else 0.0)
				row.append(Vector3(cos(a) * (r0 + deep * t), y, sin(a) * (r0 + deep * t)))
			rows.append(row)
		for i in 3:
			for j in around:
				var j1 := (j + 1) % around
				g.quad(rows[i][j], rows[i][j1], rows[i + 1][j1], rows[i + 1][j], Vector3.UP, CRAG)
	g.node(n, "FarMountains", _mat("rock", ROCK_SHADER, haze, HAZE_FAR, ", cull_disabled"))
