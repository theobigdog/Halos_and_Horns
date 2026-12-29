# Stickers and price tags (Dec 27), a "building" kind, scenery nobody can be: flat on whatever they are stuck to, with words somebody
# typed, a small picture, or both. Its middle is where it sticks, +z out of the wall. Made again at its size: the words are as large as
# fits and are never stretched.
#   map keys (map_data.gd):  "look" its shape (SHAPES)     "color" absent: its shape's own (COLORS)
#                            "sign" absent: its shape's own words (WORDS), "": none. Through TownFronts.clean_sign, as shop windows' (18 letters, "|" starts a new line)
#                            "stamp" a small picture, by name (STAMPS)
# Never flickers: it lies 2 mm off, and its shader draws it a hair nearer to the eye than it is, the ink a hair nearer than the paper.
# Nothing bumps into it and it hides nothing; only Creative's mouse feels it.
extends RefCounted

const KINDS := {"sticker": "Sticker or price tag (type on it)"}
const SHAPES := ["Round dot", "Price tag with string", "Rectangle label", "Starburst"]
const SIZES := [Vector2(0.12, 0.12), Vector2(0.17, 0.09), Vector2(0.17, 0.11), Vector2(0.16, 0.16)]      # m, at size 1; first guesses, all of them
const COLORS := ["#ffd42e", "#ecd7aa", "#d93a35", "#ff6a1f"]
const WORDS := ["25¢", "$2", "50¢ each", "SALE"]
const LEAST := 0.02
const OFF := 0.002         # m from what it is stuck to
const INK := Color(0.07, 0.065, 0.10)
const PAPER := Color(0.965, 0.955, 0.925)
const COTTON := Color(0.90, 0.87, 0.78)
# (maps keep the first of each; new ones at the END)
const STAMPS := ["", "star", "heart", "smile", "flower", "halo", "horns", "arrow", "check", "bolt", "moon", "paw"]
const STAMP_NAMES := ["No picture", "Star", "Heart", "Smiley", "Flower", "Halo", "Horns", "Arrow", "Check mark", "Lightning", "Moon", "Paw print"]
const KEPT := 400

static var _mat: ShaderMaterial
static var _cache := {}
static var _order := []
static var _guard := Mutex.new()


class Sticker extends Node3D:
	@export var kind := ""
	@export var look := 0
	@export var words := ""
	@export var color := ""
	@export var stamp := ""
	@export var made_at := Vector3.ONE
	@export var picked := false

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/sticker_props.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(_kind: String) -> Array:
	return SHAPES


static func size(_kind: String) -> Vector3:
	return Vector3(SIZES[1].x, SIZES[3].y, 0.01)


static func cats(_kind: String) -> Array:
	return ["Signs", "Decorations"]


static func materials() -> Array:
	return [material()]


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(STUCK)
	return _mat


# ---------------------------------------------------------------- its map piece

static func clean(p: Dictionary, c: Dictionary) -> void:
	c["look"] = clampi(int(p["look"]) if typeof(p.get("look")) in [TYPE_INT, TYPE_FLOAT] else 0, 0, SHAPES.size() - 1)
	if typeof(p.get("color")) == TYPE_STRING and Color.html_is_valid(p["color"]):
		c["color"] = "#" + Color(p["color"]).to_html(false)
	if typeof(p.get("sign")) == TYPE_STRING:
		c["sign"] = _clean_words(p["sign"])
	if typeof(p.get("stamp")) == TYPE_STRING and p["stamp"] in STAMPS and p["stamp"] != "":
		c["stamp"] = p["stamp"]


# (without the small colored pictures of a phone's keyboard: the font has no outline of those to cut out)
static func _clean_words(t: String) -> String:
	var out := ""
	for ch: String in load("res://scripts/town_fronts.gd").clean_sign(t):
		if ch.unicode_at(0) < 0x1F000:
			out += ch
	return out.strip_edges()


static func words_of(p: Dictionary) -> String:
	return str(p.get("sign", WORDS[clampi(int(p.get("look", 0)), 0, WORDS.size() - 1)]))


