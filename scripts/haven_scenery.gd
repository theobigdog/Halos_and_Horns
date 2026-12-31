# The "Heavenly countryside" scenery (backdrop kind "haven", Dec 26), made for one shared map, a small heavenly town: "Please make a
# background specific to my [map], like you did for ... Battleground ... so the playing surface blends seamlessly into the
# surrounding background."
# Laid out by that map's compass (x east, z south; places in metres on a map of half-size 52, moved in or out with the map's
# size), never at random: its dice have a seed of their own, so renaming the map changes nothing.
#   north        her road runs on between its sidewalks to a white gate, and from there as a street of gold, just as wide and between
#                the same sidewalks, up to a shining city on a hill, a halo over it
#   north east   a lake, an island floating over it with a waterfall
#   west         her two roads, two more gates, and golden lanes to a village of white cottages with a bell tower
#                (which roads there are, and what walks beside them, is read off the map's own pieces: haven_roads.gd)
#   south        a tree in blossom as big as a hill
#   south east   her rows of house backs carry on: more rows behind the trees, and up the hill
#   all round    woods behind her tree lines, a blossom hedge RING metres out, fields of lavender and wheat, floating islands,
#                heaped clouds, pale mountains
# TWO KINDS OF HAZE. Inside the ring everything takes the game's own fog, as the map's pieces do (on High a part of that fog
# is volumetric, and a material that writes its own FOG drops out of it: a step in the haze). Past the ring it is thinner, or
# the city would drown in it. The change hides behind the hedge and the gates.
# Looks only: nothing collides, nothing is nearer than the walls, nothing casts a shadow. One mesh a material.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const HS = preload("res://scripts/hellscape.gd")
const BG = preload("res://scripts/battleground_scenery.gd")   # (its light trees)
const GroundBlock = preload("res://scripts/ground_block.gd")
const City = preload("res://scripts/refined_city.gd")
const Models = preload("res://scripts/models.gd")

const SEED := 1226
const SIZE := 52.0             # the half-size of the map it was drawn for
const RING := 48.0             # the hedge and the gates, this far past the map's edge
const NEAR_Y := 0.27           # the land inside the ring: a little under the map's own grass (0.32), over its thinnest strips (0.24)
const Roads = preload("res://scripts/haven_roads.gd")   # (which roads leave the map, and the walks beside them)
const MultiFill = preload("res://scripts/multi_fill.gd")
const TILE := 9.0              # one road tile
const SILL := 1.7              # half as deep as a gate's threshold, which covers the last of the asphalt and the first of the gold
const CITY := Vector2(-16.0, -306.0)
const CITY_Y := 38.0
const VILLAGE := Vector2(-206.0, -2.0)
const LAKE := Vector2(152.0, -150.0)
const LAKE_Y := -0.9
const TREE := Vector2(34.0, 268.0)
const TERRACES := Vector2(158.0, 146.0)
# the lanes of gold on from the gates (their first point is the gate's)
const LANES := [
	[Vector2(-15.265, -130.0), Vector2(-9.0, -158.0), Vector2(9.0, -186.0), Vector2(8.0, -214.0), Vector2(-10.0, -234.0), Vector2(-16.0, -252.0)],
	[Vector2(-130.0, -23.0), Vector2(-156.0, -17.0), Vector2(-178.0, -4.0), Vector2(-194.5, -2.0)],
	[Vector2(-130.0, 22.0), Vector2(-158.0, 25.0), Vector2(-187.0, 23.0), Vector2(-198.0, 1.0)]]
const SQUARE := Vector2(-198.0, -2.0)        # the round square before the village, where its lanes meet
const SQUARE_R := 10.6
const WALL := 0.5              # the walls' inner faces, past the edge (map_edge.gd FACE)
const LANE_HALF := 3.4         # (what the distances from a lane are measured for: `Land.lane_near` takes off what one is wider)

const MARBLE := Color(0.93, 0.91, 0.87)
const CREAM := Color(0.95, 0.87, 0.74)
const SKY := Color(0.49, 0.68, 0.9)
const GOLD := Color(0.96, 0.76, 0.34)
const LEAF := Color(1.0, 1.3, 1.05)          # what the light trees are tinted with, to go with the border trees' green
const BLOSSOM := Color(3.0, 1.85, 4.6)

# what a face of the "Works" is (UV2.x)
const PLAIN := 0
const HOUSE := 1      # rows of house windows
const ARCHED := 2     # tall arched windows
const TILES := 3      # a roof
const STONE := 4      # coursed stone
const PAVED := 5      # setts of gold
const METAL := 6      # gilded
const SLABS := 7      # a sidewalk's concrete slabs
const BROKEN := 8     # ...or broken stone fitted together
const SMALL := 9      # ...or small stones
# what the walks beside the gold are painted, by the ground kind they carry on: [how it is laid, its color]
const WALK_LOOKS := {"sidewalk": [SLABS, Color(0.757, 0.757, 0.737)], "concrete": [PLAIN, Color(0.757, 0.757, 0.737)], "paving": [BROKEN, Color(0.647, 0.608, 0.549)],
		"crazy": [BROKEN, Color(0.643, 0.584, 0.494)], "cobbles": [SMALL, Color(0.42, 0.41, 0.4)], "pavers": [SMALL, Color(0.58, 0.34, 0.27)],
		"marble": [SLABS, Color(0.88, 0.87, 0.85)], "granite": [SLABS, Color(0.55, 0.54, 0.55)]}

const FOG_VARS := """
uniform vec3 haze = vec3(0.85, 0.62, 0.62);
uniform float haze_density = 0.0;
uniform float reach = 1.0;
"""
# (as thick as the game's own at the ring, thinning out to a third of it)
const FOG := """
	{
		vec3 fw_ = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 hz_ = pow(haze, vec3(2.2));   // (Backdrop.Haze hands on the fog's colour as seen)
		hz_ = mix(hz_, vec3(dot(hz_, vec3(0.3, 0.55, 0.15))) * vec3(1.0, 1.05, 1.4), 0.4);   // (part of the sky's light in it, as the game's fog has)
		FOG = vec4(hz_, 1.0 - exp(-haze_density * mix(1.0, 0.33, smoothstep(100.0, 230.0, length(fw_.xz) * reach)) * length(VERTEX)));
	}
"""
# 0 by day, about 0.4 at dusk, 1 at night: `fill` is as bright as the fog (Backdrop.Haze), so it follows the day's cycle
const NIGHT := """
uniform vec3 fill = vec3(0.6);
float night() { return 1.0 - smoothstep(0.1, 0.55, fill.g); }
"""

# The land's grass: the very functions the map's own grass is painted with (ground_block.gd), in world metres, so the pattern
# runs on under her pieces and out again. Her grass in the north is tinted and short, in the south and west plain and in flower.
const GRASS := """
uniform float turn_z = -21.0;     // where the one becomes the other
vec3 haven_grass(vec2 p, float px, out float h) {
	float north = 1.0 - smoothstep(-9.0, 9.0, p.y - turn_z + (n2(p * 0.12) - 0.5) * 10.0);
	float g = mix(1.0, -0.5, north);
	vec3 c = vec3(0.0);
	h = 0.0;
	float pat = fbm(p * 0.45);
	vec3 calm = mix(lin(vec3(0.22, 0.42, 0.13)), lin(vec3(0.36, 0.58, 0.19)), smoothstep(0.3, 0.72, pat));
	calm = mix(calm, lin(vec3(0.52, 0.6, 0.25)), smoothstep(0.6, 0.85, fbm(p * 0.2 + 7.0)) * 0.5);
	float n = fbm(p * 1.1 + 9.0);
	calm = mix(calm, mix(lin(vec3(0.25, 0.42, 0.13)), lin(vec3(0.45, 0.52, 0.2)), smoothstep(0.35, 0.75, n)) * 0.97, 0.6 * max(g, 0.0));
	calm = mix(calm, lin(vec3(0.24, 0.38, 0.1)) * 0.97, 0.35 * north);
	float far = smoothstep(0.02, 0.08, px);        // (blades finer than a pixel: their average)
	if (far < 1.0) {
		grass_grow_top(g, p, c, h);
		c = mix(c, calm, far);
		h *= 1.0 - far;
	} else {
		c = calm;
	}
	// wildflowers in drifts, where it is in flower
	float drift = smoothstep(0.5, 0.7, fbm(p * 0.13 + 31.0)) * (1.0 - north);
	vec3 k = cells(p * 1.7);
	float r = 1.0 - smoothstep(0.13, 0.13 + 0.02 + px * 1.7, k.x);
	vec3 fc = k.z < 0.3 ? lin(vec3(0.97, 0.95, 1.0)) : (k.z < 0.55 ? lin(vec3(0.95, 0.62, 0.78)) : (k.z < 0.8 ? lin(vec3(0.7, 0.6, 0.95)) : lin(vec3(1.0, 0.84, 0.4))));
	c = mix(c, fc, r * drift * 0.8 * (1.0 - smoothstep(0.1, 0.3, px)));
	c = mix(c, lin(vec3(0.72, 0.68, 0.7)), drift * 0.16 * smoothstep(0.1, 0.3, px));
	return c * mix(vec3(1.0), lin(vec3(0.561, 0.765, 0.537)), north);
}
"""

const NEAR_LAND := """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	pxm = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));
	float h;
	ALBEDO = haven_grass(wp.xz, pxm, h);
	ROUGHNESS = 0.95;
	SPECULAR = 0.3;
}
"""

# COLOR: the paint far off. UV.x: how much of it is still the near land's grass; UV.y: how much is field.
const FAR_LAND := """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	pxm = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	float n = fbm(wp.xz * 0.05);
	c *= 0.8 + 0.4 * mix(n, 0.5, smoothstep(6.0, 20.0, pxm));
	float steep = 1.0 - smoothstep(0.5, 0.8, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	c *= 1.0 - 0.35 * steep * smoothstep(0.35, 0.65, n2(vec2((wp.x + wp.z) * 0.12, wp.y * 0.06)));
	if (UV.y > 0.01) {
		vec2 g = mat2(vec2(0.93, 0.36), vec2(-0.36, 0.93)) * wp.xz;
		g += (vec2(n2(wp.xz * 0.013), n2(wp.xz * 0.013 + 7.0)) - 0.5) * 30.0;
		vec2 cs = vec2(54.0, 31.0);
		vec2 id = floor(g / cs);
		vec2 f = g - id * cs;
		float r1 = h2(id + 3.0);
		vec3 crop = r1 < 0.32 ? lin(vec3(0.6, 0.47, 0.8)) : (r1 < 0.5 ? lin(vec3(0.86, 0.74, 0.42)) : (r1 < 0.68 ? lin(vec3(0.45, 0.62, 0.28)) : (r1 < 0.84 ? lin(vec3(0.87, 0.6, 0.68)) : lin(vec3(0.6, 0.72, 0.36)))));
		float gx = max(length(fwidth(g)), 0.001);
		float row = h2(id + 9.0) < 0.6 ? f.y : f.x;
		vec3 between = lin(vec3(0.35, 0.47, 0.22));
		float rows = 0.5 + 0.5 * sin(row * 3.4);
		crop = mix(crop, between, 0.55 * mix(rows * rows, 0.37, smoothstep(0.2, 0.8, gx)));
		float e = min(min(f.x, cs.x - f.x), min(f.y, cs.y - f.y));
		float hedge = 1.0 - smoothstep(0.9, 1.3 + gx, e + (n2(wp.xz * 0.3) - 0.5) * 1.6);
		crop = mix(crop, lin(vec3(0.22, 0.36, 0.17)), hedge);
		c = mix(c, crop * (0.85 + 0.3 * n), UV.y);
	}
	if (UV.x > 0.001) {
		float h;
		c = mix(c, haven_grass(wp.xz, pxm, h), UV.x);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
""" + FOG + "}\n"

