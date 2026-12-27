# Does a card's picture end where the card's frame begins, as wide as that frame is drawn right now? (test_wardrobe_tiers.gd,
# test_set_flames.gd; the dots themselves: tools/card_view.gd.) "" when it does, else what is wrong.
extends RefCounted

const CardFrame = preload("res://scripts/card_frame.gd")


static func picture_of(card: Button) -> TextureRect:
	var all := card.find_children("*", "TextureRect", true, false)
	return all[0] if not all.is_empty() else null


static func wrong(card: Button) -> String:
	var name := card.tooltip_text.get_slice("\n", 0)
	var pic := picture_of(card)
	if pic == null:
		return name + ": no picture"
	var m := pic.material as ShaderMaterial
	if m == null or m.shader != CardFrame.shader():
		return name + ": nothing keeps it off the frame"
	var s := CardFrame.frame_of(card)
	var rim: float = m.get_shader_parameter("rim")
	if rim != s.border_width_left or rim != s.border_width_top or rim != s.border_width_right or rim != s.border_width_bottom:
		return "%s: %s px kept free for a frame of %d" % [name, rim, s.border_width_top]
	if m.get_shader_parameter("card") != card.size or rim + m.get_shader_parameter("bend") != float(s.corner_radius_top_left):
		return name + ": not this card's size or corners"
	if not (m.get_shader_parameter("off") as Vector2).is_equal_approx(pic.global_position - card.global_position):
		return "%s: the picture begins at %s, not %s" % [name, pic.global_position - card.global_position, m.get_shader_parameter("off")]
	return ""
