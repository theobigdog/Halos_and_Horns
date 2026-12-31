# The "Battleground" scenery (backdrop kind "battleground"; Ted, Dec 22: a custom background for his map Battleground:
# "I would like the current lava moat next to the Demon Den to extend out into the distance, and "the distance" should be
# some sort of hellscape, in that direction. All directions of it should fit the theme of whatever is hitting the world
# border right at that location right now... more medieval mixed with demons... Also, the gravel road that passes the Angel
# Chapel, and continues off into the trees should be factored in").
# Laid out by that map's compass (x east, z south; places in metres on a map of half-size 32, moved in or out with the
# map's size), never at random: its dice have a seed of their own, so renaming the map changes nothing.
#   north and east  (his obsidian crags and briar): a black plain, a cliff right along it with lava falling over, and
#                   volcanoes on the land above. The moat's lava runs on from where the moat stops (MOAT_X, the same
#                   width, height, banks and flow) as a river winding back to the biggest fall, under the main volcano.
#                   A giant's ribs lie on the plain in the north east.
#   south east      (his cliff): grey crags, burnt on their hell side.
#   south           (his trees, the gravel road's way out): wooded hills, the road climbing off through the wood.
#   west            (his trees): strip fields, a village with a church and a windmill on the hillside.
#   north west      (his dungeon ruin): a ruined castle on a ridge, burnt land and dead trees between it and hell.
# Hell's red is in this scenery's own haze and a glow behind the mountains (_sky_glow), not in the sky: the rest of the
# horizon keeps the map's own dusk (or day, or night: both follow the fog's colour, Backdrop.Haze).
# Looks only: nothing collides, nothing is nearer than the walls. One mesh a material (about ten draws in all).
# The volcanoes' lava, the rock and the cracks are hellscape.gd's; the river's lava is the moat's own (bone_bridge.gd).
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const HS = preload("res://scripts/hellscape.gd")
const BB = preload("res://scripts/bone_bridge.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const MultiFill = preload("res://scripts/multi_fill.gd")

const SEED := 1222
const SIZE := 32.0             # the half-size of the map it was drawn for
const HELL_AT := -50.0         # degrees (0 east, 90 south): the middle of hell's side...
const HELL_FULL := 64.0        # ...which is all hell to this far either way
const HELL_END := 98.0         # ...and green country from here
# the moat's last piece on the map: a lava_moat, look 1, 0.78125 wide, running north and stopping 0.7 m past the edge
const MOAT_X := 14.0
const MOAT_WIDE := 0.78125
const MOAT_LOOK := 1
const EDGE := 0.7              # the river and the road start this far past half (inside the border pieces)
# the gravel road's last piece: "gravel" tinted ROAD_TINT, 4.4 m wide, its top at 0.67, heading south east
const ROAD_TINT := Color("a6c4be")
const ROAD_HALF := 2.1
const ROAD := [Vector2(9.6, 32.8), Vector2(19.0, 42.2), Vector2(35.0, 53.0), Vector2(47.0, 70.0), Vector2(58.0, 88.5), Vector2(71.0, 102.0),
		Vector2(84.0, 116.0), Vector2(97.0, 132.0), Vector2(120.0, 140.0), Vector2(136.0, 156.0), Vector2(136.0, 180.0), Vector2(158.0, 198.0)]
# (walking the road beside the chapel, you see it climb the hill through the gap in the border's trees: kept clear)
const ROAD_VIEW := [Vector2(-5.0, 17.5), 48.0]   # from here, this way (degrees)
const VILLAGE := Vector2(-168.0, 22.0)
const CASTLE := Vector2(-150.0, -128.0)
const CRAGS := Vector2(92.0, 55.0)
const RIBS := Vector2(88.0, -62.0)

# Every far material's haze: the fog's colour and density on the green side; redder, darker and thinner toward hell (the
# weight goes by direction from the map's middle, as the land's own does).
const FOG_VARS := """
uniform vec3 haze = vec3(0.6, 0.32, 0.36);
uniform float haze_density = 0.0;
"""
const FOG := """
	{
		vec3 fw = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float fa_ = abs(mod(atan(fw.z, fw.x) + 0.8727 + 3.14159, 6.28318) - 3.14159);
		float hk_ = (1.0 - smoothstep(1.0, 1.8, fa_)) * smoothstep(20.0, 70.0, length(fw.xz));
		vec3 hz_ = pow(haze, vec3(2.2));   // (Backdrop.Haze hands on the fog's colour as seen)
		hz_ = mix(hz_, vec3(dot(hz_, vec3(0.3, 0.55, 0.15))) * vec3(1.35, 1.2, 1.35), 0.35 * (1.0 - hk_));   // (part of the sky's light in it, as the game's fog has)
		FOG = vec4(mix(hz_, hz_ * vec3(0.4, 0.2, 0.17) + vec3(0.004, 0.0, 0.0), hk_), 1.0 - exp(-haze_density * mix(0.68, 0.4, hk_) * length(VERTEX)));
	}
"""

# The land's own paint (into ROCK_SHADER at //CRACKS). UV.y: how much of it is strip fields (crops, furrows, hedges; the
# lines fade before they get finer than a pixel); UV.x: how much is hell, for PLATFORM_CRACKS's glowing net, made big.
const FIELDS := """
	float steep = 1.0 - smoothstep(0.42, 0.74, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	if (steep > 0.0) {   // (cliffs: beds of rock, split upright)
		float bed = n3(vec3(wp.xz * 0.035, wp.y * 0.42));
		float split_ = n3(vec3(wp.xz * 0.3, wp.y * 0.05));
		c *= mix(1.0, (0.35 + 1.15 * smoothstep(0.25, 0.7, bed)) * (0.45 + 1.0 * smoothstep(0.2, 0.65, split_)), steep);
	}
	if (UV.y > 0.02) {
		vec2 g = mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * wp.xz;
		g += (vec2(n3(vec3(wp.xz * 0.014, 1.0)), n3(vec3(wp.xz * 0.014, 5.0))) - 0.5) * 34.0;
		vec2 cs = vec2(46.0, 27.0);
		vec2 id = floor(g / cs);
		vec2 f = g - id * cs;
		float r1 = hv(vec3(id, 3.0));
		float r2 = hv(vec3(id, 9.0));
		vec3 crop = r1 < 0.3 ? vec3(0.1, 0.19, 0.035) : (r1 < 0.52 ? vec3(0.42, 0.29, 0.08) : (r1 < 0.68 ? vec3(0.13, 0.07, 0.035) : (r1 < 0.84 ? vec3(0.27, 0.24, 0.08) : vec3(0.15, 0.24, 0.06))));
		float gx = length(fwidth(g));
		float row = r2 < 0.6 ? f.y : f.x;
		crop *= 1.0 - 0.3 * (0.5 + 0.5 * sin(row * 3.6)) * (1.0 - smoothstep(0.25, 0.8, gx));
		float e = min(min(f.x, cs.x - f.x), min(f.y, cs.y - f.y));
		float hedge = 1.0 - smoothstep(0.9, 1.3 + gx, e + (n - 0.5) * 1.6);
		crop = mix(crop, vec3(0.022, 0.05, 0.014), hedge);
		c = mix(c, crop * (0.68 + 0.64 * n), UV.y);
	}
"""

const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 haze = vec3(0.6, 0.32, 0.36);
uniform float haze_density = 0.0;
void fragment() {
	float up = 1.0 - UV.y;
	ALBEDO = pow(haze, vec3(2.2)) * mix(vec3(0.7, 0.25, 0.2), vec3(3.3, 0.95, 0.3), up * up) + vec3(0.02, 0.002, 0.0);
	ALPHA = up * up * (3.0 - 2.0 * up) * UV.x * 0.92;
}
"""

# Embers over the lava: little squares facing you, each rising from its own spot on its own clock (INSTANCE_CUSTOM: phase,
# seconds, metres up, size), swaying, growing and dying to nothing (no blinking).
const EMBER_SHADER := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled;
varying float life;
void vertex() {
	vec4 ic = INSTANCE_CUSTOM;
	float u = fract(TIME / ic.y + ic.x);
	life = smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.55, 1.0, u));
	vec3 at = MODEL_MATRIX[3].xyz + vec3(sin(u * 9.0 + ic.x * 40.0) * 1.6 + u * 5.0, u * ic.z, cos(u * 7.0 + ic.x * 23.0) * 1.6 + u * 1.7);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(VERTEX.xy * ic.w * life, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	if (length(UV - 0.5) > 0.5) { discard; }
	ALBEDO = mix(vec3(0.5, 0.05, 0.01), vec3(1.0, 0.34, 0.05), life);
	//FOG
}
"""


static func _low() -> bool:
	return Graphics.quality <= 0


# ---------------------------------------------------------------- the lie of the land

# Heights, zones and the lines of the river and the road, for everything here to agree on.
class Land:
	var half := 32.0
	var k := 1.0             # the map's size over SIZE
	var lump: FastNoiseLite
	var fine: FastNoiseLite
	var ridge: FastNoiseLite
	var chunk: FastNoiseLite
	var wood: FastNoiseLite
	var fall_at := Vector2.ZERO   # the river's far end, at the foot of the main fall
	var fall_a := 0.0             # ...its direction from the middle
	var cliff_r := 130.0
	var road := PackedVector3Array()   # the road's middle line, on its surface
	var drawn: TriangleMesh            # the land as it is drawn (_land_mesh)
	var flats: Array = []         # [centre, radius, height, how far it eases out]: level ground under things
	var falls: Array = []         # [angle, half width]

	func setup(h: float, B) -> void:
		half = h
		k = h / SIZE
		lump = B._noise(SEED, 0.0062, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
		fine = B._noise(SEED + 1, 0.05, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
		ridge = B._noise(SEED + 2, 0.0085, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4)
		ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		chunk = B._noise(SEED + 3, 1.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
		wood = B._noise(SEED + 4, 0.014, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
		fall_at = Vector2(MOAT_X * k - 17.0, -(half + 94.0))
		fall_a = fall_at.angle()
		cliff_r = fall_at.length() + 9.0
		falls = [[fall_a, 8.5], [deg_to_rad(-41.0), 5.0], [deg_to_rad(-9.0), 6.5]]
		for i in [1, 2]:   # (a pool at the foot of each of the two others)
			var a: float = falls[i][0]
			var at := Vector2.from_angle(a) * (cliff(a) - 9.0)
			flats.append([at, 17.0, 1.4, 12.0])
		var v := out(VILLAGE)
		flats.append([v, 20.0, height(v.x, v.y), 30.0])
		var c := out(CASTLE)
		flats.append([c, 27.0, height(c.x, c.y) + 13.0, 42.0])
		_lay_road()

	# A place given for a map of half-size SIZE, as far past this map's edge as it was past that one's.
	func out(p: Vector2) -> Vector2:
		var m := maxf(absf(p.x), absf(p.y))
		return p * ((m - SIZE + half) / m)

	# How much of hell a direction holds: 1 north and east, 0 south and west.
	static func hell_at(a: float, wobble := 0.0) -> float:
		return 1.0 - smoothstep(HELL_FULL, HELL_END, absf(rad_to_deg(angle_difference(deg_to_rad(HELL_AT), a))) + wobble)

	func hell(x: float, z: float) -> float:
		return hell_at(atan2(z, x), fine.get_noise_2d(x * 0.5, z * 0.5) * 16.0)

	# Metres past the edge of the map's square.
	func past(x: float, z: float) -> float:
		return maxf(absf(x), absf(z)) - half

	# How far out the foot of hell's cliff is: in and out in bays and headlands, straight behind the falls.
	func cliff(a: float) -> float:
		var c := Vector2.from_angle(a)
		var r := cliff_r + chunk.get_noise_2d(c.x * 3.1, c.y * 3.1) * 26.0 + chunk.get_noise_2d(c.x * 11.0, c.y * 11.0) * 7.0
		var d := absf(angle_difference(a, fall_a)) * cliff_r
		return lerpf(cliff_r, r, smoothstep(14.0, 50.0, d))

	func cliff_top(a: float) -> float:
		var c := Vector2.from_angle(a)
		var t := 37.0 + chunk.get_noise_2d(c.x * 5.0 + 9.0, c.y * 5.0) * 13.0
		var d := absf(angle_difference(a, fall_a)) * cliff_r
		return lerpf(38.0, t, smoothstep(14.0, 50.0, d))

	# The river: its middle at `t` metres north of the moat's end, its half width and its level there.
	func river_len() -> float:
		return -fall_at.y - half - EDGE
	func river_x(t: float) -> float:
		var L := river_len()
		var sway := sin((t - 8.0) * TAU / (L * 0.74)) * 15.0 * (1.0 - smoothstep(0.62 * L, L, t))
		return MOAT_X * k + smoothstep(8.0, 34.0, t) * (sway + (fall_at.x - MOAT_X * k) * smoothstep(8.0, L, t))
	func river_w(t: float) -> float:
		var L := river_len()
		return BB.WL * MOAT_WIDE + smoothstep(6.0, 50.0, t) * 3.6 + smoothstep(L * 0.72, L, t) * 8.0
	func river_y(t: float) -> float:
		return BB.LAVA_Y + maxf(t - 12.0, 0.0) * 0.022

	func height(x: float, z: float) -> float:
		var a := atan2(z, x)
		var r := Vector2(x, z).length()
		var d := past(x, z)
		if d <= 3.8:
			return -0.03
		var hk := hell(x, z)
		var h := 0.0
		if hk < 1.0:   # the green side: rolling hills, higher further out
			var n := lump.get_noise_2d(x, z) * 0.5 + 0.5
			h = smoothstep(10.0, 175.0, d) * (15.0 + 34.0 * n) + smoothstep(230.0, 620.0, d) * (30.0 + 60.0 * n) + fine.get_noise_2d(x, z) * 1.5 * smoothstep(5.0, 26.0, d)
			var cr := (Vector2(x, z) - out(CRAGS)).length()
			if cr < 75.0:   # the crags
				var up := 1.0 - smoothstep(14.0, 72.0, cr)
				h += up * (17.0 + 9.0 * fine.get_noise_2d(x * 0.8, z * 0.8))
		if hk > 0.0:   # hell: a plain, the cliff, the land above it rising to jagged mountains
			var c := cliff(a)
			var p := (fine.get_noise_2d(x, z) * 2.6 + 0.6) * smoothstep(5.0, 24.0, d) + maxf(d - 12.0, 0.0) * 0.012
			var top := cliff_top(a) + fine.get_noise_2d(x * 0.6, z * 0.6) * 5.0 * smoothstep(c + 6.0, c + 40.0, r)
			var far := smoothstep(470.0, 760.0, r)
			top += far * (30.0 + 190.0 * pow(ridge.get_noise_2d(x * 0.8, z * 0.8) * 0.5 + 0.5, 1.7))
			h = lerpf(h, lerpf(p, top, smoothstep(c, c + 5.0, r)), hk)
			# level by the river, and by the lava on the land above
			var t := -z - half - EDGE
			var L := river_len()
			if t > -4.0 and r < c - 0.5 and t < L + 14.0:
				var w := river_w(clampf(t, 0.0, L))
				var off := absf(x - river_x(clampf(t, 0.0, L)))
				h = lerpf(river_y(clampf(t, 0.0, L)) - 0.45, h, smoothstep(w * 1.9 + 3.0, w * 1.9 + 17.0, off))
			elif r > c + 4.0 and r < c + 90.0:
				var off := absf(angle_difference(a, fall_a)) * r
				h = lerpf(cliff_top(fall_a) - 0.5, h, smoothstep(12.0, 26.0, off))
		for f: Array in flats:
			var fd := ((f[0] as Vector2) - Vector2(x, z)).length()
			if fd < float(f[1]) + float(f[3]) and r < cliff(a) - 0.5 + 1000.0 * (1.0 - hk):
				h = lerpf(float(f[2]), h, smoothstep(float(f[1]), float(f[1]) + float(f[3]), fd))
		if not road.is_empty() and x > 0.0 and z > 0.0:
			var near := road_near(Vector2(x, z))
			if near.x < 40.0:
				h = lerpf(near.y - 0.4, h, smoothstep(5.5 + r * 0.012, 20.0 + r * 0.03, near.x))
		return h

	# The land as drawn: far out its triangles are big, and cut metres over or under `height`. What stands on it goes by this.
	func ground(x: float, z: float) -> float:
		var hit := drawn.intersect_ray(Vector3(x, 900.0, z), Vector3.DOWN)
		return height(x, z) if hit.is_empty() else (hit["position"] as Vector3).y

	# [how far the road is, how high it is there]
	func road_near(p: Vector2) -> Vector2:
		var best := Vector2(1e9, 0.0)
		for i in road.size() - 1:
			var a := Vector2(road[i].x, road[i].z)
			var b := Vector2(road[i + 1].x, road[i + 1].z)
			var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			var d := p.distance_to(a.lerp(b, t))
			if d < best.x:
				best = Vector2(d, lerpf(road[i].y, road[i + 1].y, t))
		return best

	func _lay_road() -> void:
		var pts: Array = []
		for p: Vector2 in ROAD:
			pts.append(out(p) if p != ROAD[0] else Vector2(p.x * k, half + EDGE + 0.1))
		var line := PackedVector3Array()
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var pre: Vector2 = pts[i - 1] if i > 0 else a - (b - a)
			var post: Vector2 = pts[i + 2] if i + 2 < pts.size() else b + (b - a)
			var n := 3 if i == 0 else 5
			for q in n:
				var p := a.cubic_interpolate(b, pre, post, float(q) / n)
				line.append(Vector3(p.x, height(p.x, p.y), p.y))
		for pass_ in 14:   # (a road takes a hill evenly)
			for i in range(1, line.size() - 1):
				line[i].y = (line[i - 1].y + line[i].y * 2.0 + line[i + 1].y) * 0.25
		for i in line.size():
			line[i].y = lerpf(0.62, line[i].y + 0.4, smoothstep(4.0, 26.0, past(line[i].x, line[i].z)))
		road = line


# ---------------------------------------------------------------- building it

static var _shaders := {}


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = sh
	return _shaders[key]


# hellscape.gd's rock, with this scenery's haze, for the land (`land`: fields and glowing cracks) or everything built on
# it and the volcanoes (whose lava streams grow with the cone: these are bigger than hellscape's).
static func _rock_mat(land: bool, haze) -> ShaderMaterial:
	var code: String = HS.ROCK_SHADER.replace("//FOG", FOG).replace("pow(COLOR.rgb, vec3(2.2))", "pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2))")   # (a colour carried past a sliver's edge could go below 0: a pixel of nothing, that the glow makes a white blot)
	if land:
		var net: String = HS.PLATFORM_CRACKS.replace("smoothstep(-1.4, -0.9, wp.y)", "UV.x").replace("wp.xz * 0.75", "wp.xz * 0.13") \
				.replace("vec2(n3(wp * 0.6), n3(wp * 0.6 + 9.0))", "vec2(n3(wp * 0.12), n3(wp * 0.12 + 9.0))").replace("0.008 + 0.03", "0.02 + 0.09")
		code = code.replace("//CRACKS", FIELDS + net).replace("//LAVA", "")
	else:
		code = code.replace("//LAVA", (HS.VOLCANO_LAVA as String).replace("(main_flow ? mix(4.0, 9.0, 1.0 - v) : mix(1.4, 3.5, 1.0 - v))",
				"(main_flow ? max(mix(4.0, 9.0, 1.0 - v), r * 0.19) : max(mix(1.4, 3.5, 1.0 - v), r * 0.07))")).replace("//CRACKS", "")
	var m := ShaderMaterial.new()
	m.shader = _shader("land" if land else "rock", code)
	m.set_shader_parameter("lava_y", -1000.0)   # (no scorching by height here)
	m.set_shader_parameter("detail", 0.0 if _low() else 1.0)
	haze.mats.append([m, 1.0])
	return m


# The moat's lava, its flow given by the mesh (UV: metres along and across at the pattern's own scale; UV2.x 2; UV2.y
# across, -1 to 1), so it starts as the very pattern the moat's last piece shows and grows with the river. Far off, where
# its plates are finer than a pixel, it settles to an even heat.
static func _lava_mat(haze, speed_up := 1.0) -> ShaderMaterial:
	var code: String = BB.LAVA_SHADER
	code = code.replace("uniform float half_w = 1.5;", "uniform float half_w = 1.5;" + FOG_VARS)
	code = code.replace("if (UV2.x > 0.5) {", "if (UV2.x > 1.5) {\n\t\tfa = UV;\n\t\tfb = UV;\n\t\twb = 0.0;\n\t\tacr = UV2.y;\n\t\tea = vec3(0.0, 0.0, 1.0);\n\t\tsa = vec3(-1.0, 0.0, 0.0);\n\t\teb = ea;\n\t\tsb = sa;\n\t} else if (UV2.x > 0.5) {")
	code = code.replace("float heat = molten *", "molten = mix(molten, 0.7, smoothstep(0.3, 1.2, length(fwidth(fa))));\n\t\tfloat heat = molten *")
	code = code.replace("SPECULAR = mix(0.2, 0.35, molten);", "SPECULAR = 0.0;\n" + FOG)
	if speed_up > 1.0:   # (a fall: its sides torn, thinning into strands)
		code = code.replace("vec4 f = fields(fa);", "vec4 f = fields(fa);\n\tif (abs(acr) > 0.6 + 0.8 * f.x * (0.55 + 0.45 * f.z)) { discard; }")
	var m: ShaderMaterial = BB.lava_material(MOAT_LOOK).duplicate()
	m.shader = _shader("lava" if speed_up <= 1.0 else "fall", code)
	m.set_shader_parameter("speed", float(m.get_shader_parameter("speed")) * speed_up)
	haze.mats.append([m, 1.0])
	return m


static func _mesh(n: Node3D, nm: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	n.add_child(mi)
	return mi


# Backdrop.make's node `n`; `hole`: how far a map with land keeps clear (0 on a flat map); `B`: backdrop.gd.
static func build(n: Node3D, half: float, hole: float, B) -> void:
	var low := _low()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var haze = B.Haze.new()
	haze.name = "Haze"
	n.add_child(haze)
	var land := Land.new()
	land.setup(half, B)
	_mesh(n, "Land", _land_mesh(land, hole, low), _rock_mat(true, haze))
	# rock, bone, walls and volcanoes: the smooth and the hard-edged, then one mesh
	var smooth := SurfaceTool.new()
	var hard := SurfaceTool.new()
	for st: SurfaceTool in [smooth, hard]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_uv(Vector2(0.0, 1.3))   # (no lava on it: VOLCANO_LAVA reads UV.y as a height up a cone)
		st.set_uv2(Vector2.ZERO)
	var smoke := []
	_volcanoes(smooth, smoke, land, low, B)
	smooth.set_uv(Vector2(0.0, 1.3))
	smooth.set_uv2(Vector2.ZERO)
	_river_banks(smooth, land, low)
	_spires(smooth, land, rng, low)
	_ribs(smooth, land, low)
	_boulders(hard, land, rng, low)
	_crags(hard, land, low)
	_village(hard, land, rng, low)
	_castle(hard, land, rng, low)
	_road(n, hard, land)
	smooth.generate_normals()
	smooth.index()
	hard.index()
	var all := SurfaceTool.new()
	all.append_from(smooth.commit(), 0, Transform3D())
	all.append_from(hard.commit(), 0, Transform3D())
	_mesh(n, "Rocks", all.commit(), _rock_mat(false, haze))
	_lava(n, land, low, haze)
	_woods(n, land, rng, low, haze)
	B._billow_field(n, "Smoke", smoke, haze, 0.1, true)
	n.get_node("Smoke").set_meta("spots", smoke.map(func(pf): return Transform3D(Basis().scaled(pf[1]), pf[0])))
	_sky_glow(n, low, haze)
	if not low:
		_embers(n, land, rng)


# ---------------------------------------------------------------- the ground

# One sheet all round, from under the border pieces to the horizon: rays from the middle (the square's corners on rays),
# rings close together by the map, a set along hell's cliff, then wider and wider.
static func _land_mesh(land: Land, hole: float, low: bool) -> ArrayMesh:
	var around := 104 if low else 168
	var near := 7 if low else 12
	var far := 9 if low else 14
	var half := land.half
	var first := hole if hole > 0.0 else half + 0.95
	var y0 := -0.35 if hole > 0.0 else -0.06   # (under a land map's own ground, which runs on to 3 m past the edge)
	var rows := []   # per ring: how far out each ray's point is, and how it is made
	for i in 2 + near + 3 + far:
		rows.append(PackedVector3Array())
	for j in around:
		var a := TAU * j / around
		var d := Vector2.from_angle(a)
		var sq := 1.0 / maxf(absf(d.x), absf(d.y))
		var c := land.cliff(a)
		var hk := Land.hell_at(a)
		var r0 := sq * (half + 3.8)
		rows[0].append(Vector3(d.x * sq * first, y0, d.y * sq * first))
		rows[1].append(Vector3(d.x * sq * (half + 3.15), y0, d.y * sq * (half + 3.15)))
		for i in near:
			var r := lerpf(r0, c, pow(float(i) / (near - 1), 1.35))
			rows[2 + i].append(Vector3(d.x * r, land.height(d.x * r, d.y * r), d.y * r))
		var jag := land.chunk.get_noise_2d(d.x * 40.0, d.y * 40.0) * 2.2 * smoothstep(12.0, 24.0, _fall_off(land, a)) * hk
		for i in 3:
			var r: float = c + [1.6 + jag, 3.4 - jag * 0.8, 5.5][i]
			var y := land.height(d.x * r, d.y * r)
			if i < 2:   # (steeper than the easing makes it, with a ledge)
				y = lerpf(y, lerpf(land.height(d.x * c, d.y * c), land.height(d.x * (c + 5.5), d.y * (c + 5.5)), [0.5, 0.86][i]), hk)
			rows[2 + near + i].append(Vector3(d.x * r, y, d.y * r))
		for i in far:
			var r := lerpf(c + 5.5, 900.0, pow(float(i + 1) / far, 1.75))
			rows[5 + near + i].append(Vector3(d.x * r, land.height(d.x * r, d.y * r), d.y * r))
	var verts := PackedVector3Array()
	for row: PackedVector3Array in rows:
		verts.append_array(row)
	var norms := PackedVector3Array()
	norms.resize(verts.size())
	var idx := PackedInt32Array()
	for i in rows.size() - 1:
		for j in around:
			var j1 := (j + 1) % around
			var q := [i * around + j, i * around + j1, (i + 1) * around + j1, (i + 1) * around + j]
			for tri in [[q[0], q[2], q[1]], [q[0], q[3], q[2]]]:
				var p0 := verts[tri[0]]
				var nv := (verts[tri[2]] - p0).cross(verts[tri[1]] - p0)
				for e: int in tri:
					idx.append(e)
					norms[e] += nv
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	for i in verts.size():
		norms[i] = norms[i].normalized()
		var look := _paint(land, verts[i], 1.0 - norms[i].y)
		cols.append(look[0])
		uvs.append(look[1])
	var faces := PackedVector3Array()
	faces.resize(idx.size())
	for i in idx.size():
		faces[i] = verts[idx[i]]
	land.drawn = TriangleMesh.new()
	land.drawn.create_from_faces(faces)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


# Metres along the cliff from the nearest fall's edge.
static func _fall_off(land: Land, a: float) -> float:
	var best := 1e9
	for f: Array in land.falls:
		best = minf(best, absf(angle_difference(a, f[0])) * land.cliff_r - float(f[1]))
	return best


# [colour, UV] of the ground at `p`: grass, fields and forest floor; ash and burnt earth; hell's black rock.
static func _paint(land: Land, p: Vector3, slope: float) -> Array:
	var hk := land.hell(p.x, p.z)
	var d := land.past(p.x, p.z)
	var n := land.fine.get_noise_2d(p.x * 1.7, p.z * 1.7) * 0.5 + 0.5
	var c := Color(0.27, 0.4, 0.15).lerp(Color(0.38, 0.45, 0.19), n)
	var w := smoothstep(0.02, 0.16, _wooded(land, p.x, p.z))
	c = c.lerp(Color(0.15, 0.23, 0.1), w)
	c = c.lerp(Color(0.44, 0.42, 0.39).lerp(Color(0.33, 0.31, 0.3), n), smoothstep(0.16, 0.34, slope))
	c = c.lerp(Color(0.2, 0.15, 0.1).lerp(Color(0.13, 0.105, 0.095), n), smoothstep(0.1, 0.42, hk))   # scorched
	var rock := Color(0.115, 0.085, 0.08).lerp(Color(0.21, 0.1, 0.085), n * n)
	rock = rock.lerp(Color(0.17, 0.125, 0.115), smoothstep(0.2, 0.5, slope))
	c = c.lerp(rock, smoothstep(0.4, 0.8, hk))
	var field := (1.0 - w) * smoothstep(26.0, 46.0, d) * (1.0 - smoothstep(0.05, 0.22, hk)) * (1.0 - smoothstep(0.1, 0.2, slope)) * (1.0 - smoothstep(420.0, 600.0, d))
	if land.road.size() > 0 and p.x > 0.0 and p.z > 0.0:
		field *= smoothstep(8.0, 20.0, land.road_near(Vector2(p.x, p.z)).x)
	return [c, Vector2(smoothstep(0.55, 0.9, hk) * smoothstep(3.0, 9.0, d), field)]


# Above 0: woodland. Woods in clumps, thick along the road, thinner by the village's fields.
static func _wooded(land: Land, x: float, z: float) -> float:
	var v := land.wood.get_noise_2d(x, z) + 0.02
	var a := rad_to_deg(atan2(z, x))
	v += 0.42 * (1.0 - smoothstep(22.0, 48.0, absf(a - 58.0)))                       # the road's wood, south to south east
	v -= 0.3 * (1.0 - smoothstep(34.0, 80.0, (land.out(VILLAGE) - Vector2(x, z)).length()))
	v -= 0.6 * (1.0 - smoothstep(26.0, 50.0, (land.out(CASTLE) - Vector2(x, z)).length()))
	return v


# ---------------------------------------------------------------- lava

# A strip of lava along `pts` ([middle, direction across, half width, U, pattern scale]), `m` quads wide.
static func _strip(st: SurfaceTool, pts: Array, m: int) -> void:
	for i in pts.size() - 1:
		for q in m:
			var v := []
			for ab: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var e: Array = pts[i + ab.x]
				var o := lerpf(-1.0, 1.0, float(q + ab.y) / m)
				var across: Vector3 = e[1]
				v.append([(e[0] as Vector3) + across * o * float(e[2]), Vector2(e[3], float(e[5]) - o * float(e[2]) / float(e[4])), o])
			var nv := ((v[1][0] as Vector3) - (v[0][0] as Vector3)).cross((v[2][0] as Vector3) - (v[0][0] as Vector3)).normalized()
			var order := [0, 1, 2, 0, 2, 3]
			if nv.dot(Vector3(0, 1.0, 0) + _toward(v[0][0]) * 0.8) > 0.0:   # (facing up, or at the map)
				order = [0, 2, 1, 0, 3, 2]
			else:
				nv = -nv
			st.set_normal(nv)
			for e: int in order:
				st.set_uv(v[e][1])
				st.set_uv2(Vector2(2.0, v[e][2]))
				st.add_vertex(v[e][0])


static func _toward(p: Vector3) -> Vector3:
	return -Vector3(p.x, 0.0, p.z).normalized()


static func _river_points(land: Land, low: bool) -> Array:
	var L := land.river_len()
	var pts := []
	var steps := 22 if low else 40
	var u := -(land.half + EDGE)   # (the moat's pattern is laid in world metres: along z, and -x across: BB.LAVA_SHADER)
	var last := 0.0
	for i in steps + 1:
		var t := (L + 9.0) * pow(float(i) / steps, 1.15)
		var tc := minf(t, L)
		var w := land.river_w(tc)
		var sc := 1.0 + (w - land.river_w(0.0)) * 0.22   # (the plates grow with the river)
		u -= (t - last) / sc
		last = t
		var x := land.river_x(tc)
		var slope := (land.river_x(minf(tc + 0.5, L)) - land.river_x(maxf(tc - 0.5, 0.0)))
		var across := Vector3(1.0, 0.0, slope if t < L else 0.0).normalized()
		pts.append([Vector3(x, land.river_y(tc), -(land.half + EDGE) - t), across, w, u, sc, -x])
	return pts


static func _lava(n: Node3D, land: Land, low: bool, haze) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := _river_points(land, low)
	for e: Array in pts:   # (tucked into the banks, as the moat's is)
		e[2] = float(e[2]) + 0.12
	_strip(st, pts, 2 if low else 4)
	# above the fall: from the volcano's foot to the lip
	var d := Vector3(cos(land.fall_a), 0, sin(land.fall_a))
	var side := Vector3(-d.z, 0, d.x)
	var c := land.cliff(land.fall_a)
	var top := land.cliff_top(land.fall_a)
	var up := []
	for i in 7:
		var r := c + 5.0 + i * 13.0
		up.append([d * r + Vector3(0, top + 0.1, 0) + side * sin(i * 1.1) * 2.5 * smoothstep(0.0, 2.0, i), side, 7.5 + absf(sin(i * 2.1)) * 1.6 + i * 0.6, -i * 13.0 / 3.0, 3.0, 0.0])
	_strip(st, up, 2)
	# the pools under the two other falls
	for i in 2:
		var f: Array = land.flats[i]
		var at := Vector3((f[0] as Vector2).x, float(f[2]) + 0.5, (f[0] as Vector2).y)
		var sides := 14 if low else 22
		st.set_normal(Vector3.UP)
		for j in sides:
			for e: Vector2 in [Vector2.ZERO, _pool_edge(land, i, j, sides) * 1.05, _pool_edge(land, i, j + 1, sides) * 1.05]:
				st.set_uv(e / 2.6 + Vector2(i * 40.0, 0.0))
				st.set_uv2(Vector2(2.0, 0.0 if e == Vector2.ZERO else 1.0))
				st.add_vertex(at + Vector3(e.x, 0, e.y))
	st.index()
	_mesh(n, "LavaRiver", st.commit(), _lava_mat(haze))
	# the falls themselves run faster, their plates drawn out long
	var ft := SurfaceTool.new()
	ft.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in land.falls:
		var a: float = f[0]
		var fd := Vector3(cos(a), 0, sin(a))
		var fs := Vector3(-fd.z, 0, fd.x)
		var fc := land.cliff(a)
		var y1 := land.cliff_top(a)
		var y0 := land.height(fd.x * (fc - 3.0), fd.z * (fc - 3.0))
		var drop := []
		var prof := [[9.5, 1.0, 0.78], [5.6, 1.0, 0.8], [2.9, 0.955, 0.86], [0.9, 0.8, 0.94], [-0.4, 0.5, 1.04], [-1.4, 0.2, 1.2], [-2.2, -0.02, 1.5]]
		for i in prof.size():
			var y := lerpf(y0, y1, float(prof[i][1]))
			drop.append([fd * (fc + float(prof[i][0])) + Vector3(0, y + 0.2, 0), fs, float(f[1]) * float(prof[i][2]), (y1 - y) * 0.2, 1.7, a * 50.0])
		_strip(ft, drop, 2 if low else 4)
	ft.index()
	_mesh(n, "LavaFalls", ft.commit(), _lava_mat(haze, 14.0))


static func _pool_edge(land: Land, i: int, j: int, sides: int) -> Vector2:
	var d := Vector2.from_angle(TAU * (j % sides) / sides)
	return d * (12.5 + land.chunk.get_noise_2d(d.x * 1.5 + i * 7.0, d.y * 1.5) * 5.0)


# The river's banks: the moat's own profile, carried on at the same size and growing with the river; and a ring of the
# same rock round each pool.
static func _river_banks(st: SurfaceTool, land: Land, low: bool) -> void:
	var prof := [BB.PROF[0], BB.PROF[3], BB.PROF[5], BB.PROF[7], BB.PROF[9]] if low else BB.PROF
	var stone := Color(0.105, 0.09, 0.09)
	var lines := []   # [points of the channel's edge, outward directions, sizes, levels, closed]
	for sgn: float in [-1.0, 1.0]:
		var line := []
		for e: Array in _river_points(land, low):
			var w: float = e[2]
			var g := w / (BB.WL * MOAT_WIDE)
			line.append([(e[0] as Vector3) + (e[1] as Vector3) * sgn * w, (e[1] as Vector3) * sgn, MOAT_WIDE * (1.0 + (g - 1.0) * 0.22), 1.0 + (g - 1.0) * 0.12])
		lines.append(line)
	for i in 2:
		var f: Array = land.flats[i]
		var sides := 14 if low else 22
		var line := []
		for j in sides + 1:
			var e := _pool_edge(land, i, j, sides)
			line.append([Vector3((f[0] as Vector2).x + e.x, float(f[2]) + 0.5, (f[0] as Vector2).y + e.y), Vector3(e.x, 0, e.y).normalized(), 1.5, 1.5])
		lines.append(line)
	for line: Array in lines:
		var grid := []
		for i in line.size():
			var e: Array = line[i]
			var row := []
			for j in prof.size():
				var pr: Vector2 = prof[j]
				var p: Vector3 = (e[0] as Vector3) + (e[1] as Vector3) * (pr.x - BB.WL) * float(e[2])
				var rough := land.fine.get_noise_2d(p.x * 9.0, p.z * 9.0) * minf(i * 0.12, 0.7) * (1.0 if j > 1 and j < prof.size() - 1 else 0.0)
				p.y += (pr.y - BB.LAVA_Y) * float(e[3]) + rough - (0.5 if j == prof.size() - 1 else 0.0)
				row.append(p)
			grid.append(row)
		for i in line.size() - 1:
			for j in prof.size() - 1:
				var col := stone.lerp(Color(0.3, 0.1, 0.05), 0.55 if j < 2 else 0.0)
				col = col.lightened(0.06 * land.fine.get_noise_2d(i * 30.0, j * 30.0))
				if j < 2:
					col.a = 0.82   # (lit from the lava beside it)
				st.set_color(col)
				var nv: Vector3 = Vector3.UP + (line[i][1] as Vector3) * (-0.9 if j < 3 and not low else (0.0 if j < 2 else 0.6))
				HS._tri(st, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], nv)
				HS._tri(st, grid[i][j], grid[i + 1][j + 1], grid[i][j + 1], nv)


# ---------------------------------------------------------------- hell's side

# The main volcano stands behind the main fall, its biggest stream running down to the river above the lip; two more,
# further off, and a small one on the eastern plain. (hellscape.gd's cones and streams.)
static func _volcanoes(st: SurfaceTool, smoke: Array, land: Land, low: bool, B) -> void:
	var c := land.cliff(land.fall_a)
	var top := land.cliff_top(land.fall_a)
	var list := [   # [angle, distance, foot radius, height, base, big one's lava pattern, notch]
		[land.fall_a, c + 172.0, 112.0, 108.0, top - 3.0, false, 9.0],
		[deg_to_rad(-21.0), 385.0, 120.0, 96.0, 32.0, true, 0.0],
		[deg_to_rad(-58.0), 455.0, 135.0, 128.0, 32.0, true, 0.0],
		[deg_to_rad(6.0), land.half + 88.0, 33.0, 30.0, -1.0, false, 4.0]]
	for i in list.size():
		var v: Array = list[i]
		var at := Vector3(cos(v[0]), 0, sin(v[0])) * float(v[1]) + Vector3(0, v[4], 0)
		var R: float = v[2]
		var H: float = v[3]
		var sides := (16 if low else 26) if i == 3 else (22 if low else 34)
		var rough: FastNoiseLite = B._noise(SEED + 41 + i, 0.5, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
		var face := atan2(-at.z, -at.x)
		var prof := [[1.08, -0.05], [0.86, 0.07], [0.66, 0.2], [0.48, 0.42], [0.34, 0.68], [0.235, 0.92], [0.2, 1.0], [0.16, 0.93], [0.08, 0.85]]
		if i == 3:
			prof = [[1.1, -0.08], [1.0, 0.0], [0.84, 0.2], [0.69, 0.45], [0.56, 0.72], [0.45, 0.93], [0.41, 1.0], [0.33, 0.92], [0.2, 0.83]]
		var rings := []
		for j in prof.size():
			var ring := []
			for q in sides:
				var a := TAU * q / sides
				var nz := rough.get_noise_2d(float(q) * 1.8, float(j) * 2.2)
				var rr: float = R * float(prof[j][0]) * (1.0 + nz * (0.13 if j < 6 else 0.05))
				var y: float = H * float(prof[j][1]) + nz * H * 0.035 * (1.0 if j > 0 and j < 6 else 0.0)
				if j >= 6 and float(v[6]) > 0.0:   # (the notch its main stream pours out of)
					y -= H * 0.08 * (1.0 - smoothstep(float(v[6]) * 0.3, float(v[6]), absf(angle_difference(a, 0.0)) * R * float(prof[6][0])))
				ring.append(at + Vector3(cos(a + face) * rr, y, sin(a + face) * rr))
			rings.append(ring)
		HS._cone(st, at, rings, prof, v[5], at + Vector3(0, H * 0.83, 0))
		# smoke, leaning off east with the wind (its own dice: the count differs on Low)
		var lr := RandomNumberGenerator.new()
		lr.seed = SEED + 77 + i
		var puffs: int = ([10, 7, 7, 4] if low else [16, 9, 9, 5])[i]
		var cr: float = R * float(prof[6][0]) * (1.0 if i < 3 else 0.4)
		var tall := H * 1.15
		for q in puffs:
			var t := float(q) / puffs
			var p := at + Vector3(0, H + cr * 0.15 + t * tall, 0) + Vector3(0.95, 0, 0.3) * t * t * tall * 1.5
			p += Vector3(lr.randf_range(-1, 1), 0, lr.randf_range(-1, 1)) * cr * (0.15 + t * (0.3 if low else 0.7))
			B._heap(smoke, p, cr * (0.62 + t * 1.15) * (1.25 if low else 1.0), 3, 0.8, Color(0.36, 0.1, 0.05).lerp(Color(0.13, 0.095, 0.1), smoothstep(0.0, 0.4, t)), lr, 1.2)


# A tube along `pts` with a radius at each (0 at a tip), `sides` round.
static func _limb(st: SurfaceTool, pts: Array, radii: Array, sides: int, col: Color, tip := Color(-1, 0, 0)) -> void:
	var rings := []
	for i in pts.size():
		var dir: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := dir.cross(Vector3(0.31, 0.1, 0.94)).normalized()
		var v := dir.cross(u)
		var ring := []
		for q in sides:
			var a := TAU * q / sides
			ring.append((pts[i] as Vector3) + (u * cos(a) + v * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in pts.size() - 1:
		st.set_color(col if tip.r < 0.0 else col.lerp(tip, float(i) / maxf(1.0, pts.size() - 2)))
		for q in sides:
			var q1 := (q + 1) % sides
			var out: Vector3 = ((rings[i][q] as Vector3) + (rings[i][q1] as Vector3)) * 0.5 - (pts[i] as Vector3)
			if out.length_squared() < 1e-6:
				out = ((rings[i + 1][q] as Vector3) + (rings[i + 1][q1] as Vector3)) * 0.5 - (pts[i + 1] as Vector3)
			if float(radii[i]) > 0.0:
				HS._tri(st, rings[i][q], rings[i][q1], rings[i + 1][q1], out)
			if float(radii[i + 1]) > 0.0:
				HS._tri(st, rings[i][q], rings[i + 1][q1], rings[i + 1][q], out)


# Jagged fangs of black rock on the plain, at the cliff's foot and along its top.
static func _spires(st: SurfaceTool, land: Land, rng: RandomNumberGenerator, low: bool) -> void:
	var spots := [[-104.0, 46.0, 17.0], [-98.0, 88.0, 24.0], [-71.0, 58.0, 21.0], [-64.0, 84.0, 30.0], [-55.0, 70.0, 19.0], [-49.0, 98.0, 28.0],
			[-24.0, 86.0, 25.0], [-17.0, 54.0, 18.0], [-2.0, 66.0, 20.0], [17.0, 78.0, 24.0], [-118.0, 74.0, 20.0], [26.0, 60.0, 14.0]]
	for s: Array in spots:
		var a := deg_to_rad(s[0])
		var d := Vector2.from_angle(a)
		var r: float = land.half / maxf(absf(d.x), absf(d.y)) + float(s[1])
		for q in 1 + rng.randi() % 3:   # (in twos and threes)
			var at := Vector3(d.x * r, 0, d.y * r) + Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-7, 7)) * minf(q, 1.0)
			at.y = land.ground(at.x, at.z) - 1.5
			var h: float = float(s[2]) * (1.0 if q == 0 else rng.randf_range(0.35, 0.65))
			var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * h * rng.randf_range(0.15, 0.4)
			_fang(st, at, h, h * rng.randf_range(0.13, 0.19), lean, low)
	var tops := 9 if low else 16
	for i in tops:
		var a := deg_to_rad(HELL_AT + lerpf(-66.0, 66.0, (i + rng.randf_range(0.1, 0.9)) / tops))
		var h := rng.randf_range(8.0, 19.0)
		if _fall_off(land, a) < 9.0:
			continue
		var r := land.cliff(a) + rng.randf_range(6.5, 13.0)
		var at := Vector3(cos(a) * r, 0, sin(a) * r)
		at.y = land.ground(at.x, at.z) - 1.5
		_fang(st, at, h, h * rng.randf_range(0.17, 0.26), Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * h * 0.25, low)


static func _fang(st: SurfaceTool, at: Vector3, h: float, r: float, lean: Vector3, low: bool) -> void:
	var pts := []
	var radii := []
	var segs := 3 if low else 4
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(at + Vector3(0, h * t, 0) + lean * t * t)
		radii.append(r * [1.0, 0.72, 0.5, 0.3, 0.0][i + (4 - segs if i > 0 else 0)])
	_limb(st, pts, radii, 5, Color(0.13, 0.1, 0.095), Color(0.2, 0.13, 0.115))


# The ribs of something huge, half sunk in the plain: a spine and seven pairs, some snapped off.
static func _ribs(st: SurfaceTool, land: Land, low: bool) -> void:
	var c2 := land.out(RIBS)
	var along := Vector3(0.8, 0, 0.6)
	var side := Vector3(-0.6, 0, 0.8)
	var bone := Color(0.56, 0.47, 0.36)
	var stain := Color(0.3, 0.2, 0.15)
	var base := Vector3(c2.x, land.ground(c2.x, c2.y), c2.y)
	var spine := []
	var thick := []
	for i in 9:
		var t := i / 8.0
		spine.append(base + along * lerpf(-27.0, 27.0, t) + Vector3(0, 23.0 * sin(clampf(t * 1.05 + 0.08, 0.0, 1.0) * PI) + 1.0, 0))
		thick.append([1.0, 1.5, 1.7, 1.8, 1.8, 1.7, 1.4, 1.1, 0.7][i])
	_limb(st, spine, thick, 5 if low else 6, bone.darkened(0.15))
	for i in range(1, 8):
		var top: Vector3 = spine[i]
		_limb(st, [top + Vector3(0, 0.6, 0), top + Vector3(0, 4.2, 0) - along * 1.6], [0.9, 0.0], 4, bone)   # (a spike of the backbone)
		for sg: float in [-1.0, 1.0]:
			var wide: float = [0.0, 8.5, 11.0, 12.5, 12.5, 11.5, 9.5, 7.0][i]
			var broken := (i == 5 and sg < 0.0) or (i == 2 and sg > 0.0)
			var pts := []
			var radii := []
			var n := 5 if low else 6
			for q in n + 1:
				var t := float(q) / n
				var y := lerpf(top.y, base.y - 2.0, pow(t, 1.25))
				var x := wide * sin(minf(t * 1.12, 1.0) * PI * 0.62) * 1.06
				if broken and t > 0.45:
					break
				pts.append(Vector3(top.x, y, top.z) + side * sg * x + along * t * 2.5)
				radii.append(lerpf(0.95, 0.5, t))
			if broken:
				radii[-1] = 0.0
			_limb(st, pts, radii, 4 if low else 5, bone, stain)


# Rubble by the ruin, on the burnt land and on the plain.
static func _boulders(st: SurfaceTool, land: Land, rng: RandomNumberGenerator, low: bool) -> void:
	for i in 30 if low else 56:
		var a := deg_to_rad(rng.randf_range(-165.0, 40.0) if i % 3 else rng.randf_range(-155.0, -122.0))
		var d := Vector2.from_angle(a)
		var r: float = land.half / maxf(absf(d.x), absf(d.y)) + 9.0 + pow(rng.randf(), 1.6) * 80.0
		if r > land.cliff(a) - 6.0:
			continue
		var at := Vector3(d.x * r, 0, d.y * r)
		var t := -at.z - land.half
		if t > 0.0 and t < land.river_len() and absf(at.x - land.river_x(t)) < land.river_w(t) * 2.0 + 5.0:
			continue
		at.y = land.ground(at.x, at.z)
		var s := rng.randf_range(0.7, 2.6)
		var hk := land.hell(at.x, at.z)
		var col := Color(0.3, 0.27, 0.25).lerp(Color(0.13, 0.1, 0.095), smoothstep(0.1, 0.6, hk))
		_rock(st, at, s, rng, col)


# The crags in the south east (the map's own border there is a pale cliff): stacks of split rock on a rise, sooty on the
# side toward hell.
static func _crags(st: SurfaceTool, land: Land, low: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 9
	# [along east, along south, radius, height]
	for e: Array in [[0, 0, 19, 29], [-19, 13, 14, 19], [17, -13, 14, 24], [-9, -23, 10, 15], [23, 14, 13, 19], [-33, 2, 9, 10], [34, -27, 11, 16], [5, 28, 9, 11]]:
		var c := land.out(CRAGS) + Vector2(e[0], e[1])
		var tiers := 3 if low else 5
		var r: float = e[2]
		var y := land.ground(c.x, c.y) - 5.0
		var col := Color(0.47, 0.44, 0.4).lerp(Color(0.24, 0.2, 0.19), smoothstep(-20.0, 30.0, float(e[0]) - float(e[1])))
		var at := Vector3(c.x, y, c.y)
		for t in tiers:
			var h: float = (float(e[3]) + (5.0 if t == 0 else 0.0)) / tiers * rng.randf_range(0.7, 1.3)
			var n := 7
			var rot := rng.randf() * TAU
			var lo := []
			var hi := []
			for q in n:
				var a := rot + TAU * (q + rng.randf_range(-0.28, 0.28)) / n
				var o := Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.82, 1.14)
				lo.append(at + o)
				hi.append(at + o * rng.randf_range(0.66, 0.96) + Vector3(0, h * rng.randf_range(0.55, 1.3), 0))
			var mid := at + Vector3(rng.randf_range(-0.3, 0.3) * r, h * (1.1 if t < tiers - 1 else 1.9), rng.randf_range(-0.3, 0.3) * r)
			for q in n:
				var q1 := (q + 1) % n
				var out: Vector3 = (lo[q] as Vector3) + (lo[q1] as Vector3) - at * 2.0
				var shade := col.darkened(rng.randf_range(0.0, 0.16) + 0.05 * (t % 2))
				HS._ftri(st, lo[q], lo[q1], hi[q1], out, shade)
				HS._ftri(st, lo[q], hi[q1], hi[q], out, shade.darkened(0.04))
				HS._ftri(st, hi[q], hi[q1], mid, Vector3.UP * r, col.lightened(0.05))
			var off := 0.12 if low else 0.22   # (never out over the tier below: that reads as a lump in the air)
			at += Vector3(rng.randf_range(-off, off) * r, h * 0.7, rng.randf_range(-off, off) * r)
			r *= rng.randf_range(0.58, 0.72) if low else rng.randf_range(0.64, 0.8)


static func _rock(st: SurfaceTool, at: Vector3, s: float, rng: RandomNumberGenerator, col: Color) -> void:
	var top := at + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.7, 1.1), rng.randf_range(-0.2, 0.2)) * s
	var ring := []
	var foot := []
	for q in 5:
		var a := TAU * (q + rng.randf_range(-0.25, 0.25)) / 5.0
		var o := Vector3(cos(a), 0, sin(a)) * s
		ring.append(at + o * rng.randf_range(0.6, 0.85) + Vector3(0, s * rng.randf_range(0.35, 0.7), 0))
		foot.append(at + o * rng.randf_range(0.95, 1.2) - Vector3(0, s * 0.4 + 0.3, 0))
	for q in 5:
		var q1 := (q + 1) % 5
		var out: Vector3 = (ring[q] as Vector3) + (ring[q1] as Vector3) - at * 2.0
		HS._fquad(st, foot[q], foot[q1], ring[q1], ring[q], out, col)
		HS._ftri(st, ring[q], ring[q1], top, Vector3.UP * 2.0 + out * 0.2, col.lightened(0.05))


# ---------------------------------------------------------------- the medieval side

const PLASTER := Color(0.8, 0.72, 0.58)
const TIMBER := Color(0.2, 0.13, 0.09)
const STONE := Color(0.45, 0.42, 0.39)

# A panel on a wall from `a` to `b` (at its foot): x0..x1 of its length, y0..y1 m up, `lift` m out.
static func _panel(st: SurfaceTool, a: Vector3, b: Vector3, out: Vector3, x0: float, x1: float, y0: float, y1: float, col: Color, lift := 0.12) -> void:
	var p0 := a.lerp(b, x0) + out * lift
	var p1 := a.lerp(b, x1) + out * lift
	HS._fquad(st, p0 + Vector3(0, y0, 0), p1 + Vector3(0, y0, 0), p1 + Vector3(0, y1, 0), p0 + Vector3(0, y1, 0), out, col)


# A half-timbered house: stone foot, plaster and beams, a steep roof, a chimney, some windows lit.
static func _cottage(st: SurfaceTool, at: Vector3, yaw: float, w: float, d: float, h: float, roof: Color, rng: RandomNumberGenerator) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var c := [at - bs.x * w - bs.z * d, at + bs.x * w - bs.z * d, at + bs.x * w + bs.z * d, at - bs.x * w + bs.z * d]
	var outs := [-bs.z, bs.x, bs.z, -bs.x]
	var peak := h + d * 1.25
	var wall := PLASTER.lerp(Color(0.7, 0.55, 0.4), rng.randf() * 0.6)
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var o: Vector3 = outs[i]
		HS._fquad(st, a - Vector3(0, 4, 0), b - Vector3(0, 4, 0), b + Vector3(0, h, 0), a + Vector3(0, h, 0), o, wall)
		_panel(st, a, b, o, 0.0, 1.0, -4.0, 0.9, STONE.darkened(0.1))
		_panel(st, a, b, o, 0.0, 1.0, h * 0.52, h * 0.52 + 0.35, TIMBER)
		for x: float in ([0.0, 0.31, 0.63, 0.94] if i % 2 == 0 else [0.0, 0.47, 0.94]):
			_panel(st, a, b, o, x, x + 0.06, 0.9, h, TIMBER, 0.2)
		for q in 2:   # the windows
			var x := 0.13 + q * 0.5
			var lit := rng.randf() < 0.45
			_panel(st, a, b, o, x, x + 0.13, h * 0.62, h * 0.9, HS._glow(Color(0.9, 0.6, 0.25), 0.55) if lit else Color(0.1, 0.1, 0.13), 0.26)
	var r0 := at - bs.x * (w + 0.5) + Vector3(0, peak, 0)
	var r1 := at + bs.x * (w + 0.5) + Vector3(0, peak, 0)
	for sg: float in [-1.0, 1.0]:
		var e0 := at - bs.x * (w + 0.5) + bs.z * (d + 0.7) * sg + Vector3(0, h - 0.7, 0)
		var e1 := at + bs.x * (w + 0.5) + bs.z * (d + 0.7) * sg + Vector3(0, h - 0.7, 0)
		HS._fquad(st, e0, e1, r1, r0, bs.z * sg + Vector3(0, 0.8, 0), roof.darkened(0.08 if sg > 0.0 else 0.0))
		var g := at + bs.x * w * sg
		HS._ftri(st, g - bs.z * d + Vector3(0, h, 0), g + bs.z * d + Vector3(0, h, 0), g + Vector3(0, peak - 0.3, 0), bs.x * sg, wall.darkened(0.06))
	HS._box(st, at + bs.x * w * 0.55 + bs.z * d * 0.4 + Vector3(0, peak - 0.2, 0), Vector3(0.55, 1.5, 0.55), STONE.darkened(0.2), yaw)


static func _village(st: SurfaceTool, land: Land, rng: RandomNumberGenerator, low: bool) -> void:
	var c := land.out(VILLAGE)
	var face := atan2(-c.x, -c.y)   # (its fronts to the map)
	var roofs := [Color(0.36, 0.19, 0.13), Color(0.27, 0.2, 0.17), Color(0.5, 0.39, 0.2), Color(0.3, 0.17, 0.15)]
	# [across, back (toward the hill), turn, half width, half depth, wall height]
	var homes := [[-26, -10, 0.2, 5, 3.4, 5], [-14, -15, -0.15, 4.4, 3.2, 4.6], [-15, 2, 0.5, 4.6, 3.2, 4.4], [-31, 6, 0.9, 5, 3.4, 4.6], [13, -14, 0.1, 5.2, 3.5, 6.4],
			[27, -8, -0.3, 4.6, 3.3, 4.6], [16, 3, -0.6, 4.2, 3, 4.4], [33, 9, -0.8, 5, 3.4, 5], [-4, 17, 0.0, 5.4, 3.6, 6.2], [-22, 21, 0.35, 4.6, 3.2, 4.6], [21, 21, -0.25, 4.8, 3.3, 5]]
	var bs := Basis(Vector3.UP, face)
	for i in homes.size():
		if low and i % 3 == 1:
			continue
		var e: Array = homes[i]
		var p := Vector3(c.x, 0, c.y) + bs.x * float(e[0]) - bs.z * float(e[1])
		p.y = land.ground(p.x, p.z) + 0.3
		_cottage(st, p, face + float(e[2]) + (PI * 0.5 if i % 4 == 2 else 0.0), e[3], e[4], e[5], roofs[i % 4], rng)
	# the church: a nave, a tower and a slim spire with a small gold cross (all there is of the angels out here)
	var at := Vector3(c.x, 0, c.y) - bs.z * 3.0 + bs.x * 1.0
	at.y = land.ground(at.x, at.z) + 0.3
	_cottage(st, at + bs.x * 9.0, face, 7.5, 4.2, 7.0, Color(0.23, 0.22, 0.27), rng)
	var pale := Color(0.72, 0.69, 0.64)
	HS._box(st, at + Vector3(0, 7.0, 0), Vector3(2.9, 11.0, 2.9), pale, face)
	HS._box(st, at + Vector3(0, 18.4, 0), Vector3(3.3, 0.5, 3.3), pale.darkened(0.2), face)
	HS._prism(st, at + Vector3(0, 18.9, 0), 4.0, 0.0, 12.5, 4, Color(0.25, 0.23, 0.29), -face + PI / 4.0)
	for i in 2:
		HS._box(st, at + bs.z * 2.95 * (1 if i == 0 else 0) + bs.x * 2.95 * i + Vector3(0, 14.6, 0), Vector3(0.75, 1.7, 0.12) if i == 0 else Vector3(0.12, 1.7, 0.75), Color(0.13, 0.12, 0.15), face)
	HS._box(st, at + Vector3(0, 32.2, 0), Vector3(0.16, 1.5, 0.16), HS._glow(Color(0.95, 0.75, 0.3), 0.25), face)
	HS._box(st, at + Vector3(0, 32.6, 0), Vector3(0.8, 0.16, 0.16), HS._glow(Color(0.95, 0.75, 0.3), 0.25), face)
	# the windmill on the rise beside it
	var m := Vector3(c.x, 0, c.y) + bs.x * 62.0 - bs.z * 26.0
	m.y = land.ground(m.x, m.z) - 1.5
	HS._prism(st, m, 5.2, 3.4, 15.5, 8, PLASTER.darkened(0.08))
	HS._prism(st, m + Vector3(0, 15.5, 0), 4.1, 0.0, 4.4, 8, Color(0.28, 0.18, 0.13))
	var hub := m + bs.z * 4.6 + Vector3(0, 14.6, 0)
	HS._box(st, hub - bs.z * 0.8, Vector3(0.5, 0.5, 1.2), TIMBER, face)
	for i in 4:
		var a := PI * 0.5 * i + 0.38
		var u := bs.x * cos(a) + Vector3(0, sin(a), 0)
		var v := bs.x * -sin(a) + Vector3(0, cos(a), 0)
		for sg: float in [-1.0, 1.0]:   # (sail and spar, seen from both sides)
			HS._fquad(st, hub + u * 1.6, hub + u * 11.5, hub + u * 11.5 + v * 2.3, hub + u * 1.6 + v * 2.3, bs.z * sg, Color(0.75, 0.68, 0.55) if sg > 0.0 else Color(0.5, 0.45, 0.38))
			HS._fquad(st, hub - v * 0.35 + bs.z * 0.15 * sg, hub + u * 12.0 - v * 0.35 + bs.z * 0.15 * sg, hub + u * 12.0 + v * 0.1 + bs.z * 0.15 * sg, hub + v * 0.1 + bs.z * 0.15 * sg, bs.z * sg, TIMBER)


# A run of castle wall from `a` to `b` (feet), its top broken: each stretch at its own height, battlements where it stands.
static func _wall(st: SurfaceTool, a: Vector3, b: Vector3, tops: Array, thick: float, col: Color) -> void:
	var dir := (b - a)
	dir.y = 0.0
	var len := dir.length()
	dir /= len
	var yaw := atan2(-dir.z, dir.x)
	var n := tops.size()
	for i in n:
		var h: float = tops[i]
		if h <= 0.0:
			continue
		var m := a.lerp(b, (i + 0.5) / n)
		HS._box(st, m + Vector3(0, h * 0.5 - 3.0, 0), Vector3(len / n * 0.5, h * 0.5 + 3.0, thick + 0.02 * (i % 2)), col.darkened(0.05 * (i % 3)), yaw)
		if h > 9.0:
			for q in 2:
				HS._box(st, m + dir * len / n * (q - 0.5) * 0.5 + Vector3(0, h + 0.8, 0), Vector3(len / n * 0.13, 0.85, thick), col, yaw)


# The ruined castle on its ridge: a broken curtain wall, a gatehouse, a split keep and a round tower, black with old fire
# on the side toward hell, a torn red banner still up.
static func _castle(st: SurfaceTool, land: Land, rng: RandomNumberGenerator, low: bool) -> void:
	var c2 := land.out(CASTLE)
	var face := atan2(-c2.x, -c2.y)
	var bs := Basis(Vector3.UP, face)
	var c := Vector3(c2.x, land.ground(c2.x, c2.y), c2.y)
	var col := Color(0.4, 0.36, 0.34)
	var burnt := Color(0.2, 0.165, 0.155)
	var p := func(x: float, z: float) -> Vector3: return c + bs.x * x + bs.z * z
	_wall(st, p.call(-25.0, 17.0), p.call(-5.0, 19.0), [10.5, 10.5, 7.0, 10.0], 1.4, col)
	_wall(st, p.call(5.0, 19.0), p.call(26.0, 15.0), [10.0, 8.5, 4.0, 2.0, 6.5], 1.4, burnt)
	_wall(st, p.call(-25.0, 17.0), p.call(-23.0, -16.0), [10.5, 9.5, 10.5, 6.0], 1.4, col.darkened(0.1))
	_wall(st, p.call(26.0, 15.0), p.call(24.0, -16.0), [6.5, 3.0, 9.5, 9.5], 1.4, burnt)
	if not low:
		_wall(st, p.call(-23.0, -16.0), p.call(24.0, -16.0), [6.0, 10.5, 10.5, 8.0, 9.5], 1.4, col.darkened(0.15))
	# the gatehouse: two stout towers, the arch between them dark
	for sg: float in [-1.0, 1.0]:
		var t: Vector3 = p.call(5.2 * sg, 19.5)
		HS._box(st, t + Vector3(0, 5.0, 0), Vector3(2.7, 9.0 if sg < 0.0 else 7.4, 3.0), col if sg < 0.0 else burnt, face)
		if sg < 0.0:
			for q in 4:
				HS._box(st, t + bs.x * (1.9 if q % 2 else -1.9) + bs.z * (2.2 if q < 2 else -2.2) + Vector3(0, 14.8, 0), Vector3(0.7, 0.9, 0.7), col, face)
	HS._box(st, (p.call(0.0, 19.5) as Vector3) + Vector3(0, 8.6, 0), Vector3(2.7, 1.6, 2.0), col.darkened(0.1), face)
	HS._box(st, (p.call(0.0, 18.0) as Vector3) + Vector3(0, 3.4, 0), Vector3(2.7, 4.0, 0.4), Color(0.05, 0.04, 0.045), face)
	# the keep, one corner of it fallen in
	var k: Vector3 = p.call(-6.0, -3.0)
	HS._box(st, k + Vector3(0, 8.0, 0), Vector3(7.5, 12.0, 6.5), col, face)
	HS._box(st, k - bs.x * 3.6 + Vector3(0, 23.0, 0), Vector3(3.9, 3.0, 6.5), col.darkened(0.04), face)
	HS._box(st, k + bs.x * 2.4 - bs.z * 3.4 + Vector3(0, 21.6, 0), Vector3(2.1, 1.6, 3.1), col.darkened(0.1), face)
	for q in 3:
		HS._box(st, k - bs.x * (6.6 - q * 2.8) + bs.z * 5.7 + Vector3(0, 26.9, 0), Vector3(0.8, 0.95, 0.8), col, face)
	for q in 6:   # its windows, two of them glowing: something still lives there
		var lit := q in [1, 5]
		HS._box(st, k + bs.x * [-4.6, 0.0, 4.6][q % 3] + bs.z * 6.5 + Vector3(0, 8.0 if q < 3 else 15.5, 0), Vector3(0.6, 1.4, 0.12),
				HS._glow(Color(0.8, 0.3, 0.1), 0.75) if lit else Color(0.05, 0.045, 0.05), face)
	# the round tower, burnt and split down one side
	var t2: Vector3 = p.call(17.0, 2.0)
	HS._prism(st, t2 - Vector3(0, 4, 0), 5.4, 4.8, 21.0, 9, burnt)
	for q in 9:
		var a := TAU * q / 9.0
		var h: float = [7.0, 6.0, 7.0, 4.2, 1.5, 0.0, 0.0, 2.5, 5.0][q]
		if h > 0.0:
			HS._box(st, t2 + Vector3(cos(a) * 4.3, 17.0 + h * 0.5, sin(a) * 4.3), Vector3(0.6, h * 0.5, 1.62), burnt.darkened(0.08 * (q % 2)), -a)
	# the banner
	var top := k - bs.x * 3.6 + Vector3(0, 26.0, 0)
	HS._box(st, top + Vector3(0, 5.0, 0), Vector3(0.16, 5.0, 0.16), TIMBER, face)
	for sg: float in [-1.0, 1.0]:
		var red := Color(0.55, 0.07, 0.06).darkened(0.0 if sg > 0.0 else 0.25)
		HS._ftri(st, top + Vector3(0, 9.7, 0), top + Vector3(0, 6.2, 0), top + bs.x * 6.5 + Vector3(0, 8.8, 0), bs.z * sg, red)
		HS._ftri(st, top + Vector3(0, 6.2, 0), top + bs.x * 4.3 + Vector3(0, 6.6, 0), top + bs.x * 2.4 + Vector3(0, 8.9, 0), bs.z * sg, red)
	# stones fallen down the slope
	for q in 8 if low else 16:
		var a := rng.randf() * TAU
		var at := c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(28.0, 46.0)
		at.y = land.ground(at.x, at.z)
		_rock(st, at, rng.randf_range(0.9, 2.4), rng, col.darkened(rng.randf() * 0.3))


# ---------------------------------------------------------------- the road

# The gravel road on from its last piece: the first stretch in the same gravel (ground_block.gd's own, the map's tint),
# behind the hedge and the trees; from there on in its colour, in the mesh of everything else, so it keeps the haze of the
# land it runs through (the gravel's is the game's own fog, which glows round the sun).
const GRAVEL_TO := 20.0     # m past the edge
const GRAVEL_FAR := Color(0.52, 0.43, 0.38)

static func _road(n: Node3D, far: SurfaceTool, land: Land) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2(60, 60))
	var L := PackedVector3Array()
	var on_land := []   # (how far each point has come down onto the land as drawn: 0 at the map, 1 past the gravel)
	for i in land.road.size():
		L.append(land.road[i])
		on_land.append(smoothstep(6.0, GRAVEL_TO, land.past(land.road[i].x, land.road[i].z)))
		if i + 1 < land.road.size() and on_land[i] >= 1.0:   # (short steps, or the hill comes through between two)
			L.append(land.road[i].lerp(land.road[i + 1], 0.5))
			on_land.append(1.0)
	var row := []
	for i in L.size():
		var dir := L[mini(i + 1, L.size() - 1)] - L[maxi(i - 1, 0)]
		dir.y = 0.0
		var side := Vector3(-dir.z, 0, dir.x).normalized()
		if i == 0:
			side = Vector3(-1, 0, 0) * 1.414   # (cut off square to the map's edge, not across the road)
		var w := ROAD_HALF + 0.16 * sin(i * 2.3)
		var e := []
		for x: float in [-1.0, -0.82, 0.0, 0.82, 1.0]:   # (a little crown to it, its edges sunk in the grass)
			var at := L[i] + side * w * x
			var k: float = on_land[i]
			if k > 0.0:
				at.y = lerpf(at.y, land.ground(at.x, at.z) + 0.3, k)
			e.append(at + Vector3(0, lerpf(-0.55, -1.3, k) if absf(x) > 0.9 else (0.0 if x != 0.0 else 0.06), 0))
		row.append(e)
	for i in row.size() - 1:
		var near := land.past(L[i].x, L[i].z) < GRAVEL_TO
		var to := st if near else far
		for q in 4:
			for tri in [[row[i][q], row[i + 1][q], row[i + 1][q + 1]], [row[i][q], row[i + 1][q + 1], row[i][q + 1]]]:
				to.set_normal(Vector3.UP)
				if near:
					to.set_uv(Vector2.ZERO)
				else:
					to.set_color(GRAVEL_FAR.darkened(0.12 if q in [0, 3] else 0.03))
				HS._tri(to, tri[0], tri[1], tri[2], Vector3.UP)
	st.index()
	_mesh(n, "Road", st.commit(), GroundBlock._mat("gravel", Graphics.quality, ROAD_TINT))


# ---------------------------------------------------------------- trees

static var _trees := {}


# Trees for the distance, light enough to have hundreds: "fir" (star-shaped skirts), "oak" (lumpy crown), "dead" (bare,
# burnt limbs). About 5 m tall at size 1.
static func _tree(kind: String, low: bool) -> ArrayMesh:
	var key := kind + ("_low" if low else "")
	if _trees.has(key):
		return _trees[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(0.0, 1.3))
	st.set_uv2(Vector2.ZERO)
	var bark := Color(0.2, 0.14, 0.1)
	if kind == "fir":
		_limb(st, [Vector3(0, -0.6, 0), Vector3(0, 1.4, 0)], [0.17, 0.13], 3, bark)
		var tiers := 3 if low else 4
		var pts := 6 if low else 8
		for t in tiers:
			var f := float(t) / tiers
			var y := 0.75 + f * 3.3
			var r := 1.45 * (1.0 - f * 0.78)
			var tip := Vector3(0, y + (2.1 if low else 1.75) * (1.0 - f * 0.25), 0)
			for q in pts:
				var e := []
				for j in 2:
					var a := TAU * (q + j) / pts + t * 0.5
					var o := (q + j) % 2 == 0
					e.append(Vector3(cos(a) * r * (1.0 if o else 0.7), y - (0.22 if o else 0.0), sin(a) * r * (1.0 if o else 0.7)))
				var out: Vector3 = (e[0] + e[1]) * 0.5 + Vector3(0, 0.4, 0)
				var tri := [e[0], e[1], tip]
				if ((e[1] as Vector3) - (e[0] as Vector3)).cross(tip - (e[0] as Vector3)).dot(out - Vector3(0, y, 0)) > 0.0:
					tri = [e[1], e[0], tip]
				for v: Vector3 in tri:
					st.set_color(Color(0.15, 0.27, 0.13) if v == tip else Color(0.07, 0.15, 0.075))
					st.add_vertex(v)
	elif kind == "oak":
		_limb(st, [Vector3(0, -0.6, 0), Vector3(0, 2.2, 0)], [0.26, 0.17], 4, bark)
		for b: Array in [[Vector3(0, 3.0, 0), 1.65], [Vector3(1.0, 2.5, 0.4), 1.1], [Vector3(-0.85, 2.7, -0.6), 1.15]]:
			_crown(st, b[0], b[1], 5 if low else 6, 3)
	else:
		var burnt := Color(0.1, 0.075, 0.07)
		_limb(st, [Vector3(0, -0.6, 0), Vector3(0.12, 1.7, 0), Vector3(-0.1, 3.3, 0.15), Vector3(0.35, 5.0, 0.1)], [0.27, 0.19, 0.12, 0.0], 4, burnt)
		for b: Array in [[1.5, 0.4, 1.7, 1.5], [2.0, 2.5, 1.9, 1.7], [2.6, 4.6, 1.5, 1.3], [3.1, 1.4, 1.1, 1.3], [3.5, 3.6, 0.9, 1.0]]:
			if low and b[0] > 3.0:
				continue
			var d := Vector3(cos(b[1]), 0, sin(b[1]))
			var from := Vector3(0.05, b[0], 0.05)
			_limb(st, [from, from + d * float(b[2]) * 0.6 + Vector3(0, float(b[3]) * 0.3, 0), from + d * float(b[2]) + Vector3(0, b[3], 0)], [0.1, 0.07, 0.0], 3, burnt)
	st.generate_normals()
	st.index()
	_trees[key] = st.commit()
	return _trees[key]


# One lump of an oak's crown: dark underneath, light on top.
static func _crown(st: SurfaceTool, c: Vector3, r: float, sides: int, rings: int) -> void:
	var at := func(i: int, q: int) -> Vector3:
		var la := lerpf(-1.1, PI * 0.5, float(i) / rings)
		var a := TAU * (q % sides) / sides + i * 0.45
		var w := 1.0 + 0.16 * sin(a * 3.0 + i * 1.7)
		return c + Vector3(cos(la) * cos(a) * w, sin(la) * 0.88, cos(la) * sin(a) * w) * r
	for i in rings:
		for q in sides:
			var quad := [at.call(i, q), at.call(i, q + 1), at.call(i + 1, q + 1), at.call(i + 1, q)]
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if i < rings - 1 else [[0, 1, 2]]):
				var a: Vector3 = quad[t[0]]
				var b: Vector3 = quad[t[1]]
				var e: Vector3 = quad[t[2]]
				var order := [a, b, e]
				if (b - a).cross(e - a).dot(a + b + e - c * 3.0) > 0.0:
					order = [a, e, b]
				for v: Vector3 in order:
					st.set_color(Color(0.1, 0.17, 0.06).lerp(Color(0.27, 0.36, 0.13), clampf((v.y - c.y) / r * 0.55 + 0.45, 0.0, 1.0)))
					st.add_vertex(v)


static func _plant(n: Node3D, nm: String, kind: String, spots: Array, low: bool, haze) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tree(kind, low)
	mm.instance_count = spots.size()
	var put := []
	var put_in := MultiFill.of(mm)
	for i in spots.size():
		var s: Array = spots[i]
		put.append(Transform3D(Basis(Vector3.UP, s[2]).scaled(Vector3(s[1], float(s[1]) * float(s[3]), s[1])), s[0]))
		put_in.set_instance_transform(i, put[i])
		put_in.set_instance_color(i, s[4])
	put_in.done()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = _tree_mat(haze)
	mmi.set_meta("spots", put)   # (for the tests: without a window the engine keeps no places for a MultiMesh)
	n.add_child(mmi)


static func _tree_mat(haze) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("tree", "shader_type spatial;\nrender_mode specular_disabled, cull_disabled, diffuse_lambert;" + FOG_VARS + """
void fragment() {
	ALBEDO = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));   // (at a tree's tip the edge of a pixel can fall outside its triangle)
	NORMAL = dot(NORMAL, NORMAL) > 0.01 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	ROUGHNESS = 1.0;
""" + FOG + "}\n")
	haze.mats.append([m, 1.0])
	return m


# Woods in clumps over the green country, thickest along the road; hedgerow trees among the fields; burnt trees where the
# green gives out.
static func _woods(n: Node3D, land: Land, rng: RandomNumberGenerator, low: bool, haze) -> void:
	var firs := []
	var oaks := []
	var dead := []
	var want_f := 212
	var want_o := 70
	var want_d := 34
	var village := land.out(VILLAGE)
	var castle := land.out(CASTLE)
	for tries in 9000:
		if firs.size() >= want_f and oaks.size() >= want_o and dead.size() >= want_d:
			break
		var a := rng.randf() * TAU
		var dir := Vector2.from_angle(a)
		var past := 9.0 + 250.0 * pow(rng.randf(), 1.5)
		var p := dir * (land.half / maxf(absf(dir.x), absf(dir.y)) + past)
		var pick := rng.randf()
		var size := rng.randf_range(1.5, 2.7)
		var yaw := rng.randf() * TAU
		var tall := rng.randf_range(0.85, 1.25)
		var shade := rng.randf_range(0.75, 1.15)
		var hk := land.hell(p.x, p.y)
		if p.distance_to(land.out(CRAGS)) < 46.0 and pick > 0.25:
			continue
		var seen: Vector2 = p - (ROAD_VIEW[0] as Vector2) * land.k
		if seen.length() < 150.0 and absf(rad_to_deg(angle_difference(seen.angle(), deg_to_rad(ROAD_VIEW[1])))) < 2.6:
			continue
		if p.distance_to(village) < 47.0 or p.distance_to(castle) < 36.0:
			continue
		if p.x > 0.0 and p.y > 0.0 and land.road_near(p).x < 4.6 + size:
			continue
		if hk > 0.12:
			if hk < 0.75 and past < 130.0 and dead.size() < want_d and pick < 0.5:
				dead.append([Vector3(p.x, land.ground(p.x, p.y), p.y), size * 0.85, yaw, tall, Color(shade, shade, shade)])
			continue
		var w := _wooded(land, p.x, p.y)
		if w < 0.06 and pick > 0.05:   # (a few stand alone in the fields)
			continue
		var h := land.ground(p.x, p.y)
		var fir := land.fine.get_noise_2d(p.x * 0.4, p.y * 0.4) + (pick - 0.5) * 0.7 > -0.16 and w > 0.06
		if fir and firs.size() < want_f:
			firs.append([Vector3(p.x, h, p.y), size, yaw, tall, Color(shade, shade, shade * 0.95)])
		elif not fir and oaks.size() < want_o:
			oaks.append([Vector3(p.x, h, p.y), size * 0.95, yaw, 0.9 + (tall - 0.85) * 0.5, Color(shade * 1.08, shade, shade * 0.85)])
	for l: Array in [["Firs", "fir", firs], ["Oaks", "oak", oaks], ["DeadTrees", "dead", dead]]:
		var spots: Array = l[2]
		if low:   # (every other one, in the same places)
			spots = []
			for i in range(0, (l[2] as Array).size(), 2):
				spots.append(l[2][i])
		_plant(n, l[0], l[1], spots, low, haze)


# ---------------------------------------------------------------- the air

# Hell's glow on the sky's edge: a band behind the far mountains, fading out upward and to both sides.
static func _sky_glow(n: Node3D, low: bool, haze) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 16 if low else 28
	for i in cols:
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			for e: int in tri:
				var u := i + (1 if e in [1, 2] else 0)
				var v := 1.0 if e in [2, 3] else 0.0
				var off := lerpf(-104.0, 104.0, float(u) / cols)
				var a := deg_to_rad(HELL_AT + off)
				st.set_uv(Vector2(1.0 - smoothstep(38.0, 104.0, absf(off)), v))
				st.add_vertex(Vector3(cos(a) * 1300.0, lerpf(-60.0, 720.0, v), sin(a) * 1300.0))
	var m := ShaderMaterial.new()
	m.shader = _shader("glow", GLOW_SHADER)
	m.render_priority = -10   # (before anything else see-through)
	_mesh(n, "SkyGlow", st.commit(), m)
	haze.mats.append([m, 1.0])


static func _embers(n: Node3D, land: Land, rng: RandomNumberGenerator) -> void:
	var count := 90 if Graphics.quality >= 2 else 50
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	var put := []
	var put_in := MultiFill.of(mm)
	for i in count:
		var t := lerpf(10.0, land.river_len(), rng.randf())
		var at := Vector3(land.river_x(t) + rng.randf_range(-1, 1) * land.river_w(t), land.river_y(t), -(land.half + EDGE) - t)
		if i % 4 == 0:   # (the rest over the two pools)
			var f: Array = land.flats[(i / 4) % 2]
			at = Vector3((f[0] as Vector2).x + rng.randf_range(-9, 9), 2.0, (f[0] as Vector2).y + rng.randf_range(-9, 9))
		put.append(Transform3D(Basis(), at))
		put_in.set_instance_transform(i, put[i])
		put_in.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(7.0, 14.0), rng.randf_range(14.0, 34.0), rng.randf_range(0.16, 0.36)))
	put_in.done()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Embers"
	mmi.set_meta("spots", put)
	mmi.multimesh = mm
	mmi.extra_cull_margin = 36.0   # (they rise out of the box their spots make)
	var m := ShaderMaterial.new()
	m.shader = _shader("ember", EMBER_SHADER.replace("//FOG", ""))
	mmi.material_override = m
	n.add_child(mmi)