# Everything built. COLOR: its paint, 1 - alpha how much it shines by itself. UV: metres along the face and up; UV2: what it is, how
# wide the face is. Windows, tiles and joints are drawn here and settle to their average where they get finer than a pixel.
const WORKS_SHADER := """
shader_type spatial;
render_mode cull_back;
""" + FOG_VARS + NIGHT + """
varying flat float what;
varying float wide;
varying vec3 wp;
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	what = UV2.x + 0.5;
	wide = UV2.y;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	int k = int(what);
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	float shine = clamp(1.0 - COLOR.a, 0.0, 1.0);
	vec3 fx = fwidth(wp);
	float px = max(max(fx.x, fx.z), fx.y);
	float nt = night();
	vec3 em = vec3(0.0);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	if (k == 1 || k == 2) {
		vec2 pitch = k == 1 ? vec2(2.3, 2.75) : vec2(3.0, 6.2);
		float room = wide - 0.7;
		float bays = max(1.0, floor(room / pitch.x + 0.5));
		vec2 cell = vec2((UV.x - 0.35) / room * bays, UV.y / pitch.y);
		vec2 id = floor(cell);
		vec2 q = (cell - id - vec2(0.5, 0.52)) * vec2(room / bays, pitch.y);
		float d = k == 1 ? max(abs(q.x) - 0.46, abs(q.y) - 0.62) : (q.y > 1.0 ? length(vec2(q.x, q.y - 1.0)) - 0.62 : max(abs(q.x) - 0.62, -q.y - 1.7));
		float on = step(0.0, cell.x) * step(cell.x, bays) * step(0.0, cell.y);
		float aa = px * 0.8 + 0.01;
		float win = 1.0 - smoothstep(-aa, aa, d);
		float frame = (1.0 - smoothstep(-aa, aa, d - 0.14)) - win;
		float far = smoothstep(0.45, 1.3, px);
		win = mix(win, k == 1 ? 0.18 : 0.2, far) * on;
		frame = mix(frame, 0.08, far) * on;
		float die = h2(id + floor(vec2(wide * 37.0, wide * 91.0)) + floor(COLOR.rg * 50.0));
		float lit = mix(step(0.42, die), 0.58, far);
		c *= 0.93 + 0.07 * h2(floor(wp.xz * 0.2));
		c = mix(c, vec3(0.86, 0.84, 0.8), clamp(frame, 0.0, 1.0));
		c = mix(c, vec3(0.1, 0.15, 0.22), win);
		em = vec3(1.0, 0.66, 0.3) * win * lit * nt * 1.5;
		ROUGHNESS = mix(0.85, 0.25, win);
	} else if (k == 3) {
		float r = UV.y / 0.42;
		float f = fract(r);
		float col = fract(UV.x / 0.34 + 0.5 * mod(floor(r), 2.0));
		float line_ = max(1.0 - smoothstep(0.0, 0.2, f), 0.5 * (1.0 - smoothstep(0.0, 0.1, min(col, 1.0 - col))));
		c *= 1.0 - 0.38 * mix(line_, 0.18, smoothstep(0.08, 0.25, px));
		c *= mix(0.88 + 0.24 * h2(vec2(floor(UV.x / 0.34 + 0.5 * mod(floor(r), 2.0)), floor(r))), 1.0, smoothstep(0.1, 0.3, px));
		ROUGHNESS = 0.6;
	} else if (k == 4) {
		vec2 b = vec2(UV.x / 1.6 + 0.5 * mod(floor(UV.y / 0.7), 2.0), UV.y / 0.7);
		vec2 f = min(fract(b), 1.0 - fract(b)) * vec2(1.6, 0.7);
		float line_ = 1.0 - smoothstep(0.02, 0.05 + px * 0.5, min(f.x, f.y));
		c *= (1.0 - 0.3 * line_ * (1.0 - smoothstep(0.15, 0.4, px))) * mix(0.93 + 0.12 * h2(floor(b)), 0.99, smoothstep(0.3, 0.9, px));
	} else if (k == 5) {
		vec2 b = vec2(wp.x + 0.5 * mod(floor(wp.z / 0.6), 2.0), wp.z / 0.6);
		vec2 f = min(fract(b), 1.0 - fract(b)) * vec2(1.0, 0.6);
		float line_ = 1.0 - smoothstep(0.015, 0.04 + px * 0.5, min(f.x, f.y));
		c *= (1.0 - 0.4 * line_ * (1.0 - smoothstep(0.1, 0.35, px))) * mix(0.8 + 0.4 * h2(floor(b)), 0.98, smoothstep(0.2, 0.8, px));
		METALLIC = 0.35;
		ROUGHNESS = 0.5;
		em = c * 0.1 * nt;
	} else if (k == 6) {
		METALLIC = 0.55;
		ROUGHNESS = 0.38;
		em = c * (0.06 + 0.08 * nt);
	} else if (k == 7) {      // (as ground_block.gd lays a sidewalk: a tooled joint every 1.5 m, each slab a touch lighter or darker)
		vec2 cs = vec2(1.5, wide / max(1.0, floor(wide / 1.8 + 0.5)));
		vec2 b = UV / cs;
		vec2 f = min(fract(b), 1.0 - fract(b)) * cs;
		float d = min(f.x, f.y);
		c *= mix(0.94 + 0.1 * h2(floor(b)), 0.99, smoothstep(0.3, 0.9, px)) * (0.9 + 0.2 * (n2(wp.xz * 1.3) * 0.6 + n2(wp.xz * 5.0) * 0.4));
		c *= 1.0 + 0.12 * (h2(floor(wp.xz * 120.0)) - 0.5) * (1.0 - smoothstep(0.004, 0.012, px));
		float line_ = (1.0 - smoothstep(0.004, 0.011 + px * 0.6, d)) * min(1.0, 0.011 / max(px, 0.001));
		c = mix(c, vec3(0.09, 0.09, 0.085), line_ * 0.85);
	} else if (k == 8 || k == 9) {
		vec2 q = wp.xz * (k == 8 ? 1.9 : 7.0);
		vec2 o = floor(q);
		float d1 = 9.0;
		float d2 = 9.0;
		float id = 0.0;
		for (int y = -1; y <= 1; y++)
		for (int x = -1; x <= 1; x++) {
			vec2 g = o + vec2(float(x), float(y));
			float r = length(g + 0.15 + 0.7 * vec2(h2(g + 1.7), h2(g + 9.3)) - q);
			if (r < d1) { d2 = d1; d1 = r; id = h2(g + 4.1); }
			else if (r < d2) { d2 = r; }
		}
		float w = px * (k == 8 ? 1.9 : 7.0);
		float line_ = (1.0 - smoothstep(0.03, 0.08 + w * 0.6, d2 - d1)) * min(1.0, 0.1 / max(w, 0.001));
		c *= mix(0.82 + 0.34 * id, 1.0, smoothstep(0.3, 1.2, w)) * (0.92 + 0.16 * n2(wp.xz * 5.0));
		c *= 1.0 - 0.5 * line_;
	}
	ALBEDO = c;
	EMISSION = em + c * shine * mix(0.5, 2.4 * shine, nt);   // (by night only what is a lamp outright)
	//FOG
}
"""

# Leaves: the trees and the hedge. The light mesh is broken up here: mottled like masses of leaf, its edge against the sky ragged.
# UV2.x: blossom, for the hedge (2: all green).
const LEAF_SHADER := """
shader_type spatial;
render_mode specular_disabled, cull_disabled, diffuse_lambert_wrap;
""" + FOG_VARS + """
uniform float detail = 1.0;
uniform float blossom = 0.0;
varying vec3 at;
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
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));   // (at a tree's tip the edge of a pixel can fall outside its triangle)
	vec3 n = dot(NORMAL, NORMAL) > 0.01 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	float px = max(length(dFdx(at)), length(dFdy(at)));
	if (detail > 0.5) {
		float a = n3(at * 1.7);
		float b = n3(at * 5.1 + 9.0);
		float m = mix(a * 0.6 + b * 0.4, a, smoothstep(0.08, 0.25, px));
		m = mix(m, 0.5, smoothstep(0.3, 0.8, px));
		c *= 0.5 + 1.0 * m;
		float rim = abs(dot(n, normalize(VIEW)));
		if (rim < (m - 0.3) * 0.75 * (1.0 - smoothstep(0.15, 0.4, px))) { discard; }
	}
	if (blossom > 0.5) {
		float s = n3(at * 3.3 + 40.0);
		float w = mix(smoothstep(0.62, 0.72, s), 0.22, smoothstep(0.12, 0.4, px)) * smoothstep(0.3, 0.6, n3(at * 0.35));
		c = mix(c, s > 0.74 ? vec3(0.85, 0.8, 0.82) : vec3(0.8, 0.42, 0.52), w);
	}
	ALBEDO = c;
	NORMAL = n;
	ROUGHNESS = 1.0;
	//FOG
}
"""

const LAKE_SHADER := """
shader_type spatial;
render_mode cull_back;
""" + FOG_VARS + """
varying vec3 wp;
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float px = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));
	vec2 q = wp.xz * 0.3 + vec2(TIME * 0.12, TIME * 0.08);
	vec2 e = vec2(n2(q), n2(q + 17.0)) - 0.5;
	e += (vec2(n2(q * 3.1), n2(q * 3.1 + 5.0)) - 0.5) * 0.6;
	e *= 1.0 - smoothstep(0.4, 2.0, px);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(e.x * 0.12, 1.0, e.y * 0.12)), 0.0)).xyz);
	ALBEDO = mix(vec3(0.03, 0.14, 0.2), vec3(0.1, 0.34, 0.38), COLOR.r);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
""" + FOG + "}\n"

