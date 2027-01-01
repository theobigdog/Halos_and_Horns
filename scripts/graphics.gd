# The look of the world: sky, sun, fog, glow, shadows, and the graphics quality
# setting (Low / Medium / High) that turns the costly parts on or off.
extends Node

const Surfaces = preload("res://scripts/surfaces.gd")
const Effects = preload("res://scripts/effects.gd")
const Models = preload("res://scripts/models.gd")
const WetStreet = preload("res://scripts/wet_street.gd")
const CloudBank = preload("res://scripts/cloud_bank.gd")

const QUALITY_NAMES := ["Low", "Medium", "High"]
# Settings' Graphics list (Dec 14): "Potato" is Low with the last costly extras off too (integrated graphics, old
# laptops). It is quality 0 plus the `potato` flag, so everything that reads `quality` treats it as Low.
const PRESET_NAMES := ["Potato", "Low", "Medium", "High"]
static var potato := false
var bare_sun := 1.0       # (map_moods.gd: the sun's share where nothing casts a shadow, and how far its shadows go at least)
var shadow_reach := 0.0

# The sky: heavenly lavender overhead, a hellish glow at the horizon, a soft sun
# and slow drifting clouds. (A sky shader, so there are no image files.)
# Dec 14 (perf audit on an integrated Radeon at 1080p): the sky was the single biggest cost on a weak graphics card,
# 8-10 ms of a 25 ms frame on an empty map (six fbm calls of six noise layers for every sky pixel). The clouds, gradient,
# overcast and rainbow are now drawn in a pass at half resolution (Medium, High) or a quarter (Low, Potato) and
# stretched over the sky (they are soft, so it doesn't show); the sun's disk and the stars, which are sharp, are still
# drawn at full resolution on top. The radiance cubemap (the sky's light on everything) is drawn in full as before.
# %RES% is "half" or "quarter" (two shaders: `_sky_shaders`).
const SKY_SHADER := """
shader_type sky;
render_mode use_%RES%_res_pass;

uniform vec3 top_color = vec3(0.32, 0.27, 0.62);
uniform vec3 mid_color = vec3(0.62, 0.5, 0.82);
uniform vec3 horizon_color = vec3(1.0, 0.58, 0.38);
uniform vec3 ground_color = vec3(0.28, 0.16, 0.14);
uniform vec3 cloud_color = vec3(1.0, 0.86, 0.9);
uniform float cloud_amount = 0.5;
uniform float stars = 0.0;
uniform float overcast = 0.0;
uniform vec3 overcast_tint = vec3(0.92, 0.92, 1.0);   // the lid's grey (the ash scenery's is warmer)
uniform float puffy = 0.0;      // big puffy cumulus clouds ("sunny, some clouds")
uniform float rainbow = 0.0;    // after the rain, in daylight
uniform float cumulus = 0.0;    // heaped clouds standing round the horizon (a map's own sky: bright_days.gd), in place of the streaks and puffs
uniform float ash = 0.0;        // the "Ash daylight" scenery: a pale lid with big soft masses of darker cloud

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	// each layer turned at an angle, so the clouds never line up on a grid
	mat2 turn = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6));
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = turn * p + vec2(3.1, 1.7);
		a *= 0.5;
	}
	return v;
}

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
// How deep inside a heap of cloud this spot of the sky is (under 0: outside). Heaps stand on a level foot, each as tall as the low noise
// says; their skin is billows (|noise|: round outward, creased inward), smaller ones on bigger ones.
float heap_at(vec3 d, float seed, float foot, float tall, float size) {
	vec3 q = d * size;
	float who = noise3(vec3(normalize(d.xz) * size * 0.42, seed));
	float top = foot + tall * smoothstep(0.34, 0.8, who) * (0.65 + 0.7 * noise3(vec3(normalize(d.xz) * size * 0.9, seed + 4.0)));
	float b = 0.0;
	float a = 0.5;
	vec3 r = q * vec3(1.0, 1.25, 1.0) + seed;
	for (int i = 0; i < 5; i++) {
		b += a * abs(noise3(r) * 2.0 - 1.0);
		r = r.yzx * 2.05 + vec3(3.1, 1.7, 5.3);
		a *= 0.52;
	}
	float up = (top - d.y) / tall + (b - 0.42) * 1.15 * smoothstep(foot - 0.02, foot + tall * 0.35, d.y);
	return min(up, (d.y - foot + 0.006 * b) / tall * 3.5) - 0.06;
}

// Everything soft: gradient, clouds, overcast, rainbow. Returns the colour; `c` is how cloudy (it hides the stars).
vec4 soft_sky(vec3 dir, vec3 to_sun) {
	float y = dir.y;
	vec3 col;
	float c = 0.0;
	if (ash > 0.5 && y > 0.0) {
		// broad rounded masses with soft edges, laid on a low dome (a flat ceiling drew them out in streaks at the horizon)
		col = mix(horizon_color, mid_color, smoothstep(0.02, 0.3, y));
		vec2 q = -dir.xz / (y + 0.42) * 0.85 + vec2(3.7, 9.2);   // (turned so north is the pale side)
		float low = smoothstep(0.03, 0.22, y);
		float f = fbm(q);
		float f2 = fbm(q * 0.8 + vec2(5.1, 1.3)) + 0.05 * smoothstep(0.25, 0.8, y);
		col = mix(col, cloud_color, smoothstep(0.43, 0.49, f) * low * (1.0 - 0.55 * smoothstep(0.45, 0.7, f2)));   // a paler layer behind...
		col = mix(col, top_color, smoothstep(0.485, 0.52, f2) * low * mix(0.5, 0.75, smoothstep(0.5, 0.68, f2)));   // ...the dark masses in front
	} else if (y > 0.0) {
		col = mix(horizon_color, mid_color, smoothstep(0.0, 0.25, y));
		col = mix(col, top_color, smoothstep(0.25, 0.9, y));
		// clouds: painted on a high flat ceiling, thinning toward the horizon
		// (they don't drift: a moving sky would cost a redraw every frame)
		vec2 uv = dir.xz / max(y, 0.05) * 0.6;
		c = smoothstep(0.45 - cloud_amount * 0.2, 0.95, fbm(uv));
		c *= smoothstep(0.02, 0.25, y);
		c *= 1.0 - cumulus * 0.8;
		col = mix(col, cloud_color * mix(0.85, 1.05, fbm(uv * 2.0)), c * 0.75 * (1.0 - puffy * 0.7));
		if (cumulus > 0.0) {
			// three rows of them, the far ones low, small and hazy
			vec3 aside = normalize(vec3(to_sun.x, to_sun.y + 0.35, to_sun.z)) * 0.03;
			for (int i = 0; i < 3; i++) {
				float near = float(i) * 0.5;
				float foot = mix(0.012, 0.1, near);
				float tall = mix(0.13, 0.34, near) * mix(0.55, 1.0, cumulus);
				float size = mix(7.5, 3.4, near);
				float seed = 11.0 + 17.0 * float(i);
				float d = heap_at(dir, seed, foot, tall, size);
				float in_it = smoothstep(0.0, mix(0.07, 0.045, near), d);
				if (in_it > 0.0) {
					float toward = heap_at(normalize(dir + aside * mix(0.5, 1.0, near)), seed, foot, tall, size);
					float lit = clamp(0.62 + (d - toward) * 2.6, 0.0, 1.0) * mix(0.72, 1.0, smoothstep(foot, foot + tall * 0.55, y));
					vec3 shade = mix(mid_color, vec3(0.62, 0.68, 0.82), 0.72);
					vec3 cc = mix(shade, cloud_color * 1.12, smoothstep(0.12, 0.85, lit));
					cc = mix(cc, cloud_color * 1.2, (1.0 - smoothstep(0.0, 0.2, d)) * 0.35);            // (light through the thin edge)
					cc = mix(cc, mix(horizon_color, mid_color, 0.25), mix(0.5, 0.06, near));            // (the haze between)
					col = mix(col, cc, in_it * min(cumulus * 1.6, 1.0));
					c = max(c, in_it);
				}
			}
		}
		// puffy clouds (Wife's notes, Nov 21: "sunny, some clouds" barely differed from clear): big
		// separate heaps, bright where the sun hits them and greyer underneath
		if (puffy > 0.0 && cumulus <= 0.0) {
			vec2 pu = dir.xz / max(y, 0.06) * 0.22 + vec2(7.0, 3.0);
			float d = fbm(pu) + 0.25 * fbm(pu * 3.0);
			float heap = smoothstep(0.64, 0.71, d) * smoothstep(0.02, 0.15, y);
			float lit = clamp((d - fbm(pu + to_sun.xz * 0.12) - 0.25 * fbm((pu + to_sun.xz * 0.12) * 3.0)) * 5.0 + 0.55, 0.0, 1.0);
			vec3 pc = cloud_color * mix(0.7, 1.12, lit);
			col = mix(col, pc, heap * puffy);
			c = max(c, heap * puffy);
		}
	} else {
		col = mix(horizon_color * 0.8, ground_color, smoothstep(0.0, -0.3, y));
	}
	// overcast: a flat grey lid of cloud
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	col = mix(col, vec3(lum) * overcast_tint, overcast * smoothstep(-0.05, 0.1, y));
	// a rainbow opposite the sun: after the rain in the daytime (Wife's notes, Nov 21), and always by day over the
	// "Rainbow valley" scenery (Ted, Dec 2: "a nice rainbow... gentle, not a cartoon stripe"). Each colour is its own
	// soft band at its own angle (red outermost at about 42 degrees, violet inside at 40), so they blend into each
	// other as a real bow does; the sky is a touch brighter inside it, darker in the band out to the faint second bow
	// (51-53 degrees, its colours the other way round), and it fades out toward the ground.
	if (rainbow > 0.0 && y > -0.02) {
		vec3 anti = normalize(vec3(-to_sun.x, -0.2, -to_sun.z));
		float ang = degrees(acos(clamp(dot(dir, anti), -1.0, 1.0)));
		vec3 peak = vec3(42.0, 41.15, 40.35);
		vec3 bow = vec3(1.0, 0.85, 0.95) * exp(-pow(abs((vec3(ang) - peak) / 0.75), vec3(2.0)));
		bow += vec3(0.55, 0.25, 0.6) * exp(-pow(abs((vec3(ang) - vec3(39.2, 39.0, 38.8)) / 0.5), vec3(2.0))) * 0.35;   // a faint pink-violet fringe inside
		vec3 bow2 = vec3(1.0, 0.85, 0.95) * exp(-pow(abs((vec3(ang) - vec3(51.0, 52.0, 52.9)) / 1.0), vec3(2.0))) * 0.32;
		float base = smoothstep(-0.02, 0.2, y);
		float inside = (1.0 - smoothstep(36.0, 40.5, ang)) * smoothstep(10.0, 34.0, ang) * 0.035;
		float dark = smoothstep(42.5, 44.0, ang) * (1.0 - smoothstep(49.5, 51.0, ang)) * 0.07;
		col = col * (1.0 - dark * rainbow * base) + (bow + bow2) * rainbow * 0.42 * base + vec3(inside) * rainbow * base;
	}
	return vec4(col, c);
}

// The sharp things, at full resolution: stars at night (hidden behind the clouds) and the sun, a bright disk with a
// warm halo around it (hidden by heavy cloud).
vec3 sharp_sky(vec3 dir, float c, vec3 to_sun, vec3 sun_col) {
	vec3 col = vec3(0.0);
	if (dir.y > 0.0 && stars > 0.0) {
		vec2 cell = floor(dir.xz / max(dir.y, 0.08) * 60.0);
		float star = step(0.9965, hash(cell)) * (0.5 + 0.5 * hash(cell + 7.0));
		col += vec3(star) * stars * smoothstep(0.08, 0.35, dir.y) * (1.0 - c);
	}
	float sun = max(dot(dir, to_sun), 0.0);
	col += sun_col * (pow(sun, 900.0) * 6.0 + pow(sun, 12.0) * 0.25) * (1.0 - max(overcast, ash));
	return col;
}

void sky() {
	if (AT_%RESU%_RES_PASS) {
		vec4 soft = soft_sky(EYEDIR, LIGHT0_DIRECTION);
		COLOR = soft.rgb;
		ALPHA = soft.a;
	} else if (AT_CUBEMAP_PASS) {
		vec4 soft = soft_sky(EYEDIR, LIGHT0_DIRECTION);
		COLOR = soft.rgb + sharp_sky(EYEDIR, soft.a, LIGHT0_DIRECTION, LIGHT0_COLOR);
	} else {
		vec4 soft = %RESU%_RES_COLOR;
		COLOR = soft.rgb + sharp_sky(EYEDIR, soft.a, LIGHT0_DIRECTION, LIGHT0_COLOR);
	}
}
"""

