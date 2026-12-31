# Takes the picture of the bakery's kitchen that its steel shows (scripts/kitchen_light.gd) and works out the grain of its brushed metal, as files in
# assets/textures/bakery. Again after a change to the kitchen that one would see in a pan: another color of the walls, something big that moved.
# It draws, so it needs a window:
#   tools\render_hidden.ps1 -s res://tools/bake_kitchen_light.gd      then: --headless --import
#
# The engine takes the picture: a reflection probe where the game had one, each of its levels (blurred for rougher and rougher metal) read out as it
# is, by a card in front of the camera on which every pixel is a mirror turned so that it shows one spot of the probe's octahedron.
extends SceneTree

const Graphics = preload("res://scripts/graphics.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Kitchen = preload("res://scripts/kitchen_light.gd")
const CARD_LAYER := 1 << 19
const READ := [Vector2i(0, 128), Vector2i(128, 64), Vector2i(192, 32), Vector2i(224, 16), Vector2i(240, 8), Vector2i(248, 4)]   # where on the card levels 2 to 7 are: from x, how wide

const CARD := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
void light() { }
void fragment() {
	ivec2 px = ivec2(FRAGCOORD.xy);
	int level = px.x < 128 ? 2 : (px.x < 192 ? 3 : (px.x < 224 ? 4 : (px.x < 240 ? 5 : (px.x < 248 ? 6 : 7))));
	int wide = 512 >> level;
	vec2 e = clamp((vec2(px - ivec2(256 - 2 * wide, 0)) + 0.5) / float(wide), 0.0, 1.0) * 2.0 - 1.0;
	vec3 way = vec3(e, 1.0 - abs(e.x) - abs(e.y));
	if (way.z < 0.0) { way.xy = (1.0 - abs(way.yx)) * vec2(way.x >= 0.0 ? 1.0 : -1.0, way.y >= 0.0 ? 1.0 : -1.0); }
	way = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(way, 0.0)).xyz);
	// the way a mirror of that roughness has to look for the engine to take exactly this spot (it leans the reflection of rougher ones to their own way)
	float rough = pow(float(level) / 7.0, 2.0);
	float lean = pow(rough, 4.0);
	vec3 v = normalize(VIEW);
	float c = clamp(dot(v, way), -1.0, 1.0);
	vec3 t = way - v * c;
	if (dot(t, t) < 1e-9) { t = cross(v, vec3(0.31, 0.57, 0.76)); }
	t = normalize(t - v * dot(t, v));
	float lo = 0.0;
	float hi = acos(max(-1.0, -lean / max(2.0 * (1.0 - lean), 1e-6)));
	for (int i = 0; i < 40; i++) {
		float m = (lo + hi) * 0.5;
		vec2 at = (1.0 - lean) * vec2(cos(2.0 * m), sin(2.0 * m)) + lean * vec2(cos(m), sin(m));
		if (atan(max(at.y, 0.0), at.x) < acos(c)) { lo = m; } else { hi = m; }
	}
	NORMAL = normalize(v * cos(lo) + t * sin(lo));
	ALBEDO = vec3(1.0);
	METALLIC = 1.0;   // (white metal gives back all it gets)
	ROUGHNESS = rough;
	IRRADIANCE = vec4(10.0, 10.0, 10.0, 1.0);   // (enough light round it that the engine darkens nothing)
}
"""


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	RenderingServer.screen_space_roughness_limiter_set_active(false, 0.25, 0.18)
	Graphics.quality = 2
	var dir := Kitchen.PICTURE.get_base_dir()
	var dark := await _seen([])   # (by its lamps)
	var parts := [dark]
	for ways: Array in [[Vector3.UP], [Vector3.LEFT, Vector3.RIGHT], [Vector3.FORWARD, Vector3.BACK]]:
		parts.append(await _seen(ways))
	var out := Image.create_empty(Kitchen.WIDE, Kitchen.HIGH * Kitchen.PARTS, false, Image.FORMAT_RGB8)
	var most := 0.0
	for p in Kitchen.PARTS:
		for i in READ.size():
			var n: int = READ[i].y
			var to: Vector3i = Kitchen.LEVELS[i]
			for y in range(-1, n + 1):
				for x in range(-1, n + 1):
					# (one more all round: over its edges the octahedron goes on at the other end of the same edge)
					var at := Vector2i(x, y)
					if y < 0 or y >= n:
						at = Vector2i(n - 1 - x, clampi(y, 0, n - 1))
					if at.x < 0 or at.x >= n:
						at = Vector2i(clampi(at.x, 0, n - 1), n - 1 - at.y)
					at.x += READ[i].x
					var c: Color = parts[p].get_pixelv(at)
					if p > 0:
						c -= dark.get_pixelv(at)
					most = maxf(most, maxf(c.r, maxf(c.g, c.b)))
					c = Color(maxf(c.r, 0.0), maxf(c.g, 0.0), maxf(c.b, 0.0)) / Kitchen.WHITE
					out.set_pixel(to.x + x, to.y + y + p * Kitchen.HIGH, Color(c, 1.0).linear_to_srgb())
	print("the kitchen: %s, its brightest %.2f of %.2f" % [error_string(out.save_png(Kitchen.PICTURE)), most, Kitchen.WHITE])
	print("the grain: ", error_string((await _grain()).save_png(dir + "/brushed.png")))
	OS.kill(OS.get_process_id())   # (nothing to put away)


# What the probe sees with white light from there, as the card shows it.
func _seen(ways: Array) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 128)
	vp.use_hdr_2d = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	for way: Vector3 in ways:
		var l := DirectionalLight3D.new()
		l.light_specular = 0.0   # (a glint would stay where it is, whatever way the sun goes)
		vp.add_child(l)
		l.look_at_from_position(Vector3.ZERO, -way, Vector3.UP if way.y == 0.0 else Vector3.BACK)
	vp.add_child(HollowBuildings.make("bakery"))
	for m: ShaderMaterial in Kitchen._mats.values():
		m.set_shader_parameter("kit_on", false)
	var probe := ReflectionProbe.new()
	probe.size = Kitchen.HALF * 2.0
	probe.position = Kitchen.MID
	probe.origin_offset = Kitchen.EYE
	probe.interior = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.max_distance = 14.0
	probe.cull_mask = 0xFFFFF & ~CARD_LAYER
	probe.layers = 1 | CARD_LAYER
	vp.add_child(probe)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var cam := Camera3D.new()
	cam.cull_mask = CARD_LAYER
	cam.fov = 90.0
	cam.position = Kitchen.MID
	cam.environment = env
	vp.add_child(cam)
	cam.current = true
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = CARD
	var card := MeshInstance3D.new()
	card.mesh = QuadMesh.new()
	card.mesh.size = Vector2(2.04, 1.02)
	card.material_override = look
	card.layers = CARD_LAYER
	card.position = Kitchen.MID + Vector3(0, 0, -0.5)
	vp.add_child(card)
	for f in 60:   # (the picture is taken side by side, then blurred level by level)
		await process_frame
	var seen := vp.get_texture().get_image()
	seen.convert(Image.FORMAT_RGBAF)
	vp.queue_free()
	return seen


# Brushed stainless: a faint grain that the shader draws out up each face.
func _grain() -> Image:
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	fn.frequency = 0.08
	fn.fractal_octaves = 2
	fn.seed = 31
	t.noise = fn
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.97, 0.97, 0.97))
	ramp.set_color(1, Color.WHITE)
	t.color_ramp = ramp
	await t.changed
	var out := t.get_image()
	out.clear_mipmaps()
	out.convert(Image.FORMAT_RGB8)
	return out