static func color_of(p: Dictionary) -> String:
	return str(p.get("color", COLORS[clampi(int(p.get("look", 0)), 0, COLORS.size() - 1)]))


static func make(kind: String, look := 0) -> Node3D:
	var s := Sticker.new()
	s.name = "Sticker"
	s.kind = kind
	s.look = clampi(look, 0, SHAPES.size() - 1)
	s.words = WORDS[s.look]
	s.color = COLORS[s.look]
	fit(s)
	return s


static func set_up(root: Sticker, p: Dictionary) -> void:
	var now := [words_of(p), color_of(p), str(p.get("stamp", ""))]
	if now != [root.words, root.color, root.stamp]:
		root.words = now[0]
		root.color = now[1]
		root.stamp = now[2]
		fit(root)


static func fit(root: Sticker) -> void:
	root.made_at = root.scale
	var s := root.scale.abs()
	s = Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
	for c in root.get_children():
		if c is StaticBody3D and (c as StaticBody3D).collision_layer != 0:
			root.picked = true
		root.remove_child(c)
		if root.is_inside_tree():
			c.queue_free()
		else:
			c.free()
	var d := Vector2(maxf(SIZES[root.look].x * s.x, LEAST), maxf(SIZES[root.look].y * s.y, LEAST))
	var mi := MeshInstance3D.new()
	mi.name = "Paper"
	mi.mesh = _made(root.look, d, root.words, root.color, root.stamp)
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE / s
	mi.set_meta("no_grime", true)
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.scale = Vector3.ONE / s
	body.collision_layer = 1 if root.picked else 0
	body.collision_mask = 0
	body.set_meta("pick_only", true)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(d.x, d.y, 0.008)
	cs.shape = b
	cs.position = Vector3(0, 0, 0.002)
	body.add_child(cs)
	root.add_child(body)


static func _made(look: int, d: Vector2, words: String, color: String, stamp: String) -> ArrayMesh:
	var key := "%d|%.4f|%.4f|%s|%s|%s" % [look, d.x, d.y, color, stamp, words]
	_guard.lock()
	if not _cache.has(key):
		_cache[key] = _draw(look, d, words, Color(color) if Color.html_is_valid(color) else Color.WHITE, stamp)
		_order.append(key)
		if _order.size() > KEPT:
			_cache.erase(_order.pop_front())
	var m: ArrayMesh = _cache[key]
	_guard.unlock()
	return m


# ---------------------------------------------------------------- drawing it

# Flat shapes, one over the other: `layer` 0 the paper, higher is nearer.
class Sheet:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()

	func tris(t: PackedVector2Array, col: Color, layer: int) -> void:
		for i in range(0, t.size() - 2, 3):
			var a := t[i]
			var b := t[i + 1]
			var e := t[i + 2]
			if (b - a).cross(e - a) > 0.0:      # (Godot's fronts run clockwise)
				var x := b
				b = e
				e = x
			for q: Vector2 in [a, b, e]:
				p.append(Vector3(q.x, q.y, 0.002 + 0.00015 * layer))
				n.append(Vector3.BACK)
				c.append(col)
				u.append(Vector2(layer, 0.0))

	func area(outline: PackedVector2Array, col: Color, layer: int) -> void:
		var t := PackedVector2Array()
		for i in Geometry2D.triangulate_polygon(outline):
			t.append(outline[i])
		tris(t, col, layer)

	# a band along the inside of an outline: its other side is the same outline drawn in by `by`
	func band(outer: PackedVector2Array, inner: PackedVector2Array, col: Color, layer: int) -> void:
		var t := PackedVector2Array()
		for i in outer.size():
			var j := (i + 1) % outer.size()
			t.append_array([outer[i], outer[j], inner[j], outer[i], inner[j], inner[i]])
		tris(t, col, layer)

	func solid(q: PackedVector3Array, m: PackedVector3Array, col: Color) -> void:
		p.append_array(q)
		n.append_array(m)
		for i in q.size():
			c.append(col)
			u.append(Vector2(0.0, 1.0))


static func _round(at: Vector2, r: Vector2, n := 40) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		o.append(at + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r)
	return o