# A fall of water off an island's edge: strands running down it, thinning to nothing before the end. UV: across (0..1), metres down;
# UV2.x: how far down it is (0..1).
const FALL_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_never, shadows_disabled;
uniform vec3 fill = vec3(0.6);
uniform vec3 haze = vec3(0.85, 0.62, 0.62);
uniform float haze_density = 0.0;
float h1(float p) { return fract(sin(p * 127.1) * 43758.5453); }
float n1(float p) { float i = floor(p); float f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
void fragment() {
	float x = UV.x;
	float y = UV.y;
	float s = n1(x * 9.0) * 0.5 + n1(x * 23.0 + 4.0) * 0.3;
	float run = n1(x * 11.0 + floor(x * 7.0) * 3.0 + (y * 0.16 - TIME * 1.5)) * 0.35;
	float side = smoothstep(0.0, 0.18, x) * smoothstep(1.0, 0.82, x);
	ALBEDO = vec3(0.75, 0.86, 0.95);
	EMISSION = vec3(0.75, 0.86, 0.95) * fill * 0.35;
	ROUGHNESS = 1.0;
	ALPHA = clamp(s + run + 0.15, 0.0, 1.0) * side * (1.0 - smoothstep(0.45, 1.0, UV2.x)) * 0.9;
	FOG = vec4(pow(haze, vec3(2.2)), 1.0 - exp(-haze_density * 0.33 * length(VERTEX)));
}
"""

# The light behind the city: one still sheet, gold, fading out all round, with a few broad rays in it.
const GLORY_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
""" + NIGHT + """
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.42)) * 2.0;
	float r = length(p);
	float a = r > 0.001 ? atan(p.y, p.x) : 0.0;
	float rays = 0.72 + 0.28 * sin(a * 9.0 + 0.6) * sin(a * 5.0 + 1.9);
	float v = pow(max(1.0 - r * 1.05, 0.0), 2.0) * mix(1.0, rays, smoothstep(0.1, 0.5, r));
	ALBEDO = vec3(1.0, 0.72, 0.36) * v * mix(0.5, 0.42, night());
}
"""


static func _low() -> bool:
	return Graphics.quality <= 0


# ---------------------------------------------------------------- the lie of the land

# Heights and the lines of the lanes, for everything here to agree on.
class Land:
	var half := 52.0
	var k := 1.0                       # the map's size over SIZE
	var B
	var lump: FastNoiseLite
	var fine: FastNoiseLite
	var ridge: FastNoiseLite
	var wood: FastNoiseLite
	var flats: Array = []              # [centre, radius, height, how far it eases out]
	var roads: Array = []              # haven_roads.gd: the roads out; here each gets `gate` (how far along it its gate stands), `inner` and `span` too
	var lanes: Array = []              # of PackedVector3Array: the lanes' middle lines, on their surface, a road's own in its place
	var drawn: TriangleMesh            # the land as it is drawn

	func setup(h: float, b, roads_: Array) -> void:
		half = h
		k = h / SIZE
		B = b
		lump = B._noise(SEED, 0.0068, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
		fine = B._noise(SEED + 1, 0.045, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
		ridge = B._noise(SEED + 2, 0.0042, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
		ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		wood = B._noise(SEED + 4, 0.015, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
		flats = [[out(CITY), 60.0, CITY_Y, 78.0], [out(VILLAGE), 32.0, 13.0, 50.0], [out(LAKE), 34.0, -3.4, 20.0], [out(TREE), 20.0, 30.0, 85.0],
				[out(TERRACES), 30.0, 20.0, 62.0]]
		roads = roads_
		for r: Dictionary in roads:
			r["gate"] = _to_ring(r["at"], r["dir"])
			r["inner"] = maxf(6.4, r["out"] + 0.15)      # (half as wide as the opening between its piers)
			r["span"] = r["inner"] + 7.9                # (and as the whole of it, walls and all)
		for i in roads.size():
			_lay(i)

	# A place given for a map of half-size SIZE, as far past this map's edge as it was past that one's.
	func out(p: Vector2) -> Vector2:
		var m := maxf(absf(p.x), absf(p.y))
		return p * ((m - SIZE + half) / m)

	func past(x: float, z: float) -> float:
		return maxf(absf(x), absf(z)) - half

	# The ring of the hedge: a square with its corners well rounded.
	func ring(a: float) -> float:
		return B._rounded_square(Vector2.from_angle(a), half + RING - 40.0, 40.0)

	func height(x: float, z: float) -> float:
		var p := Vector2(x, z)
		var r := p.length()
		var e := r - ring(atan2(z, x))
		var h := NEAR_Y
		if e > 0.0:
			var n := lump.get_noise_2d(x, z) * 0.5 + 0.5
			h += smoothstep(4.0, 150.0, e) * (4.0 + 26.0 * n) + fine.get_noise_2d(x, z) * 1.2 * smoothstep(2.0, 30.0, e)
			h += smoothstep(330.0, 680.0, r) * (24.0 + 170.0 * pow(ridge.get_noise_2d(x, z) * 0.5 + 0.5, 1.8))
			for f: Array in flats:
				var fd := p.distance_to(f[0])
				if fd < float(f[1]) + float(f[3]):
					h = lerpf(float(f[2]), h, smoothstep(float(f[1]), float(f[1]) + float(f[3]), fd))
			h = lerpf(NEAR_Y, h, smoothstep(0.0, 14.0, e))
			var near := lane_near(p)
			if near.x < 34.0:
				h = lerpf(near.y - 0.35, h, smoothstep(5.0 + e * 0.02, 18.0 + e * 0.05, near.x))
		else:   # inside the ring: level by the map, the roads and the ring, a little up and down between
			h += maxf(fine.get_noise_2d(x * 0.8, z * 0.8) + 0.1, 0.0) * 2.2 * smoothstep(14.0, 26.0, past(x, z)) * smoothstep(0.0, 14.0, -e) * smoothstep(9.0, 20.0, road_off(p))
			if e > -2.0 and not lanes.is_empty():   # (a little lower where a lane comes out of its gate)
				h -= 0.12 * smoothstep(-2.0, 0.0, e) * (1.0 - smoothstep(5.0, 9.0, lane_near(p).x))
		return h

	# The land as drawn: far out its triangles are big, and cut metres over or under `height`. What stands on it goes by this.
	func ground(x: float, z: float) -> float:
		var hit := drawn.intersect_ray(Vector3(x, 900.0, z), Vector3.DOWN)
		return height(x, z) if hit.is_empty() else (hit["position"] as Vector3).y

	# How far along `dir` from `at` the hedge's line is.
	func _to_ring(at: Vector2, dir: Vector2) -> float:
		var lo := 0.0
		var hi := RING * 3.0
		for i in 40:
			var t := (lo + hi) * 0.5
			var p := at + dir * t
			if p.length() < ring(p.angle()):
				lo = t
			else:
				hi = t
		return (lo + hi) * 0.5

	# Metres from the middle line of the nearest road (inside the ring), less what it is wider than the first one with its walks.
	func road_off(p: Vector2) -> float:
		var best := 1e9
		for r: Dictionary in roads:
			var d: Vector2 = p - r["at"]
			if d.dot(r["dir"]) > -30.0:
				best = minf(best, absf(d.dot(r["x"])) - (float(r["inner"]) - 6.4))
		return best

	# [how far the nearest lane is (from its edge, and LANE_HALF more), how high it is there]
	func lane_near(p: Vector2) -> Vector2:
		var best := Vector2(1e9, 0.0)
		for l in lanes.size():
			var lane: PackedVector3Array = lanes[l]
			var more := float(roads[l]["out"]) - LANE_HALF
			for i in lane.size() - 1:
				var a := Vector2(lane[i].x, lane[i].z)
				var b := Vector2(lane[i + 1].x, lane[i + 1].z)
				var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				var d := p.distance_to(a.lerp(b, t)) - more
				if d < best.x:
					best = Vector2(d, lerpf(lane[i].y, lane[i + 1].y, t))
		return best

	func _lay(which: int) -> void:
		var r: Dictionary = roads[which]
		var g: Vector2 = r["at"] + r["dir"] * r["gate"]
		var pts := [g + r["dir"] * 1.0, g + r["dir"] * 14.0, g + r["dir"] * 30.0]   # (straight on for the first of it, as the road came)
		if r["lane"] >= 0:
			for p: Vector2 in LANES[r["lane"]].slice(1):
				pts.append(out(p))
		else:
			pts.append_array(_way(which, pts[2], r["dir"]))
		var line := PackedVector3Array()
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var pre: Vector2 = pts[i - 1] if i > 0 else a - (b - a)
			var post: Vector2 = pts[i + 2] if i + 2 < pts.size() else b + (b - a)
			var steps := 5 if i > 0 else 2
			for q in steps:
				var p := a.cubic_interpolate(b, pre, post, float(q) / steps)
				line.append(Vector3(p.x, height(p.x, p.y), p.y))
		for pass_ in 16:   # (a road takes a hill evenly)
			for i in range(1, line.size() - 1):
				if Vector2(line[i].x, line[i].z).distance_to(out(SQUARE)) < SQUARE_R + 3.0:   # (level where the village's square will lie)
					continue
				line[i].y = (line[i - 1].y + line[i].y * 2.0 + line[i + 1].y) * 0.25
		for i in line.size():
			line[i].y += 0.35
		line[0].y = float(r["y"]) + City.ROAD_Y * float(r["tall"])   # (level with the asphalt)
		line[1].y = minf(line[1].y, NEAR_Y + 0.6)
		lanes.append(line)


	# Where a road goes that the scenery has no lane of its own for: to the city or the village if one lies ahead and no other road leads
	# there, else out over the country to a little temple, clear of the lake and whatever else stands there.
	func _way(which: int, from: Vector2, dir: Vector2) -> Array:
		for d: Array in [[CITY, 54.0, 0], [VILLAGE, 9.0, 1]]:
			var c := out(d[0])
			var to := c - c.normalized() * float(d[1])
			var taken := roads.any(func(o: Dictionary) -> bool: return o["lane"] == d[2] or o.get("goes", -1) == d[2] or (d[2] == 1 and o["lane"] == 2))
			if not taken and absf(dir.angle_to(to - from)) < 0.6:
				roads[which]["goes"] = d[2]
				var front := to - c.normalized() * 26.0
				return [from.lerp(front, 0.5) + dir * 8.0, front, to]
		for turn: float in [0.12, -0.12, 0.35, -0.35, 0.6, -0.6, 0.85, -0.85]:
			var way := dir.rotated(turn)
			var to := from + way * 118.0
			var clear := true
			for f: Array in flats:
				for t: float in [0.35, 0.7, 1.0]:
					clear = clear and from.lerp(to, t).distance_to(f[0]) > float(f[1]) + 34.0
			for i in lanes.size():
				for q: Vector3 in lanes[i]:
					clear = clear and Vector2(q.x, q.z).distance_to(to) > 40.0 and Vector2(q.x, q.z).distance_to(from.lerp(to, 0.5)) > 24.0
			if clear or turn == -0.85:
				roads[which]["temple"] = to
				return [from + dir.rotated(turn * 0.4) * 38.0, from + dir.rotated(turn * 1.3) * 80.0, to]
		return []


# ---------------------------------------------------------------- materials

static var _shaders := {}


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		_shaders[key] = load("res://scripts/shader_ahead.gd").of(code)
	return _shaders[key]


# The land's grass is ground_block.gd's own code, cut out of its shader (from its first function to the marble).
static func _land_shader(near: bool, low: bool) -> Shader:
	var key := ("near" if near else "far") + ("_low" if low else "")
	if _shaders.has(key):
		return _shaders[key]
	var gb: String = GroundBlock.SHADER
	var a := gb.find("vec3 lin(vec3 c)")
	var b := gb.find("// ---- marble (28)")
	assert(a > 0 and b > a, "haven_scenery: the grass is not where it was in ground_block.gd's shader")
	var code := "shader_type spatial;\nrender_mode cull_back;\n" + ("#define LOW\n" if low else "") + ("" if near else FOG_VARS) + "varying vec3 wp;\n"
	return _shader(key, code + gb.substr(a, b - a) + GRASS + (NEAR_LAND if near else FAR_LAND))


static func _material(what: String, half := SIZE) -> ShaderMaterial:
	var low := _low()
	var m := ShaderMaterial.new()
	match what:
		"near_land", "far_land":
			m.shader = _land_shader(what == "near_land", low)
			m.set_shader_parameter("turn_z", -21.0 * half / SIZE)
		"near_works":
			m.shader = _shader(what, WORKS_SHADER.replace("//FOG", ""))
		"far_works":
			m.shader = _shader(what, WORKS_SHADER.replace("//FOG", FOG))
		"near_leaf", "hedge":
			m.shader = _shader("near_leaf", LEAF_SHADER.replace("//FOG", ""))
			m.set_shader_parameter("blossom", 1.0 if what == "hedge" else 0.0)
		"far_leaf":
			m.shader = _shader(what, LEAF_SHADER.replace("//FOG", FOG))
		"lake":
			m.shader = _shader(what, LAKE_SHADER)
		"fall":
			m.shader = _shader(what, FALL_SHADER)
		"glory":
			m.shader = _shader(what, GLORY_SHADER)
			m.render_priority = -10   # (before anything else see-through)
	if what.ends_with("leaf") or what == "hedge":
		m.set_shader_parameter("detail", 0.0 if low else 1.0)
	m.set_shader_parameter("reach", SIZE / half)
	return m


# (for fx_warmup.gd)
static func materials() -> Array:
	return ["near_land", "far_land", "near_works", "far_works", "near_leaf", "far_leaf", "lake", "fall", "glory"].map(func(w: String): return _material(w))


static func _mesh(n: Node3D, nm: String, mesh: Mesh, mat: Material, haze = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	n.add_child(mi)
	if haze != null:
		haze.mats.append([mat, 1.0])
	return mi


static func _tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


# ---------------------------------------------------------------- building it

# Backdrop.make's node `n`; `hole`: how far a map with land keeps clear (0 on a flat map); `B`: backdrop.gd.
# `pieces`: the map's own, for the roads that leave it.
static func build(n: Node3D, half: float, hole: float, B, pieces: Array = []) -> void:
	var low := _low()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var haze = B.Haze.new()
	haze.name = "Haze"
	n.add_child(haze)
	var land := Land.new()
	var roads := Roads.leaving(pieces, half, RING)
	land.setup(half, B, roads if not roads.is_empty() else Roads.drawn_for(half))
	_ground(n, land, hole, low, haze)
	_roads(n, land)
	var near := _tool()
	var far := _tool()
	var puffs := []
	for i in land.roads.size():
		_gate(near, land, i)
		_lane(far, land, i, low)
	_rows(near, far, land, low)
	_city(far, land, low)
	_village(far, land, low)
	_square(far, land)
	var fall := _tool()
	var groves := []
	_islands(far, fall, puffs, groves, land, low, B)
	_mesh(n, "NearWorks", _done(near), _material("near_works", half), haze)
	_mesh(n, "FarWorks", _done(far), _material("far_works", half), haze)
	_mesh(n, "Hedge", _hedge(land, low), _material("hedge", half))
	_lake(n, land, low, haze)
	_mesh(n, "Falls", _done(fall), _material("fall", half), haze)
	_great_tree(n, land, low, haze, B)
	_woods(n, land, groves, rng, low, haze)
	_clouds(puffs, land, low, B)
	B._billow_field(n, "Clouds", puffs, haze, 0.3, true)
	n.get_node("Clouds").set_meta("spots", puffs.map(func(pf): return Transform3D(Basis().scaled(pf[1]), pf[0])))
	_glory(n, land, haze)


static func _done(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return st.commit()


# ---------------------------------------------------------------- the ground

# Two sheets that share the ring's line: rays from the middle, the rings of points square by the map and rounder further out.
static func _ground(n: Node3D, land: Land, hole: float, low: bool, haze) -> void:
	var around := 96 if low else 152
	var near := 5 if low else 8
	var far := 13 if low else 19
	var half := land.half
	var rows := []
	for i in 2 + near + far:
		rows.append(PackedVector3Array())
	for j in around:
		var a := TAU * j / around
		var d := Vector2.from_angle(a)
		var sq := 1.0 / maxf(absf(d.x), absf(d.y))
		# (under a land map's own ground, which runs on to 3 m past the edge; on a flat map up from the floor to a verge)
		var first := [[hole, -0.35], [half + 3.15, -0.35], [half + 3.8, NEAR_Y]] if hole > 0.0 else [[half + 0.95, -0.06], [half + 1.05, NEAR_Y - 0.08], [half + 1.6, NEAR_Y]]
		for i in 2:
			rows[i].append(Vector3(d.x * sq * float(first[i][0]), first[i][1], d.y * sq * float(first[i][0])))
		var R := land.ring(a)
		for i in near:
			var r := lerpf(sq * float(first[2][0]), R, float(i) / (near - 1))
			rows[2 + i].append(Vector3(d.x * r, NEAR_Y if i == 0 else land.height(d.x * r, d.y * r), d.y * r))
		for i in far:
			var r := lerpf(R, 950.0, pow(float(i + 1) / far, 2.0))
			rows[2 + near + i].append(Vector3(d.x * r, land.height(d.x * r, d.y * r), d.y * r))
	var verts := PackedVector3Array()
	for row: PackedVector3Array in rows:
		verts.append_array(row)
	var norms := PackedVector3Array()
	norms.resize(verts.size())
	var parts := [PackedInt32Array(), PackedInt32Array()]
	for i in rows.size() - 1:
		for j in around:
			var j1 := (j + 1) % around
			var q := [i * around + j, i * around + j1, (i + 1) * around + j1, (i + 1) * around + j]
			for tri in [[q[0], q[2], q[1]], [q[0], q[3], q[2]]]:
				var p0 := verts[tri[0]]
				var nv := (verts[tri[2]] - p0).cross(verts[tri[1]] - p0)
				for e: int in tri:
					parts[0 if i < 1 + near else 1].append(e)
					norms[e] += nv
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	for i in verts.size():
		norms[i] = Vector3.UP if i < around * 3 else norms[i].normalized()   # (the verge lit like the level grass beside it)
		var look := _paint(land, verts[i], 1.0 - norms[i].y)
		cols.append(look[0])
		uvs.append(look[1])
	var faces := PackedVector3Array()
	for part: PackedInt32Array in parts:
		for e in part:
			faces.append(verts[e])
	land.drawn = TriangleMesh.new()
	land.drawn.create_from_faces(faces)
	for i in 2:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = parts[i]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if i == 0:
			_mesh(n, "NearLand", am, _material("near_land", land.half))
		else:
			_mesh(n, "FarLand", am, _material("far_land", land.half), haze)


# [colour, UV] of the far ground at `p`.
static func _paint(land: Land, p: Vector3, slope: float) -> Array:
	var e := Vector2(p.x, p.z).length() - land.ring(atan2(p.z, p.x))
	var n := land.fine.get_noise_2d(p.x * 1.3, p.z * 1.3) * 0.5 + 0.5
	var c := Color(0.42, 0.57, 0.3).lerp(Color(0.52, 0.64, 0.34), n)
	var w := smoothstep(0.0, 0.16, _wooded(land, p.x, p.z))
	c = c.lerp(Color(0.25, 0.38, 0.19), w)
	var high := smoothstep(70.0, 130.0, p.y + (n - 0.5) * 30.0)
	c = c.lerp(Color(0.6, 0.57, 0.68).lerp(Color(0.7, 0.66, 0.74), n), maxf(smoothstep(0.2, 0.42, slope), smoothstep(55.0, 95.0, p.y)))
	c = c.lerp(Color(0.95, 0.95, 0.98), high)
	var shore := land.out(LAKE).distance_to(Vector2(p.x, p.z))
	c = c.lerp(Color(0.86, 0.8, 0.66), 1.0 - smoothstep(46.0, 52.0, shore))
	var field := (1.0 - w) * smoothstep(16.0, 40.0, e) * (1.0 - smoothstep(0.12, 0.25, slope)) * (1.0 - smoothstep(330.0, 460.0, e)) * smoothstep(50.0, 58.0, shore)
	field *= smoothstep(8.0, 20.0, land.lane_near(Vector2(p.x, p.z)).x) * smoothstep(64.0, 84.0, land.out(CITY).distance_to(Vector2(p.x, p.z)))
	return [c, Vector2(1.0 - smoothstep(4.0, 46.0, e), field)]


# Above 0: woodland.
static func _wooded(land: Land, x: float, z: float) -> float:
	var p := Vector2(x, z)
	var v := land.wood.get_noise_2d(x, z) + 0.03
	for c: Array in [[CITY, 66.0, 100.0], [VILLAGE, 34.0, 70.0], [LAKE, 50.0, 62.0], [TERRACES, 36.0, 60.0], [TREE, 34.0, 60.0]]:
		v -= 0.7 * (1.0 - smoothstep(float(c[1]), float(c[2]), land.out(c[0]).distance_to(p)))
	return v


# ---------------------------------------------------------------- the map's roads and walks, on to the ring

# The road's own tile and the walks' own ground (refined_city.gd, ground_block.gd), laid on from where the map's end: the asphalt's grain, its
# patches and the paint run on across the join, for they are laid in world metres. Under the map's last tiles there is another, a hair
# smaller and lower: were those taken away, the road would still come up to the wall. The last tile ends under the gate's threshold, and
# so do the walks: nothing gray comes out on the other side of it (the gold used to lie on the end of the asphalt).
static func _roads(n: Node3D, land: Land) -> void:
	var tints := {}   # tint -> the tiles' places
	var half := land.half
	for i in land.roads.size():
		var r: Dictionary = land.roads[i]
		var at: Vector2 = r["at"]
		var dir: Vector2 = r["dir"]
		var gate: float = r["gate"]
		var wide: float = r["w"] / City.HALF
		var b := Basis(Vector3.UP, atan2(-dir.x, -dir.y))
		var tiles: Array = tints.get_or_add(r["tint"], [])
		var many := maxi(roundi(gate / TILE), 1)
		var long := 1.0
		if absf(many * TILE - gate) > SILL - 0.3:   # (a road that doesn't come out even: each tile a little longer or shorter)
			long = gate / (many * TILE)
		var slant := maxf(Roads.to_past(at + r["x"] * r["w"], dir, half, SILL), Roads.to_past(at - r["x"] * r["w"], dir, half, SILL))   # (all of it past the walls)
		if slant < -0.05:
			tiles.append(_flat_at(at + dir * slant * 0.5, float(r["y"]) - 0.03, b * Basis.from_scale(Vector3(0.996 * wide, r["tall"], -slant / TILE - 0.002))))
		for t in many:
			var xf := _flat_at(at + dir * (t + 0.5) * TILE * long, r["y"], b * Basis.from_scale(Vector3(wide, r["tall"], long)))
			if t * TILE * long < slant - SILL + WALL - 0.001:   # (it would come in past the wall)
				var cut := _mesh(n, "RoadCut%d_%d" % [i, t], Roads.trimmed(City._road_mesh(0), xf, at, half, WALL), City._road_mat(0))
				cut.transform = xf
				cut.material_overlay = null if r["tint"] == null else Models.grime_for(1, r["tint"])
			else:
				tiles.append(xf)
	for tint in tints:
		var tiles: Array = tints[tint]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = City._road_mesh(0)
		mm.instance_count = tiles.size()
		var put_in := MultiFill.of(mm)
		for i in tiles.size():
			put_in.set_instance_transform(i, tiles[i])
		put_in.done()
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Roads" if tint == tints.keys()[0] else "Roads%d" % tints.keys().find(tint)
		mmi.multimesh = mm
		mmi.material_override = City._road_mat(0)
		mmi.material_overlay = null if tint == null else Models.grime_for(1, tint)   # (the very overlay a tinted road has: models.gd tint)
		mmi.set_meta("spots", tiles)   # (for the tests: without a window the engine keeps no places for a MultiMesh)
		n.add_child(mmi)
	GroundBlock._globals()
	var count := 0
	for r: Dictionary in land.roads:
		var dir: Vector2 = r["dir"]
		for w: Dictionary in r["walks"]:
			var mid: Vector2 = r["at"] + r["x"] * w["off"]
			var from := maxf(w["end"], Roads.to_past(mid, dir, half, WALL))
			var to: float = r["gate"] - 0.9
			var under := maxf(Roads.to_past(mid + r["x"] * w["wide"] * 0.5, dir, half, SILL), Roads.to_past(mid - r["x"] * w["wide"] * 0.5, dir, half, SILL))
			for part in 2:   # (the second: under the map's own)
				var a := from if part == 0 else under
				var b := to if part == 0 else from - 0.01
				if b - a < 0.05:
					continue
				var wide: float = float(w["wide"]) - 0.02 * part
				var turned := absf(dir.x) > 0.999   # (a block that runs along x has its length in x: its slabs are laid by that)
				var size := Vector3(b - a, w["high"], wide) if turned else Vector3(wide, w["high"], b - a)
				var xf := _flat_at(mid + dir * (a + b) * 0.5, float(w["foot"]) - 0.03 * part, Basis() if turned or absf(dir.y) > 0.999 else Basis(Vector3.UP, atan2(-dir.x, -dir.y)))
				var mesh: Mesh = GroundBlock._box_mesh(size, GroundBlock._bevel(w["kind"]))
				if a < under - SILL + WALL - 0.001:
					mesh = Roads.trimmed(mesh, xf, r["at"], half, WALL)
				var mi := _mesh(n, "Walk%d%s" % [count, "" if part == 0 else "b"], mesh, GroundBlock._mat(w["kind"], Graphics.quality, w["tint"], w["wear"]))
				mi.transform = xf
			count += 1


static func _flat_at(p: Vector2, y: float, b: Basis) -> Transform3D:
	return Transform3D(b, Vector3(p.x, y, p.y))


# ---------------------------------------------------------------- shapes

# A flat quad a, b (its foot), c, d (its top) facing `out`: UV in metres from a, UV2 [what, how wide].
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color, what := PLAIN) -> void:
	var u := (b - a).normalized()
	var wide := a.distance_to(b)
	var nv := (b - a).cross(d - a).normalized()
	var v := nv.cross(u).normalized()
	if v.dot(d - a) < 0.0:
		v = -v
	if nv.dot(out) < 0.0:
		nv = -nv
	st.set_normal(nv)
	st.set_color(col)
	st.set_uv2(Vector2(what, wide))
	for tri: Array in ([[a, b, c], [a, c, d]] if c.distance_squared_to(d) > 1e-6 else [[a, b, c]]):
		var t := tri
		if ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).dot(nv) > 0.0:   # (Godot's fronts wind clockwise)
			t = [tri[0], tri[2], tri[1]]
		for p: Vector3 in t:
			st.set_uv(Vector2((p - a).dot(u), (p - a).dot(v)))
			st.add_vertex(p)


static func _box(st: SurfaceTool, foot: Vector3, w: float, h: float, d: float, yaw: float, col: Color, what := PLAIN, top := true) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var c := [foot - bs.x * w - bs.z * d, foot + bs.x * w - bs.z * d, foot + bs.x * w + bs.z * d, foot - bs.x * w + bs.z * d]
	var up := Vector3(0, h, 0)
	for i in 4:
		_quad(st, c[i], c[(i + 1) % 4], c[(i + 1) % 4] + up, c[i] + up, [-bs.z, bs.x, bs.z, -bs.x][i], col, what)
	if top:
		_quad(st, c[0] + up, c[1] + up, c[2] + up, c[3] + up, Vector3.UP, col)


# An upright prism, r0 at the foot to r1 at the top (0: a spire).
static func _prism(st: SurfaceTool, foot: Vector3, r0: float, r1: float, h: float, sides: int, col: Color, what := PLAIN, top := true, rot := 0.0) -> void:
	for i in sides:
		var d0 := Vector3(cos(rot + TAU * i / sides), 0, sin(rot + TAU * i / sides))
		var d1 := Vector3(cos(rot + TAU * (i + 1) / sides), 0, sin(rot + TAU * (i + 1) / sides))
		var up := foot + Vector3(0, h, 0)
		_quad(st, foot + d0 * r0, foot + d1 * r0, up + d1 * r1, up + d0 * r1, d0 + d1 + Vector3(0, (r0 - r1) / h, 0), col, what)
		if top and r1 > 0.0:
			_quad(st, up, up + d0 * r1, up + d1 * r1, up + d1 * r1, Vector3.UP, col)


# A turned shape: `prof` [radius, height] from the foot up, smooth.
static func _turned(st: SurfaceTool, at: Vector3, prof: Array, sides: int, col: Color, what := METAL) -> void:
	var nrm := []
	for i in prof.size():
		var d: Vector2 = (prof[mini(i + 1, prof.size() - 1)] as Vector2) - (prof[maxi(i - 1, 0)] as Vector2)
		nrm.append(Vector2(d.y, -d.x).normalized())
	st.set_color(col)
	st.set_uv2(Vector2(what, 1.0))
	st.set_uv(Vector2.ZERO)
	for i in prof.size() - 1:
		for q in sides:
			var v := []
			for e: Vector2i in [Vector2i(i, q), Vector2i(i, q + 1), Vector2i(i + 1, q + 1), Vector2i(i + 1, q)]:
				var a := TAU * (e.y % sides) / sides
				var d := Vector3(cos(a), 0, sin(a))
				var pr: Vector2 = prof[e.x]
				v.append([at + d * pr.x + Vector3(0, pr.y, 0), (d * (nrm[e.x] as Vector2).x + Vector3(0, (nrm[e.x] as Vector2).y, 0)).normalized()])
			for t: Array in [[0, 2, 1], [0, 3, 2]]:
				if (v[t[0]][0] as Vector3).distance_squared_to(v[t[1]][0]) < 1e-6 or (v[t[1]][0] as Vector3).distance_squared_to(v[t[2]][0]) < 1e-6 or (v[t[0]][0] as Vector3).distance_squared_to(v[t[2]][0]) < 1e-6:
					continue
				var mid: Vector3 = v[t[0]][1] + v[t[1]][1] + v[t[2]][1]
				var o := t
				if ((v[t[1]][0] as Vector3) - (v[t[0]][0] as Vector3)).cross((v[t[2]][0] as Vector3) - (v[t[0]][0] as Vector3)).dot(mid) > 0.0:
					o = [t[0], t[2], t[1]]
				for e: int in o:
					st.set_normal(v[e][1])
					st.add_vertex(v[e][0])


static func _dome(st: SurfaceTool, at: Vector3, r: float, sides: int, rings: int, col: Color, what := METAL) -> void:
	var prof := [Vector2(r * 1.0, 0.0)]
	for i in range(1, rings):
		var a := PI * 0.5 * i / rings
		prof.append(Vector2(r * cos(a), r * 1.12 * sin(a)))
	prof.append(Vector2(r * 0.07, r * 1.14))
	prof.append(Vector2(0.0, r * 1.62))
	_turned(st, at, prof, sides, col, what)


# A ring of light, `tilt` toward the middle of the map.
static func _halo(st: SurfaceTool, at: Vector3, r: float, thick: float, tilt: float, sides: int, round_: int) -> void:
	var back := Vector3(at.x, 0, at.z).normalized()
	var side := back.cross(Vector3.UP)
	var up := Vector3.UP.rotated(side, -tilt)
	var u := side
	var v := up.cross(u)
	st.set_color(HS._glow(Color(1.0, 0.82, 0.42), 1.0))
	st.set_uv2(Vector2(PLAIN, 1.0))
	st.set_uv(Vector2.ZERO)
	var at_ := func(i: int, q: int) -> Array:
		var a := TAU * (i % sides) / sides
		var b := TAU * (q % round_) / round_
		var d: Vector3 = u * cos(a) + v * sin(a)
		var o: Vector3 = d * cos(b) + up * sin(b)
		return [at + d * r + o * thick, o]
	for i in sides:
		for q in round_:
			var e := [at_.call(i, q), at_.call(i, q + 1), at_.call(i + 1, q + 1), at_.call(i + 1, q)]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var o := t
				if ((e[t[1]][0] as Vector3) - (e[t[0]][0] as Vector3)).cross((e[t[2]][0] as Vector3) - (e[t[0]][0] as Vector3)).dot(e[t[0]][1]) > 0.0:
					o = [t[0], t[2], t[1]]
				for w: int in o:
					st.set_normal(e[w][1])
					st.add_vertex(e[w][0])


# A house with a pitched roof (the ridge along its x), windows, a chimney. w, d: half sizes.
static func _house(st: SurfaceTool, at: Vector3, yaw: float, w: float, d: float, h: float, rise: float, wall: Color, roof: Color, chimney := true) -> void:
	var bs := Basis(Vector3.UP, yaw)
	_box(st, at - Vector3(0, 3.0, 0), w - 0.02, 3.0, d - 0.02, yaw, wall.darkened(0.2), STONE, false)
	_box(st, at, w, h, d, yaw, wall, HOUSE, false)
	var up := Vector3(0, h + rise, 0)
	for sg: float in [-1.0, 1.0]:
		var over := 0.45
		var drop := rise * over / d
		var e0 := at - bs.x * (w + 0.25) + bs.z * (d + over) * sg + Vector3(0, h - drop, 0)
		var e1 := at + bs.x * (w + 0.25) + bs.z * (d + over) * sg + Vector3(0, h - drop, 0)
		_quad(st, e0, e1, at + bs.x * (w + 0.25) + up, at - bs.x * (w + 0.25) + up, bs.z * sg + Vector3.UP, roof, TILES)
		var g := at + bs.x * w * sg + Vector3(0, h, 0)
		_quad(st, g - bs.z * d, g + bs.z * d, g + Vector3(0, rise - 0.05, 0), g + Vector3(0, rise - 0.05, 0), bs.x * sg, wall)
	if chimney:
		_box(st, at + bs.x * w * 0.6 + Vector3(0, h + rise * 0.55, 0), 0.4, rise * 0.45 + 1.2, 0.35, yaw, Color(0.72, 0.55, 0.46))


# ---------------------------------------------------------------- the gates and the lanes of gold

# White piers with gold on top, a round arch between them, a halo over it, and a low wall either side as far as the hedge. The threshold
# covers the last of the asphalt and the first of the gold.
static func _gate(st: SurfaceTool, land: Land, i: int) -> void:
	var r: Dictionary = land.roads[i]
	var dir: Vector2 = r["dir"]
	var g: Vector2 = r["at"] + dir * r["gate"]
	var at := Vector3(g.x, 0, g.y)
	var yaw := atan2(-dir.x, -dir.y)
	var bs := Basis(Vector3.UP, yaw)
	var inner: float = r["inner"]
	var sill := 0.47   # (over the kerbs, and over the walks if they lie higher)
	sill = maxf(sill, float(r["y"]) + City.KERB_Y * float(r["tall"]) + 0.02)
	for w: Dictionary in r["walks"]:
		sill = maxf(sill, float(w["foot"]) + float(w["high"]) + 0.02)
	_box(st, at, inner, sill, SILL, yaw, MARBLE, PLAIN)
	for sg: float in [-1.0, 1.0]:
		var p := at + bs.x * (inner + 1.3) * sg
		_box(st, p, 1.55, 1.0, 1.55, yaw, MARBLE.darkened(0.06), STONE)
		_box(st, p + Vector3(0, 1.0, 0), 1.2, 7.0, 1.2, yaw, MARBLE, STONE)
		_box(st, p + Vector3(0, 8.0, 0), 1.6, 0.5, 1.6, yaw, GOLD, METAL)
		_dome(st, p + Vector3(0, 8.5, 0), 1.0, 8, 3, GOLD)
		# the wall, from the pier to where the hedge is cut off for it (straight on, unless the road goes out at a slant)
		var a := at + bs.x * (inner + 2.5) * sg
		var o := Vector2(bs.x.x, bs.x.z) * float(r["span"]) * sg
		var e: Vector2 = r["at"] + o + dir * land._to_ring(r["at"] + o, dir)
		if absf(dir.x) > 0.999 or absf(dir.y) > 0.999:
			e = g + o
		var b := Vector3(e.x, 0, e.y)
		var turn := yaw if absf(dir.x) > 0.999 or absf(dir.y) > 0.999 else atan2(-(b - a).z, (b - a).x)
		_box(st, (a + b) * 0.5, a.distance_to(b) * 0.5, 2.3, 0.45, turn, MARBLE, STONE)
		_box(st, (a + b) * 0.5 + Vector3(0, 2.3, 0), a.distance_to(b) * 0.5, 0.22, 0.62, turn, GOLD, METAL)
	var n := 8 if _low() else 12
	for q in n:   # the arch: a band with a face either way, an inside and a top
		var e := []
		for j in 2:
			var a := PI * (q + j) / n
			var d: Vector3 = bs.x * cos(a) + Vector3(0, sin(a) * 0.62, 0)
			e.append([at + Vector3(0, 6.0, 0) + d * (inner + 0.1), at + Vector3(0, 6.0, 0) + d * (inner + 1.5)])
		for sg: float in [-1.0, 1.0]:
			var o := bs.z * 0.7 * sg
			_quad(st, e[0][0] + o, e[1][0] + o, e[1][1] + o, e[0][1] + o, bs.z * sg, MARBLE)
		var z := bs.z * 0.7
		var mid: Vector3 = (e[0][1] + e[1][1]) * 0.5 - at - Vector3(0, 6.0, 0)
		_quad(st, e[0][0] - z, e[1][0] - z, e[1][0] + z, e[0][0] + z, -mid, GOLD, METAL)
		_quad(st, e[0][1] - z, e[1][1] - z, e[1][1] + z, e[0][1] + z, mid, MARBLE)
	_halo(st, at + Vector3(0, 13.6, 0), 2.3, 0.22, 0.35, 14 if _low() else 20, 4 if _low() else 5)


# The gold carries on just as the asphalt came: as wide, with a kerb of white marble where its kerbs were, and beside that the same walks, on
# the sides that have one. Far off the kerbs lose their chamfer.
static func _lane(st: SurfaceTool, land: Land, which: int, low: bool) -> void:
	var r: Dictionary = land.roads[which]
	var L := PackedVector3Array()
	var on := []
	var lane: PackedVector3Array = land.lanes[which]
	for i in lane.size():
		L.append(lane[i])
		on.append(smoothstep(0.0, 3.0, i))
		if i == 0:   # (level a little way out from under the threshold)
			L.append(lane[0] + Vector3(r["dir"].x, 0, r["dir"].y) * 2.5)
			on.append(0.0)
		if i + 1 < lane.size() and i > 0:   # (short steps, or the hill comes through between two)
			L.append(lane[i].lerp(lane[i + 1], 0.5))
			on.append(smoothstep(0.0, 3.0, i + 0.5))
	var flip := 1.0 if Vector2(r["dir"]).cross(r["x"]) > 0.0 else -1.0   # (which way `x` lies from the way the lane goes)
	var s: float = r["w"] / City.HALF
	var tall: float = r["tall"]
	var top: float = L[0].y
	# across it, from one side to the other: [how far, how much higher than the gold, what lies from here to the next, its color, UV2.y]
	var bands := [[], []]   # near the gate, and far off
	var edge := {}
	for sg: float in [-1.0, 1.0]:
		var walk := {}
		for w: Dictionary in r["walks"]:
			if signf(w["off"]) * flip == sg:
				walk = w
		var kerb := (City.KERB_Y - City.ROAD_Y) * tall
		var near := [[City.EDGE * s, 0.0, null], [City.TOPE * s, kerb, [PLAIN, MARBLE, 1.0]], [City.HALF * s, kerb, [PLAIN, MARBLE, 1.0]]]
		var far := [[City.EDGE * s, 0.0, null], [City.HALF * s, kerb, [PLAIN, MARBLE, 1.0]]]
		var out: float = City.HALF * s
		if not walk.is_empty():
			var look: Array = WALK_LOOKS[walk["kind"]]
			var up: float = float(walk["foot"]) + float(walk["high"]) - top
			var from: float = City.HALF * s   # (right against the kerb, where the map's own may leave a finger's width)
			out = absf(walk["off"]) + float(walk["wide"]) * 0.5
			var apart: bool = out - float(walk["wide"]) - from > 0.15   # (a strip of grass between the two stays one)
			var paint := [look[0], (look[1] as Color) * (walk["tint"] as Color), float(walk["wide"]) if apart else out - from]
			if not apart:   # (far off without the kerb's outer face)
				far.append([out, up, paint])
			for b: Array in ([near, far] if apart else [near]):
				if apart:
					b.append([from, -1.1, [PLAIN, MARBLE.darkened(0.12), 1.0]])
					b.append([out - float(walk["wide"]), -1.1, [PLAIN, MARBLE, 1.0]])
				b.append([out - float(walk["wide"]) if apart else from, up, [PLAIN, MARBLE.darkened(0.12), 1.0]])
				b.append([out, up, paint])
		for b: Array in [near, far]:
			b.append([out, -1.1, [PLAIN, (MARBLE if walk.is_empty() else (WALK_LOOKS[walk["kind"]][1] as Color)).darkened(0.12), 1.0]])   # (its outside, sunk in the grass)
		edge[sg] = [near, far]
	for q in 2:
		var left: Array = edge[-1.0][q]
		for i in range(left.size() - 1, -1, -1):
			bands[q].append([-float(left[i][0]), left[i][1], left[i][2]])   # (what lies from here in to the one before)
		bands[q][left.size() - 1][2] = [PAVED, Color(0.93, 0.74, 0.38), 1.0]   # the gold, from kerb to kerb
		for i in edge[1.0][q].size():
			bands[q].append([edge[1.0][q][i][0], edge[1.0][q][i][1], null])
			if i > 0:
				bands[q][-2][2] = edge[1.0][q][i][2]
	var rows := [[], []]
	var side_ := []
	var run := 0.0
	var runs := []
	for i in L.size():
		var dir := L[mini(i + 1, L.size() - 1)] - L[maxi(i - 1, 0)]
		dir.y = 0.0
		var side := Vector3(-dir.z, 0, dir.x).normalized()
		if i == 0:   # (square to the gate, as the road is)
			side = Vector3(-Vector2(r["dir"]).y, 0, Vector2(r["dir"]).x)
		run += 0.0 if i == 0 else L[i].distance_to(L[i - 1])
		runs.append(run)
		side_.append(side)
		for q in 2:
			var e := []
			for b: Array in bands[q]:
				var at := L[i] + side * float(b[0])
				at.y = lerpf(at.y, land.ground(at.x, at.z) + 0.36, on[i])
				e.append(at + Vector3(0, b[1], 0))
			rows[q].append(e)
		if i > 2 and i % (6 if low else 4) == 0:   # (a lamp either side, by turns)
			var sg := 1.0 if i % 8 == 0 else -1.0
			var p := L[i] + side * sg * (absf(float(bands[0][0 if sg < 0.0 else -1][0])) + 0.75)
			p.y = land.ground(p.x, p.z) - 0.2
			_prism(st, p, 0.2, 0.14, 4.2, 4, GOLD, METAL, false)
			_prism(st, p + Vector3(0, 4.2, 0), 0.25, 0.55, 0.7, 5, HS._glow(Color(1.0, 0.86, 0.55), 1.0), PLAIN, true)
	# (far out the land's triangles are big: where one bulges up between two rows, both are lifted over it)
	var lift := PackedFloat32Array()
	lift.resize(L.size())
	for i in L.size() - 1:
		var most := 0.0
		for x: float in [-1.0, -0.72, -0.36, 0.0, 0.36, 0.72, 1.0]:
			var a := _over(rows[1][i], bands[1], x)
			var b := _over(rows[1][i + 1], bands[1], x)
			for t: float in [0.2, 0.4, 0.6, 0.8]:
				var p := a.lerp(b, t)
				most = maxf(most, land.ground(p.x, p.z) + (0.24 if low else 0.14) - p.y)
		if on[i] > 0.0:
			lift[i] = maxf(lift[i], most)
		lift[i + 1] = maxf(lift[i + 1], most if on[i + 1] > 0.0 else 0.0)
	for q in 2:
		for i in L.size():
			for j in rows[q][i].size():
				rows[q][i][j] += Vector3(0, lift[i], 0)
	for i in L.size() - 1:
		var q := 0 if runs[i] < (12.0 if low else 28.0) else 1
		var row: Array = rows[q]
		var b: Array = bands[q]
		for j in b.size() - 1:
			var what: Array = b[j][2]
			var a: Vector3 = row[i][j]
			var c: Vector3 = row[i][j + 1]
			var face := Vector3.UP
			if b[j][0] == b[j + 1][0]:   # (upright: out to its own side)
				face = side_[i] * signf(b[j][0])
				if (float(b[j + 1][1]) > float(b[j][1])) == (float(b[j][0]) > 0.0):
					face = -face
			elif absf(float(b[j][1]) - float(b[j + 1][1])) > 0.02:
				face = (c - a).cross(side_[i].cross(Vector3.UP)).normalized()
				face = face if face.y > 0.0 else -face
			st.set_normal(face)
			st.set_color(what[1])
			st.set_uv2(Vector2(what[0], what[2]))
			var from := absf(float(b[j][0]))
			for t: Array in [[[i, j], [i + 1, j], [i + 1, j + 1]], [[i, j], [i + 1, j + 1], [i, j + 1]]]:
				var v := []
				for e: Array in t:
					v.append([row[e[0]][e[1]], Vector2(runs[e[0]], absf(absf(float(b[e[1]][0])) - from))])
				if ((v[1][0] as Vector3) - v[0][0]).cross((v[2][0] as Vector3) - v[0][0]).dot(face) > 0.0:
					v = [v[0], v[2], v[1]]
				for e: Array in v:
					st.set_uv(e[1])
					st.add_vertex(e[0])
	r["ends"] = -1e9   # (the highest of it near the village's square, which lies over its end)
	var sq := land.out(SQUARE)
	for row: Array in rows[1]:
		for v: Vector3 in row:
			if Vector2(v.x, v.z).distance_to(sq) < SQUARE_R + 1.5:
				r["ends"] = maxf(r["ends"], v.y)
	if r.has("temple"):   # (a lane that leads to nothing else the scenery has ends at a round white temple)
		var p: Vector2 = r["temple"]
		_temple(st, Vector3(p.x, land.ground(p.x, p.y) + 1.0, p.y), 8.0, low)


# Where the village's lanes come together: a round of gold setts with a white rim, over the ends of them all.
static func _square(st: SurfaceTool, land: Land) -> void:
	var top := -1e9
	for r: Dictionary in land.roads:
		if r["lane"] in [1, 2] or r.get("goes", -1) == 1:
			top = maxf(top, float(r["ends"]) + 0.07)
	if top < -1e8:
		return
	var c2 := land.out(SQUARE)
	for q in 12:   # (and over the land)
		for f: float in [0.5, 1.0]:
			var e := c2 + Vector2.from_angle(TAU * q / 12.0) * SQUARE_R * f
			top = maxf(top, land.ground(e.x, e.y) + 0.12)
	var n := 16
	st.set_uv2(Vector2(PAVED, 1.0))
	st.set_color(Color(0.93, 0.74, 0.38))
	st.set_normal(Vector3.UP)
	for i in n:
		for e: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / n) * (SQUARE_R - 0.7), Vector2.from_angle(TAU * (i + 1) / n) * (SQUARE_R - 0.7)]:
			st.set_uv(e)
			st.add_vertex(Vector3(c2.x + e.x, top, c2.y + e.y))
	for i in n:
		var d0 := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		var d1 := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n))
		var at := Vector3(c2.x, top, c2.y)
		_quad(st, at + d0 * (SQUARE_R - 0.7), at + d1 * (SQUARE_R - 0.7), at + d1 * SQUARE_R, at + d0 * SQUARE_R, Vector3.UP, MARBLE)
		_quad(st, at + d0 * SQUARE_R, at + d1 * SQUARE_R, at + d1 * SQUARE_R - Vector3(0, 2.2, 0), at + d0 * SQUARE_R - Vector3(0, 2.2, 0), d0 + d1, MARBLE.darkened(0.1))


# The point of a row of the lane's, `x` of the way from its middle (0) to its edge (-1, 1), on the gold's own height.
static func _over(row: Array, bands: Array, x: float) -> Vector3:
	var l: Vector3 = row[0]
	var e: Vector3 = row[-1]
	var w0 := float(bands[0][0])
	var w1 := float(bands[-1][0])
	var at := l.lerp(e, (x * (w1 if x > 0.0 else -w0) - w0) / (w1 - w0))
	for i in row.size() - 1:
		var a: Vector3 = row[i]
		var b: Vector3 = row[i + 1]
		var o0 := float(bands[i][0])
		var o1 := float(bands[i + 1][0])
		var o := x * (w1 if x > 0.0 else -w0)
		if o >= o0 - 0.001 and o <= o1 + 0.001 and o1 - o0 > 0.01:
			var t := (o - o0) / (o1 - o0)
			at.y = lerpf(a.y - float(bands[i][1]), b.y - float(bands[i + 1][1]), t)
			break
	return at


# ---------------------------------------------------------------- the hedge round it all

static func _hedge(land: Land, low: bool) -> ArrayMesh:
	var st := _tool()
	var n := 96 if low else 176
	var prof := [Vector2(-1.3, -0.4), Vector2(-1.1, 1.7), Vector2(0.0, 2.6), Vector2(1.1, 1.7), Vector2(1.3, -0.4)]
	if low:
		prof = [prof[0], Vector2(-0.8, 2.3), Vector2(0.8, 2.3), prof[4]]
	var rows := []
	var gone := []
	for i in n + 1:
		var a := TAU * (i % n) / n
		var d := Vector2.from_angle(a)
		var R := land.ring(a)
		var p := d * R
		var nx := Vector2.from_angle(TAU * ((i + 1) % n) / n) * land.ring(TAU * ((i + 1) % n) / n) - Vector2.from_angle(TAU * ((i - 1 + n) % n) / n) * land.ring(TAU * ((i - 1 + n) % n) / n)
		var out := Vector2(nx.y, -nx.x).normalized()
		var row := []
		for j in prof.size():
			var pr: Vector2 = prof[j]
			var rough := land.fine.get_noise_2d(p.x * 6.0 + j * 40.0, p.y * 6.0)
			row.append(Vector3(p.x + out.x * (pr.x + rough * 0.5), NEAR_Y + pr.y * (1.0 + (rough * 0.5 if pr.y > 0.0 else 0.0)), p.y + out.y * (pr.x + rough * 0.5)))
		rows.append(row)
		gone.append(land.road_off(p) < 13.2)   # (as far as the gates' walls)
	for i in n:
		if gone[i] and gone[i + 1]:
			continue
		var r0: Array = rows[i].duplicate()
		var r1: Array = rows[i + 1].duplicate()
		if gone[i] or gone[i + 1]:   # (cut off by the gate's wall)
			var from: Array = r1 if gone[i] else r0
			var to: Array = r0 if gone[i] else r1
			var lo := 0.0
			var hi := 1.0
			for s in 12:
				var t := (lo + hi) * 0.5
				var q: Vector3 = (from[0] as Vector3).lerp(to[0], t)
				if land.road_off(Vector2(q.x, q.z)) < 13.2:
					hi = t
				else:
					lo = t
			for j in to.size():
				to[j] = (from[j] as Vector3).lerp(to[j], lo)
		var mid := Vector3.ZERO
		for v: Vector3 in r0 + r1:
			mid += v / (r0.size() * 2.0)
		mid.y = 1.0
		for j in prof.size() - 1:
			for t: Array in [[r0[j], r1[j], r1[j + 1]], [r0[j], r1[j + 1], r0[j + 1]]]:
				var o: Vector3 = (t[0] + t[1] + t[2]) / 3.0 - mid
				var order := t
				if ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).dot(o) > 0.0:
					order = [t[0], t[2], t[1]]
				for v: Vector3 in order:
					st.set_color(Color(0.13, 0.24, 0.1).lerp(Color(0.3, 0.46, 0.2), clampf(v.y / 2.6, 0.0, 1.0)))
					st.add_vertex(v)
	st.generate_normals()
	st.index()
	return st.commit()


