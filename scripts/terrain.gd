# Hills under a map (Ted, Dec 2: "What if I don't want to always have a flat playing field to start? ... some map
# 'templates' that have built-in ground texture, and elevation changes ... a few types of biomes ... gradual hills /
# lumps, or, if it's a mountainous background, we could have some steeper ones, but it needs to remain playable",
# and: "Heaven's Gate", "some kind of body of water - a beach, a lake, a big river").
#
# A map may carry "terrain": {"biome": name, "seed": int, "step": metres between heights, "n": heights per side,
# "h": the heights (base64 of 16-bit centimetres, row = z, column = x, centred on the map), "water": level or absent}.
# The heights are stored, not re-made from the seed, so a map looks the same on every computer and can be shaped
# by hand later. make() builds the ground: one mesh, painted by slope and height for its biome with the same
# surfaces as the ground blocks (grass, soil, gravel, sand, cinders, brimstone, lava), a HeightMapShape3D to walk
# on, and still water where there is a lake or river (wading depth: you walk through it).
extends RefCounted

const GroundBlock = preload("res://scripts/ground_block.gd")

const BIOMES := {
	"meadow": "Meadow: rolling green hills",
	"highlands": "Highlands: steep hills and crags",
	"snowfield": "Snowfield: drifts and rocky knolls",
	"dunes": "Desert dunes",
	"hell": "Hell wastes: ash, brimstone and lava pits",
	"heaven": "Heaven's Gate: cloud hills",
	"lake": "Lakeside: a lake with a sandy beach",
	"river": "River valley: a wide shallow river",
}
const _BIOME_ID := {"meadow": 0, "highlands": 1, "snowfield": 2, "dunes": 3, "hell": 4, "heaven": 5, "lake": 6, "river": 7}
const MAX_N := 161             # heights per side at most (a big map gets a coarser step)
const CLEAR := 5.0             # the middle stays gentle for this far (the starts and the shrine usually go there)
const WALL_BAND := 5.0         # ...and the ground comes back to level this far inside the walls


# ---- making a template ----