# A rectangle with round corners (x: half its width, y: half its height); `cut` instead of rounding, corners 0 1 2 3 from the upper right, counterclockwise.
static func _slab(h: Vector2, r: float, cut := []) -> PackedVector2Array:
	var o := PackedVector2Array()
	for k in 4:
		var s := Vector2(1 if k in [0, 3] else -1, 1 if k < 2 else -1)
		var big := minf(h.x, h.y) * 0.62
		if k in cut:
			var a := s * h - Vector2(s.x * big * 0.85, 0)
			var b := s * h - Vector2(0, s.y * big)
			o.append_array([b, a] if k in [0, 2] else [a, b])
			continue
		var c := s * (h - Vector2(r, r))
		for i in 6:
			var t := PI * 0.5 * (k + i / 5.0)
			o.append(c + Vector2(cos(t), sin(t)) * r)
	return o


static func _burst(r: Vector2, deep: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0 + PI / 2.0
		o.append(Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else deep))
	return o


static func _smaller(o: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in o.size():
		var a := (o[i] - o[(i + o.size() - 1) % o.size()]).normalized()
		var b := (o[(i + 1) % o.size()] - o[i]).normalized()
		var m := (a.orthogonal() + b.orthogonal())      # (outlines run counterclockwise: orthogonal() is then the outside)
		out.append(o[i] - m.normalized() * by / maxf(0.5, m.length() * 0.5))
	return out


static func _draw(look: int, d: Vector2, words: String, color: Color, stamp: String) -> ArrayMesh:
	var s := Sheet.new()
	var h := d * 0.5
	var least := minf(h.x, h.y)
	var room := Rect2()        # for the words and the picture
	var on := color            # what they are written on
	match look:
		0:
			var o := _round(Vector2.ZERO, h, 48)
			s.area(o, color, 0)
			s.band(_smaller(o, least * 0.07), _smaller(o, least * 0.12), color.darkened(0.28), 1)
			room = Rect2(-h * 0.70, h * 1.40)
			if words == "" or stamp == "":
				room = Rect2(-Vector2(h.x * 0.76, h.y * 0.58), Vector2(h.x * 1.52, h.y * 1.16))
		1:
			var o := _slab(h, least * 0.12, [1, 2])
			var hole := Vector2(-h.x + least * 0.40, 0)
			s.area(o, color, 0)
			s.band(_smaller(o, least * 0.09), _smaller(o, least * 0.13), color.darkened(0.42), 1)
			s.area(_round(hole, Vector2.ONE * least * 0.21, 24), color.darkened(0.30).lerp(Color(0.62, 0.22, 0.16), 0.55), 1)
			s.area(_round(hole, Vector2.ONE * least * 0.10, 16), Color(0.05, 0.045, 0.05), 2)
			_string(s, hole, least)
			room = Rect2(-h.x + least * 0.74, -h.y * 0.68, d.x - least * 0.74 - least * 0.26, h.y * 1.36)
		2:
			var o := _slab(h, least * 0.16)
			s.area(o, PAPER, 0)
			var frame := least * 0.13
			s.band(o, _smaller(o, frame), color, 1)
			var head := least * 0.36
			s.area(PackedVector2Array([Vector2(-h.x + frame * 0.6, h.y - head), Vector2(h.x - frame * 0.6, h.y - head), Vector2(h.x - frame * 0.6, h.y - frame * 0.7), Vector2(-h.x + frame * 0.6, h.y - frame * 0.7)]), color, 1)
			on = PAPER
			room = Rect2(-h.x + frame * 1.7, -h.y + frame * 1.5, d.x - frame * 3.4, d.y - head - frame * 2.1)
		3:
			var o := _burst(h, 0.84)
			s.area(o, color, 0)
			s.band(_burst(h * 0.90, 0.86), _burst(h * 0.86, 0.865), PAPER if color.get_luminance() < 0.75 else INK, 1)
			room = Rect2(-Vector2(h.x * 0.66, h.y * 0.42), Vector2(h.x * 1.32, h.y * 0.84))
			if words != "" and stamp != "":
				room = Rect2(-h * 0.60, h * 1.20)
	var ink := INK if on.get_luminance() > 0.34 else PAPER
	if stamp != "" and words != "":
		if look in [1, 2]:        # beside them
			var w := minf(room.size.y, room.size.x * 0.42)
			_stamp(s, stamp, Vector2(room.position.x + w * 0.5, room.get_center().y), w * 0.5, ink, on)
			room = Rect2(room.position + Vector2(w * 1.12, 0), room.size - Vector2(w * 1.12, 0))
		else:                     # over them
			var w := room.size.y * 0.50
			_stamp(s, stamp, Vector2(0, room.end.y - w * 0.46), minf(w * 0.5, room.size.x * 0.5), ink, on)
			room = Rect2(room.position, Vector2(room.size.x, room.size.y * 0.46))
	elif stamp != "":
		_stamp(s, stamp, room.get_center(), minf(room.size.x, room.size.y) * (0.5 if look != 0 else 0.62), ink, on)
	if words != "":
		_write(s, words, room, ink)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = s.p
	arr[Mesh.ARRAY_NORMAL] = s.n
	arr[Mesh.ARRAY_COLOR] = s.c
	arr[Mesh.ARRAY_TEX_UV] = s.u
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# The cotton through the hole: up the front, down the back, knotted at the top.
static func _string(s: Sheet, hole: Vector2, least: float) -> void:
	var CP = load("res://scripts/classic_props.gd")
	var FK = load("res://scripts/fine_kit.gd")
	var st: SurfaceTool = FK.begin()
	var o := Vector3(hole.x, hole.y, 0.003)
	var top := o + Vector3(-least * 0.62, least * 1.9, least * 0.03)
	var r := maxf(least * 0.022, 0.0006)
	FK.sweep(st, [o, o + Vector3(least * 0.10, least * 0.35, least * 0.06), o + Vector3(-least * 0.02, least * 1.05, least * 0.05), top], [r, r, r, r], Color.WHITE, 6, 1.0)
	FK.sweep(st, [o + Vector3(0, 0, -0.001), o + Vector3(-least * 0.26, least * 0.30, least * 0.015), o + Vector3(-least * 0.62, least * 0.95, least * 0.03), top], [r, r, r, r], Color.WHITE, 6, 1.0)
	for e: Vector3 in [Vector3(-0.10, 0.34, 0.03), Vector3(0.12, 0.30, 0.05)]:
		FK.sweep(st, [top, top + e * least * 0.6 + Vector3(0.0, least * 0.02, 0.0), top + e * least], [r * 1.7, r, r * 0.9], Color.WHITE, 6, 1.0)
	var m: ArrayMesh = CP._end(st, true)
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var q := PackedVector3Array()
	var k := PackedVector3Array()
	for i in (a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))):
		q.append(v[i])
		k.append(nn[i])
	s.solid(q, k, COTTON)


