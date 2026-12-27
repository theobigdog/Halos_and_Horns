# A card's frame is always on top of its picture (Dec 26): no hair, wing, cloth, crown or glow lies on it. The picture is
# the button's child, so it is drawn after the button's own frame: rather than draw every frame twice, the picture leaves
# out what would lie on it. For any card that is a Button with a StyleBoxFlat round it and a picture somewhere inside:
#   CardFrame.behind(card, picture)
# (No class_name: use it through `const CardFrame = preload("res://scripts/card_frame.gd")`.)
extends RefCounted

const CODE := """shader_type canvas_item;
uniform vec2 card;      // the whole card, px
uniform float rim;      // how wide its frame is
uniform float bend;     // its corners' radius, inside the frame
uniform vec2 off;       // where on the card the picture begins
varying vec2 at;
void vertex() { at = VERTEX + off; }
void fragment() {
	vec2 q = abs(at - card * 0.5) - (card * 0.5 - rim - bend);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - bend;
	COLOR.a *= clamp(0.5 - d / max(fwidth(d), 0.0001), 0.0, 1.0);
}"""
const KEPT := 60             # materials at most (a window being pulled to another size makes new ones)

static var _shader: Shader
static var _made := {}       # [card's size, frame's width, its corners, where the picture begins] -> material: the cards share them


# From now on, as wide as the frame is drawn at the time: hovered, picked, or sized anew.
static func behind(card: Button, pic: Control) -> void:
	card.draw.connect(_fit.bind(card, pic))
	pic.item_rect_changed.connect(_fit.bind(card, pic))   # (a FULL OUTFIT SWAP's tag comes in above it)


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	return _shader


# The frame a card is drawn with now.
static func frame_of(card: Button) -> StyleBoxFlat:
	return card.get_theme_stylebox({BaseButton.DRAW_PRESSED: "pressed", BaseButton.DRAW_HOVER: "hover",
			BaseButton.DRAW_HOVER_PRESSED: "hover_pressed"}.get(card.get_draw_mode(), "normal")) as StyleBoxFlat


static func _fit(card: Button, pic: Control) -> void:
	var s := frame_of(card)
	if s == null:
		return
	var rim := float(s.border_width_top)
	var bend := maxf(s.corner_radius_top_left - rim, 0.0)
	var off := Vector2.ZERO
	var n: Node = pic
	while n != card:
		if n == null:
			return   # (taken off its card)
		off += (n as Control).position
		n = n.get_parent()
	var what := [card.size, rim, bend, off]
	if not _made.has(what):
		if _made.size() >= KEPT:
			_made.clear()
		var m := ShaderMaterial.new()
		m.shader = shader()
		m.set_shader_parameter("card", card.size)
		m.set_shader_parameter("rim", rim)
		m.set_shader_parameter("bend", bend)
		m.set_shader_parameter("off", off)
		_made[what] = m
	if pic.material != _made[what]:
		pic.material = _made[what]