static func generate(biome: String, half: float, seed := 1) -> Dictionary:
	if not BIOMES.has(biome):
		biome = "meadow"
	var span := half * 2.0 + 6.0   # (a little past the walls, so nothing shows under them)
	var step := maxf(1.0, span / float(MAX_N - 1))
	var n := mini(MAX_N, ceili(span / step) + 1)
	var o := -(n - 1) * step * 0.5
	var fn := FastNoiseLite.new()
	fn.seed = seed
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.fractal_type = FastNoiseLite.FRACTAL_FBM
	fn.fractal_octaves = 4
	var amp := 2.0
	var slope := 0.45      # steepest rise per metre allowed (playable: about 24 degrees here, 37 in the highlands)
	var water := -999.0
	match biome:
		"meadow":
			fn.frequency = 1.0 / 34.0
			amp = 3.4
		"highlands":
			fn.frequency = 1.0 / 30.0
			fn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			amp = 7.5
			slope = 0.75
		"snowfield":
			fn.frequency = 1.0 / 32.0
			amp = 3.6
			slope = 0.55
		"dunes":
			fn.frequency = 1.0 / 26.0
			amp = 2.8
			slope = 0.5
		"hell":
			fn.frequency = 1.0 / 24.0
			fn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			amp = 3.4
			slope = 0.6
		"heaven":
			fn.frequency = 1.0 / 30.0
			amp = 2.8
			slope = 0.5
		"lake":
			fn.frequency = 1.0 / 40.0
			amp = 1.8
			water = -0.35
		"river":
			fn.frequency = 1.0 / 40.0
			amp = 2.0
			water = -0.35
	var warp := FastNoiseLite.new()
	warp.seed = seed + 101
	warp.frequency = 1.0 / 60.0
	var h := PackedFloat32Array()
	h.resize(n * n)
	var lake_at := Vector2(half * 0.45, -half * 0.35)
	var lake_r := minf(clampf(half * 0.38, 6.0, 40.0), lake_at.length() / 1.45)   # (never reaching the middle)
	for j in n:
		for i in n:
			var x := o + i * step
			var z := o + j * step
			var v := fn.get_noise_2d(x, z)   # (about -1..1)
			var y := 0.0
			match biome:
				"highlands", "hell":
					y = (v * 0.5 + 0.5) * amp - amp * 0.3   # (ridged: crests and crags)
				"dunes":
					# long ridges across the wind, bent by the noise
					var w := x * 0.8 + z * 0.35 + warp.get_noise_2d(x, z) * 14.0
					var crest := 1.0 - absf(fposmod(w / 11.0, 2.0) - 1.0)
					y = (pow(crest, 1.6) * 1.0 + v * 0.45) * amp
				"heaven":
					y = (absf(v) * 1.4 + v * 0.3) * amp   # (billows)
				"lake", "river":
					y = v * amp + amp * 0.3
				_:
					y = v * amp
			# gentle in the middle, and level again by the walls
			var r := Vector2(x, z).length()
			var calm := smoothstep(CLEAR * 0.5, CLEAR * 1.6, r)
			var edge := minf(half - absf(x), half - absf(z))
			var walls := smoothstep(0.0, WALL_BAND, edge)
			y *= calm * walls
			# the water's bed is dug after the middle is levelled (a lake can come near the starts)
			var bed := 0.0
			if biome == "lake":
				bed = 1.0 - smoothstep(0.55, 1.3, Vector2(x, z).distance_to(lake_at) / lake_r + warp.get_noise_2d(x, z) * 0.35)
			elif biome == "river":
				var bend := sin(x / 17.0) * 6.0 + warp.get_noise_2d(x, 0.0) * 10.0
				bed = 1.0 - smoothstep(0.45, 1.6, absf(z - half * 0.3 - bend) / 5.0)
			if biome == "lake" or biome == "river":
				y = maxf(y, 0.08)   # (dry land stays above the beach: no sandy hollows far from the water)
			if bed > 0.0:
				y = lerpf(y, -1.15, bed * smoothstep(0.0, 2.0, edge))
			h[j * n + i] = y
	_relax(h, n, step, slope)
	var out := {"biome": biome, "seed": seed, "step": step, "n": n, "h": pack(h)}
	if water > -900.0:
		out["water"] = water
	return out


# No slope steeper than `slope` (rise per metre) anywhere: lower the high side and raise the low side, a few passes.
static func _relax(h: PackedFloat32Array, n: int, step: float, slope: float) -> void:
	var lim := slope * step
	for pass_i in 24:
		var moved := false
		for j in n:
			for i in n:
				var a := j * n + i
				for b in [a + 1 if i < n - 1 else -1, a + n if j < n - 1 else -1]:
					if b < 0:
						continue
					var d: float = h[b] - h[a]
					if absf(d) > lim:
						var fix := (absf(d) - lim) * 0.5 * signf(d)
						h[a] += fix
						h[b] -= fix
						moved = true
		if not moved:
			break


static func pack(h: PackedFloat32Array) -> String:
	var b := PackedByteArray()
	b.resize(h.size() * 2)
	for k in h.size():
		b.encode_s16(k * 2, clampi(roundi(h[k] * 100.0), -32000, 32000))
	return Marshalls.raw_to_base64(b)


static func unpack(t: Dictionary) -> PackedFloat32Array:
	var n := int(t.get("n", 0))
	var b := Marshalls.base64_to_raw(str(t.get("h", "")))
	var h := PackedFloat32Array()
	h.resize(n * n)
	if b.size() != n * n * 2:
		return h   # (damaged: flat)
	for k in n * n:
		h[k] = b.decode_s16(k * 2) / 100.0
	return h