static var quality := 1
static var gloom_light := []   # the look's light, for a darkhouse built later (darkhouse_gloom.gd)
static var to_sun := Vector3(0.32, 0.77, 0.56)   # ...and where the sun stands, for sunflowers (flora.gd). How dark it is: Lamp.darkness
static var _sky_shaders := {}


# The sky shader for a quality: its soft part at a quarter of the resolution on Low, half on Medium and High.
static func sky_shader(q: int) -> Shader:
	var res := "quarter" if q <= 0 else "half"
	if not _sky_shaders.has(res):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SKY_SHADER.replace("%RESU%", res.to_upper()).replace("%RES%", res))
		_sky_shaders[res] = sh
	return _sky_shaders[res]

# Falling snow or rain: one mesh of many little quads, moved entirely in the shader (no particle
# system: those draw from the game's shared random numbers). Each drop has a fixed spot in a box
# that wraps around the camera, so it looks still in the world as you move through it.
const FALL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;

uniform vec3 center;
uniform vec3 box = vec3(44.0, 26.0, 44.0);
uniform float speed = 2.0;
uniform float drift = 0.6;
uniform float size = 0.06;
uniform float stretch = 1.0;     // rain: long thin streaks
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.85);
uniform float round_drop = 1.0;  // snow: soft round flakes
uniform sampler2D roofs : filter_nearest, repeat_disable, hint_default_black;   // how high the topmost solid is over each spot (roof_map.gd)
uniform float roofs_half = 0.0;  // half the map's width; 0 = not felt yet: it falls everywhere
varying vec2 uv;
varying float fade;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec3 s = seed.xyz * box;
	float t = TIME * speed * (0.75 + seed.w * 0.5);
	vec3 moved = s + vec3(sin(TIME * 0.7 + seed.w * 20.0) * drift, -t, cos(TIME * 0.5 + seed.w * 11.0) * drift);
	vec3 corner = center - box * 0.5;
	vec3 p = corner + mod(moved - corner, box);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = stretch > 1.0 ? vec3(0.0, 1.0, 0.0) : normalize(INV_VIEW_MATRIX[1].xyz);
	uv = UV;
	// Far flakes used to shrink below a pixel and twinkle on and off ("too much flicker everywhere": Ted,
	// Nov 26): never smaller than about two pixels, fainter instead as they grow. And they fade out before
	// the edges of the box, where they wrap round (they used to pop in and out there).
	float dist = length(p - CAMERA_POSITION_WORLD);
	float px = dist * 0.0032;                    // about two pixels at 1080p
	float sz = max(size, px);
	vec3 rel = abs(p - center) / (box * 0.5);
	fade = (size * size) / (sz * sz) * (1.0 - smoothstep(0.6, 0.95, max(max(rel.x, rel.z), rel.y)));
	if (roofs_half > 0.0 && max(abs(p.x), abs(p.z)) < roofs_half && p.y < textureLod(roofs, (p.xz / roofs_half) * 0.5 + 0.5, 0.0).r) {
		sz = 0.0;   // (under a roof: dry)
	}
	VERTEX = p + right * (UV.x - 0.5) * sz + up * (UV.y - 0.5) * sz * stretch;
}

