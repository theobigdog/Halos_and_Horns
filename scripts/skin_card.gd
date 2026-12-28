# The card of a skin whose color moves (skin_cycle.gd: the rainbow, the ember): the same head as on every other skin color's
# card, going through its colors by the wall clock, so it is always the color a body in that skin has at that moment. The
# head is not built for it: its picture holds it in COLUMNS x ROWS colors of the round (outfit_thumbs.gd shoot_card, baked
# like all of them), and the card fades from each to the next. The bar under the chin is all the colors it goes through, with
# a mark on today's: the rainbow takes 24 seconds round, so at a glance the head alone would look like any one color.
#   SkinCard.new("rainbow", picture)  -> a SubViewport; put it under the card, show get_texture() (as blessing_preview.gd's)
# It is drawn only while it can be seen: one flat rectangle.
extends SubViewport

const SkinCycle = preload("res://scripts/skin_cycle.gd")
const COLUMNS := 4
const ROWS := 3
const ONE := Vector2i(168, 210)   # one head's picture (outfit_thumbs.gd SIZE)
const BAR := Vector4(34.0, 196.0, 100.0, 7.0)   # where the bar is on it: from the left, from the top, wide, high
const CHEEK := Vector2(0.506, 0.657)   # a place on the head's picture that is bare skin on every model (wardrobe_pieces.gd)
const CODE := """shader_type canvas_item;
render_mode blend_disabled;   // (what is under it is nothing: blended with that, soft edges come out dark)
uniform sampler2D heads : filter_nearest;
uniform vec2 grid;
uniform vec2 one;
uniform vec4 bar;
uniform float at = 0.0;       // how far round it is, 0 to 1
uniform float mark = 0.0;     // where on the bar that is
uniform float along = 1.0;    // how much of a round the bar is: all of it, or half for one that goes there and back
uniform vec2 cheek;
vec4 head(float n, vec2 uv) {
	n = mod(n, grid.x * grid.y);
	return texture(heads, (vec2(mod(n, grid.x), floor(n / grid.x)) + uv) / grid);
}
vec4 at_time(float t, vec2 uv) {
	float n = t * grid.x * grid.y;
	return mix(head(floor(n), uv), head(floor(n) + 1.0, uv), fract(n));
}
void fragment() {
	vec4 c = at_time(at, UV);
	vec2 p = UV * one - bar.xy;
	vec2 q = abs(p - bar.zw * 0.5) - (bar.zw * 0.5 - bar.w * 0.5);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - bar.w * 0.5;
	vec3 strip = at_time(clamp(p.x / bar.z, 0.0, 1.0) * along, cheek).rgb;   // (the very colors of the heads)
	float here = abs(p.x - mix(bar.w * 0.5, bar.z - bar.w * 0.5, mark));
	strip = mix(strip, vec3(1.0), clamp(2.2 - here, 0.0, 1.0));
	c = mix(c, vec4(0.05, 0.05, 0.07, max(c.a, 0.85)), clamp(2.5 - d, 0.0, 1.0) * 0.85);
	COLOR = mix(c, vec4(strip, 1.0), clamp(0.5 - d, 0.0, 1.0));
}"""

static var _shader: Shader

var skin := "rainbow"
var texture: Texture2D:          # the picture with all its heads (the Wardrobe hands a late one over here: _on_thumb)
	set(t):
		texture = t
		if _mat != null:
			_mat.set_shader_parameter("heads", t)
			_whole.visible = t != null and t.get_width() == ONE.x * COLUMNS
var _mat: ShaderMaterial
var _whole: ColorRect


func _init(id: String, pic: Texture2D) -> void:
	skin = id
	size = ONE
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("grid", Vector2(COLUMNS, ROWS))
	_mat.set_shader_parameter("one", Vector2(ONE))
	_mat.set_shader_parameter("bar", BAR)
	_mat.set_shader_parameter("cheek", CHEEK)
	_mat.set_shader_parameter("along", 1.0 if id == "rainbow" else 0.5)
	_whole = ColorRect.new()
	_whole.size = ONE
	_whole.material = _mat
	add_child(_whole)
	texture = pic
	_show()


func _process(_delta: float) -> void:
	var card := get_parent() as CanvasItem
	if card == null or card.is_visible_in_tree():
		_show()


func _show() -> void:
	var at := fposmod(SkinCycle.clock(), round_of(skin)) / round_of(skin)
	_mat.set_shader_parameter("at", at)
	_mat.set_shader_parameter("mark", mark(skin, at))


# Where on the bar the skin is, `at` of its way round: the rainbow goes along it once, the ember there and back.
static func mark(id: String, at: float) -> float:
	return at if id == "rainbow" else 1.0 - absf(1.0 - 2.0 * at)


# How long a moving skin takes to come round again (seconds).
static func round_of(id: String) -> float:
	return SkinCycle.EMBER_PERIOD if id == "ember" else SkinCycle.PERIOD


# A body in a moving skin as it is `at` of its way round, whatever the clock says (the pictures of it).
static func hold(body: Node, at: float) -> void:
	var skin_of = body.get_node("SkinCycle")
	SkinCycle._frame = -1   # (one color is kept for all bodies of a frame)
	skin_of.apply(at * round_of(skin_of.cycle))
	SkinCycle._frame = -1