# ---------------------------------------------------------------- rows of houses, south east

# Her border's house backs (world_border.gd _houses: the same renders, bricks and roofs, 5 m or so a house, 7 to 8 m tall) in more rows behind
# the trees, and more again up the hill.
static func _rows(near: SurfaceTool, far: SurfaceTool, land: Land, low: bool) -> void:
	var walls := [Color(0.86, 0.8, 0.66), Color(0.62, 0.3, 0.22), Color(0.9, 0.86, 0.76), Color(0.84, 0.72, 0.62), Color(0.56, 0.32, 0.25), Color(0.76, 0.78, 0.74), Color(0.88, 0.76, 0.56)]
	var roofs := [Color(0.55, 0.28, 0.18), Color(0.36, 0.36, 0.38), Color(0.48, 0.24, 0.16), Color(0.3, 0.3, 0.33)]
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED + 5
	var hf := land.half - SIZE
	# [from, to, near the map]
	var rows := [[Vector2(10, 74), Vector2(66, 74), true], [Vector2(74, 26), Vector2(74, 64), true], [Vector2(82, 82), Vector2(20, 90), true]]
	for q in 4:
		var o := land.out(TERRACES)
		rows.append([o + Vector2(-34 + q * 9, 30 - q * 19), o + Vector2(26 + q * 5, -4 - q * 17), false])
	for r: Array in rows:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		if r[2]:
			a += a.sign() * hf * Vector2(1.0 if a.x > 60.0 else 0.0, 1.0 if a.y > 60.0 else 0.0)
			b += b.sign() * hf * Vector2(1.0 if b.x > 60.0 else 0.0, 1.0 if b.y > 60.0 else 0.0)
		var dir := (b - a).normalized()
		var yaw := atan2(-dir.y, dir.x)
		var t := 0.0
		var len := a.distance_to(b)
		while t < len:
			var w := dice.randf_range(4.6, 6.2)
			var h := dice.randf_range(5.3, 6.2) + (1.6 if dice.randf() < 0.3 else 0.0)
			var wall: Color = walls[dice.randi() % walls.size()]
			var roof: Color = roofs[dice.randi() % roofs.size()]
			var skip := dice.randf() < 0.1
			var stack := dice.randf() < 0.65
			var p := a + dir * (t + w * 0.5)
			t += w
			if skip or (low and not r[2] and int(t) % 3 == 0):
				continue
			_house(near if r[2] else far, Vector3(p.x, land.ground(p.x, p.y) + 0.1, p.y), yaw, w * 0.5 - 0.02, 2.9, h, 2.2, wall, roof, stack and not low)