void fragment() {
	vec2 d = uv - 0.5;
	float a = round_drop > 0.5 ? 1.0 - smoothstep(0.2, 0.5, length(d)) : 1.0 - smoothstep(0.25, 0.5, abs(d.x));
	ALBEDO = tint.rgb;
	ALPHA = tint.a * a * fade * smoothstep(1.2, 3.5, length(VERTEX));   // (no huge blobs right in your face)
}
"""

# Time of day (a map setting: Ted, Nov 19). Day is the original look.
const TIMES := {
	"day": {"sun_rot": -50.0, "sun_color": Color(1.0, 0.93, 0.82), "sun_energy": 1.15, "fill": 0.22,
		"top": Color(0.32, 0.27, 0.62), "mid": Color(0.62, 0.5, 0.82), "horizon": Color(1.0, 0.58, 0.38),
		"ground": Color(0.28, 0.16, 0.14), "cloud": Color(1.0, 0.86, 0.9), "stars": 0.0,
		"ambient": 1.0, "fog": Color(0.85, 0.62, 0.62), "exposure": 1.05},
	"dusk": {"sun_rot": -9.0, "sun_color": Color(1.0, 0.55, 0.32), "sun_energy": 0.85, "fill": 0.28,
		"top": Color(0.14, 0.1, 0.32), "mid": Color(0.45, 0.25, 0.5), "horizon": Color(1.0, 0.42, 0.2),
		"ground": Color(0.18, 0.08, 0.08), "cloud": Color(1.0, 0.55, 0.5), "stars": 0.25,
		"ambient": 0.7, "fog": Color(0.6, 0.32, 0.36), "exposure": 1.05},
	"night": {"sun_rot": -38.0, "sun_color": Color(0.55, 0.65, 1.0), "sun_energy": 0.3, "fill": 0.1,
		"top": Color(0.01, 0.01, 0.05), "mid": Color(0.03, 0.03, 0.1), "horizon": Color(0.14, 0.06, 0.14),
		"ground": Color(0.03, 0.02, 0.03), "cloud": Color(0.16, 0.16, 0.24), "stars": 1.0,
		"ambient": 0.45, "fog": Color(0.08, 0.07, 0.14), "exposure": 1.15},
}
const TIME_NAMES := ["day", "dusk", "night"]
var time_of_day := "day"
const Lamp = preload("res://scripts/lamp.gd")
const Decor = preload("res://scripts/decor.gd")
const Kits = preload("res://scripts/prop_kits.gd")
var sky_mat: ShaderMaterial

# Weather (a map setting: Ted, Nov 20). Each changes the clouds, sun, haze, and maybe adds snow or rain.
const WEATHER := {
	"clear": {"clouds": 0.12, "overcast": 0.0, "sun": 1.0, "fog": 1.0, "fall": ""},
	"sunny_cloudy": {"clouds": 0.35, "overcast": 0.0, "sun": 1.0, "fog": 1.0, "fall": "", "puffy": 1.0},
	"cloudy": {"clouds": 1.0, "overcast": 0.75, "sun": 0.45, "fog": 1.6, "fall": ""},
	"fog": {"clouds": 0.7, "overcast": 0.5, "sun": 0.65, "fog": 9.0, "fall": ""},
	"snow": {"clouds": 1.0, "overcast": 0.6, "sun": 0.5, "fog": 2.2, "fall": "snow", "exposure": 0.86},
	"rain": {"clouds": 1.0, "overcast": 0.9, "sun": 0.35, "fog": 3.0, "fall": "rain"},
}
var weather := "sunny_cloudy"
var day_cycle := 0.0             # minutes for a whole day, night and back (0: the map's time stays put)
var _fall: MultiMeshInstance3D
var _fall_mat: ShaderMaterial

var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = sky_shader(1)
	sky_mat = mat
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	# A little bloom, so halos, fire, eyes and blessings glow.
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Hazy distance, tinted like the horizon.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.85, 0.62, 0.62)
	env.fog_density = 0.0045
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.04
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(30), 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 1.5
	add_child(sun)
	# A soft lavender fill from the other side: shadowed sides aren't flat grey.
	fill = DirectionalLight3D.new()
	fill.rotation = Vector3(deg_to_rad(-25), deg_to_rad(210), 0)
	fill.light_color = Color(0.6, 0.55, 1.0)
	fill.light_energy = 0.22
	fill.shadow_enabled = false
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)
	apply(quality)


func set_time_of_day(name: String) -> void:
	time_of_day = name if TIMES.has(name) else "day"
	_apply_look(TIMES[time_of_day])


# The "Rainbow valley" scenery (backdrop.gd) keeps a rainbow in the sky by day (main.load_map sets it per map).
var scenery_rainbow := false


func set_scenery_rainbow(on: bool) -> void:
	scenery_rainbow = on
	_apply_look(_cycle_look() if day_cycle > 0.0 else TIMES[time_of_day])


# The "Hellscape" scenery (hellscape.gd) turns the sky a stormy dark red, whatever the map's time and weather: the
# look's sky colours become HELL_LOOK's (darker as night comes on), heavy dark clouds, no grey overcast lid, no stars.
var scenery_hell := false
const HELL_LOOK := {"top": Color(0.1, 0.02, 0.018), "mid": Color(0.4, 0.07, 0.035), "horizon": Color(0.95, 0.3, 0.08),
		"ground": Color(0.22, 0.05, 0.02), "cloud": Color(0.07, 0.025, 0.025), "fog": Color(0.55, 0.17, 0.08),
		"sun": Color(1.0, 0.8, 0.68)}   # (the sun stays near white: demons and dark props keep their own colours)
# ...and the "Lava swamp" scenery (lava_swamp.gd, Dec 22) its own: smoke-brown overhead, a sullen red glow low down.
const SWAMP_LOOK := {"top": Color(0.055, 0.042, 0.04), "mid": Color(0.15, 0.07, 0.052), "horizon": Color(0.58, 0.17, 0.075),
		"ground": Color(0.14, 0.05, 0.03), "cloud": Color(0.05, 0.036, 0.034), "fog": Color(0.36, 0.125, 0.075), "sun": Color(1.0, 0.88, 0.8),
		"fill": Color(0.96, 0.68, 0.58)}   # (the fill light: the glow off the lava, in place of its lavender, which turned the trees and bones violet)
var hell_look := HELL_LOOK


func set_scenery_hell(on: bool, look := HELL_LOOK) -> void:
	scenery_hell = on
	hell_look = look
	_apply_look(_cycle_look() if day_cycle > 0.0 else TIMES[time_of_day])


static func _hellish(t: Dictionary, look := HELL_LOOK) -> Dictionary:
	var o := t.duplicate()
	var k := lerpf(1.0, 0.35, float(t["stars"]))
	for key in ["top", "mid", "horizon", "ground", "cloud", "fog"]:
		var c: Color = look[key] * k
		c.a = 1.0
		o[key] = c
	o["sun_color"] = (t["sun_color"] as Color) * look["sun"]
	return o


# The "Ash daylight" scenery (ash_day.gd): a pale bright overcast with big soft grey cloud masses, every violet and peach
# in the look turned to a warm grey, so grey stone looks grey. The time of day still counts: the look goes from ASH_LOOK's
# day to dusk to night by the time's own `stars` (0, 0.25, 1), the day cycle too. Colours as seen (sRGB); first guesses.
var scenery_ash := false
const ASH_LOOK := {
	"day": {"top": Color("9b9591"), "mid": Color("e4e1de"), "horizon": Color("f0eeec"), "ground": Color("8a7d77"),
		"cloud": Color("bbb6b2"), "fog": Color("cac5c1"), "sun_color": Color(1.0, 0.96, 0.9), "ambient": 0.95, "sun_energy": 1.35},
	"dusk": {"top": Color("6a615e"), "mid": Color("94867e"), "horizon": Color("c79c80"), "ground": Color("4d403b"),
		"cloud": Color("6e635e"), "fog": Color("93806f"), "sun_color": Color(1.0, 0.72, 0.5), "ambient": 0.75, "sun_energy": 0.95},
	"night": {"top": Color("1d1c1e"), "mid": Color("2b2a2c"), "horizon": Color("3a3634"), "ground": Color("1a1716"),
		"cloud": Color("232224"), "fog": Color("3a3634"), "sun_color": Color(0.78, 0.82, 0.92), "ambient": 0.9, "sun_energy": 0.36},
}
const ASH_TINT := Vector3(1.04, 0.99, 0.96)    # the overcast lid's grey
const ASH_FILL := Color(1.0, 0.96, 0.92)      # the fill light, in place of its lavender
const ASH_MIST := Color(1.0, 0.98, 0.95)      # the light shafts' haze (High), in place of its pink


func set_scenery_ash(on: bool) -> void:
	scenery_ash = on
	_apply_look(_cycle_look() if day_cycle > 0.0 else TIMES[time_of_day])


static func _ashen(t: Dictionary) -> Dictionary:
	var s := float(t["stars"])
	var a: Dictionary = ASH_LOOK["day" if s < 0.25 else "dusk"]
	var b: Dictionary = ASH_LOOK["dusk" if s < 0.25 else "night"]
	var k := clampf(s / 0.25 if s < 0.25 else (s - 0.25) / 0.75, 0.0, 1.0)
	var o := t.duplicate()
	for key: String in a:
		o[key] = lerp(a[key], b[key], k)
	for key in ["top", "mid", "horizon", "ground", "cloud"]:
		o[key] = (o[key] as Color).srgb_to_linear()   # (the sky shader takes its colours as light)
	return o


# The weather as the sky draws it: over the ash scenery always a lid of cloud (no sun's disk, no blue; the sky
# shader draws its own masses in it: `ash`), the sun dimmed half as much as elsewhere (the shapes stay readable) and the haze thinner.
func _sky_weather() -> Dictionary:
	var w: Dictionary = WEATHER[weather]
	var own := _sky_share()
	if own > 0.0:
		return BrightDays.weather(sky, w, own)
	if snowed and weather == "snow":
		return SnowedLook.sky(w)
	if mood != "" and not scenery_ash:
		return MapMoods.sky(mood, time_of_day, day_cycle, weather, w)
	if not scenery_ash:
		return w
	w = w.duplicate()
	w["overcast"] = maxf(w["overcast"], 0.8)
	w["sun"] = lerpf(w["sun"], 1.0, 0.5)
	w["fog"] = w["fog"] * 0.45
	return w


# A map whose snow lay before anyone came (map key "snowed", Dec 23; main.gd sets it before the weather): all of it from the
# first second, and a clear cold evening's light (snowed_look.gd).
var snowed := false
const SnowedLook = preload("res://scripts/snowed_look.gd")
# A map with a light of its own (map key "mood", Dec 23: map_moods.gd); main.gd sets it before the time and the weather. "" = the game's own.
var mood := ""
var _mist := Color(1.0, 0.85, 0.85)   # the light shafts' haze (High)
var _mist_thick := 1.0                # (how much of it there is: a mood's, map_moods.gd)
const MapMoods = preload("res://scripts/map_moods.gd")


# A sky of the map's own by its name (map key "sky", Dec 23: bright_days.gd); "" = the usual one. Set before the weather, like `snowed`.
# The scenery that brings its own sky (hell, ash) and settled snow go first.
var sky := ""
const BrightDays = preload("res://scripts/bright_days.gd")


func _own_sky() -> bool:
	return BrightDays.has(sky) and not scenery_hell and not scenery_ash and not (snowed and weather == "snow")


# How much of it shows now: all by day, none at dusk and at night. A map with both a sky and a light of its own ("mood") has the sky while any of it
# shows and the mood the rest of the time (Dec 24).
func _sky_share() -> float:
	return BrightDays.share(_look_now()) if _own_sky() else 0.0


# The color of the light shafts' haze (High): a map's own light ("mood") brings one in its look.
func _mist_color(t: Dictionary) -> Color:
	var own := _sky_share()
	if own > 0.0:
		return BrightDays.mix(sky, "mist", Color(1.0, 0.85, 0.85), own)
	return ASH_MIST if scenery_ash else t.get("mist", Color(1.0, 0.85, 0.85))


func _look_now() -> Dictionary:
	return _cycle_look() if day_cycle > 0.0 else TIMES[time_of_day]


var _roofs: Texture2D = null
var _roofs_half := 0.0


func set_weather(name: String) -> void:
	weather = name if WEATHER.has(name) else "sunny_cloudy"
	Models.festive = weather == "snow"
	snow_cover = (1.0 if snowed else 0.25) if weather == "snow" else 0.0
	Models.set_snow(snow_cover)
	_apply_look(_cycle_look() if day_cycle > 0.0 else TIMES[time_of_day])
	_make_fall(WEATHER[weather]["fall"])
	if is_inside_tree():
		WetStreet.set_rain(get_tree(), WEATHER[weather]["fall"] == "rain")


# A day/night cycle (a map setting, in minutes): day, dusk, night, dawn, day... Driven by the
# computer's clock, so everyone online sees the same time of day whenever they joined.
func set_day_cycle(minutes: float) -> void:
	day_cycle = maxf(minutes, 0.0)
	_apply_look(_cycle_look() if day_cycle > 0.0 else TIMES[time_of_day])


const CYCLE_KEYS := ["day", "dusk", "night", "dusk"]   # (dawn looks like dusk)


func _cycle_look() -> Dictionary:
	var start := float(TIME_NAMES.find(time_of_day)) / 4.0
	var phase := fposmod(start + Time.get_unix_time_from_system() / (day_cycle * 60.0), 1.0) * 4.0
	var i := int(phase) % 4
	var k := smoothstep(0.55, 1.0, phase - floor(phase))   # hold each, then ease into the next
	var a: Dictionary = TIMES[CYCLE_KEYS[i]]
	var b: Dictionary = TIMES[CYCLE_KEYS[(i + 1) % 4]]
	var out := {}
	for key in a:
		out[key] = lerp(a[key], b[key], k)
	return out


# Snow settles over a few minutes (Wife's notes, Nov 21): tops of things whiten more and more.
const SNOW_BUILD_SECONDS := 180.0
var snow_cover := 0.0
const CYCLE_STEP := 0.5          # s between day/night cycle updates (a first guess; a 10-minute cycle moves ~0.3% in that)
var _cycle_wait := 0.0
var _cycle_drawn := {}          # the cycle's look as last applied (empty: something else has set the sky since)


func _process(_delta: float) -> void:
	if weather == "snow" and snow_cover < 1.0:
		snow_cover = minf(snow_cover + _delta / SNOW_BUILD_SECONDS, 1.0)
		Models.set_snow(snow_cover)
	if day_cycle > 0.0:
		# (Dec 14: at most CYCLE_STEP apart. Every sky change redraws the sky's lighting cubemap, and a whole cycle
		# takes minutes, so per-frame updates cost every frame for steps nobody can see)
		_cycle_wait -= _delta
		if _cycle_wait <= 0.0:
			_cycle_wait = CYCLE_STEP
			var look := _cycle_look()
			# (each time of day is held for over half its stretch: nothing to redraw then, unless the lean is on the move)
			if look != _cycle_drawn or _lean_shown != _lean_drawn:
				_apply_look(look)
				_cycle_drawn = look
	_ease_lean(_delta)   # (team ahead: Dec 13)
	if _fall:
		var cam := get_viewport().get_camera_3d()
		if cam:
			_fall_mat.set_shader_parameter("center", cam.global_position)


func _apply_look(t: Dictionary) -> void:
	_cycle_drawn = {}
	var w := _sky_weather()
	if scenery_ash:
		t = _ashen(t)
	elif mood != "" and _sky_share() <= 0.0:
		t = MapMoods.look(mood, time_of_day, day_cycle, t)
	if snowed and weather == "snow":
		t = SnowedLook.light(t)
	var own_hell: bool = scenery_hell and _sky_share() <= 0.0 and MapMoods.own_sky(mood, time_of_day, day_cycle)   # (a mood that keeps its own colors over the hellscape)
	if scenery_hell and not own_hell:
		t = _hellish(t, hell_look)
		w = w.duplicate()
		w["clouds"] = maxf(w["clouds"], 0.85)
		w["overcast"] = minf(w["overcast"], 0.15)
		w["puffy"] = 0.0
	var own := _sky_share()
	if own > 0.0:
		t = BrightDays.light(sky, t)
	sun.rotation = Vector3(deg_to_rad(t["sun_rot"]), deg_to_rad(30), 0)
	sun.light_color = t["sun_color"]
	bare_sun = float(t.get("bare_sun", 1.0))
	shadow_reach = float(t.get("reach", 0.0))
	sun.light_energy = t["sun_energy"] * w["sun"] * (bare_sun if potato and quality == 0 else 1.0)
	load("res://scripts/perf.gd").reach(self)
	sun.visible = sun.light_energy > 0.001   # (deep underground: no sun, so none of its shadows are drawn either, a third of such a view: Dec 23)
	fill.light_energy = t["fill"]
	fill.light_color = ASH_FILL if scenery_ash else hell_look.get("fill", Color(0.6, 0.55, 1.0)) if scenery_hell and not own_hell else t.get("fill_color", Color(0.6, 0.55, 1.0))
	fill.light_specular = 0.0 if own > 0.0 or (snowed and weather == "snow") else 1.0   # (it stood in a pond's ice like a beam, and on white marble)
	_mist = _mist_color(t)
	env.volumetric_fog_albedo = _mist
	_mist_thick = t.get("mist_thick", 1.0)
	env.volumetric_fog_density = 0.006 * _mist_thick
	env.adjustment_saturation = 1.1
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_color = Color.BLACK
	if own > 0.0:
		env.ambient_light_sky_contribution = lerpf(0.85, BrightDays.LOOKS[sky]["sky_light"], own)
		env.ambient_light_color = Color.BLACK.lerp(BrightDays.LOOKS[sky]["shade"], own)
		fill.light_color = BrightDays.mix(sky, "fill", fill.light_color, own)
		env.adjustment_saturation = lerpf(1.1, BrightDays.LOOKS[sky]["saturation"], own)
	elif t.has("shade"):   # (a mood for indoors, map_moods.gd: the rooms have a light of their own, whatever color the sky outside is)
		env.ambient_light_sky_contribution = t["sky_light"]
		env.ambient_light_color = t["shade"]
		fill.light_color = t["fill_color"]
		fill.light_specular = 0.0   # (it stood on a polished floor like a beam, with no window there)
	sky_mat.set_shader_parameter("cumulus", BrightDays.cumulus(sky, weather, w, own) if own > 0.0 else 0.0)
	sky_mat.set_shader_parameter("overcast_tint", ASH_TINT if scenery_ash else Vector3(0.92, 0.92, 1.0))
	for k in ["top", "mid", "horizon", "ground", "cloud"]:
		var c: Color = t[k]
		sky_mat.set_shader_parameter(k + "_color", Vector3(c.r, c.g, c.b))
	sky_mat.set_shader_parameter("stars", 0.0 if scenery_hell or scenery_ash else t["stars"] * (1.0 - w["overcast"]))
	sky_mat.set_shader_parameter("cloud_amount", w["clouds"])
	sky_mat.set_shader_parameter("overcast", w["overcast"])
	sky_mat.set_shader_parameter("puffy", w.get("puffy", 0.0))
	sky_mat.set_shader_parameter("ash", 1.0 if scenery_ash else 0.0)
	var after_rain: float = 1.0 if weather == "rain" and t["stars"] < 0.5 and not scenery_ash else 0.0
	var scenery: float = (1.0 - smoothstep(0.1, 0.6, t["stars"])) * (1.0 - 0.75 * w["overcast"]) if scenery_rainbow else 0.0
	sky_mat.set_shader_parameter("rainbow", maxf(after_rain, scenery))
	env.ambient_light_energy = t["ambient"] * (1.0 + w["overcast"] * 0.25)
	env.fog_light_color = t["fog"]
	env.fog_density = 0.0045 * w["fog"]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if t.get("mirror", true) else Environment.REFLECTION_SOURCE_DISABLED   # (map_moods.gd)
	env.tonemap_exposure = t["exposure"] * w.get("exposure", 1.0)   # (snow was washed out: Nov 21)
	CloudBank.set_sky(t, w["overcast"])   # (the sky's light on a walk-through cloud)
	gloom_light = [t, w, scenery_hell]   # (how much daylight a darkhouse can drink. Not read for this: it brings the whole darkhouse, 1 s of every start)
	if ResourceLoader.has_cached("res://scripts/darkhouse_gloom.gd"):
		load("res://scripts/darkhouse_gloom.gd").set_light(t, w, scenery_hell)
	Lamp.darkness = t["stars"]   # (lamps with a daylight sensor come on from dusk)
	Decor.set_night(t["stars"])   # (window pictures light up at night)
	to_sun = sun.transform.basis.z.normalized()
	# (whoever isn't read yet is not read for this: it looks for itself as its first piece is made)
	if Kits.there("town_windows"):
		load("res://scripts/town_windows.gd").set_night(t["stars"])   # (town buildings' lit windows come on after dark)
	if Kits.there("peepers"):
		load("res://scripts/peepers.gd").set_night(t["stars"])   # (eyes in the hell garden's bushes, wings and halos in heaven's: bolder after dark)
	if Kits.there("flora"):
		load("res://scripts/flora.gd").set_sun(to_sun, t["stars"])   # (sunflowers face the sun; +z of the light points at it)
	_lean_look = t   # (team ahead: the tint goes on top of this look)
	_tint_lean()


# ---- Team ahead (Dec 13, team_lean.gd): the sky leans gently toward the team that's ahead ----
# Gold light and clouds while the angels are ahead, a dim ember haze while the demons are. Multiplies the look's
# own colours (night stays night) and never brightens anything; eases over many seconds, nothing pulses.
const LEAN_EASE := 0.04          # lean per second the sky follows at (a full swing takes 25 s)
const LEAN_EASE_BACK := 0.15     # ...and back to normal after the hunt (about 7 s)
const LEAN_STEP := 0.02          # the sky is redrawn only once the shown lean has moved this much
const LEAN_LOOKS := {
	"gold": {"top": Color(1.0, 0.95, 0.82), "mid": Color(1.0, 0.93, 0.74), "horizon": Color(1.0, 0.92, 0.7),
		"ground": Color(1.0, 0.95, 0.85), "cloud": Color(1.0, 0.93, 0.66), "sun": Color(1.0, 0.94, 0.78),
		"energy": 1.0, "fog": Color(1.0, 0.93, 0.76), "haze": 1.0, "ambient": 1.0},
	"ember": {"top": Color(0.78, 0.6, 0.58), "mid": Color(0.84, 0.58, 0.52), "horizon": Color(1.0, 0.6, 0.44),
		"ground": Color(0.95, 0.66, 0.58), "cloud": Color(0.76, 0.54, 0.5), "sun": Color(1.0, 0.8, 0.68),
		"energy": 0.88, "fog": Color(0.95, 0.62, 0.5), "haze": 1.3, "ambient": 0.9},
}
var _lean_target := 0.0
var _lean_shown := 0.0
var _lean_drawn := 0.0
var _lean_look := {}


func set_team_lean(v: float) -> void:
	_lean_target = clampf(v, -1.0, 1.0) if is_finite(v) else 0.0


func _ease_lean(delta: float) -> void:
	if _lean_shown == _lean_target and _lean_drawn == _lean_shown:
		return
	var rate := LEAN_EASE if absf(_lean_target) > 0.001 else LEAN_EASE_BACK
	_lean_shown = move_toward(_lean_shown, _lean_target, rate * delta)
	if absf(_lean_shown - _lean_drawn) >= LEAN_STEP or (_lean_shown == _lean_target and _lean_drawn != _lean_shown):
		_tint_lean()


# Sets again what _apply_look set from the look, with the lean's tint on it (call after _apply_look's own lines).
func _tint_lean() -> void:
	_lean_drawn = _lean_shown
	if _lean_look.is_empty() or sky_mat == null:
		return
	var t: Dictionary = _lean_look
	var w := _sky_weather()
	var s := absf(_lean_shown)
	var m: Dictionary = LEAN_LOOKS["gold" if _lean_shown > 0.0 else "ember"]
	for k in ["top", "mid", "horizon", "ground", "cloud"]:
		var c: Color = t[k] * Color.WHITE.lerp(m[k], s)
		sky_mat.set_shader_parameter(k + "_color", Vector3(c.r, c.g, c.b))
	sun.light_color = t["sun_color"] * Color.WHITE.lerp(m["sun"], s)
	sun.light_energy = t["sun_energy"] * w["sun"] * lerpf(1.0, m["energy"], s) * (bare_sun if potato and quality == 0 else 1.0)
	env.ambient_light_energy = t["ambient"] * (1.0 + w["overcast"] * 0.25) * lerpf(1.0, m["ambient"], s)
	env.fog_light_color = t["fog"] * Color.WHITE.lerp(m["fog"], s)
	env.fog_density = 0.0045 * w["fog"] * lerpf(1.0, m["haze"], s)
	load("res://scripts/kitchen_light.gd").set_light(sun, fill, sky_mat, env.reflected_light_source == Environment.REFLECTION_SOURCE_SKY)   # (what the bakery's steel shows)


func _make_fall(kind: String) -> void:
	if _fall:
		_fall.queue_free()
		_fall = null
	if kind == "":
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mm.mesh = quad
	mm.instance_count = [600, 1500, 2600][quality] * (2 if kind == "rain" else 1) * (3 if kind == "snow" else 2) / 2   # (snow: more, now far ones are fainter)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210   # (its own numbers, never the game's)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_fall = MultiMeshInstance3D.new()
	_fall.multimesh = mm
	_fall.custom_aabb = AABB(Vector3(-1000, -1000, -1000), Vector3(2000, 2000, 2000))
	_fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fall_mat = ShaderMaterial.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(FALL_SHADER)
	_fall_mat.shader = sh
	if kind == "rain":
		_fall_mat.set_shader_parameter("speed", 16.0)
		_fall_mat.set_shader_parameter("drift", 0.05)
		_fall_mat.set_shader_parameter("size", 0.025)
		_fall_mat.set_shader_parameter("stretch", 22.0)
		_fall_mat.set_shader_parameter("tint", Color(0.75, 0.8, 0.95, 0.35))
		_fall_mat.set_shader_parameter("round_drop", 0.0)
	_fall_mat.set_shader_parameter("roofs", _roofs)
	_fall_mat.set_shader_parameter("roofs_half", _roofs_half)
	_fall.material_override = _fall_mat
	add_child(_fall)


# How high the map stands over every spot (roof_map.gd): rain and snow stop there. half 0: a new map, not felt yet.
func set_roofs(tex: Texture2D, half: float) -> void:
	_roofs = tex
	_roofs_half = half
	if _fall:
		_fall_mat.set_shader_parameter("roofs", _roofs)
		_fall_mat.set_shader_parameter("roofs_half", _roofs_half)


# Godot draws how far off everything is first, and the colors after it, only where they are that near. On a Radeon the two
# don't agree to the last digit when the first pass is asked for nothing but the depth: parts of most things then lie a hair
# behind themselves and are never colored, and wood, iron, cars and tree trunks had black streaks on Low and Potato (seen on a
# built-in one, Dec 24). Asked for the normals too, as ambient occlusion does from Medium up, it agrees. So a Radeon on Low
# has ambient occlusion at its cheapest and at strength 0: the look of Low, without the holes.
# (Going without the first pass is no way out: most of a map was then not drawn at all.)
static func needs_normals(level: int, card: String) -> bool:
	card = card.to_lower()
	return level == 0 and (card.contains("radeon") or card.contains("amd") or card.contains("advanced micro"))


static func _card() -> String:
	return RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_vendor()


# The same for a view with surroundings of its own (the title, a Tutorial card, the Wardrobe's figure, a blessing's card): they
# have no ambient occlusion on any setting, so on a Radeon they had the holes on every one.
static func close_holes(e: Environment) -> void:
	if needs_normals(0, _card()):
		e.ssao_enabled = true
		e.ssao_intensity = 0.0


# How the edges are smoothed on each setting.
static func msaa(level: int) -> Viewport.MSAA:
	return [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(level, 0, 2)]


# Views that are drawn just as the game is: the title's set, and where a round's effects are drawn ahead. (Dec 31: after another setting they went on with the
# old one, and all that is in them was made as it was drawn, the menu standing still for 2 to 8 s.)
const DRAWN_ALIKE := &"drawn_as_the_game_is"

static func as_the_game(v: Viewport) -> void:
	v.msaa_3d = msaa(quality)
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	if not v is Window:
		v.add_to_group(DRAWN_ALIKE)


# As something comes into the world, Godot makes ready (its pipelines) what it will be drawn with, in the background. For that it has to know how the
# edges are smoothed, and it takes that from the project's settings, not from the view. If they say anything else, all of it is made for nothing, and made
# again as each thing is first drawn, the picture standing still for every one: on Medium, which most players begin with, 690 times on one map (Dec 30).
# So the player's own goes in there as soon as it is known (the engine looks again whenever one of them changes, Dec 31: a first start on Low, as laptops
# have it, was made ready for Medium), and into a file that Godot reads with them, for what is made before our first line runs at the next start.
const ENGINE_FILE := "user://engine.cfg"   # (project.godot: application/config/project_settings_override)

static func tell_engine(level: int) -> void:
	if not OS.has_feature("template") or DisplayServer.get_name() == "headless":
		return
	if int(ProjectSettings.get_setting_with_override("rendering/anti_aliasing/quality/msaa_3d")) != msaa(level):
		ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d.template", msaa(level))
	var says := "[rendering]\n\nanti_aliasing/quality/msaa_3d.template=%d\n" % msaa(level)
	if FileAccess.file_exists(ENGINE_FILE) and FileAccess.get_file_as_string(ENGINE_FILE) == says:
		return
	var f := FileAccess.open(ENGINE_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(says)


# And it makes ready only what it has seen in use so far. Two things of ours it learns late: lamps with shadows (from the first OmniLight3D there is) and
# the ambient occlusion of Medium and High, for which every surface is drawn once more with the way it faces: that one from the first picture that has it,
# and the title's set has none. So a map that stood ready behind the menu was gone through a second time as the player walked in, 900 pipelines at once,
# and the game stood still for 4 s (Dec 31). A tiny view of its own, drawn once and thrown away, tells it as the game starts.
static var _told := false

func tell_engine_uses() -> void:
	if _told or not env.ssao_enabled or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	_told = true
	OmniLight3D.new().free()
	var view := SubViewport.new()
	view.size = Vector2i(64, 64)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var eye := Camera3D.new()
	eye.environment = Environment.new()
	eye.environment.ssao_enabled = true
	eye.current = true
	view.add_child(eye)
	add_child(view)
	for i in 3:
		await get_tree().process_frame
	view.queue_free()


# Low: no ambient occlusion, sharper/cheaper shadows, FXAA, fewer
# particles. Medium: soft shadows, ambient occlusion, 2x MSAA. High: adds bounce
# light, light shafts in the haze and 4x MSAA.
func apply(level: int) -> void:
	quality = clampi(level, 0, 2)
	Effects.quality = quality
	Models.set_grime(quality >= 1)
	Models.smooth_on = quality >= 1   # (Low keeps the models as they come: fewer triangles)
	if ResourceLoader.has_cached("res://scripts/bakery.gd"):   # (a big script: not read for this alone)
		load("res://scripts/bakery.gd").set_detail(quality >= 1)
	load("res://scripts/finished_pieces.gd").detail(quality >= 1)   # (one that came off the disk)
	load("res://scripts/kitchen_light.gd").set_detail()
	var vp := get_viewport()
	if _fall:
		_make_fall(WEATHER[weather]["fall"])   # (more drops on higher settings)
	var normals := needs_normals(quality, _card())
	env.ssao_enabled = quality >= 1 or normals
	env.ssao_radius = 1.2
	env.ssao_intensity = 0.0 if normals else 1.6   # (0: worked out, and nothing of it seen)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW if normals else
			ProjectSettings.get_setting("rendering/environment/ssao/quality", RenderingServer.ENV_SSAO_QUALITY_MEDIUM) as RenderingServer.EnvironmentSSAOQuality,
			true, 0.5, 0 if normals else 2, 50.0, 300.0)   # (the rest are Godot's own)
	env.ssil_enabled = quality >= 2
	env.ssil_intensity = 0.6
	env.volumetric_fog_enabled = quality >= 2
	env.volumetric_fog_density = 0.006 * _mist_thick
	env.volumetric_fog_albedo = _mist
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_sky_affect = 0.0
	sun.shadow_blur = 1.0 if quality == 0 else 1.5
	# (Medium: two layers, Ted, Dec 22: 15% fewer things to draw and hardly a difference to see. The near one reaches 8 m:
	# at Godot's 5.5 m shadows a few steps off were ragged, at 12 m the ones at your feet lost their detail.)
	sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
			DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][quality]
	sun.directional_shadow_split_1 = 0.15 if quality == 1 else 0.1   # (of the shadows' reach: perf.gd)
	RenderingServer.directional_shadow_atlas_set_size(2048 if quality == 0 else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		[RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][quality])
	if vp:
		as_the_game(vp)
		if vp.is_inside_tree():
			for v: Viewport in vp.get_tree().get_nodes_in_group(DRAWN_ALIKE):
				as_the_game(v)
	# Potato (Dec 14): Low, and also no sun shadows (the shadow pass draws the map a second time) and no glow.
	# Measured on an integrated Radeon: see perf.gd's header.
	var lite := potato and quality == 0
	sun.shadow_enabled = not lite
	env.glow_enabled = not lite
	if sky_mat.shader != sky_shader(quality):
		var keep := {}   # (the sky's current colours, clouds, stars and rainbow carry over to the other shader)
		for u: Dictionary in sky_mat.shader.get_shader_uniform_list():
			keep[u["name"]] = sky_mat.get_shader_parameter(u["name"])
		sky_mat.shader = sky_shader(quality)
		for k: String in keep:
			if keep[k] != null:
				sky_mat.set_shader_parameter(k, keep[k])
	load("res://scripts/perf.gd").apply(self, quality)   # (shadow reach, fades, render scale: Dec 9 night)


# Settings' Graphics list: 0 Potato, 1 Low, 2 Medium, 3 High. `by_hand`: the player chose it (no more automatic
# adjusting: perf.gd).
func apply_preset(i: int, by_hand := false) -> void:
	i = clampi(i, 0, PRESET_NAMES.size() - 1)
	potato = i == 0
	apply(maxi(i - 1, 0))
	tell_engine(quality)   # (here, not in `apply`: that one runs first with Medium, before the player's own setting is read)
	tell_engine_uses()
	if bare_sun < 1.0:   # (Potato's sun is weaker in a hall it would shine right into)
		_apply_look(_cycle_look() if day_cycle > 0.0 else TIMES[time_of_day])
	load("res://scripts/perf.gd").preset_applied(i, by_hand)


static func preset_index() -> int:
	return 0 if potato and quality == 0 else quality + 1


# main.gd's settings: the saved preset, or on a first launch one picked from this PC's graphics card (perf.gd).
static func first_preset(cfg: ConfigFile) -> int:
	return load("res://scripts/perf.gd").first_preset(cfg)