# The words, as large as they go in: on one line, or on two or three.
static func _write(s: Sheet, words: String, room: Rect2, ink: Color) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var best := []
	var big := 0.0
	for lines: Array in _ways(words):
		var wide := 0.0
		for l: String in lines:
			wide = maxf(wide, TF.glyph_runs(l)[1])
		if wide <= 0.0:
			continue
		var cap := minf(room.size.x / (wide + 0.1), room.size.y / (lines.size() * 1.42 - 0.12))
		if cap > big * 1.05:
			big = cap
			best = lines
	var y := room.get_center().y + (best.size() - 1) * big * 0.71 - big * 0.5
	for l: String in best:
		for g: Array in TF.glyph_runs(l)[0]:
			for heavy: float in [-0.024, 0.024]:      # (a felt pen, not a thin one)
				var t := PackedVector2Array()
				for q: Vector2 in g[0]:
					t.append(Vector2(room.get_center().x + (g[1] + q.x + heavy) * big, y + q.y * big))
				s.tris(t, ink, 3)
		y -= big * 1.42


static func _ways(words: String) -> Array:
	if "|" in words:
		return [Array(words.split("|", false)).slice(0, 4).map(func(l: String) -> String: return l.strip_edges())]
	var w := Array(words.split(" ", false))
	var out := [[" ".join(w)]]
	for a in range(1, w.size()):
		out.append([" ".join(w.slice(0, a)), " ".join(w.slice(a))])
		for b in range(a + 1, w.size()):
			out.append([" ".join(w.slice(0, a)), " ".join(w.slice(a, b)), " ".join(w.slice(b))])
	return out


