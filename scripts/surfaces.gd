# Generated surface textures: wood grain, iron, stone, earth, leather, hay, plant skin.
# Made from noise at startup (no image files), greyscale so the piece's own colour
# tints them, and mapped "triplanar" so they never stretch on blocks of any size.
# Every surface is made once and shared.
extends RefCounted

const WoodGrain = preload("res://scripts/wood_grain.gd")

# noise: FastNoiseLite type. freq: grain size (bigger = finer). stretch: how much the
# pattern is drawn out along the piece's height (wood and hay grain run lengthwise).
# dark: the darkest the pattern gets (1.0 = no pattern). bump: how strong the
# surface relief is. rough / metal: shininess.
const KINDS := {
	"wood": {"noise": FastNoiseLite.TYPE_SIMPLEX_SMOOTH, "freq": 0.035, "octaves": 4, "stretch": 7.0, "scale": 1.6,
		"dark": 0.62, "bump": 0.5, "rough": 0.82, "metal": 0.0},
	"metal": {"noise": FastNoiseLite.TYPE_SIMPLEX, "freq": 0.05, "octaves": 3, "stretch": 1.0, "scale": 2.0,
		"dark": 0.8, "bump": 0.25, "rough": 0.38, "metal": 0.75},
	# (Dec 24: grain, stains and pits at every size. It was made of cells, and every stone wore a lizard's skin)
	"stone": {"noise": FastNoiseLite.TYPE_SIMPLEX_SMOOTH, "freq": 0.013, "octaves": 6, "stretch": 1.0, "scale": 0.95,
		"dark": 0.52, "bump": 0.32, "rough": 0.92, "metal": 0.0, "gain": 0.58, "size": 512, "pits": true},
	"ground": {"noise": FastNoiseLite.TYPE_SIMPLEX_SMOOTH, "freq": 0.04, "octaves": 5, "stretch": 1.0, "scale": 0.4,
		"dark": 0.76, "bump": 0.35, "rough": 0.97, "metal": 0.0},
	"leather": {"noise": FastNoiseLite.TYPE_CELLULAR, "freq": 0.12, "octaves": 1, "stretch": 1.0, "scale": 3.0,
		"dark": 0.82, "bump": 0.35, "rough": 0.7, "metal": 0.0},
	"hay": {"noise": FastNoiseLite.TYPE_VALUE, "freq": 0.09, "octaves": 3, "stretch": 9.0, "scale": 1.4,
		"dark": 0.55, "bump": 0.8, "rough": 1.0, "metal": 0.0},
	"plant": {"noise": FastNoiseLite.TYPE_SIMPLEX_SMOOTH, "freq": 0.03, "octaves": 2, "stretch": 1.0, "scale": 2.5,
		"dark": 0.86, "bump": 0.15, "rough": 0.45, "metal": 0.0},
	"glossy": {"noise": FastNoiseLite.TYPE_SIMPLEX_SMOOTH, "freq": 0.03, "octaves": 2, "stretch": 1.0, "scale": 4.0,
		"dark": 0.9, "bump": 0.05, "rough": 0.22, "metal": 0.0},
	"cloth": {"noise": FastNoiseLite.TYPE_VALUE_CUBIC, "freq": 0.25, "octaves": 2, "stretch": 1.0, "scale": 2.0,
		"dark": 0.85, "bump": 0.3, "rough": 0.95, "metal": 0.0},
}
const SIZE := 256

static var _albedo := {}
static var _normal := {}


static func _noise(kind: String) -> FastNoiseLite:
	var k: Dictionary = KINDS[kind]
	var n := FastNoiseLite.new()
	n.noise_type = k["noise"]
	n.frequency = k["freq"]
	n.fractal_octaves = k["octaves"]
	n.seed = hash(kind) % 1000
	if k.has("gain"):
		n.fractal_gain = k["gain"]
	if k["noise"] == FastNoiseLite.TYPE_CELLULAR:
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	return n


static func _textures(kind: String) -> void:
	if _albedo.has(kind):
		return
	if kind == "wood":
		# the shared wood grain, baked (tools/make_wood_texture.py; Ted, Nov 26: the same on everything wooden)
		_albedo[kind] = load(WoodGrain.TEXTURE)
		_normal[kind] = load(WoodGrain.NORMALS)
		return
	var k: Dictionary = KINDS[kind]
	var alb := NoiseTexture2D.new()
	_sized(alb, k.get("size", SIZE))
	alb.seamless = true
	alb.noise = _noise(kind)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(k["dark"], k["dark"], k["dark"]))
	ramp.set_color(1, Color.WHITE)
	if k.has("pits"):   # (mostly one even tone, dark only in the hollows: a full swing from dark to light looked like fur)
		ramp.set_color(1, Color(0.9, 0.9, 0.9))
		ramp.add_point(0.3, Color(0.7, 0.7, 0.7))
		ramp.add_point(0.5, Color(0.8, 0.8, 0.8))
	alb.color_ramp = ramp
	_albedo[kind] = alb
	var nrm := NoiseTexture2D.new()
	_sized(nrm, k.get("size", SIZE))
	nrm.seamless = true
	nrm.as_normal_map = true
	nrm.bump_strength = 6.0
	nrm.noise = _noise(kind)
	_normal[kind] = nrm


# Godot makes a NoiseTexture2D's first picture on the main thread, whoever asked for it (stone's two held one frame for 0.3 s, wherever
# stone came up first: Dec 26), and every later one on a thread of the texture's own. So the first is a few pixels, and the real one
# follows a moment later. (Headless: at once, as before.)
static func _sized(t: NoiseTexture2D, n: int) -> void:
	var first := n if DisplayServer.get_name() == "headless" else 4
	t.width = first
	t.height = first
	if first != n:
		_grow.call_deferred(t, n)   # (after the first: that was asked for just above)


static func _grow(t: NoiseTexture2D, n: int) -> void:
	t.width = n
	t.height = n


# Dress a material as this kind of surface ("" = leave it plain).
static func apply(m: StandardMaterial3D, kind: String) -> void:
	if kind == "" or not KINDS.has(kind):
		return
	var k: Dictionary = KINDS[kind]
	m.roughness = k["rough"]
	m.metallic = k["metal"]
	_textures(kind)
	m.albedo_texture = _albedo[kind]
	m.normal_enabled = true
	m.normal_texture = _normal[kind]
	m.normal_scale = k["bump"]
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	var s: float = k["scale"]
	m.uv1_scale = Vector3(s, s / k["stretch"], s)
	if kind == "wood":   # (the baked grain covers 0.5 m across by 5 m along, up the piece)
		m.uv1_scale = Vector3(1.0 / WoodGrain.TILE.x, 1.0 / WoodGrain.TILE.y, 1.0 / WoodGrain.TILE.x)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