# Is this map's terrain block sound? (MapData.clean keeps it only if so.)
static func valid(t) -> bool:
	if typeof(t) != TYPE_DICTIONARY or not BIOMES.has(t.get("biome")):
		return false
	var n = t.get("n")
	var step = t.get("step")
	if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or typeof(step) not in [TYPE_INT, TYPE_FLOAT] or typeof(t.get("h")) != TYPE_STRING:
		return false
	if int(n) < 2 or int(n) > MAX_N or float(step) < 0.5 or float(step) > 4.0:
		return false
	return Marshalls.base64_to_raw(t["h"]).size() == int(n) * int(n) * 2


# ---- reading heights ----

# The ground's height at (x, z) on the map (between the stored heights: the same two triangles the mesh and the
# collision use, so things stand exactly on it).
static func height_at(t: Dictionary, h: PackedFloat32Array, x: float, z: float) -> float:
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	var fx := clampf((x - o) / step, 0.0, n - 1.001)
	var fz := clampf((z - o) / step, 0.0, n - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var h00 := h[j * n + i]
	var h10 := h[j * n + i + 1]
	var h01 := h[(j + 1) * n + i]
	var h11 := h[(j + 1) * n + i + 1]
	# (split along the same diagonal as the mesh: 00 to 11)
	if u >= v:
		return h00 + (h10 - h00) * u + (h11 - h10) * v
	return h00 + (h11 - h01) * u + (h01 - h00) * v


# ---- the ground itself ----

static func make(t: Dictionary, snow := false, heights := PackedFloat32Array()) -> Node3D:
	var h := heights if heights.size() == int(t["n"]) * int(t["n"]) else unpack(t)
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	var root := Node3D.new()
	root.name = "Terrain"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n:
		for i in n:
			var a := j * n + i
			var hl := h[a - 1] if i > 0 else h[a]
			var hr := h[a + 1] if i < n - 1 else h[a]
			var hb := h[a - n] if j > 0 else h[a]
			var hf := h[a + n] if j < n - 1 else h[a]
			var nrm := Vector3((hl - hr) / (2.0 * step), 1.0, (hb - hf) / (2.0 * step)).normalized()
			st.set_normal(nrm)
			st.add_vertex(Vector3(o + i * step, h[a], o + j * step))
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			# (clockwise seen from above is Godot's front; the diagonal runs 00 to 11, as height_at assumes)
			for idx in [a, a + 1, a + n + 1, a, a + n + 1, a + n]:
				st.add_index(idx)
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = st.commit()
	mi.material_override = material(str(t["biome"]), float(t.get("water", -999.0)), snow)
	root.add_child(mi)
	# to walk on: a height map (it wants one height per metre, so it's scaled up by the step)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for k in n * n:
		hs[k] = h[k] / step
	shape.map_data = hs
	cs.shape = shape
	cs.scale = Vector3.ONE * step
	body.add_child(cs)
	root.add_child(body)
	if t.has("water"):
		root.add_child(_water(float(t["water"]), (n - 1) * step))
	return root


static var _mats := {}


static func material(biome: String, water: float, snow: bool) -> ShaderMaterial:
	var key := "%s|%.2f|%s|%d" % [biome, water, snow, GroundBlock._quality()]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader(GroundBlock._quality() == 0)
		m.set_shader_parameter("biome", _BIOME_ID.get(biome, 0))
		m.set_shader_parameter("water", water)
		m.set_shader_parameter("snowy", 1.0 if biome == "snowfield" else 0.0)
		_mats[key] = m
	return _mats[key]


static var _shaders := {}


# The ground blocks' own surfaces (everything above their vertex()), mixed by slope and height for each biome.
static func _shader(low: bool) -> Shader:
	var k := "low" if low else "full"
	if not _shaders.has(k):
		var src: String = GroundBlock.SHADER
		var helpers := src.substr(0, src.find("void vertex()"))
		helpers = helpers.replace("render_mode cull_back;", "render_mode cull_back;\nuniform int biome = 0;\nuniform float water = -999.0;\nuniform float snowy = 0.0;\nvarying float slope;" + ("\n#define LOW" if low else ""))
		var sh := Shader.new()
		sh.code = helpers + _TERRAIN_MAIN
		_shaders[k] = sh
	return _shaders[k]


const _TERRAIN_MAIN := """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = wp;
	op = VERTEX;
	on = NORMAL;
	bs = vec2(100.0);
	across = wp.x;
	dep = 0.0;
	slope = 1.0 - NORMAL.y;
}

// a soft cloud top, pale with a gold sheen in its folds
void cloud_top(vec2 p, out vec3 c, out float h) {
	float f = fbm(p * 0.6);
	float g = fbm(p * 2.3 + 4.0);
	c = mix(lin(vec3(0.9, 0.86, 0.8)), lin(vec3(1.0, 0.98, 0.93)), f);
	c = mix(c, lin(vec3(1.0, 0.84, 0.5)), smoothstep(0.55, 0.8, g) * 0.6);   // (warm gold in the folds: not snow)
	h = f * 0.04 + g * 0.01;
}

void rock_top(vec2 p, out vec3 c, out float h) {
	float f = fbm(p * 1.3);
	vec3 cr = cells(p * 2.2);
	c = lin(vec3(0.47, 0.46, 0.44)) * (0.75 + 0.45 * f) * (0.85 + 0.3 * cr.z);
	h = f * 0.03 + smoothstep(0.0, 0.08, cr.y) * 0.02;
}

void fragment() {
	vec2 p = wp.xz;
	float y = wp.y;
	float s = slope + (n2(p * 0.7) - 0.5) * 0.06;     // (a ragged line where one surface gives way to the next)
	float wob = (fbm(p * 0.35) - 0.5) * 0.6;
	vec3 c; float h;
	vec3 c2; float h2v;
	if (biome == 0 || biome == 6 || biome == 7) {        // meadow, lakeside, river
		grass_top(p, c, h);
		soil_top(p, wp.x, c2, h2v, false);
		float bare = smoothstep(0.14, 0.24, s);
		c = mix(c, c2, bare); h = mix(h, h2v, bare);
		rock_top(p, c2, h2v);
		float rk = smoothstep(0.3, 0.4, s);
		c = mix(c, c2, rk); h = mix(h, h2v, rk);
		if (water > -900.0) {
			sand_top(p, c2, h2v);
			float beach = 1.0 - smoothstep(water + 0.12, water + 0.32, y + wob * 0.15);
			c = mix(c, c2, beach); h = mix(h, h2v, beach);
			soil_top(p, wp.x, c2, h2v, false);
			float under = 1.0 - smoothstep(water - 0.25, water - 0.05, y);
			c = mix(c, c2 * 0.7, under); h = mix(h, h2v, under);
		}
	} else if (biome == 1) {                              // highlands
		grass_top(p, c, h);
		c *= vec3(0.85, 0.9, 0.7);
		rock_top(p, c2, h2v);
		float rk = max(smoothstep(0.2, 0.32, s), smoothstep(4.5, 6.0, y + wob * 2.0));
		c = mix(c, c2, rk); h = mix(h, h2v, rk);
		soil_top(p, wp.x, c2, h2v, false);
		float bare = smoothstep(0.12, 0.2, s) * (1.0 - rk);
		c = mix(c, c2 * vec3(0.9, 0.85, 0.8), bare * 0.7); h = mix(h, h2v, bare * 0.7);
	} else if (biome == 2) {                              // snowfield
		rock_top(p, c, h);
		float sn = 1.0 - smoothstep(0.3, 0.42, s + wob * 0.1);
		c = mix(c, lin(vec3(0.9, 0.93, 0.98)) * (0.92 + 0.1 * fbm(p * 3.0)), sn);
		h = mix(h, fbm(p * 1.5) * 0.02, sn);
	} else if (biome == 3) {                              // dunes
		sand_top(p, c, h);
		c *= mix(vec3(1.0), vec3(1.08, 0.98, 0.86), smoothstep(0.0, 2.0, y));
		rock_top(p, c2, h2v);
		c2 *= vec3(1.15, 0.95, 0.75);
		float rk = smoothstep(0.32, 0.42, s);
		c = mix(c, c2, rk); h = mix(h, h2v, rk);
	} else if (biome == 4) {                              // hell
		cinder_top(p, c, h);
		brimstone_top(p, c2, h2v);
		float br = smoothstep(0.6, 0.7, fbm(p * 0.18 + 7.0)) * (1.0 - smoothstep(0.2, 0.35, s));
		c = mix(c, c2, br); h = mix(h, h2v, br);
		lava_top(p, c2, h2v);
		float lv = smoothstep(0.66, 0.7, fbm(p * 0.09 + 3.0)) * (1.0 - smoothstep(0.06, 0.14, s));   // (pools on the flat)
		c = mix(c, c2, lv); h = mix(h, h2v, lv);
		EMISSION = lin(vec3(1.0, 0.35, 0.08)) * lv * smoothstep(0.55, 0.8, fbm(p * 1.7)) * 2.5;
	} else {                                              // heaven
		cloud_top(p, c, h);
	}
	// snow lies on the flatter ground (the map's weather, or a snowfield)
	float cover = max(snow_cover, snowy);
	float sn = smoothstep(0.35, 0.75, 1.0 - s + (n2(p * 2.5) - 0.5) * 0.35 - (1.0 - cover) * 0.4) * clamp(cover * 1.4, 0.0, 1.0);
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	ALBEDO = c;
	ROUGHNESS = biome == 5 ? 0.8 : 0.95;
	SPECULAR = 0.3;
#ifndef LOW
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - sn));
	AO = clamp(0.55 + h * 30.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
#endif
}
"""


# Still water over the low ground: a sheet, a little see-through near the shore, with slow ripples.
static func _water(level: float, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	pm.subdivide_width = 0
	pm.subdivide_depth = 0
	mi.mesh = pm
	mi.position.y = level
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = _WATER
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	return mi


const _WATER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_always;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wp;
float h2(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME * 0.25;
	vec2 p = wp.xz;
	float a = n2(p * 1.3 + vec2(t, t * 0.6)) + n2(p * 2.9 - vec2(t * 0.8, t));
	float b = n2(p * 1.3 + vec2(t, t * 0.6) + vec2(0.07, 0.0)) + n2(p * 2.9 - vec2(t * 0.8, t) + vec2(0.07, 0.0));
	float c = n2(p * 1.3 + vec2(t, t * 0.6) + vec2(0.0, 0.07)) + n2(p * 2.9 - vec2(t * 0.8, t) + vec2(0.0, 0.07));
	vec3 nw = normalize(vec3((a - b) * 0.6, 1.0, (a - c) * 0.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	// how deep the water is here, from the depth buffer: clear at the shore, deeper green-blue further out
	float zd = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 vpos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zd, 1.0);
	vpos.xyz /= vpos.w;
	float deep = clamp((VERTEX.z - vpos.z) * 0.9, 0.0, 1.0);
	ALBEDO = mix(vec3(0.16, 0.3, 0.3), vec3(0.03, 0.12, 0.16), deep);
	ALPHA = mix(0.35, 0.85, deep);
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
"""



# ---- shaping by hand (Ted, Dec 2: raise, lower, smooth and flatten brushes in Creative) ----

const LOWEST := -3.0
const HIGHEST := 15.0
const HAND_SLOPE := 1.0      # hand-shaped ground can be steeper than a template, but no steeper than you can walk up


# Level ground of this kind, to shape by hand (a flat map that gets sculpted becomes this).
static func flat(biome: String, half: float) -> Dictionary:
	var span := half * 2.0 + 6.0
	var step := maxf(1.0, span / float(MAX_N - 1))
	var n := mini(MAX_N, ceili(span / step) + 1)
	var h := PackedFloat32Array()
	h.resize(n * n)
	return {"biome": biome, "seed": 0, "step": step, "n": n, "h": pack(h), "shaped": true}


# The same ground laid over a map of another size (hand-shaped ground is kept, not made again: past the old
# edge it carries on level with it).
static func resample(t: Dictionary, half: float) -> Dictionary:
	var old_h := unpack(t)
	var span := half * 2.0 + 6.0
	var step := maxf(1.0, span / float(MAX_N - 1))
	var n := mini(MAX_N, ceili(span / step) + 1)
	var o := -(n - 1) * step * 0.5
	var h := PackedFloat32Array()
	h.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = height_at(t, old_h, o + i * step, o + j * step)
	var out := t.duplicate()
	out["step"] = step
	out["n"] = n
	out["h"] = pack(h)
	return out


# One dab of a brush at (x, z): `mode` raise, lower, smooth or flatten (to `level`), `r` metres across the middle
# of it, `amount` how much this dab does (raise/lower: metres at the middle). Returns whether anything changed.
static func brush(t: Dictionary, h: PackedFloat32Array, mode: String, x: float, z: float, r: float, amount: float, level := 0.0) -> bool:
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	var i0 := maxi(0, floori((x - r - o) / step))
	var i1 := mini(n - 1, ceili((x + r - o) / step))
	var j0 := maxi(0, floori((z - r - o) / step))
	var j1 := mini(n - 1, ceili((z + r - o) / step))
	if i0 > i1 or j0 > j1:
		return false
	var before := h.duplicate() if mode == "smooth" else PackedFloat32Array()
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var d := Vector2(o + i * step - x, o + j * step - z).length() / r
			if d >= 1.0:
				continue
			var w := (1.0 - d * d) * (1.0 - d * d)   # (soft all the way to the brush's edge)
			var a := j * n + i
			var v := h[a]
			match mode:
				"raise":
					v += amount * w
				"lower":
					v -= amount * w
				"smooth":
					var sum := 0.0
					var cnt := 0.0
					for o2 in [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, 1], [-1, 1], [1, -1]]:
						var ii: int = i + int(o2[0])
						var jj: int = j + int(o2[1])
						if ii >= 0 and jj >= 0 and ii < n and jj < n:
							sum += before[jj * n + ii]
							cnt += 1.0
					v = lerpf(v, sum / cnt, clampf(amount * w, 0.0, 1.0))
				"flatten":
					v = lerpf(v, level, clampf(amount * w, 0.0, 1.0))
			h[a] = clampf(v, LOWEST, HIGHEST)
	return true


# Done shaping: nothing steeper than you can walk up, and the heights saved.
static func settle(t: Dictionary, h: PackedFloat32Array) -> Dictionary:
	_relax(h, int(t["n"]), float(t["step"]), HAND_SLOPE)
	var out := t.duplicate()
	out["h"] = pack(h)
	out["shaped"] = true
	return out


# Where a ray first meets the ground (null: it doesn't, within `far` metres).
static func ray_hit(t: Dictionary, h: PackedFloat32Array, from: Vector3, dir: Vector3, far := 300.0):
	var step := float(t["step"]) * 0.5
	var prev := from
	var d := 0.0
	if from.y < height_at(t, h, from.x, from.z):
		return null   # (looking from under the ground)
	while d < far:
		d += step
		var p := from + dir * d
		if p.y <= height_at(t, h, p.x, p.z):
			var a := prev
			var b := p
			for k in 12:   # (narrow it down)
				var m := (a + b) * 0.5
				if m.y <= height_at(t, h, m.x, m.z):
					b = m
				else:
					a = m
			return b
		prev = p
	return null
