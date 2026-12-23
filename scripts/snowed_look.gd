# What a map that arrives snowed in (map key "snowed", Dec 23) looks like: a clear cold evening after the snowfall. The haze is thin and
# blue-violet, the sky glows low down, the far mountains and woods are white, and snow lies on the tree line round the map.
# graphics.gd asks for the light, backdrop.gd for the land's colors, and main.gd calls cover() once the map stands.
# Other snowy maps are left as they were. First guesses, all of them.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const KEYS := ["top", "mid", "horizon", "ground", "cloud", "fog"]
# by the time of day's own `stars` (0 day, 0.25 dusk, 1 night)
const LIGHT := {
	"day": {"top": Color(0.2, 0.36, 0.72), "mid": Color(0.55, 0.7, 0.92), "horizon": Color(0.95, 0.88, 0.84), "ground": Color(0.5, 0.55, 0.68),
		"cloud": Color(0.95, 0.96, 1.0), "fog": Color(0.72, 0.8, 0.95)},
	"dusk": {"top": Color(0.07, 0.07, 0.3), "mid": Color(0.42, 0.24, 0.58), "horizon": Color(1.0, 0.46, 0.2), "ground": Color(0.2, 0.16, 0.34),
		"cloud": Color(1.0, 0.56, 0.5), "fog": Color(0.33, 0.27, 0.56)},
	"night": {"top": Color(0.008, 0.012, 0.06), "mid": Color(0.03, 0.045, 0.14), "horizon": Color(0.1, 0.11, 0.24), "ground": Color(0.04, 0.05, 0.1),
		"cloud": Color(0.14, 0.16, 0.26), "fog": Color(0.07, 0.09, 0.2)}}
const SKY := {"clouds": 0.5, "overcast": 0.12, "sun": 0.8, "fog": 0.5, "exposure": 0.95}

const LEAF_SNOW := """	{
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float lies = smoothstep(%s, %s, %s + (fract(sin(dot(floor(sp.xz * 3.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.25);
		ALBEDO = mix(ALBEDO, vec3(0.86, 0.9, 1.0), lies * 0.92);
		BACKLIGHT *= 1.0 - lies;
	}
"""

static var _mats := {}   # a green material -> the same with snow on it


static func light(t: Dictionary) -> Dictionary:
	var s := float(t["stars"])
	var a: Dictionary = LIGHT["day" if s < 0.25 else "dusk"]
	var b: Dictionary = LIGHT["dusk" if s < 0.25 else "night"]
	var k := clampf(s / 0.25 if s < 0.25 else (s - 0.25) / 0.75, 0.0, 1.0)
	var o := t.duplicate()
	for key: String in KEYS:
		o[key] = (a[key] as Color).lerp(b[key], k)
	return o


static func sky(w: Dictionary) -> Dictionary:
	var o := w.duplicate()
	o.merge(SKY, true)
	return o


# The far land (backdrop.gd): white wherever it isn't too steep, blue in the hollows; bare rock shows on the cliffs.
static func land(c: Color, h: float, slope: float, wobble: float) -> Color:
	var white := Color(0.84, 0.88, 0.98).lerp(Color(0.96, 0.97, 1.0), smoothstep(10.0, 120.0, h))
	return c.lerp(Color(0.36, 0.37, 0.47), 0.6).lerp(white, 1.0 - smoothstep(0.5, 0.78, slope + wobble * 0.12))


const WOODS := [Color(0.8, 0.95, 1.25), Color(1.5, 1.6, 1.85), Color(2.2, 2.3, 2.6)]


# Snow on the tree line round the map. (Only the border blocks: a bush somebody can hide as stays as it is on every map.)
static func cover(world: Node) -> void:
	for block: Node in world.get_children():
		if (block.get_meta("gmix", {}) as Dictionary).get("kind") != "border_trees":   # (ground_block.gd make(): what kind of block it is)
			continue
		for g: Node in block.find_children("*", "GeometryInstance3D", true, false):
			var m: Material = (g as GeometryInstance3D).material_override
			if m is ShaderMaterial and (m as ShaderMaterial).shader.code in [CP.LEAF_SHADER, CP.CLUMP_SHADER]:
				(g as GeometryInstance3D).material_override = _snowy(m)
				if (m as ShaderMaterial).shader.code == CP.LEAF_SHADER:   # (the solid crowns behind them cast the same shadow; the leaves' own was a third of the whole picture's cost)
					(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _snowy(m: ShaderMaterial) -> ShaderMaterial:
	if not _mats.has(m):
		var leaf: bool = m.shader.code == CP.LEAF_SHADER
		var code: String = m.shader.code
		var key := "shader leaf" if leaf else "shader clump"
		if not _mats.has(key):
			code = code.replace("void vertex() {", "varying vec3 sp;\nvoid vertex() {\n	sp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;")
			if leaf:   # (a card has no top of its own: snow lies on its outer half where it leans out over the clump)
				code = code.replace("void vertex() {", "varying float out_up;\nvoid vertex() {\n	out_up = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz).y;")
			var add := LEAF_SNOW % (["0.0", "0.4", "out_up * 0.9 + 0.3"] if leaf else ["0.15", "0.6", "wn.y"])
			code = code.substr(0, code.rfind("}")) + add + "}\n"
			var sh := Shader.new()
			sh.code = code
			_mats[key] = sh
		var o: ShaderMaterial = m.duplicate()
		o.shader = _mats[key]
		_mats[m] = o
	return _mats[m]


# Every material made here (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [_snowy(CP.clump_mat(0.55, true)), _snowy(CP._leaf_mat("spray")), _snowy(CP._leaf_mat("sprig"))]