# ---------------------------------------------------------------- the city on the hill

static func _spire(st: SurfaceTool, at: Vector3, r: float, h: float, sides: int, roof: float, wall: Color, top: Color, domed := false) -> void:
	_prism(st, at - Vector3(0, 6.0, 0), r * 1.08, r, h + 6.0, sides, wall, ARCHED, false)
	_prism(st, at + Vector3(0, h, 0), r * 1.22, r * 1.22, 1.1, sides, MARBLE)
	if domed:
		_dome(st, at + Vector3(0, h + 1.1, 0), r * 1.1, sides + 2, 4, top)
	else:
		_prism(st, at + Vector3(0, h + 1.1, 0), r * 1.2, 0.0, roof, sides, top, METAL if top == GOLD else TILES)


static func _city(st: SurfaceTool, land: Land, low: bool) -> void:
	var c2 := land.out(CITY)
	var c := Vector3(c2.x, CITY_Y, c2.y)
	var face := atan2(-c2.x, -c2.y)   # (its front to the map)
	var bs := Basis(Vector3.UP, face)
	var p := func(x: float, z: float, y := 0.0) -> Vector3: return c + bs.x * x + bs.z * z + Vector3(0, y, 0)
	# the outer wall, open where the lane comes in; a tower at every other corner
	var n := 14 if low else 20
	for i in n:
		var a := TAU * (i + 0.5) / n + PI * 0.5
		var a1 := TAU * (i + 1.5) / n + PI * 0.5
		var w0: Vector3 = p.call(cos(a) * 55.0, sin(a) * 55.0, -9.0)
		var w1: Vector3 = p.call(cos(a1) * 55.0, sin(a1) * 55.0, -9.0)
		if i != n - 1:
			var o := (w0 + w1) * 0.5 - c
			_quad(st, w0, w1, w1 + Vector3(0, 18, 0), w0 + Vector3(0, 18, 0), Vector3(o.x, 0, o.z), CREAM.lerp(MARBLE, 0.5), STONE)
			_quad(st, w0 + Vector3(0, 18, 0), w1 + Vector3(0, 18, 0), w1 + Vector3(0, 19.2, 0) - o * 0.02, w0 + Vector3(0, 19.2, 0) - o * 0.02, Vector3(o.x, 40, o.z), GOLD, METAL)
		if i % 2 == 0 or i >= n - 2:
			_spire(st, w0 + Vector3(0, 9, 0), 3.8, 14.0, 6 if low else 8, 8.0, MARBLE, GOLD if i % 4 == 0 else SKY)
	for sg: float in [-1.0, 1.0]:   # the gate towers
		_spire(st, p.call(9.5 * sg, 55.0), 5.0, 21.0, 8, 0.0, MARBLE, GOLD, true)
	# an inner terrace, houses under it and on it
	_prism(st, c - Vector3(0, 4, 0), 37.0, 34.0, 13.0, 16 if low else 24, CREAM, STONE)
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED + 6
	var homes := 20 if low else 30
	for i in homes:
		var a := TAU * i / homes + dice.randf_range(-0.05, 0.05) + PI * 0.5
		var r := 45.0 + dice.randf_range(-3.0, 3.0)
		var w := dice.randf_range(2.6, 4.0)
		var h := dice.randf_range(6.0, 12.0)
		var blue := dice.randf() < 0.55
		var pale := dice.randf()
		if absf(angle_difference(a, PI * 0.5)) < 0.16:
			continue
		_house(st, p.call(cos(a) * r, sin(a) * r), face - a + PI * 0.5, w, 2.8, h, 3.2, MARBLE.lerp(CREAM, pale), SKY if blue else GOLD.darkened(0.12), false)
	var up := 9.0
	for i in 8 if low else 12:
		var a := TAU * (i + 0.5) / (8 if low else 12) + PI * 0.5
		var h: float = [16.0, 24.0, 19.0, 28.0][i % 4]
		_spire(st, p.call(cos(a) * 29.0, sin(a) * 29.0, up), 3.0 if i % 2 else 3.8, h, 6, 9.0, MARBLE if i % 3 else CREAM, SKY if i % 2 else GOLD, i % 4 == 1)
	# the hall: a pillared front, a drum and a golden dome, four slim towers
	_box(st, p.call(0, 4, up), 15.0, 13.0, 13.0, face, MARBLE, ARCHED)
	_quad(st, p.call(-15.6, 17.6, up + 13.0), p.call(15.6, 17.6, up + 13.0), p.call(0, 17.6, up + 19.5), p.call(0, 17.6, up + 19.5), bs.z, MARBLE)
	for sg: float in [-1.0, 1.0]:
		_quad(st, p.call(15.6 * sg, 17.8, up + 13.0), p.call(15.6 * sg, -9.0, up + 13.0), p.call(0, -9.0, up + 19.5), p.call(0, 17.8, up + 19.5), bs.x * sg + Vector3.UP, GOLD, METAL)
	for i in 6:
		_prism(st, p.call(-13.0 + i * 5.2, 19.2, up), 0.9, 0.75, 13.0, 6, MARBLE, PLAIN, false)
	_box(st, p.call(0, 18.6, up + 13.0), 15.6, 0.9, 1.7, face, MARBLE)
	_prism(st, p.call(0, 0, up + 13.0), 11.5, 11.0, 13.0, 12 if low else 16, MARBLE, ARCHED, false)
	_prism(st, p.call(0, 0, up + 26.0), 12.2, 12.2, 1.2, 12 if low else 16, GOLD, METAL)
	_dome(st, p.call(0, 0, up + 27.2), 11.4, 14 if low else 20, 5 if low else 7, GOLD)
	for sx: float in [-1.0, 1.0]:
		_spire(st, p.call(17.5 * sx, 14.0, up), 2.5, 40.0, 6, 13.0, MARBLE, SKY)
		_spire(st, p.call(19.0 * sx, -12.0, up), 3.2, 50.0, 6 if low else 8, 16.0, CREAM, GOLD)
	# the great tower behind it, and the halo over that
	var t: Vector3 = p.call(0, -19.0, up)
	_prism(st, t, 6.4, 5.6, 50.0, 8, MARBLE, ARCHED, false)
	_prism(st, t + Vector3(0, 50, 0), 6.9, 6.9, 1.5, 8, GOLD, METAL)
	_prism(st, t + Vector3(0, 51.5, 0), 4.6, 4.2, 15.0, 8, MARBLE, ARCHED, false)
	_prism(st, t + Vector3(0, 66.5, 0), 5.2, 5.2, 1.2, 8, GOLD, METAL)
	_prism(st, t + Vector3(0, 67.7, 0), 4.6, 0.0, 26.0, 8, GOLD, METAL)
	_halo(st, t + Vector3(0, 86.0, 0), 19.0, 1.25, 0.3, 24 if low else 36, 4 if low else 6)


