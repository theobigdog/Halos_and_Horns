# The Lore book's pictures (lore_screen.gd): ink and watercolor, drawn line by line in here. No image files.
#   var a := LoreArt.new(); a.show_picture("fortress"); add_child(a); a.size = Vector2(472, 295)
# Every picture is drawn on a sheet of SHEET units, once, into a texture as sharp as the screen, and stands still.
# The lines wobble from a generator of their own (seeded with the picture's name): the same picture every time.
# The words are lore_text.gd's: what a picture shows has to agree with them (six marks, seven towers).
extends Control

const TitleArt = preload("res://scripts/title_art.gd")

const SHEET := Vector2(480, 300)
const INK := Color(0.17, 0.09, 0.08)
const GOLD := Color(0.98, 0.76, 0.3)
const LIGHT := Color(1.0, 0.95, 0.74)
const CLOUD := Color(0.97, 0.97, 0.98)
const EMBER := Color(0.93, 0.42, 0.14)
const RED := Color(0.72, 0.16, 0.12)
const SKIN := Color(0.96, 0.79, 0.65)
const IMP := Color(0.79, 0.27, 0.19)
const WOOD := Color(0.66, 0.42, 0.24)
const STONE := Color(0.52, 0.48, 0.52)
const JAM := Color(0.72, 0.07, 0.13)

var id := ""
# (nothing is painted past the ragged edge of a picture's own ground, which is drawn a second time on its own for that:
# clip_children would do it too, but without any smoothing, and the thin lines broke up)
const CODE := """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D ground : filter_linear;
uniform bool cut = false;
varying vec4 tone;       // (a turning page is darkened)
void vertex() { tone = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (cut) {
		float a = texture(ground, UV).a;
		c = vec4(c.rgb / max(c.a, 0.004) * a, a);
	}
	COLOR = c * tone;
}
"""
static var _shader: Shader

var _view: SubViewport
var _edge: SubViewport           # its ground alone


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func has(what: String) -> bool:
	return Sheet.new_has(what)


func show_picture(what: String) -> void:
	id = what
	_view = _make_view()
	if what != "thumb":
		_edge = _make_view()
		_edge.get_child(0).only_ground = true
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(CODE)
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("cut", _edge != null)
	if _edge != null:
		mat.set_shader_parameter("ground", _edge.get_texture())
	material = mat
	resized.connect(_fit)


func _make_view() -> SubViewport:
	var v := SubViewport.new()
	v.transparent_bg = true
	v.disable_3d = true
	v.gui_disable_input = true
	v.msaa_2d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(v)
	var sheet := Sheet.new()
	sheet.what = id
	v.add_child(sheet)
	return v


func _ready() -> void:
	_fit()


func _fit() -> void:
	if _view == null or not is_inside_tree() or size.x < 2.0:
		return
	var px := Vector2i((size * get_viewport().get_final_transform().get_scale().x).round()).max(Vector2i(8, 8))
	for v in [_view, _edge]:
		if v != null:
			v.size = px
			v.get_child(0).k = px.x / SHEET.x
			v.get_child(0).queue_redraw()
			v.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	if _view != null:
		draw_texture_rect(_view.get_texture(), Rect2(Vector2.ZERO, size), false)


# ---------------------------------------------------------------- the sheet it is drawn on