# ---------------------------------------------------------------- the small pictures: our own, 1 from the middle to the edge

static func _stamp(s: Sheet, which: String, at: Vector2, r: float, ink: Color, on: Color) -> void:
	var put := func(o: PackedVector2Array, col: Color, layer: int) -> void:
		var t := PackedVector2Array()
		for q in o:
			t.append(at + q * r)
		s.area(t, col, layer)
	var line := func(o: PackedVector2Array, col: Color) -> void:      # (with a dark line round it)
		put.call(_smaller(o, -0.075), ink, 3)
		put.call(o, col, 4)
	match which:
		"star":
			var o := PackedVector2Array()
			for i in 10:
				var a := PI / 2.0 + TAU * i / 10.0
				o.append(Vector2(cos(a), sin(a)) * (0.92 if i % 2 == 0 else 0.42) - Vector2(0, 0.06))
			line.call(o, Color(1.0, 0.80, 0.16))
		"heart":
			var o := PackedVector2Array()
			for i in 36:
				var t := TAU * i / 36.0 + 0.0001
				o.append(Vector2(-16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t) + 2.0) / 18.5)
			line.call(o, Color(0.86, 0.13, 0.22))
		"smile":
			line.call(_round(Vector2.ZERO, Vector2.ONE * 0.88), Color(1.0, 0.84, 0.20))
			for x in [-0.30, 0.30]:
				put.call(_round(Vector2(x, 0.24), Vector2(0.095, 0.16), 16), INK, 5)
			var o := PackedVector2Array()
			for i in 13:
				var a := PI * (1.13 + 0.74 * i / 12.0)
				o.append(Vector2(cos(a), sin(a)) * 0.60 + Vector2(0, 0.06))
			for i in 13:
				var a := PI * (1.87 - 0.74 * i / 12.0)
				o.append(Vector2(cos(a), sin(a)) * 0.47 + Vector2(0, 0.06))
			put.call(o, INK, 5)
		"flower":
			for ring: Array in [[0.075, ink, 3], [0.0, Color(0.95, 0.38, 0.58), 4]]:
				for i in 6:
					var a := TAU * i / 6.0 + PI / 2.0
					put.call(_round(Vector2(cos(a), sin(a)) * 0.54, Vector2.ONE * (0.34 + ring[0]), 20), ring[1], ring[2])
			put.call(_round(Vector2.ZERO, Vector2.ONE * 0.31, 24), Color(1.0, 0.82, 0.22), 5)
		"halo":
			var gold := Color(1.0, 0.80, 0.22)
			for e: Array in [[0.075, ink, 3], [0.0, gold, 4]]:
				var a := _round(Vector2(0, -0.12), Vector2(0.86 + e[0], 0.36 + e[0]), 40)
				var b := _round(Vector2(0, -0.12), Vector2(0.60 - e[0], 0.17 - e[0] * 0.6), 40)
				for o: PackedVector2Array in [a, b]:
					for i in o.size():
						o[i] = at + o[i] * r
				s.band(a, b, e[1], e[2])
			for i in 5:
				var a := PI * (0.18 + 0.16 * i)
				var v := Vector2(cos(a) * 1.1, sin(a))
				var side := v.orthogonal().normalized() * 0.045
				put.call(PackedVector2Array([v * 0.52 - side, v * 0.80 - side, v * 0.80 + side, v * 0.52 + side]), ink if on.get_luminance() > 0.5 else gold, 4)
		"horns":
			for x: float in [-1.0, 1.0]:
				var o := PackedVector2Array()
				for i in 11:
					var t := i / 10.0
					o.append(Vector2(x * (0.16 + 0.62 * sin(t * 2.1)), -0.62 + 1.40 * t))
				for i in range(9, -1, -1):
					var t := i / 10.0
					o.append(Vector2(x * (0.16 + 0.62 * sin(t * 2.1) + 0.40 * pow(1.0 - t, 0.75)), -0.62 + 1.40 * t - 0.10 * (1.0 - t)))
				if x > 0.0:
					o.reverse()
				line.call(o, Color(0.80, 0.12, 0.13))
		"arrow":
			line.call(PackedVector2Array([Vector2(-0.85, -0.22), Vector2(0.12, -0.22), Vector2(0.12, -0.60), Vector2(0.90, 0.0), Vector2(0.12, 0.60), Vector2(0.12, 0.22), Vector2(-0.85, 0.22)]), Color(0.20, 0.56, 0.86))
		"check":
			line.call(PackedVector2Array([Vector2(-0.82, -0.02), Vector2(-0.30, -0.68), Vector2(0.88, 0.56), Vector2(0.62, 0.80), Vector2(-0.29, -0.19), Vector2(-0.58, 0.20)]), Color(0.20, 0.66, 0.30))
		"bolt":
			line.call(PackedVector2Array([Vector2(-0.18, -0.92), Vector2(0.52, 0.16), Vector2(0.10, 0.16), Vector2(0.40, 0.90), Vector2(-0.22, 0.90), Vector2(-0.50, -0.10), Vector2(-0.06, -0.10)]), Color(1.0, 0.80, 0.14))
		"moon":
			var o := PackedVector2Array()
			for i in 25:
				var a := PI * (0.36 + 1.28 * i / 24.0)
				o.append(Vector2(cos(a), sin(a)) * 0.86 + Vector2(0.12, 0))
			var off := o[0] - Vector2(0.55, 0)      # (its hollow: round another middle, through both tips)
			for i in range(1, 20):
				var a := lerpf(TAU - off.angle(), off.angle(), i / 20.0)
				o.append(Vector2(0.55, 0) + Vector2(cos(a), sin(a)) * off.length())
			line.call(o, Color(0.72, 0.78, 0.98))
		"paw":
			for e: Array in [[Vector2(0, -0.32), Vector2(0.46, 0.38)], [Vector2(-0.62, 0.10), Vector2(0.18, 0.25)], [Vector2(-0.24, 0.50), Vector2(0.19, 0.27)], [Vector2(0.24, 0.50), Vector2(0.19, 0.27)], [Vector2(0.62, 0.10), Vector2(0.18, 0.25)]]:
				put.call(_round(e[0], e[1], 24), ink, 4)