# ---------------------------------------------------------------- the village in the west

static func _village(st: SurfaceTool, land: Land, low: bool) -> void:
	var c := land.out(VILLAGE)
	var face := atan2(-c.x, -c.y)
	var bs := Basis(Vector3.UP, face)
	var homes := [[-38, -14, 0.3], [-9, -36, -0.15], [-19, 3, 0.5], [-34, 6, 0.9], [14, -15, 0.1], [27, -9, -0.3], [20, 5, -0.6], [36, 9, -0.8], [-9, 17, 0.1], [-24, 21, 0.35], [24, 21, -0.25],
			[10, 19, -0.1], [-42, -14, 0.4], [40, -16, -0.5], [2, -27, 0.0]]
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED + 7
	for i in homes.size():
		var e: Array = homes[i]
		var w := dice.randf_range(3.6, 4.8)
		var h := dice.randf_range(3.6, 5.6)
		var pale := dice.randf()
		if low and i % 4 == 3:
			continue
		var p := Vector3(c.x, 0, c.y) + bs.x * float(e[0]) - bs.z * float(e[1])
		if land.lane_near(Vector2(p.x, p.z)).x < 7.5:
			continue
		p.y = land.ground(p.x, p.z) + 0.2
		_house(st, p, face + float(e[2]) + (PI * 0.5 if i % 4 == 2 else 0.0), w, 3.3, h, 3.6, MARBLE.lerp(CREAM, pale), SKY if i % 3 else GOLD.darkened(0.1))
	# a chapel: a nave, a bell tower with an open top, a little halo
	var at := Vector3(c.x, 0, c.y) - bs.z * 12.0
	at.y = land.ground(at.x, at.z)
	_house(st, at + bs.x * 9.5, face, 8.0, 4.4, 7.0, 5.5, MARBLE, SKY, false)
	_box(st, at - Vector3(0, 3, 0), 2.8, 21.0, 2.8, face, MARBLE, ARCHED)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(st, at + bs.x * 2.3 * sx + bs.z * 2.3 * sz + Vector3(0, 18, 0), 0.45, 4.6, 0.45, face, MARBLE, PLAIN, false)
	_turned(st, at + Vector3(0, 18.7, 0), [Vector2(1.25, 0.0), Vector2(0.95, 0.7), Vector2(0.7, 1.7), Vector2(0.0, 2.3)], 8, GOLD)
	_box(st, at + Vector3(0, 22.6, 0), 3.2, 0.6, 3.2, face, GOLD, METAL)
	_prism(st, at + Vector3(0, 23.2, 0), 4.3, 0.0, 10.0, 4, SKY, TILES, false, PI * 0.25 - face)
	_halo(st, at + Vector3(0, 35.0, 0), 2.6, 0.3, 0.3, 16, 5)