class Sheet extends Node2D:
	var what := ""
	var only_ground := false
	var k := 1.0                         # pixels to a unit
	var xf := Transform2D.IDENTITY       # where the next thing goes
	var rng := RandomNumberGenerator.new()

	static func new_has(of: String) -> bool:
		var s := Sheet.new()
		var yes := s.has_method("_p_" + of)
		s.free()
		return yes

	func _draw() -> void:
		rng.seed = what.hash()
		xf = Transform2D.IDENTITY
		if only_ground:
			sheet_of(Color.WHITE, Color.WHITE, tear if what == "two_tales" else null)
		else:
			call("_p_" + what)

	# Where the third picture was torn off.
	func tear(y: float) -> float:
		return 428.0 + 12.0 * sin(y * 0.031) + 4.0 * sin(y * 0.19) + 2.5 * sin(y * 0.41 + 1.0)

	func at(pos: Vector2, s := 1.0, turn := 0.0, mirrored := false) -> void:
		xf = Transform2D(turn, Vector2(-s if mirrored else s, s), 0.0, pos)

	func home() -> void:
		xf = Transform2D.IDENTITY

	# -------- the tools

	# A smooth line through the points.
	func curve(pts: Array, closed := false, steps := 8) -> PackedVector2Array:
		var out := PackedVector2Array()
		var n := pts.size()
		for i in (n if closed else n - 1):
			var a: Vector2 = pts[(i - 1 + n) % n] if closed or i > 0 else pts[0]
			var b: Vector2 = pts[i]
			var c: Vector2 = pts[(i + 1) % n]
			var d: Vector2 = pts[(i + 2) % n] if closed or i + 2 < n else pts[n - 1]
			for s in steps:
				out.append(b.cubic_interpolate(c, a, d, float(s) / steps))
		if not closed:
			out.append(pts[n - 1])
		return out

	func oval(mid: Vector2, rx: float, ry := -1.0, from := 0.0, to := TAU, n := 28) -> PackedVector2Array:
		var out := PackedVector2Array()
		var whole := is_equal_approx(to - from, TAU)
		for i in (n if whole else n + 1):
			var a := from + (to - from) * i / n
			out.append(mid + Vector2(cos(a) * rx, sin(a) * (rx if ry < 0.0 else ry)))
		return out

	func box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])

	func _put(pts: PackedVector2Array) -> PackedVector2Array:
		return Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO) * xf * pts

	# A patch of paint; darker toward its foot by `deep`.
	func wash(pts: PackedVector2Array, c: Color, deep := 0.16) -> void:
		if pts.size() < 3:
			return
		var top := INF
		var foot := -INF
		for p in pts:
			top = minf(top, p.y)
			foot = maxf(foot, p.y)
		var cols := PackedColorArray()
		for p in pts:
			cols.append(c.lerp(Color(c.r * 0.55, c.g * 0.45, c.b * 0.55, c.a), deep * 2.0 * (p.y - top) / maxf(foot - top, 0.01)))
		draw_polygon(_put(pts), cols)

	# A line of ink: thin where the pen comes down and leaves, a little unsteady.
	func ink(pts: PackedVector2Array, w := 1.7, c := INK, closed := false, taper := true, shake := 0.35) -> void:
		var line := PackedVector2Array(pts)
		if closed:
			line.append(line[0])
			taper = false
		var n := line.size()
		if n < 2:
			return
		var real := _put(line)
		var by := xf.get_scale().x
		var wide: float = w * k * lerpf(1.0, absf(by), 0.55)
		var verts := PackedVector2Array()
		var cols := PackedColorArray()
		var tris := PackedInt32Array()
		var phase := rng.randf() * TAU
		var gone := 0.0
		for i in n:
			var on := real[mini(i + 1, n - 1)] - real[maxi(i - 1, 0)]
			if closed and (i == 0 or i == n - 1):
				on = real[1] - real[n - 2]
			var side := on.orthogonal().normalized()
			if i > 0:
				gone += real[i].distance_to(real[i - 1]) / k
			var t := float(i) / (n - 1)
			var h := wide * 0.5 * (0.82 + 0.18 * sin(gone * 0.13 + phase))
			if taper:
				h *= 0.3 + 0.7 * pow(sin(PI * clampf(t, 0.0, 1.0)), 0.45)
			var off := side * sin(gone * 0.21 + phase * 2.0) * shake * k
			if closed:
				off *= sin(PI * t)
			verts.append(real[i] + off - side * h)
			verts.append(real[i] + off + side * h)
			cols.append(c)
			cols.append(c)
			if i > 0:
				var b := i * 2
				tris.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, verts, cols)

	func shape(pts: PackedVector2Array, c: Color, w := 1.7, deep := 0.16) -> void:
		wash(pts, c, deep)
		ink(pts, w, INK, true)

	# Pen strokes across a shape, for its shaded side.
	func hatch(pts: PackedVector2Array, gap := 4.0, turn := 0.9, c := Color(INK, 0.42), w := 0.8) -> void:
		var mid := Vector2.ZERO
		for p in pts:
			mid += p / pts.size()
		var dir := Vector2.from_angle(turn)
		for i in range(-60, 61):
			var o := mid + dir.orthogonal() * i * gap
			for cut in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([o - dir * 400.0, o + dir * 400.0]), pts):
				ink(cut, w, c, false, true, 0.2)

	func glow(mid: Vector2, r: float, c: Color) -> void:
		var o := _put(PackedVector2Array([mid, mid + Vector2(r, 0)]))
		var far := o[0].distance_to(o[1])
		var verts := PackedVector2Array([o[0]])
		var cols := PackedColorArray([c])
		var tris := PackedInt32Array()
		for ring in range(1, 5):
			for i in 32:
				verts.append(o[0] + Vector2.from_angle(TAU * i / 32.0) * far * ring / 4.0)
				cols.append(Color(c, c.a * pow(1.0 - ring / 4.0, 1.7)))
		for i in 32:
			var j := (i + 1) % 32
			tris.append_array([0, 1 + i, 1 + j])
			for ring in 3:
				var a := 1 + ring * 32
				tris.append_array([a + i, a + 32 + i, a + j, a + j, a + 32 + i, a + 32 + j])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, verts, cols)

	# The painted ground of a picture: two colors running into each other, mottled, its edges as the brush left them.
	# `right`: where it ends on that side, for each height (null: at the sheet's edge). What is drawn after stays on it.
	func sheet_of(top: Color, foot: Color, right = null) -> void:
		var nx := 96
		var ny := 60
		var verts := PackedVector2Array()
		var cols := PackedColorArray()
		var tris := PackedInt32Array()
		var spots := FastNoiseLite.new()
		spots.seed = rng.randi()
		spots.frequency = 0.012
		for y in ny + 1:
			for x in nx + 1:
				var p := Vector2(8.0 + 464.0 * x / nx, 8.0 + 284.0 * y / ny)
				var end := 472.0
				if right != null:
					end = right.call(p.y)
					p.x = 8.0 + (end - 8.0) * x / nx
				var rim := x == 0 or y == 0 or x == nx or y == ny
				if rim and not (right != null and x == nx):
					p += Vector2(spots.get_noise_2d(p.x * 4.0, p.y * 4.0), spots.get_noise_2d(p.y * 4.0 + 500.0, p.x * 4.0)) * 11.0
				var c := top.lerp(foot, smoothstep(0.0, 1.0, float(y) / ny))
				var m := spots.get_noise_2d(p.x * 1.6, p.y * 2.2) * 0.17 + spots.get_noise_2d(p.x * 6.0, p.y * 6.0) * 0.05
				c = c.lightened(m) if m > 0.0 else c.darkened(-m)
				if rim:
					c = c.darkened(0.16)      # (where watercolor dries, its edge is darker)
				verts.append(p)
				cols.append(c)
		for y in ny:
			for x in nx:
				var a := y * (nx + 1) + x
				tris.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, _put(verts), cols)

	# Cloud: puffs over each other, one outline round them all.
	func puffs(spots: Array, c := CLOUD) -> void:
		for s in spots:
			wash(oval(Vector2(s[0], s[1]), s[2] + 1.4), INK.lerp(Color(0.35, 0.45, 0.62), 0.6), 0.0)
		for s in spots:
			wash(oval(Vector2(s[0], s[1]), s[2]), c, 0.05)
		for s in spots:
			ink(oval(Vector2(s[0], s[1] - s[2] * 0.12), s[2] * 0.72, -1.0, 0.5, 1.7, 8), 1.0, Color(0.45, 0.55, 0.72, 0.55))

	# -------- who and what comes back

	func halo(mid: Vector2, rx: float, w := 2.6) -> void:
		glow(mid, rx * 2.0, Color(1.0, 0.86, 0.42, 0.5))
		ink(oval(mid, rx, rx * 0.32), w + 1.6, INK, true, false, 0.0)
		ink(oval(mid, rx, rx * 0.32), w, GOLD, true, false, 0.0)
		ink(oval(mid, rx, rx * 0.32, PI * 1.1, PI * 1.6, 8), w * 0.4, LIGHT)

	func feather(root: Vector2, tip: Vector2, wide: float, c := CLOUD, w := 1.1) -> void:
		var d := tip - root
		var s := d.orthogonal() * wide / d.length()
		var pts := curve([root, root + d * 0.3 + s * 0.8, root + d * 0.72 + s, tip, root + d * 0.75 - s * 0.7, root + d * 0.3 - s * 0.6], true, 6)
		shape(pts, c, w, 0.1)
		ink(PackedVector2Array([root, root + d * 0.86]), w * 0.7, Color(INK, 0.55))

	# A folded little wing, from the shoulder at the origin down to the right.
	func small_wing(c := CLOUD) -> void:
		for i in [3, 2, 1, 0]:
			feather(Vector2(1 + i * 0.6, i * 3.0), Vector2(15.0 - i * 1.2, 15.0 + i * 5.0), 4.6, c, 1.0)

	func face(eyes := "open", c := INK) -> void:
		for x in [-3.6, 3.6]:
			if eyes == "shut":
				ink(oval(Vector2(x, 0), 1.9, 1.5, 0.15, PI - 0.15, 6), 1.1, c)
			else:
				wash(oval(Vector2(x, 0), 1.15, 1.6, 0, TAU, 10), c, 0.0)
		ink(oval(Vector2(0, 2.2), 2.4, 2.0, 0.5, PI - 0.5, 6), 0.9, c)

	# An angel in a gown, feet at the origin, about 58 high. `back`: seen from behind. `arm`: where her hand is (null: down).
	func angel(gown := Color(0.93, 0.93, 0.98), hair := Color(0.55, 0.32, 0.16), back := false, arm = null, eyes := "open") -> void:
		if not back:
			for m in [false, true]:
				var was := xf
				xf = xf * Transform2D(0.0, Vector2(-1.0 if m else 1.0, 1.0), 0.0, Vector2(-5.0 if m else 5.0, -31.0))
				small_wing()
				xf = was
		var body := curve([Vector2(-5, -33), Vector2(5, -33), Vector2(10, -14), Vector2(13, 0), Vector2(0, 2), Vector2(-13, 0), Vector2(-10, -14)], true, 5)
		shape(body, gown, 1.5, 0.12)
		ink(PackedVector2Array([Vector2(-3, -20), Vector2(-5, -2)]), 0.9, Color(INK, 0.4))
		ink(PackedVector2Array([Vector2(4, -18), Vector2(6, -2)]), 0.9, Color(INK, 0.4))
		if arm != null:
			var line := curve([Vector2(3, -29), Vector2(3, -29).lerp(arm, 0.55) + Vector2(1, 3), arm], false, 6)
			ink(line, 7.0, INK, false, false)
			ink(line, 4.6, gown, false, false)
			shape(oval(arm, 2.7, 2.7, 0, TAU, 12), SKIN, 1.1)
		if back:
			for m in [false, true]:
				var was := xf
				xf = xf * Transform2D(0.0, Vector2(-1.0 if m else 1.0, 1.0), 0.0, Vector2(-1.0 if m else 1.0, -31.0))
				small_wing()
				xf = was
		shape(oval(Vector2(0, -42), 9.4, 9.8), hair if back else SKIN, 1.5, 0.08)
		if back:
			ink(oval(Vector2(0, -42), 5.0, 6.5, 0.3, 1.5, 6), 0.9, Color(INK, 0.4))
		else:
			wash(curve([Vector2(-9.6, -41), Vector2(-9, -50), Vector2(0, -54), Vector2(9, -50), Vector2(9.6, -41), Vector2(5, -47), Vector2(-2, -46)], true, 5), hair, 0.1)
			var was := xf
			xf = xf * Transform2D(0.0, Vector2(0, -41))
			face(eyes)
			xf = was
		halo(Vector2(0, -59), 9.0, 2.2)

	func horns(mid: Vector2, wide: float, tall: float) -> void:
		for m in [-1.0, 1.0]:
			shape(curve([mid + Vector2(m * wide * 0.35, 0), mid + Vector2(m * wide * 0.95, -tall * 0.45), mid + Vector2(m * wide * 0.72, -tall), mid + Vector2(m * wide * 1.35, -tall * 0.4), mid + Vector2(m * wide * 0.95, tall * 0.12)], true, 5),
					Color(0.93, 0.85, 0.68), 1.2, 0.25)

	# A small demon, feet at the origin, about 56 high.
	func demon(eyes := "open", c := IMP) -> void:
		for m in [-1.0, 1.0]:
			var pts := PackedVector2Array([Vector2(m * 5, -30), Vector2(m * 16, -44), Vector2(m * 29, -40)])
			pts.append_array(curve([Vector2(m * 29, -40), Vector2(m * 23, -33), Vector2(m * 24, -24)], false, 5))
			pts.append_array(curve([Vector2(m * 24, -24), Vector2(m * 17, -25), Vector2(m * 14, -16)], false, 5))
			pts.append(Vector2(m * 5, -18))
			shape(pts, RED.darkened(0.25), 1.3)
			ink(PackedVector2Array([Vector2(m * 16, -44), Vector2(m * 24, -24)]), 0.9)
			ink(PackedVector2Array([Vector2(m * 16, -44), Vector2(m * 14, -16)]), 0.9)
		ink(curve([Vector2(6, -6), Vector2(18, -3), Vector2(24, -12)]), 2.6, c.darkened(0.3), false, false)
		wash(PackedVector2Array([Vector2(20, -11), Vector2(25, -20), Vector2(29, -10)]), c.darkened(0.3))
		shape(curve([Vector2(-7, -31), Vector2(7, -31), Vector2(9, -14), Vector2(8, 0), Vector2(2, 0), Vector2(0, -7), Vector2(-2, 0), Vector2(-8, 0), Vector2(-9, -14)], true, 5), c, 1.5, 0.2)
		horns(Vector2(0, -48), 8.0, 13.0)
		shape(oval(Vector2(0, -41), 10.0, 9.6), c, 1.5, 0.12)
		var was := xf
		xf = xf * Transform2D(0.0, Vector2(0, -41))
		if eyes == "open":
			for x in [-3.8, 3.8]:
				wash(oval(Vector2(x, 0), 2.3, 2.5, 0, TAU, 12), LIGHT, 0.0)
		face(eyes)
		xf = was

	# A barrel, its foot's middle at the origin, 60 high.
	func barrel() -> void:
		var pts := curve([Vector2(-17, 0), Vector2(-24, -30), Vector2(-17, -60)], false, 8)
		var other := curve([Vector2(17, -60), Vector2(24, -30), Vector2(17, 0)], false, 8)
		pts.append_array(oval(Vector2(0, -60), 17, 5, PI, TAU, 10))
		pts.append_array(other)
		pts.append_array(oval(Vector2(0, 0), 17, 5, 0, PI, 10))
		shape(pts, WOOD, 1.8, 0.2)
		for x in [-10.0, 0.0, 10.0]:
			ink(curve([Vector2(x * 0.95, -56), Vector2(x * 1.35, -30), Vector2(x * 0.95, 4)], false, 6), 1.0, Color(INK, 0.55))
		shape(oval(Vector2(0, -60), 17, 5), WOOD.lightened(0.25), 1.4, 0.05)
		for y in [-46.0, -12.0]:
			var r := 21.4
			var band := oval(Vector2(0, y - 3), r, 5.5, 0, PI, 12)
			var low := oval(Vector2(0, y + 3), r + 0.6, 5.5, 0, PI, 12)
			low.reverse()
			band.append_array(low)
			shape(band, Color(0.36, 0.33, 0.36), 1.1)

	# ---------------------------------------------------------------- the pictures

	const TRACE := {   # the big demon of the Hellscape, about 1000 x 600 (its own units)
		"wing": [[525, 350], [610, 165], [815, 135], [822, 185], [888, 245], [852, 350], [760, 342], [738, 412], [640, 400], [560, 395]],
		"arm": [[500, 440], [340, 480], [215, 440], [172, 345], [112, 338], [122, 385], [62, 372], [100, 415], [62, 432], [118, 446], [92, 482], [180, 474], [240, 505], [400, 512], [540, 500]],
		"arm2": [[520, 470], [380, 545], [262, 543], [305, 572], [255, 592], [300, 598], [285, 630], [420, 590], [570, 535]],
		"leg": [[510, 520], [482, 620], [508, 662], [484, 698], [552, 692], [566, 630], [630, 540]],
		"leg2": [[620, 530], [760, 588], [840, 625], [924, 636], [880, 572], [780, 520], [690, 480]],
		"body": [[250, 340], [322, 262], [405, 268], [505, 252], [475, 305], [440, 340], [540, 385], [640, 415], [700, 470], [660, 545], [560, 545], [480, 500], [440, 440], [420, 372], [330, 366]],
		"horn": [[330, 272], [262, 200], [308, 122], [296, 190], [352, 262]],
		"horn2": [[402, 268], [432, 205], [388, 122], [466, 175], [452, 262]],
		"tail": [[680, 470], [800, 492], [930, 488], [992, 430], [985, 330]],
	}

	func _traced(of: String) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in TRACE[of]:
			out.append(Vector2(p[0], p[1]))
		return out

	func _p_lands() -> void:
		sheet_of(Color(0.42, 0.66, 0.83), Color(0.2, 0.44, 0.66))
		# (the hot corner)
		for i in 44:
			var f := 1.0 - i * 0.017
			wash(curve([Vector2(480 - 250 * f, -4), Vector2(480 - 252 * f, 60 * f), Vector2(480 - 200 * f, 156 * f + 6), Vector2(480 - 92 * f, 218 * f), Vector2(490, 226 * f), Vector2(490, -4)], false, 6),
					Color(0.5, 0.12, 0.12, 0.085).lerp(Color(1.0, 0.5, 0.12, 0.11), i / 43.0), 0.0)
		for i in 26:
			var o := Vector2(rng.randf_range(262, 470), rng.randf_range(12, 178))
			if o.x > 280.0 + o.y * 0.75:
				var plate := PackedVector2Array()
				for j in 7:
					plate.append(o + Vector2.from_angle(TAU * j / 7.0) * rng.randf_range(7.0, 11.0) * Vector2(1.0, 0.7))
				wash(plate, Color(0.3, 0.09, 0.1, 0.75), 0.0)
		at(Vector2(236, -10), 0.217)
		for part in ["arm2", "leg2", "wing", "leg", "arm"]:
			var pts := curve(Array(_traced(part)), true, 4) if part != "wing" else _traced(part)
			shape(pts, Color(0.42, 0.13, 0.13) if part != "wing" else Color(0.6, 0.12, 0.13), 2.0)
		for tip in [[815, 135], [888, 245], [852, 350], [738, 412]]:
			ink(PackedVector2Array([Vector2(612, 170), Vector2(tip[0], tip[1])]), 1.6)
		var tail := curve(Array(_traced("tail")), false, 8)
		ink(tail, 15.0, INK, false, false)
		ink(tail, 11.0, Color(0.42, 0.13, 0.13), false, false)
		shape(PackedVector2Array([Vector2(985, 190), Vector2(1052, 300), Vector2(985, 330), Vector2(915, 300)]), Color(0.42, 0.13, 0.13), 2.0)
		for part in ["horn", "horn2"]:
			shape(curve(Array(_traced(part)), true, 4), Color(0.9, 0.8, 0.62), 1.8)
		shape(curve(Array(_traced("body")), true, 4), Color(0.5, 0.17, 0.15), 2.2)
		ink(PackedVector2Array([Vector2(330, 318), Vector2(372, 326)]), 3.6, GOLD)
		# (something small, where a pocket would be)
		shape(PackedVector2Array([Vector2(570, 510), Vector2(570, 440), Vector2(592, 440), Vector2(592, 462), Vector2(608, 462), Vector2(608, 420), Vector2(636, 420), Vector2(636, 462), Vector2(652, 462), Vector2(652, 440), Vector2(674, 440), Vector2(674, 510)]), Color(0.8, 0.76, 0.8), 1.5)
		for x in [[581, 440, 16], [622, 420, 19], [663, 440, 16]]:
			wash(PackedVector2Array([Vector2(x[0] - x[2], x[1]), Vector2(x[0], x[1] - 34), Vector2(x[0] + x[2], x[1])]), Color(0.9, 0.15, 0.12))
		# (the big angel)
		at(Vector2(118, 104), 1.0)
		glow(Vector2(0, -20), 120.0, Color(1, 1, 1, 0.5))
		for m in [-1.0, 1.0]:
			puffs([[m * 28, 8, 17], [m * 44, -8, 17], [m * 62, -24, 16], [m * 82, -36, 14], [m * 98, -44, 9], [m * 50, 14, 14], [m * 68, 0, 14], [m * 84, -16, 12], [m * 34, 26, 13], [m * 98, -30, 7]])
			for i in 4:
				ink(curve([Vector2(m * (28 + i * 12), 34 - i * 12), Vector2(m * (48 + i * 12), 18 - i * 13), Vector2(m * (66 + i * 10), -6 - i * 11)]), 1.2, Color(0.42, 0.54, 0.74, 0.7))
		puffs([[-30, 58, 16], [30, 58, 16], [-14, 64, 19], [15, 65, 19], [-46, 66, 11], [47, 66, 11], [0, 30, 20], [-14, 38, 15], [14, 38, 15], [0, 50, 20]])
		puffs([[-20, -20, 11], [20, -20, 11], [-17, -34, 11], [17, -34, 11], [0, -42, 13], [-21, -8, 8], [21, -8, 8]])
		shape(curve([Vector2(-15, -26), Vector2(0, -32), Vector2(15, -26), Vector2(14, -8), Vector2(0, 5), Vector2(-14, -8)], true, 6), Color(0.99, 0.97, 0.96), 1.4, 0.04)
		at(Vector2(118, 91), 1.75)
		face("shut", Color(0.25, 0.3, 0.48))
		home()
		halo(Vector2(118, 37), 25.0, 3.6)
		# (the island: the letter itself)
		var f := TitleArt.logo_font()
		for lay in [[26, Color(0.62, 0.88, 0.92, 0.55)], [15, Color(0.96, 0.88, 0.66)], [6, INK], [2, Color(0.45, 0.66, 0.3)]]:
			draw_string_outline(f, Vector2(196, 280) * k, "&", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(150 * k), roundi(lay[0] * k), lay[1])
		draw_string(f, Vector2(196, 280) * k, "&", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(150 * k), Color(0.45, 0.66, 0.3))
		for w in [[60, 226], [104, 252], [168, 214], [360, 250], [408, 268], [388, 224], [142, 280], [330, 280]]:
			ink(curve([Vector2(w[0] - 11, w[1]), Vector2(w[0] - 5, w[1] - 4), Vector2(w[0], w[1]), Vector2(w[0] + 6, w[1] - 4), Vector2(w[0] + 12, w[1])]), 1.3, Color(0.9, 0.97, 1.0, 0.75))

	func _p_wings() -> void:
		sheet_of(Color(0.66, 0.8, 0.9), Color(0.96, 0.82, 0.6))
		# (hers)
		var arm := curve([Vector2(206, 176), Vector2(170, 112), Vector2(112, 84), Vector2(48, 66)], false, 10)
		for row in [[11, 116.0, 9.0], [10, 78.0, 8.0], [9, 44.0, 7.0]]:
			for i in row[0]:
				var t: float = 1.0 - float(i) / (row[0] - 1)
				var root := arm[int(t * (arm.size() - 1))]
				var way := Vector2.from_angle(lerpf(1.62, 2.72, pow(t, 1.3)))
				feather(root, root + way * row[1] * lerpf(0.72, 1.0, sin(t * PI * 0.8 + 0.3)), row[2], CLOUD if row[1] < 100.0 else Color(0.86, 0.9, 0.98), 1.3)
		ink(arm, 10.0, INK, false, false)
		ink(arm, 7.2, CLOUD, false, false)
		# (his)
		at(Vector2(480, 0), 1.0, 0.0, true)
		var wrist := Vector2(150, 66)
		var tips := [Vector2(36, 84), Vector2(52, 168), Vector2(100, 224), Vector2(164, 236)]
		var skin := PackedVector2Array([Vector2(206, 176), Vector2(176, 116), wrist])
		var last: Vector2 = wrist
		for i in tips.size():
			if i == 0:
				skin.append(tips[0])
			else:
				var mid: Vector2 = (last + tips[i]) / 2.0
				skin.append_array(curve([last, mid.lerp(wrist, 0.27), tips[i]], false, 8))
			last = tips[i]
		skin.append_array(curve([last, last.lerp(Vector2(206, 176), 0.5) + Vector2(-4, -14), Vector2(206, 176)], false, 8))
		shape(skin, Color(0.74, 0.2, 0.15), 2.0, 0.2)
		hatch(skin, 7.0, 0.5, Color(INK, 0.2), 0.8)
		for tip in tips:
			ink(curve([wrist, wrist.lerp(tip, 0.5) + Vector2(-5, -5), tip], false, 8), 5.4, INK, false, false)
			ink(curve([wrist, wrist.lerp(tip, 0.5) + Vector2(-5, -5), tip], false, 8), 3.2, Color(0.5, 0.12, 0.12), false, false)
		var bone := curve([Vector2(206, 176), Vector2(180, 114), wrist], false, 8)
		ink(bone, 11.0, INK, false, false)
		ink(bone, 8.0, Color(0.5, 0.12, 0.12), false, false)
		shape(PackedVector2Array([wrist + Vector2(-5, 2), wrist + Vector2(4, -22), wrist + Vector2(6, 3)]), Color(0.95, 0.88, 0.7), 1.4)
		home()
		# (nobody ever asked for theirs)
		glow(Vector2(240, 66), 62.0, Color(1.0, 0.97, 0.8, 0.85))
		for m in [-1.0, 1.0]:
			var toast := curve([Vector2(240 + m * 12, 72), Vector2(240 + m * 14, 52), Vector2(240 + m * 24, 45), Vector2(240 + m * 38, 45), Vector2(240 + m * 42, 53), Vector2(240 + m * 36, 60), Vector2(240 + m * 34, 78)], true, 5)
			shape(toast, Color(0.99, 0.96, 0.88), 1.5, 0.12)
			ink(curve([Vector2(240 + m * 18, 57), Vector2(240 + m * 27, 51), Vector2(240 + m * 36, 53)]), 1.0, Color(INK, 0.45))
		shape(oval(Vector2(234, 101), 4.6, 6.6), SKIN, 1.3)
		shape(oval(Vector2(247, 101), 4.6, 6.6), SKIN, 1.3)
		shape(oval(Vector2(240, 84), 13.5, 14.5), SKIN, 1.6, 0.08)
		shape(curve([Vector2(226, 88), Vector2(240, 93), Vector2(254, 88), Vector2(249, 99), Vector2(240, 102), Vector2(231, 99)], true, 5), CLOUD, 1.2)
		shape(oval(Vector2(240, 60), 13.0, 12.4), SKIN, 1.6, 0.06)
		wash(curve([Vector2(227, 57), Vector2(231, 48), Vector2(240, 45), Vector2(249, 48), Vector2(253, 57), Vector2(246, 52), Vector2(238, 55)], true, 5), Color(0.93, 0.72, 0.32))
		at(Vector2(240, 62), 1.25)
		face()
		home()
		for x in [231.0, 249.0]:
			wash(oval(Vector2(x, 66), 2.6, 1.8), Color(0.93, 0.5, 0.42, 0.6), 0.0)
		halo(Vector2(240, 38), 11.0, 2.4)
		for y in [122, 134, 146]:
			ink(PackedVector2Array([Vector2(240 - (y - 110) * 0.18, y), Vector2(240 + (y - 110) * 0.18, y)]), 1.2, Color(INK, 0.4))
		wash(oval(Vector2(240, 262), 34, 6), Color(0.3, 0.16, 0.12, 0.35), 0.0)
		ink(curve([Vector2(20, 262), Vector2(140, 268), Vector2(300, 263), Vector2(460, 269)]), 1.4)

	func _p_two_tales() -> void:
		sheet_of(Color(0.45, 0.36, 0.6), Color(0.98, 0.66, 0.38), tear)
		glow(Vector2(360, 190), 210.0, Color(1.0, 0.85, 0.45, 0.6))
		wash(curve([Vector2(-6, 236), Vector2(120, 222), Vector2(260, 230), Vector2(400, 220), Vector2(486, 226), Vector2(486, 312), Vector2(-6, 312)], false, 6), Color(0.36, 0.42, 0.27))
		ink(curve([Vector2(8, 236), Vector2(120, 222), Vector2(260, 230), Vector2(400, 220), Vector2(472, 226)]), 1.6)
		for i in 34:
			var p := Vector2(rng.randf_range(14, 400), rng.randf_range(242, 284))
			ink(PackedVector2Array([p, p + Vector2(rng.randf_range(-2, 3), -6)]), 1.0, Color(INK, 0.5))
		var hairs := [Color(0.3, 0.18, 0.12), Color(0.86, 0.62, 0.28), Color(0.62, 0.26, 0.14), Color(0.16, 0.12, 0.14), Color(0.55, 0.36, 0.2), Color(0.8, 0.76, 0.72)]
		for i in 6:
			var s := 1.12 + i * 0.09
			var foot := Vector2(42 + i * 57 + i * i * 0.8, 244 + i * 5)
			wash(oval(foot + Vector2(-10 * s, 2), 24 * s, 4 * s), Color(0.12, 0.08, 0.16, 0.35), 0.0)
			at(foot, s)
			angel([Color(0.93, 0.92, 0.98), Color(0.86, 0.9, 0.98), Color(0.98, 0.93, 0.86)][i % 3], hairs[i], true, Vector2(17, -37))
			glow(Vector2(18, -48), 22.0, Color(1.0, 0.95, 0.65, 0.8))
			feather(Vector2(17, -36), Vector2(22, -62), 4.2, LIGHT, 1.1)
		home()
		# (a small shadow, of somebody who isn't on this side of the tear)
		var dusk := Color(0.09, 0.07, 0.13, 0.62)
		wash(curve([Vector2(452, 276), Vector2(436, 274), Vector2(421, 271), Vector2(411, 262), Vector2(403, 263), Vector2(410, 272), Vector2(408, 274), Vector2(394, 269), Vector2(380, 273), Vector2(378, 280), Vector2(388, 285), Vector2(407, 281), Vector2(424, 285), Vector2(452, 286)], true, 6), dusk, 0.0)
		var fiber := PackedVector2Array()
		var inner := PackedVector2Array()
		for y in range(-4, 309, 4):
			fiber.append(Vector2(tear(y) + 6.0, y))
			inner.append(Vector2(tear(y) - 4.0 - 2.0 * sin(y * 0.6), y))
		inner.reverse()
		fiber.append_array(inner)
		wash(fiber, Color(0.99, 0.96, 0.89), 0.0)
		ink(inner, 0.8, Color(INK, 0.4), false, false)

	func _p_barrel() -> void:
		sheet_of(Color(0.87, 0.74, 0.52), Color(0.72, 0.5, 0.32))
		wash(box(-4, 222, 488, 90), Color(0.5, 0.31, 0.19))
		ink(PackedVector2Array([Vector2(8, 222), Vector2(240, 223), Vector2(472, 221)]), 2.0)
		for y in [240.0, 264.0]:
			ink(PackedVector2Array([Vector2(8, y), Vector2(240, y + 1), Vector2(472, y - 1)]), 1.1, Color(INK, 0.5))
		for x in [70, 178, 300, 402]:
			ink(PackedVector2Array([Vector2(x, 223), Vector2(x - 8, 240)]), 1.0, Color(INK, 0.5))
		for x in [52, 128, 216, 304, 378]:
			wash(oval(Vector2(x + 6, 240), 40, 7), Color(0.16, 0.07, 0.05, 0.4), 0.0)
		# kettle
		at(Vector2(52, 238), 1.12)
		ink(oval(Vector2(0, -38), 19, 22, PI * 1.05, PI * 1.95, 12), 4.6, INK, false, false)
		shape(curve([Vector2(17, -14), Vector2(32, -26), Vector2(36, -36), Vector2(41, -34), Vector2(36, -18), Vector2(20, -5)], true, 5), Color(0.35, 0.42, 0.47), 1.6)
		shape(curve([Vector2(-16, 0), Vector2(-24, -16), Vector2(-15, -34), Vector2(15, -34), Vector2(24, -16), Vector2(16, 0)], true, 6), Color(0.4, 0.48, 0.53), 1.9, 0.22)
		shape(oval(Vector2(0, -34), 14, 4), Color(0.5, 0.58, 0.62), 1.4)
		shape(oval(Vector2(0, -39), 3.2), Color(0.3, 0.3, 0.33), 1.2)
		ink(oval(Vector2(-3, -16), 14, 12, PI * 0.95, PI * 1.35, 6), 2.2, Color(1, 1, 1, 0.55))
		# bucket
		at(Vector2(130, 240), 1.12)
		ink(oval(Vector2(0, -40), 20, 24, PI * 1.02, PI * 1.98, 14), 2.0)
		var pail := PackedVector2Array([Vector2(-20, -40)])
		pail.append_array(oval(Vector2(0, 0), 14, 4, PI, 0, 8))
		pail.append(Vector2(20, -40))
		shape(pail, Color(0.6, 0.63, 0.68), 1.8, 0.2)
		shape(oval(Vector2(0, -40), 20, 5.5), Color(0.36, 0.37, 0.42), 1.6)
		for y in [-30.0, -10.0]:
			ink(oval(Vector2(0, y), lerpf(14.5, 20, -y / 40.0), 4.6, 0.1, PI - 0.1, 10), 1.3, Color(INK, 0.7))
		# barrel: somebody's in
		at(Vector2(216, 242), 1.5)
		barrel()
		horns(Vector2(0, -64), 9.0, 13.0)
		at(Vector2(216, 200), 1.5)
		wash(box(-11, -6.5, 22, 9), Color(0.1, 0.03, 0.03), 0.0)
		ink(box(-11, -6.5, 22, 9), 1.2, INK, true)
		for x in [-5.0, 5.0]:
			wash(oval(Vector2(x, -2), 3.2, 3.0), Color(1.0, 0.86, 0.36), 0.0)
			wash(oval(Vector2(x + 1.2, -1.8), 1.2, 1.9), INK, 0.0)
		# basket
		at(Vector2(306, 240), 1.12)
		ink(oval(Vector2(0, -26), 21, 27, PI * 1.03, PI * 1.97, 14), 5.0, INK, false, false)
		ink(oval(Vector2(0, -26), 21, 27, PI * 1.03, PI * 1.97, 14), 2.6, Color(0.82, 0.62, 0.34), false, false)
		var bask := curve([Vector2(-24, -28), Vector2(-22, -10), Vector2(-15, 0), Vector2(15, 0), Vector2(22, -10), Vector2(24, -28)], false, 6)
		shape(bask, Color(0.8, 0.59, 0.32), 1.8, 0.2)
		for r in 3:
			for c in 7:
				var o := Vector2(-18 + c * 6 + (3 if r % 2 == 0 else 0), -23 + r * 8)
				if absf(o.x) < 20 - r * 2:
					ink(oval(o, 3.4, 3.0, PI, TAU, 5), 1.1, Color(INK, 0.6))
		shape(oval(Vector2(0, -28), 24, 5), Color(0.68, 0.47, 0.25), 1.6)
		# blanket
		at(Vector2(386, 240), 1.12)
		for i in 3:
			var y := -i * 11.0
			shape(curve([Vector2(-27, y), Vector2(-29, y - 6), Vector2(-25, y - 11), Vector2(20, y - 11), Vector2(28, y - 9), Vector2(28, y - 2), Vector2(22, y)], true, 5), [Color(0.36, 0.5, 0.66), Color(0.42, 0.57, 0.73), Color(0.48, 0.63, 0.78)][i], 1.6, 0.14)
			for x in [-16, -6, 4, 14]:
				ink(PackedVector2Array([Vector2(x, y - 10), Vector2(x, y - 1)]), 2.0, Color(0.95, 0.88, 0.74, 0.85))
		home()
		# (and one is missing)
		for i in 15:
			ink(oval(Vector2(444, 214), 17, 21, TAU * i / 15.0, TAU * (i + 0.55) / 15.0, 4), 2.4, Color(INK, 0.85))
		for i in 5:
			var x := [52, 130, 216, 306, 386][i] as float
			ink(PackedVector2Array([Vector2(x - 5, 262), Vector2(x + 5, 275)]), 2.2, Color(0.98, 0.93, 0.8))
			ink(PackedVector2Array([Vector2(x + 6, 261), Vector2(x - 5, 276)]), 2.2, Color(0.98, 0.93, 0.8))
		# (a window, so it is a house)
		shape(box(38, 38, 82, 80), Color(0.98, 0.78, 0.46), 2.2, 0.2)
		glow(Vector2(80, 82), 60.0, Color(1.0, 0.9, 0.6, 0.6))
		ink(PackedVector2Array([Vector2(79, 38), Vector2(79, 118)]), 3.0, INK, false, false)
		ink(PackedVector2Array([Vector2(38, 78), Vector2(120, 78)]), 3.0, INK, false, false)
		shape(box(286, 60, 150, 8), WOOD, 1.6)
		for j in [[304, 18, 24, Color(0.5, 0.62, 0.5)], [332, 14, 30, Color(0.78, 0.5, 0.36)], [360, 19, 20, Color(0.86, 0.78, 0.56)], [392, 13, 27, Color(0.5, 0.46, 0.62)], [420, 12, 18, Color(0.78, 0.5, 0.36)]]:
			shape(curve([Vector2(j[0] - j[1] * 0.45, 60), Vector2(j[0] - j[1] * 0.55, 60 - j[2] * 0.5), Vector2(j[0] - j[1] * 0.3, 60 - j[2]), Vector2(j[0] + j[1] * 0.3, 60 - j[2]), Vector2(j[0] + j[1] * 0.55, 60 - j[2] * 0.5), Vector2(j[0] + j[1] * 0.45, 60)], false, 5), j[3], 1.4)

	func _p_hatred() -> void:
		sheet_of(Color(0.31, 0.3, 0.47), Color(0.55, 0.42, 0.45))
		wash(box(-4, 244, 488, 70), Color(0.37, 0.31, 0.34))
		ink(PackedVector2Array([Vector2(8, 244), Vector2(250, 246), Vector2(472, 243)]), 1.8)
		glow(Vector2(120, 190), 130.0, Color(1.0, 0.45, 0.14, 0.55))
		glow(Vector2(400, 180), 110.0, Color(1.0, 0.92, 0.6, 0.5))
		# the corner
		var wall := box(206, -6, 78, 252)
		wash(wall, Color(0.66, 0.55, 0.5))
		wash(box(258, -6, 26, 252), Color(0.45, 0.36, 0.38))
		for r in 12:
			var y := 14.0 + r * 19.4
			ink(PackedVector2Array([Vector2(206, y), Vector2(284, y)]), 1.0, Color(INK, 0.5))
			for c in 3:
				var x := 214.0 + c * 26.0 + (13.0 if r % 2 == 0 else 0.0)
				if x < 282.0:
					ink(PackedVector2Array([Vector2(x, y), Vector2(x, minf(y + 19.4, 246.0))]), 1.0, Color(INK, 0.5))
		ink(PackedVector2Array([Vector2(258, -4), Vector2(258, 246)]), 1.6)
		ink(wall, 2.2, INK, true)
		# him, being rude
		wash(oval(Vector2(132, 256), 56, 9), Color(0.1, 0.03, 0.06, 0.5), 0.0)
		at(Vector2(126, 254), 1.95, 0.09)
		barrel()
		horns(Vector2(0, -64), 9.0, 13.0)
		for x in [-7.0, 7.0]:
			wash(oval(Vector2(x, -36), 5.2, 5.0), Color(1.0, 0.9, 0.45), 0.0)
			ink(oval(Vector2(x, -36), 5.2, 5.0), 1.1, INK, true)
			wash(oval(Vector2(x + 2.4, -35.6), 1.7, 2.6), INK, 0.0)
		ink(PackedVector2Array([Vector2(-13, -44), Vector2(-3, -41)]), 1.8)
		ink(PackedVector2Array([Vector2(3, -41), Vector2(13, -44)]), 1.8)
		wash(curve([Vector2(-9, -26), Vector2(0, -23), Vector2(9, -27), Vector2(4, -19), Vector2(-4, -19)], true, 5), Color(0.14, 0.03, 0.04), 0.0)
		shape(curve([Vector2(0, -23), Vector2(12, -20), Vector2(18, -12), Vector2(14, -8), Vector2(7, -13), Vector2(-1, -18)], true, 6), Color(0.94, 0.42, 0.45), 1.3)
		home()
		for i in 4:
			var a := -0.75 + i * 0.27
			var from := Vector2(176, 176)
			ink(PackedVector2Array([from + Vector2.from_angle(a) * 14.0, from + Vector2.from_angle(a) * 26.0]), 2.0, Color(1.0, 0.72, 0.32))
		# (what it does to the horn on his belt)
		at(Vector2(54, 74), 1.0)
		glow(Vector2(4, -14), 44.0, Color(1.0, 0.5, 0.15, 0.75))
		shape(curve([Vector2(-22, -22), Vector2(22, -26), Vector2(18, 2), Vector2(2, 26), Vector2(-26, 38), Vector2(-10, 16), Vector2(-14, -4)], true, 7), Color(0.92, 0.84, 0.68), 1.8, 0.24)
		for i in 3:
			ink(curve([Vector2(-15 + i * 1.0, -6 + i * 11), Vector2(2, -3 + i * 10), Vector2(19 - i * 5, -8 + i * 9)]), 1.0, Color(INK, 0.5))
		shape(curve([Vector2(-22, -22), Vector2(-14, -36), Vector2(-7, -28), Vector2(1, -48), Vector2(9, -31), Vector2(16, -40), Vector2(22, -26), Vector2(0, -20)], true, 5), Color(1.0, 0.52, 0.14), 1.5, 0.0)
		wash(curve([Vector2(-11, -23), Vector2(-3, -32), Vector2(2, -38), Vector2(8, -29), Vector2(12, -24)], true, 5), Color(1.0, 0.86, 0.36), 0.0)
		# her, who has heard something
		home()
		wash(oval(Vector2(384, 258), 46, 7), Color(0.1, 0.05, 0.1, 0.45), 0.0)
		at(Vector2(384, 256), 2.15, 0.0, true)
		angel(Color(0.93, 0.93, 0.99), Color(0.6, 0.3, 0.15), false, Vector2(19, -32))
		glow(Vector2(21, -36), 20.0, Color(1.0, 0.96, 0.7, 1.0))
		wash(oval(Vector2(21, -36), 4.2), LIGHT, 0.0)
		home()

	func _p_waking() -> void:
		sheet_of(Color(0.55, 0.75, 0.9), Color(0.98, 0.86, 0.68))
		glow(Vector2(330, 120), 150.0, Color(1.0, 0.97, 0.82, 0.8))
		at(Vector2(400, 70), 0.9)
		puffs([[-26, 4, 11], [-10, -4, 15], [9, -2, 14], [25, 5, 10]])
		at(Vector2(250, 48), 0.6)
		puffs([[-26, 4, 11], [-10, -4, 15], [9, -2, 14], [25, 5, 10]])
		home()
		# far below
		wash(curve([Vector2(-6, 276), Vector2(200, 262), Vector2(340, 268), Vector2(486, 256), Vector2(486, 312), Vector2(-6, 312)], false, 6), Color(0.5, 0.66, 0.38))
		ink(curve([Vector2(200, 262), Vector2(340, 268), Vector2(472, 256)]), 1.5)
		for h in [[372, 262, 0.8], [416, 262, 1.0], [446, 260, 0.7]]:
			at(Vector2(h[0], h[1]), h[2])
			shape(box(-10, -13, 20, 13), Color(0.95, 0.88, 0.75), 1.3)
			shape(PackedVector2Array([Vector2(-14, -12), Vector2(0, -25), Vector2(14, -12)]), Color(0.75, 0.33, 0.24), 1.3)
		home()
		# the roof
		var roof := PackedVector2Array([Vector2(-8, 126), Vector2(222, 158), Vector2(238, 180), Vector2(-8, 218)])
		wash(PackedVector2Array([Vector2(-6, 208), Vector2(214, 178), Vector2(214, 312), Vector2(-6, 312)]), Color(0.94, 0.87, 0.74))
		ink(PackedVector2Array([Vector2(214, 180), Vector2(214, 268)]), 2.0)
		shape(box(60, 224, 40, 44), Color(0.45, 0.62, 0.74), 1.8)
		ink(PackedVector2Array([Vector2(80, 224), Vector2(80, 268)]), 1.8)
		ink(PackedVector2Array([Vector2(60, 246), Vector2(100, 246)]), 1.8)
		shape(roof, Color(0.72, 0.31, 0.23), 2.2)
		for r in 4:
			var y0 := 140.0 + r * 18.0
			for c in 15:
				var x := -1.0 + c * 17.0 + (8.0 if r % 2 == 0 else 0.0)
				var y := lerpf(y0, 158.0 + r * 6.0, x / 230.0)
				if x < 214.0:
					ink(oval(Vector2(x, y), 8.4, 9.0 - x * 0.02, 0.0, PI, 7), 1.2, Color(INK, 0.6))
		# him: yesterday a gravy boat
		for i in 5:
			ink(oval(Vector2(244 + i * 9, 150 + i * i * 2.6), 2.0, 2.0, 0, TAU, 8), 0.9, Color(INK, 0.0 + 0.12 * i), true)
		at(Vector2(262, 122), 1.55, 0.1)
		for m in [[-8.0, 0.0], [10.0, 7.0]]:
			ink(curve([Vector2(m[0], 12), Vector2(m[0] + m[1] * 0.7, 20), Vector2(m[0] + m[1], 28)]), 5.0, INK, false, false)
			ink(curve([Vector2(m[0], 12), Vector2(m[0] + m[1] * 0.7, 20), Vector2(m[0] + m[1], 28)]), 2.8, CLOUD, false, false)
			shape(curve([Vector2(m[0] + m[1] - 4, 26), Vector2(m[0] + m[1] + 3, 26), Vector2(m[0] + m[1] + 11, 31), Vector2(m[0] + m[1] + 9, 34), Vector2(m[0] + m[1] - 4, 34)], true, 4), Color(0.45, 0.27, 0.17), 1.2)
		var was := xf
		xf = xf * Transform2D(-0.5, Vector2(-1, 1), 0.0, Vector2(-14, -10))
		for i in [4, 3, 2, 1, 0]:
			feather(Vector2(0, i * 2.0), Vector2(26.0 - i * 2.4, 4.0 + i * 6.0), 5.0, CLOUD, 1.1)
		xf = was
		ink(oval(Vector2(-26, -6), 9, 10, PI * 0.45, PI * 1.7, 12), 5.4, INK, false, false)
		ink(oval(Vector2(-26, -6), 9, 10, PI * 0.45, PI * 1.7, 12), 3.0, Color(0.95, 0.95, 0.98), false, false)
		shape(curve([Vector2(-25, -14), Vector2(-22, 4), Vector2(-10, 13), Vector2(8, 13), Vector2(20, 3), Vector2(30, -14), Vector2(38, -20), Vector2(28, -21), Vector2(14, -13), Vector2(-6, -11)], true, 7), Color(0.96, 0.96, 0.99), 1.9, 0.14)
		ink(curve([Vector2(-21, -5), Vector2(-4, 0), Vector2(14, -3), Vector2(26, -11)]), 1.8, Color(0.35, 0.5, 0.78))
		at(Vector2(268, 128), 1.7, 0.1)
		face("open")
		home()
		halo(Vector2(266, 74), 20.0, 3.2)
		for i in 3:
			ink(curve([Vector2(300 + i * 15, 178 - i * 4), Vector2(302 + i * 15, 192 - i * 4), Vector2(300 + i * 15, 206 - i * 4)]), 1.5, Color(INK, 0.55))

	func _p_rules() -> void:
		sheet_of(Color(0.36, 0.33, 0.38), Color(0.24, 0.21, 0.26))
		var y := -8.0
		var row := 0
		while y < 300.0:
			var x := 12.0 - (row % 2) * 34.0
			while x < 480.0:
				var w := rng.randf_range(58, 84)
				var a := maxf(x + 2.0, 12.0)
				var b := x + w - 2.0
				if b - a > 8.0:
					var v := rng.randf_range(-0.05, 0.05)
					shape(curve([Vector2(a + 3, y + 1), Vector2(b - 3, y + 2), Vector2(b, y + 20), Vector2(b - 3, y + 41), Vector2(a + 3, y + 42), Vector2(a, y + 20)], true, 4), Color(0.5 + v, 0.46 + v, 0.5 + v), 1.3, 0.12)
				x += w
			y += 45.5
			row += 1
		glow(Vector2(300, 140), 200.0, Color(1.0, 0.72, 0.36, 0.5))
		# the rack it was behind
		wash(box(-4, -4, 106, 312), Color(0.28, 0.16, 0.11))
		for r in 6:
			for c in 2:
				var o := Vector2(34 + c * 44, 34 + r * 46)
				shape(oval(o, 19, 19), Color(0.13, 0.07, 0.07), 1.4)
				if (r * 2 + c) % 5 != 2:
					shape(oval(o, 13.5), Color(0.2, 0.36, 0.26) if (r + c) % 3 else Color(0.42, 0.14, 0.2), 1.4)
					shape(oval(o, 6.2), Color(0.62, 0.2, 0.18) if (r + c) % 2 else Color(0.8, 0.66, 0.34), 1.2)
		ink(PackedVector2Array([Vector2(102, 10), Vector2(103, 150), Vector2(102, 290)]), 4.0, INK, false, false)
		# scratched, at the height of a knee: scribbles, not letters
		var chalk := Color(0.95, 0.92, 0.86)
		for r in 5:
			var ly := 52.0 + r * 21.0
			var x := 146.0
			ink(oval(Vector2(134, ly), 2.0, 2.0, 0, TAU, 8), 1.8, chalk, true)
			var ends: float = [330.0, 372.0, 392.0, 262.0, 366.0][r]
			while x < ends:
				var w := rng.randf_range(16, 36)
				var pts := []
				for i in int(w / 4.0) + 1:
					pts.append(Vector2(x + i * 4.0, ly + (3.4 if i % 2 else -3.4) * rng.randf_range(0.5, 1.2)))
				ink(curve(pts, false, 4), 1.7, chalk)
				x += w + 9.0
		# (jam)
		for s in [[290, 115, 24, 13], [318, 111, 20, 11], [345, 117, 17, 8], [272, 119, 12, 7], [361, 113, 8, 4]]:
			wash(oval(Vector2(s[0], s[1]), s[2], s[3]), JAM, 0.12)
		for s in [[306, 134, 3.4], [330, 131, 2.4], [380, 109, 2.6], [258, 128, 2.0]]:
			wash(oval(Vector2(s[0], s[1]), s[2]), JAM, 0.0)
		ink(curve([Vector2(276, 109), Vector2(296, 104), Vector2(322, 103)]), 2.6, Color(1.0, 0.55, 0.55, 0.75))
		for s in [[286, 118], [300, 122], [316, 116], [334, 118], [309, 109]]:
			wash(oval(Vector2(s[0], s[1]), 1.1, 0.8, 0, TAU, 8), Color(1.0, 0.8, 0.45), 0.0)
		# six marks
		for i in 6:
			var x := 160.0 + i * 38.0
			ink(PackedVector2Array([Vector2(x, 184), Vector2(x + 2, 206), Vector2(x - 1, 228)]), 3.6, chalk)
			if i < 5:
				ink(PackedVector2Array([Vector2(x - 13, 214), Vector2(x + 2, 205), Vector2(x + 14, 197)]), 3.2, Color(0.98, 0.7, 0.4))
		# (and somebody drew this)
		for o in [[402, 240, 1.0]]:
			at(Vector2(o[0], o[1]), o[2])
			ink(oval(Vector2(0, -16), 7, 7), 1.7, chalk, true)
			ink(PackedVector2Array([Vector2(0, -9), Vector2(1, 10)]), 1.7, chalk)
			ink(PackedVector2Array([Vector2(1, 10), Vector2(-6, 22)]), 1.7, chalk)
			ink(PackedVector2Array([Vector2(1, 10), Vector2(8, 22)]), 1.7, chalk)
			for m in [-1.0, 1.0]:
				ink(curve([Vector2(0, -3), Vector2(m * 14, -15), Vector2(m * 23, -9), Vector2(m * 15, 1), Vector2(0, 3)]), 1.7, chalk)
			ink(oval(Vector2(0, -17), 2.6, 2.0, 0.3, PI - 0.3, 5), 1.2, chalk)
		home()

	# A round tower with its roof: foot middle, width, height.
	func tower(foot: Vector2, w: float, h: float, lit := 1, c := STONE) -> void:
		var r := w / 2.0
		var pts := PackedVector2Array([foot + Vector2(-r, 0), foot + Vector2(-r, -h), foot + Vector2(r, -h), foot + Vector2(r, 0)])
		shape(pts, c, 1.7, 0.2)
		hatch(PackedVector2Array([foot + Vector2(r * 0.3, 0), foot + Vector2(r * 0.3, -h), foot + Vector2(r, -h), foot + Vector2(r, 0)]), 3.4, 1.0, Color(INK, 0.35), 0.8)
		shape(box(foot.x - r - 3, foot.y - h - 6, w + 6, 8), c.lightened(0.12), 1.5)
		shape(PackedVector2Array([foot + Vector2(-r - 5, -h - 5), foot + Vector2(0, -h - 10 - w * 1.05), foot + Vector2(r + 5, -h - 5)]), Color(0.8, 0.17, 0.13), 1.7, 0.24)
		for i in lit:
			window(foot + Vector2(0, -h + 14 + i * 24), 4.0, 9.0)

	func window(mid: Vector2, r: float, h: float, open := 1.0) -> void:
		glow(mid, r * 4.5, Color(1.0, 0.8, 0.3, 0.55))
		var pts := oval(mid + Vector2(0, -h * 0.25), r, r * 1.1, PI, TAU, 8)
		pts.append(mid + Vector2(r, h * 0.7))
		pts.append(mid + Vector2(-r, h * 0.7))
		shape(pts, Color(1.0, 0.84, 0.4), 1.3, 0.1)
		if open < 1.0:
			var lid := oval(mid + Vector2(0, -h * 0.25), r, r * 1.1, PI, TAU, 8)
			var low := mid.y + h * (0.7 - open)
			lid.append(Vector2(mid.x + r, low))
			lid.append(Vector2(mid.x - r, low))
			shape(lid, STONE, 1.2)

	func _p_fortress() -> void:
		sheet_of(Color(0.3, 0.1, 0.16), Color(0.86, 0.33, 0.13))
		glow(Vector2(240, 170), 230.0, Color(1.0, 0.55, 0.18, 0.6))
		wash(curve([Vector2(-6, 176), Vector2(60, 140), Vector2(104, 166), Vector2(150, 150), Vector2(330, 160), Vector2(386, 132), Vector2(430, 160), Vector2(486, 142), Vector2(486, 240), Vector2(-6, 240)], false, 4), Color(0.26, 0.09, 0.12))
		# lava, and the plates that drift on it
		wash(box(-4, 214, 488, 100), Color(1.0, 0.55, 0.14))
		for i in 46:
			var p := Vector2(rng.randf_range(4, 478), rng.randf_range(220, 292))
			if absf(p.x - 240.0) < 168.0 and p.y < 262.0:
				continue
			var r := rng.randf_range(9, 19)
			var pts := PackedVector2Array()
			for j in 7:
				var q := p + Vector2(cos(TAU * j / 7.0) * r * rng.randf_range(0.8, 1.1), sin(TAU * j / 7.0) * r * 0.42)
				pts.append(Vector2(q.x, maxf(q.y, 215.0)))
			wash(pts, Color(0.25, 0.09, 0.1))
		shape(curve([Vector2(66, 246), Vector2(120, 226), Vector2(240, 220), Vector2(360, 226), Vector2(414, 246), Vector2(350, 268), Vector2(240, 274), Vector2(130, 268)], true, 6), Color(0.38, 0.3, 0.34), 1.9)
		# seven towers
		tower(Vector2(176, 218), 30, 110, 2)
		tower(Vector2(304, 218), 30, 110, 2)
		tower(Vector2(240, 214), 48, 138, 0, STONE.lightened(0.06))
		window(Vector2(229, 98), 5.2, 12.0)
		window(Vector2(251, 98), 5.2, 12.0, 0.36)      # (that one wants cleaning, probably)
		var wall := PackedVector2Array([Vector2(112, 242), Vector2(112, 176)])
		for i in 18:
			var x := 112.0 + i * 14.22
			var up := 168.0 if i % 2 == 0 else 176.0
			wall.append(Vector2(x, up))
			wall.append(Vector2(x + 14.22, up))
		wall.append(Vector2(368, 242))
		shape(wall, STONE.lightened(0.05), 1.8, 0.2)
		for i in 26:
			var p := Vector2(rng.randf_range(122, 356), rng.randf_range(184, 236))
			if absf(p.x - 240.0) > 38.0:
				ink(PackedVector2Array([p, p + Vector2(9, 0), p + Vector2(9, 5)]), 0.9, Color(INK, 0.4))
		for x in [148.0, 332.0]:
			window(Vector2(x, 204), 4.0, 9.0)
		tower(Vector2(108, 246), 36, 84, 1)
		tower(Vector2(372, 246), 36, 84, 1)
		tower(Vector2(196, 248), 26, 70, 1)
		tower(Vector2(284, 248), 26, 70, 1)
		# the gate: no hinges, no keyhole
		var gate := oval(Vector2(240, 214), 25, 25, PI, TAU, 14)
		gate.append(Vector2(265, 250))
		gate.append(Vector2(215, 250))
		shape(gate, Color(0.4, 0.23, 0.15), 2.6, 0.2)
		for x in [224.0, 232.0, 240.0, 248.0, 256.0]:
			ink(PackedVector2Array([Vector2(x, 214 - sqrt(maxf(0.0, 625.0 - (x - 240.0) * (x - 240.0))) + 2), Vector2(x, 249)]), 1.1, Color(INK, 0.7))
		# the guards
		for g in [-1.0, 1.0]:
			wash(oval(Vector2(240 + g * 62, 272), 13, 3), Color(0.08, 0.02, 0.05, 0.5), 0.0)
		at(Vector2(178, 271), 0.72)
		angel(Color(0.93, 0.93, 0.99), Color(0.86, 0.62, 0.28), false, Vector2(15, -26))
		ink(PackedVector2Array([Vector2(15, 0), Vector2(15, -56)]), 2.4, INK, false, false)
		shape(PackedVector2Array([Vector2(11, -55), Vector2(15, -68), Vector2(19, -55)]), Color(0.9, 0.9, 0.95), 1.2)
		at(Vector2(302, 271), 0.72)
		demon()
		home()

	func _map(mid: Vector2, turn: float, s: float, tint: Color, then: Callable) -> void:
		at(mid + Vector2(4, 5), s, turn)
		wash(box(-62, -46, 124, 92), Color(0.12, 0.05, 0.04, 0.4), 0.0)
		at(mid, s, turn)
		var edge := PackedVector2Array()
		for side in [[Vector2(-62, -46), Vector2(62, -46)], [Vector2(62, -46), Vector2(62, 46)], [Vector2(62, 46), Vector2(-62, 46)], [Vector2(-62, 46), Vector2(-62, -46)]]:
			for i in 9:
				edge.append((side[0] as Vector2).lerp(side[1], i / 9.0) + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6)))
		shape(edge, tint, 1.5, 0.1)
		# (the same shore on all of them, and the same spot)
		ink(curve([Vector2(-56, 18), Vector2(-38, 26), Vector2(-20, 22), Vector2(0, 32), Vector2(24, 24), Vector2(40, 33), Vector2(56, 24)]), 1.5, Color(RED, 0.85))
		for x in [-46, -34, 38, 48]:
			ink(PackedVector2Array([Vector2(x - 6, -12), Vector2(x, -24), Vector2(x + 6, -12)]), 1.3, Color(INK, 0.65))
		then.call()

	func _p_maps() -> void:
		sheet_of(Color(0.43, 0.27, 0.18), Color(0.28, 0.16, 0.12))
		for y in [58.0, 118.0, 178.0, 238.0]:
			ink(PackedVector2Array([Vector2(8, y), Vector2(240, y + 2), Vector2(472, y - 1)]), 1.6, Color(INK, 0.7))
		glow(Vector2(240, 150), 240.0, Color(1.0, 0.78, 0.4, 0.55))
		var paper := Color(0.93, 0.83, 0.62)
		_map(Vector2(88, 80), -0.12, 1.08, Color(0.97, 0.95, 0.88), func():
			# a teapot, in crayon
			var cr := Color(0.2, 0.42, 0.75)
			for i in 2:
				ink(curve([Vector2(-18, 10), Vector2(-22, -6), Vector2(-10, -17), Vector2(10, -17), Vector2(22, -6), Vector2(18, 10)], true, 6), 2.8, cr, true, false, 1.0)
			ink(curve([Vector2(19, 2), Vector2(31, -6), Vector2(35, -16)]), 3.2, cr, false, false, 0.9)
			ink(oval(Vector2(-24, -4), 9, 9, PI * 0.4, PI * 1.6, 8), 3.0, cr, false, false, 0.9)
			ink(oval(Vector2(0, -21), 4), 2.6, Color(0.86, 0.3, 0.2), true)
			for i in 5:
				ink(PackedVector2Array([Vector2(-13 + i * 6, -10), Vector2(-15 + i * 6, 6)]), 2.4, Color(0.95, 0.7, 0.2, 0.9)))
		_map(Vector2(238, 74), 0.05, 1.04, Color(0.88, 0.76, 0.54), func():
			shape(box(-17, -24, 34, 34), WOOD, 1.7)
			for i in 3:
				shape(box(-14, -21 + i * 10.5, 28, 8.5), WOOD.lightened(0.2), 1.2)
				wash(oval(Vector2(0, -16.5 + i * 10.5), 1.8), INK, 0.0))
		_map(Vector2(388, 82), -0.05, 1.06, Color(0.9, 0.79, 0.57), func():
			shape(curve([Vector2(-23, 10), Vector2(-19, -8), Vector2(-6, -24), Vector2(6, -24), Vector2(19, -8), Vector2(23, 10)], false, 6), Color(0.93, 0.73, 0.32), 1.8)
			for i in 14:
				var o := Vector2(rng.randf_range(-14, 14), rng.randf_range(-12, 7))
				ink(PackedVector2Array([o, o + Vector2(rng.randf_range(-3, 3), 6)]), 1.0, Color(INK, 0.6)))
		_map(Vector2(94, 212), 0.08, 1.08, paper, func():
			shape(box(-14, -6, 28, 16), Color(0.62, 0.6, 0.63), 1.7)
			ink(PackedVector2Array([Vector2(-14, 2), Vector2(14, 2)]), 1.0)
			for x in [-11.0, 11.0]:
				ink(PackedVector2Array([Vector2(x, -6), Vector2(x, -22)]), 2.6, INK, false, false)
			shape(PackedVector2Array([Vector2(-18, -20), Vector2(0, -32), Vector2(18, -20)]), Color(0.72, 0.31, 0.23), 1.6)
			ink(PackedVector2Array([Vector2(0, -20), Vector2(0, -9)]), 1.2))
		_map(Vector2(238, 222), -0.07, 1.04, Color(0.95, 0.86, 0.66), func():
			shape(PackedVector2Array([Vector2(-12, 10), Vector2(-8, -18), Vector2(8, -18), Vector2(12, 10)]), Color(0.92, 0.87, 0.78), 1.7)
			shape(PackedVector2Array([Vector2(-10, -17), Vector2(0, -28), Vector2(10, -17)]), Color(0.72, 0.31, 0.23), 1.5)
			for i in 4:
				var d := Vector2.from_angle(0.5 + i * PI / 2.0)
				var s := d.orthogonal() * 3.6
				shape(PackedVector2Array([Vector2(0, -17) + d * 4, Vector2(0, -17) + d * 23, Vector2(0, -17) + d * 23 + s, Vector2(0, -17) + d * 5 + s]), Color(0.98, 0.95, 0.86), 1.1))
		_map(Vector2(384, 214), 0.06, 1.16, Color(0.99, 0.94, 0.8), func():
			for t in [[-19, 9, 20], [19, 9, 20], [-9, 8, 26], [9, 8, 26], [0, 12, 34]]:
				shape(box(t[0] - t[1] / 2.0, 10 - t[2], t[1], t[2]), Color(0.66, 0.62, 0.67), 1.4)
				shape(PackedVector2Array([Vector2(t[0] - t[1] / 2.0 - 2, 10 - t[2]), Vector2(t[0], 10 - t[2] - t[1] * 1.1), Vector2(t[0] + t[1] / 2.0 + 2, 10 - t[2])]), Color(0.8, 0.17, 0.13), 1.3)
			shape(box(-4, 0, 8, 10), Color(0.4, 0.23, 0.15), 1.2)
			# (still wet)
			wash(oval(Vector2(47, 40), 4.4, 3.2), INK, 0.0)
			ink(curve([Vector2(47, 41), Vector2(49, 48), Vector2(48, 54)]), 2.6))
		home()

	func _p_again() -> void:
		sheet_of(Color(0.32, 0.3, 0.52), Color(0.98, 0.62, 0.4))
		glow(Vector2(240, 150), 210.0, Color(1.0, 0.8, 0.42, 0.55))
		wash(box(-4, 152, 488, 24), Color(0.28, 0.42, 0.58))
		ink(PackedVector2Array([Vector2(9, 152), Vector2(240, 151), Vector2(471, 153)]), 1.2, Color(INK, 0.6))
		wash(box(-4, 174, 488, 140), Color(0.93, 0.77, 0.52))
		# a palm, and lanterns along a string
		ink(curve([Vector2(30, 240), Vector2(34, 160), Vector2(52, 84)]), 11.0, INK, false, false)
		ink(curve([Vector2(30, 240), Vector2(34, 160), Vector2(52, 84)]), 7.6, Color(0.56, 0.38, 0.24), false, false)
		for a in [-2.9, -2.3, -1.5, -0.75, -0.2, 0.35, 2.75]:
			var tip := Vector2(52, 84) + Vector2.from_angle(a) * 46.0
			var up := Vector2(52, 84) + Vector2.from_angle(a) * 25.0 + Vector2(0, -11)
			shape(curve([Vector2(52, 84), up, tip + Vector2(0, 12), up + Vector2(0, 11)], true, 6), Color(0.27, 0.46, 0.28), 1.3)
		var line := curve([Vector2(52, 88), Vector2(150, 106), Vector2(250, 92), Vector2(350, 106), Vector2(471, 70)], false, 10)
		ink(line, 1.4)
		for i in [8, 15, 22, 29, 36]:
			var o: Vector2 = line[i] + Vector2(0, 10)
			glow(o, 32.0, Color(1.0, 0.82, 0.4, 0.75))
			shape(oval(o, 7, 8.4), [Color(1.0, 0.8, 0.36), Color(0.98, 0.5, 0.3)][i % 2], 1.3, 0.1)
		# who has come
		at(Vector2(110, 226), 1.42)
		angel(Color(0.93, 0.92, 0.99), Color(0.3, 0.18, 0.12))
		at(Vector2(178, 226), 1.42)
		demon()
		at(Vector2(316, 226), 1.42)
		angel(Color(0.98, 0.93, 0.86), Color(0.86, 0.62, 0.28))
		at(Vector2(386, 226), 1.42)
		demon("open", Color(0.55, 0.3, 0.5))
		home()
		# (and a chair, a small one)
		for x in [234.0, 262.0]:
			ink(PackedVector2Array([Vector2(x, 232), Vector2(x, 172)]), 6.0, INK, false, false)
			ink(PackedVector2Array([Vector2(x, 232), Vector2(x, 173)]), 3.4, WOOD, false, false)
			shape(oval(Vector2(x, 170), 3.6), WOOD.lightened(0.2), 1.2)
		for y in [180.0, 194.0]:
			shape(box(236, y, 24, 6), WOOD.lightened(0.15), 1.3)
		# the table
		var cloth := PackedVector2Array([Vector2(66, 214), Vector2(430, 214), Vector2(456, 240)])
		for i in 15:
			cloth.append(Vector2(456 - i * 29.6, 258 if i % 2 else 266))
		cloth.append(Vector2(40, 240))
		shape(cloth, Color(0.98, 0.96, 0.92), 1.9, 0.14)
		ink(PackedVector2Array([Vector2(40, 240), Vector2(248, 241), Vector2(456, 240)]), 1.4, Color(INK, 0.6))
		for x in [70.0, 426.0]:
			ink(PackedVector2Array([Vector2(x, 262), Vector2(x, 286)]), 5.0, INK, false, false)
		for i in 5:
			var x := [110, 178, 248, 316, 386][i] as float
			shape(oval(Vector2(x, 228), 21, 6.4), Color(0.86, 0.9, 0.95), 1.5, 0.05)
			ink(oval(Vector2(x, 228), 14, 4), 1.0, Color(INK, 0.4), true)
			if i == 2:
				shape(oval(Vector2(x, 224), 12, 6, PI, TAU, 10), Color(0.93, 0.7, 0.36), 1.4)
				wash(oval(Vector2(x, 221), 5, 2), JAM, 0.0)
				for s in 3:
					ink(curve([Vector2(x - 8 + s * 8, 213), Vector2(x - 11 + s * 8, 206), Vector2(x - 5 + s * 8, 199), Vector2(x - 8 + s * 8, 191)]), 1.9, Color(1, 1, 1, 0.8))

	# The last page: a thumb was here. (Drawn in the middle of an empty sheet.)
	func _p_thumb() -> void:
		at(Vector2(240, 150), 1.0, 0.32)
		wash(curve([Vector2(-19, 6), Vector2(-17, -18), Vector2(0, -30), Vector2(17, -18), Vector2(19, 6), Vector2(12, 26), Vector2(-11, 27)], true, 7), Color(JAM, 0.5), 0.05)
		for i in 5:
			var r := 3.0 + i * 3.7
			ink(curve([Vector2(-r, 16 + i * 1.6), Vector2(-r, -5), Vector2(0, -7 - r * 1.02), Vector2(r, -5), Vector2(r * 0.96, 17 + i * 1.2)], false, 7), 1.9, Color(JAM.darkened(0.12), 0.92), false, true, 0.6)
		for s in [[27, 12, 2.2], [-26, -20, 1.6], [24, 30, 1.3]]:
			wash(oval(Vector2(s[0], s[1]), s[2]), Color(JAM, 0.85), 0.0)
		home()