# UV.x: which layer (0 the paper). UV.y 1: the string, round and not flat. A layer is drawn a little nearer to the eye along the line it is
# seen by, so it stays where it is on the screen: 1.5 parts in a thousand for the paper, 6 cm at the most.
const STUCK := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 lp;
varying float layer;
void vertex() {
	lp = VERTEX;
	layer = UV.x;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float far = length(v.xyz);
	float nearer = min(far * (0.0015 + 0.00025 * UV.x), 0.06 + 0.002 * UV.x);
	v.xyz *= 1.0 - nearer / max(far, 0.001);
	POSITION = PROJECTION_MATRIX * v;
}
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float fine = 1.0 - smoothstep(0.0004, 0.0015, length(dFdx(lp)));
	float paper = 1.0 + (n2(lp.xy * 900.0) - 0.5) * 0.10 * fine + (n2(lp.xy * 60.0) - 0.5) * 0.06;
	if (UV.y > 0.5) {
		paper *= 0.80 + 0.35 * step(0.5, fract((lp.x + lp.y * 1.4) * 420.0)) * fine;      // (twisted cotton)
	} else if (!FRONT_FACING) {
		col = vec3(0.60, 0.57, 0.50);      // (its back is bare)
	}
	ALBEDO = col * paper;
	ROUGHNESS = layer > 0.5 && layer < 2.5 ? 0.55 : 0.68;
	SPECULAR = 0.25;
}
"""