# ---------------------------------------------------------------- islands in the air

# [place, height, radius, seed, a fall of water, a temple]
const ISLANDS := [[Vector2(178, -128), 58.0, 25.0, 1, true, true], [Vector2(262, 26), 82.0, 21.0, 2, true, false], [Vector2(-232, -128), 72.0, 23.0, 3, true, true],
		[Vector2(-150, 214), 70.0, 25.0, 4, true, true], [Vector2(196, 226), 96.0, 20.0, 5, false, false], [Vector2(226, -96), 84.0, 9.0, 6, false, false],
		[Vector2(-196, 176), 92.0, 8.0, 7, false, false], [Vector2(118, -250), 88.0, 13.0, 8, true, false], [Vector2(-150, -250), 98.0, 11.0, 9, false, false]]


static func _islands(st: SurfaceTool, fall: SurfaceTool, puffs: Array, groves: Array, land: Land, low: bool, B) -> void:
	for isle: Array in ISLANDS:
		var c2 := land.out(isle[0])
		var at := Vector3(c2.x, isle[1], c2.y)
		var R: float = isle[2]
		var dice := RandomNumberGenerator.new()
		dice.seed = SEED + 100 + int(isle[3])
		var big := R > 15.0
		var n := (11 if big else 7) if low else (18 if big else 11)
		var edge := []
		for i in n:
			edge.append(R * dice.randf_range(0.82, 1.1))
		var rings := []   # the top (a soft mound, its lip), then the rock hanging under it
		for e: Array in [[0.55, 1.6, 0.0], [0.9, 0.7, 0.0], [1.0, 0.0, 0.0], [0.93, -0.12, 1.0], [0.68, -0.42, 1.6], [0.36, -0.8, 1.6], [0.13, -1.2, 1.0]]:
			var ring := []
			for i in n:
				var a := TAU * i / n
				var y: float = float(e[1]) if float(e[2]) <= 0.0 else float(e[1]) * R * (1.0 + 0.12 * float(e[2]) * dice.randf_range(-1.0, 1.0))
				var rr: float = float(edge[i]) * float(e[0]) * (1.0 if float(e[2]) <= 0.0 else dice.randf_range(0.86, 1.14))
				ring.append(at + Vector3(cos(a) * rr, y, sin(a) * rr))
			rings.append(ring)
		var grass := Color(0.45, 0.62, 0.32)
		var rock := HS._glow(Color(0.86, 0.79, 0.8), 0.14)   # (seen from below, in its own shade: a little light of its own)
		for i in n:
			var i1 := (i + 1) % n
			_quad(st, rings[0][i], rings[0][i1], at + Vector3(0, 2.0, 0), at + Vector3(0, 2.0, 0), Vector3.UP, grass)
			for j in rings.size() - 1:
				var out: Vector3 = ((rings[j][i] + rings[j][i1]) * 0.5 - at)
				if j < 2:
					_quad(st, rings[j + 1][i], rings[j + 1][i1], rings[j][i1], rings[j][i], Vector3.UP, grass.darkened(0.05 * j))
				else:
					var col := rock.darkened(0.06 * (j - 2) + dice.randf_range(0.0, 0.08))
					_quad(st, rings[j + 1][i], rings[j + 1][i1], rings[j][i1], rings[j][i], Vector3(out.x, -4.0, out.z), col if j > 2 else grass.darkened(0.25), PLAIN)
			var tip := at + Vector3(0, -1.45 * R, 0)
			_quad(st, rings[-1][i], rings[-1][i1], tip, tip, Vector3((rings[-1][i] as Vector3).x - at.x, -1.0, (rings[-1][i] as Vector3).z - at.z), rock.darkened(0.3))
		var toward := Vector3(-at.x, 0, -at.z).normalized()
		var side := toward.cross(Vector3.UP)
		if isle[5]:
			_temple(st, at + Vector3(0, 1.5, 0) - toward * R * 0.1, R * 0.27, low)
		if isle[4]:   # over the edge that faces the map, arching out a little and down
			var from := at + toward * R * 0.8 + side * R * 0.28
			var drop := minf(at.y + 2.0, R * 2.9)
			var steps := 8 if low else 12
			var pts := []
			for i in steps + 1:
				var t := float(i) / steps
				pts.append([from + toward * (R * 0.28 * sqrt(t) + 0.6) + Vector3(0, 1.4 - drop * t * t if i > 0 else 1.4, 0), R * lerpf(0.13, 0.2, t), t])
			for i in steps:
				for t: Array in [[0, 1, 2], [0, 2, 3]]:
					for e: int in t:
						var q: Array = pts[i + (1 if e in [2, 3] else 0)]
						var sg := 1.0 if e in [1, 2] else -1.0
						fall.set_normal(toward)
						fall.set_uv(Vector2(sg * 0.5 + 0.5, drop * float(q[2]) * float(q[2])))
						fall.set_uv2(Vector2(q[2], 0))
						fall.add_vertex((q[0] as Vector3) + side * sg * float(q[1]))
		# a few trees on it
		for i in (3 if low else 4) if big else (1 if low else 2):
			var a := dice.randf() * TAU
			var r := R * dice.randf_range(0.42, 0.7)
			groves.append([at + Vector3(cos(a) * r, 0.75, sin(a) * r), dice.randf_range(0.9, 1.5), dice.randf() * TAU, dice.randf_range(0.9, 1.2), BLOSSOM * dice.randf_range(0.85, 1.05) if dice.randf() < 0.5 else LEAF])
		# cloud under its lip
		if big:
			for i in 2 if low else 4:
				var a := dice.randf() * TAU
				B._heap(puffs, at + Vector3(cos(a) * R * 0.75, -R * dice.randf_range(0.5, 0.95), sin(a) * R * 0.75), R * dice.randf_range(0.2, 0.34), 3 if low else 4, 1.0, Color(1.0, 0.97, 0.97), dice, 1.5)


static func _temple(st: SurfaceTool, at: Vector3, r: float, low: bool) -> void:
	var n := 6 if low else 8
	_prism(st, at - Vector3(0, 0.8, 0), r * 1.25, r * 1.2, 1.5, 12, MARBLE)
	for i in n:
		var a := TAU * i / n
		_prism(st, at + Vector3(cos(a) * r, 0.7, sin(a) * r), r * 0.1, r * 0.085, r * 1.25, 5, MARBLE, PLAIN, false)
	_prism(st, at + Vector3(0, 0.7 + r * 1.25, 0), r * 1.18, r * 1.18, r * 0.2, 12, MARBLE)
	_dome(st, at + Vector3(0, 0.7 + r * 1.45, 0), r * 1.05, 12, 4, GOLD)


# ---------------------------------------------------------------- the lake, the great tree, the clouds, the light

static func _lake(n: Node3D, land: Land, low: bool, haze) -> void:
	var c := land.out(LAKE)
	var sides := 28 if low else 48
	var st := _tool()
	st.set_normal(Vector3.UP)
	for i in sides:
		for part in [[0.0, 0.7], [0.7, 1.0]]:
			var v := []
			for e: Array in [[i, part[0]], [i + 1, part[0]], [i + 1, part[1]], [i, part[1]]]:
				var a := TAU * (int(e[0]) % sides) / sides
				v.append([Vector3(c.x + cos(a) * 52.0 * float(e[1]), LAKE_Y, c.y + sin(a) * 52.0 * float(e[1])), smoothstep(0.55, 1.0, float(e[1]))])
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if float(part[0]) > 0.0 else [[0, 2, 3]]):
				for e: int in t:
					st.set_color(Color(v[e][1], 0, 0))
					st.add_vertex(v[e][0])
	_mesh(n, "Lake", _done(st), _material("lake", land.half), haze)


# A tree in blossom on its own hill, about 80 m tall: its crown is heaped billows, tinted.
static func _great_tree(n: Node3D, land: Land, low: bool, haze, B) -> void:
	var c := land.out(TREE)
	var at := Vector3(c.x, land.ground(c.x, c.y) - 2.0, c.y)
	var st := _tool()
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2(PLAIN, 1.0))
	var bark := Color(0.86, 0.8, 0.76)
	var sides := 6 if low else 9
	BG._limb(st, [at, at + Vector3(0.5, 6, 0), at + Vector3(-0.5, 18, 0.5), at + Vector3(1.0, 31, 0), at + Vector3(0, 46, 0)], [9.0, 5.4, 4.2, 3.6, 1.8], sides, bark)
	var puffs := []
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED + 8
	var boughs := 9
	for i in boughs:
		var a := TAU * i / boughs + dice.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var y0 := dice.randf_range(20.0, 32.0)
		var reach := dice.randf_range(17.0, 27.0)
		var end := at + d * reach + Vector3(0, y0 + dice.randf_range(9.0, 18.0), 0)
		BG._limb(st, [at + Vector3(0, y0, 0) + d * 2.0, at + d * reach * 0.5 + Vector3(0, y0 + 5.0, 0), end], [1.9, 1.2, 0.5], 4 if low else 6, bark.darkened(0.06))
		_blossom(puffs, end + Vector3(0, 3, 0), dice.randf_range(11.0, 14.0), dice, low)
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		_blossom(puffs, at + Vector3(cos(a) * 12.0, dice.randf_range(50.0, 57.0), sin(a) * 12.0), dice.randf_range(12.0, 14.0), dice, low)
	_blossom(puffs, at + Vector3(0, 65, 0), 13.0, dice, low)
	st.generate_normals()
	st.index()
	_mesh(n, "GreatTree", st.commit(), _material("far_works", land.half), haze)
	B._billow_field(n, "GreatCrown", puffs, haze, 0.3, true)
	n.get_node("GreatCrown").set_meta("spots", puffs.map(func(pf): return Transform3D(Basis().scaled(pf[1]), pf[0])))


static func _blossom(out: Array, at: Vector3, r: float, dice: RandomNumberGenerator, low: bool) -> void:
	for k in 5:
		var d := Vector3(dice.randf_range(-1, 1), dice.randf_range(-0.45, 0.6), dice.randf_range(-1, 1)) * r * (0.75 if k > 0 else 0.0)
		var rr := r * (0.75 if k == 0 else dice.randf_range(0.42, 0.6))
		var pink := Color(0.98, 0.72, 0.8).lerp(Color(1.0, 0.87, 0.84), dice.randf())
		if low and k > 3:
			continue
		out.append([at + d, Vector3(rr, rr, rr), 0.0, Color(pink.r, pink.g, pink.b, 0.72 if d.y < 0.0 else 1.0)])


# Heaped clouds standing round behind the hills, a bank lying about the city's hill.
static func _clouds(puffs: Array, land: Land, low: bool, B) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED + 9
	var c := land.out(CITY)
	for i in 15:
		var a := TAU * i / 15.0 + dice.randf_range(-0.12, 0.12)
		var r := dice.randf_range(76.0, 92.0)
		var s := dice.randf_range(8.0, 13.0)
		var p := c + Vector2(cos(a), sin(a)) * r
		var y := land.ground(p.x, p.y) + s * dice.randf_range(0.1, 0.35)
		if land.lane_near(p).x < 24.0 or (low and i % 3 == 2):
			continue
		B._heap(puffs, Vector3(p.x, y, p.y), s, 3 if low else 5, 1.0, Color(1.0, 0.98, 0.97), dice, 1.7)
	var n := 19
	for i in n:
		var a := TAU * i / n + dice.randf_range(-0.1, 0.1)
		var r := dice.randf_range(500.0, 760.0)
		var s := dice.randf_range(44.0, 82.0)
		var y := dice.randf_range(70.0, 150.0)
		var own := RandomNumberGenerator.new()
		own.seed = SEED + 200 + i
		B._heap(puffs, Vector3(cos(a) * r, y, sin(a) * r), s, 5 if low else 8, 1.0, Color(1.0, 0.95, 0.93), own, 1.9)


static func _glory(n: Node3D, land: Land, _haze) -> void:
	var c2 := land.out(CITY)
	var out := Vector3(c2.x, 0, c2.y).normalized()
	var at := Vector3(c2.x, CITY_Y + 62.0, c2.y) + out * 70.0
	var side := out.cross(Vector3.UP)
	var st := _tool()
	st.set_normal(-out)
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		for e: int in t:
			var x := 1.0 if e in [1, 2] else -1.0
			var y := 1.0 if e in [2, 3] else -1.0
			st.set_uv(Vector2(x * 0.5 + 0.5, 0.5 - y * 0.5))
			st.add_vertex(at + side * x * 190.0 + Vector3(0, y * 150.0, 0))
	_mesh(n, "Glory", _done(st), _material("glory", land.half), _haze)


# ---------------------------------------------------------------- trees

static var _trees := {}


# About 5 m tall at size 1. The firs are the Battleground scenery's; the leafy one is lighter than its oak (two lumps, not three):
# the leaves are the shader's work.
static func _tree(kind: String, low: bool) -> ArrayMesh:
	if kind == "fir":
		return BG._tree("fir", low)
	if not _trees.has(low):
		var st := _tool()
		BG._limb(st, [Vector3(0, -0.6, 0), Vector3(0, 2.0, 0)], [0.26, 0.17], 3, Color(0.11, 0.1, 0.05))   # (dark: a tree in blossom is tinted trunk and all)
		BG._crown(st, Vector3(0, 3.0, 0), 1.75, 5 if low else 7, 3)
		if not low:
			BG._crown(st, Vector3(0.95, 2.45, 0.45), 1.2, 5, 3)
		st.generate_normals()
		st.index()
		_trees[low] = st.commit()
	return _trees[low]


static func _plant(n: Node3D, nm: String, kind: String, spots: Array, low: bool, mat: Material, haze) -> void:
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
		var s: Array = spots[i]   # [foot, size, turn, how tall for it, colour, (how thick for it)]
		var thick: float = float(s[1]) * (float(s[5]) if s.size() > 5 else 1.0)
		put.append(Transform3D(Basis(Vector3.UP, s[2]).scaled(Vector3(thick, float(s[1]) * float(s[3]), thick)), s[0]))
		put_in.set_instance_transform(i, put[i])
		put_in.set_instance_color(i, s[4])
	put_in.done()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.set_meta("spots", put)
	n.add_child(mmi)
	if haze != null:
		haze.mats.append([mat, 1.0])


# Woods behind her tree lines (as tall as they are), an avenue along each road from her gap to the gate, clumps over the country.
static func _woods(n: Node3D, land: Land, groves: Array, rng: RandomNumberGenerator, low: bool, haze) -> void:
	var near_f := []
	var near_o := []
	var far_f := []
	var far_o := []
	var half := land.half
	for r: Dictionary in land.roads:   # the avenues: slim dark trees, a pair every 7 m
		var wall := Roads.to_past(r["at"], r["dir"], half, 0.0)
		for i in 5:
			for sg: float in [-1.0, 1.0]:
				var s := rng.randf_range(0.94, 1.08)
				var turn := rng.randf() * TAU
				var tint := LEAF * rng.randf_range(0.9, 1.05)
				var t := wall + 14.5 + i * 7.0
				var p: Vector2 = r["at"] + r["dir"] * t + r["x"] * (9.6 + float(r["inner"]) - 6.4) * sg
				if t > float(r["gate"]) - 4.0 or land.past(p.x, p.y) < 9.0:
					continue
				near_f.append([Vector3(p.x, land.ground(p.x, p.y), p.y), 1.75 * s, turn, 1.05, tint, 0.52])
	for tries in 7000:
		if near_f.size() + near_o.size() >= 130 and far_f.size() + far_o.size() >= 108:
			break
		var a := rng.randf() * TAU
		var dir := Vector2.from_angle(a)
		var pick := rng.randf()
		var go := rng.randf()
		var size := rng.randf_range(1.45, 2.05)
		var yaw := rng.randf() * TAU
		var tall := rng.randf_range(0.9, 1.15)
		var shade := rng.randf_range(0.82, 1.12)
		var tint := LEAF * shade
		var sq := half / maxf(absf(dir.x), absf(dir.y))
		if tries % 2 == 0:
			if near_f.size() + near_o.size() >= 130:
				continue
			var p := dir * (sq + 15.0 + 27.0 * pow(go, 1.3))
			if land.ring(a) - p.length() < 4.0 or land.road_off(p) < 12.5:
				continue
			if p.x > 2.0 and p.y > 18.0 and p.x < half + 40.0 and p.y < half + 44.0:   # (the rows of houses)
				continue
			var crowd := false
			for o: Array in near_f + near_o:
				if Vector2((o[0] as Vector3).x, (o[0] as Vector3).z).distance_to(p) < 3.2:
					crowd = true
					break
			if crowd:
				continue
			var spot := [Vector3(p.x, land.ground(p.x, p.y), p.y), size, yaw, tall, BLOSSOM * shade if pick > 0.93 else tint]
			(near_f if pick < 0.42 else near_o).append(spot)
			continue
		if far_f.size() + far_o.size() >= 108:
			continue
		var p := dir * (land.ring(a) + 8.0 + 230.0 * pow(go, 1.4))
		var w := _wooded(land, p.x, p.y)
		if land.lane_near(p).x < 6.5 + size or w < -0.35:
			continue
		if w < 0.05 and pick < 0.94:
			continue
		if land.out(LAKE).distance_to(p) < 56.0:
			continue
		var pink := pick > 0.97 or fmod(pick * 7.0, 1.0) > 0.9
		var spot := [Vector3(p.x, land.ground(p.x, p.y), p.y), size * 1.25, yaw, tall, BLOSSOM * shade if pink else tint]
		(far_f if not pink and land.fine.get_noise_2d(p.x * 0.4, p.y * 0.4) + (fmod(pick * 13.0, 1.0) - 0.5) * 0.5 > 0.0 else far_o).append(spot)
	for l: Array in [["NearFirs", "fir", near_f, "near_leaf"], ["NearOaks", "oak", near_o, "near_leaf"], ["FarFirs", "fir", far_f, "far_leaf"], ["FarOaks", "oak", far_o, "far_leaf"]]:
		var spots: Array = l[2]
		if low:   # (fewer, in the same places; the avenues whole)
			spots = []
			for i in (l[2] as Array).size():
				if i % 2 == 0 or (l[0] == "NearFirs" and i < 10 * land.roads.size()):
					spots.append(l[2][i])
		_plant(n, l[0], l[1], spots, low, _material(l[3], half), haze if l[3] == "far_leaf" else null)
	_plant(n, "IslandTrees", "oak", groves, low, _material("far_leaf", half), haze)
