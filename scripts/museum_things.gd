# The display things of museum_pieces.gd (read its header): pedestals, glass cases, the queue rope, the ticket desk, labels, signs and
# the gift shop's shelf. Shapes and what is solid of them; surfaces: museum_things_shaders.gd ("mt_...") and the kits' ("x_...").
#
# Props stand on nearly all of it, so a top is a flat face at exactly the height the tables say and nothing stands up out of it, and what
# is solid is made of the same numbers as what is drawn. Square things are built by _square(), a lathe for things with four sides.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const S = preload("res://scripts/museum_things_shaders.gd")

const LOOKS := {
	"mu_pedestal": ["White block", "White block, low and wide", "Oak, paneled", "Marble column", "Round stage, low", "Long plinth", "Black block, tall", "Gilded stand"],
	"mu_case": ["Upright case", "Table case", "Wide wall case"],
	"queue_rope": ["Brass, crimson velvet", "Black iron, striped", "Steel, blue"],
	"mu_label": ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P"],
	"mu_sign": ["Do not touch", "Closing time", "Staff only", "Gift shop", "Arms & armor", "Paintings", "Modern art", "Lost worlds", "Everyday life", "Tickets", "Way out"],
	"mu_shelf": ["White and brass", "Oak"],
}
# width, height, depth of each look (a prop stands on the top: flat, level, clear to 5 cm from its edge)
const PEDESTALS := [Vector3(0.6, 1.0, 0.6), Vector3(1.3, 0.4, 1.3), Vector3(0.7, 0.9, 0.7), Vector3(0.6, 1.1, 0.6), Vector3(1.8, 0.3, 1.8), Vector3(2.4, 0.45, 0.8), Vector3(0.6, 1.3, 0.6), Vector3(0.7, 0.8, 0.7)]
const ROUND := [3, 4]                    # (these are round)
const CASES := [Vector3(1.2, 2.2, 1.2), Vector3(1.8, 1.45, 0.9), Vector3(3.0, 2.2, 1.0)]
const CASE_FLOOR := [0.5, 0.8, 0.45]     # how high a case's floor is
const GLASS := 0.03                      # a pane's thickness (what is solid of it)
const DESK := Vector3(4.2, 1.1, 1.5)
const DESK_BUTTON := Vector3(1.5, 1.1, 0.505)   # the middle of the bare place on the desk, 0.4 x 0.3 (an alarm button stands there)
const ROPE_BAY := 2.0                    # a post about every so far
const ROPE_AT := Vector2(0.62, 0.9)      # what is solid of a rope: from here to here (a demon goes under it)
# width, height and depth of each sign, its foot at y 0 and its back at z 0
const SIGNS := [Vector3(3.0, 1.0, 0.11), Vector3(2.2, 0.8, 0.06), Vector3(0.9, 0.3, 0.02), Vector3(2.4, 0.8, 0.08), Vector3(2.4, 0.5, 0.06),
	Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(1.6, 0.42, 0.05), Vector3(1.6, 0.42, 0.05)]
const WINGS := ["ARMS & ARMOR", "PAINTINGS", "MODERN ART", "LOST WORLDS", "EVERYDAY LIFE"]   # (signs 4 to 8)

# A label's title and its small print, line by line. None may say or hint what stands beside it, or that nothing does: a label hangs by
# a real thing and by a hidden player alike.
const LABELS := [
	[["Untitled", "(Tuesday)"], ["Wednesday's was no better."]],
	[["On loan"], ["Nobody knows from whom.", "Nobody has asked."]],
	[["Admire from", "a distance"], ["A little farther. Thank you."]],
	[["No further", "comment"], ["The artist declined to explain."]],
	[["Circa"], ["Very circa."]],
	[["Donated", "anonymously"], ["Twice."]],
	[["Do not read", "this label"], ["You were doing so well."]],
	[["Of great", "importance"], ["Reasons to follow."]],
	[["Attributed"], ["To whom is still being", "discussed, loudly."]],
	[["The curator's", "favorite"], ["Please don't tell the others."]],
	[["Priceless"], ["Please stop asking", "what we paid."]],
	[["Part of a set"], ["The rest are not speaking."]],
	[["Study in", "Patience"], ["Yours, mostly."]],
	[["Restored twice"], ["The second time was", "to undo the first."]],
	[["Third Prize"], ["There were three entries."]],
	[["Early Late", "Period"], ["Or late Early. Views differ."]],
]

const WHITE := Color(0.86, 0.845, 0.81, 1.0)
const CREAM := Color(0.92, 0.87, 0.75, 1.0)
const BLUE := Color(0.07, 0.135, 0.3, 0.6)
const CRIMSON := Color(0.5, 0.055, 0.075, 1.0)
const BLACK := Color(0.05, 0.05, 0.056, 0.25)
const INK := Color(0.07, 0.095, 0.19, 1.0)
const BRASS := Color(0.84, 0.62, 0.28, 0.6)
const SATIN := Color(0.93, 0.72, 0.36, 1.0)       # (flat brass, "mt_brass")
const BRONZE := Color(0.33, 0.245, 0.155, 0.25)
const GILT := Color(0.93, 0.7, 0.32, 0.15)
const STEEL := Color(0.74, 0.75, 0.77, 0.15)
const IRON := Color(0.115, 0.11, 0.112, 0.45)
const OAK := Color(0.54, 0.365, 0.21, 1.0)
const OAK_DARK := Color(0.42, 0.265, 0.145, 1.0)
const WALNUT := Color(0.3, 0.155, 0.095, 1.0)
const STONE := Color(0.88, 0.85, 0.79, 1.0)
const STONE_DARK := Color(0.115, 0.15, 0.14, 1.0)


static func owns(b: String) -> bool:
	return b.begins_with("mt_")


static func material(b: String) -> Material:
	return S.material(b)


static func materials() -> Array:
	return S.materials()


static func dress(mi: MeshInstance3D, b: String) -> void:
	if b == "mt_glass" or b == "mt_ink":   # (a card two centimeters thick, letters on a board)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func shelf_tops(h: float) -> Array:   # the heights of a shelf's boards, bottom first
	var n := maxi(roundi((h - 0.15) / 0.55), 1)
	var out := []
	for i in n:
		out.append(0.15 + (h - 0.3) * i / n)
	return out


static func build(k: Dictionary, kind: String, look: int, d: Vector3) -> void:
	match kind:
		"mu_pedestal": _pedestal(k, look)
		"mu_case": _case(k, look)
		"queue_rope": _queue(k, look, d.x)
		"mu_desk": _desk(k)
		"mu_label": _label(k, look, d)
		"mu_sign": _sign(k, look)
		"mu_shelf": _shelf(k, look, d)


static func solids(kind: String, look: int, d: Vector3) -> Array:
	var out := []
	match kind:
		"mu_pedestal":
			var p: Vector3 = PEDESTALS[look]
			match look:
				2:   # a foot, a body set in, a cap
					for e: Array in [[0.0, 0.13, 0.35], [0.125, 0.81, 0.302], [0.808, p.y, 0.35]]:
						out.append(_box(-e[2], e[2], e[0], e[1], -e[2], e[2]))
				3:
					for e: Array in [[0.0, 0.125, 0.285, 0.28], [0.12, 0.96, 0.21, 0.2], [0.955, 1.0, 0.228, 0.272], [0.995, p.y, p.x * 0.5, p.x * 0.5 - 0.006]]:
						out.append(_drum(e[0], e[1], e[2], e[3], COLUMN_N))
				4:
					out.append(_drum(0.0, p.y, p.x * 0.5, p.x * 0.5 - 0.004, STAGE_N))
				7:   # its waist is drawn in: a slab, a foot, and what is between
					out.append(_box(-0.35, 0.35, 0.735, p.y, -0.35, 0.35))
					out.append(_taper(0.0, 0.14, 0.322, 0.292))
					out.append(_taper(0.14, 0.27, 0.3, 0.225))
					out.append(_taper(0.27, 0.5, 0.225, 0.23))
					out.append(_taper(0.5, 0.56, 0.23, 0.275))
					out.append(_taper(0.56, 0.74, 0.275, 0.325))
				_:
					out.append(_box(-p.x * 0.5, p.x * 0.5, 0.0, p.y, -p.z * 0.5, p.z * 0.5))
		"mu_case":
			var c: Vector3 = CASES[look]
			var y: float = CASE_FLOOR[look]
			var hx := c.x * 0.5
			var hz := c.z * 0.5
			out.append(_box(-hx, hx, 0.0, y, -hz, hz))
			out.append(_box(-hx, hx, c.y - 0.06, c.y, -hz, hz))
			out.append(_box(-hx, hx, y, c.y - 0.06, hz - GLASS, hz, true))
			for sg: float in [-1.0, 1.0]:
				out.append(_box(minf(sg * hx, sg * (hx - GLASS)), maxf(sg * hx, sg * (hx - GLASS)), y, c.y - 0.06, -hz, hz - GLASS, true))
		"queue_rope":
			var posts := _posts(d.x)
			for i in posts.size():
				var x: float = posts[i]
				out.append(_box(x - 0.035, x + 0.035, 0.0, 1.0, -0.035, 0.035))
				if i < posts.size() - 1:
					out.append(_box(x + 0.035, float(posts[i + 1]) - 0.035, ROPE_AT.x, ROPE_AT.y, -0.025, 0.025))
		"mu_desk":
			out = _desk_solids()
		"mu_sign":
			var s: Vector3 = SIGNS[look]
			var hw := s.x * 0.5
			if s.z < 0.07:
				out.append(_box(-hw, hw, 0.0, s.y, 0.0, s.z))
			else:   # the two with a deep frame: the field lies well behind it
				var w: float = {0: 0.11, 3: 0.07}[look]
				var deep := minf(s.z, 0.088)
				out.append(_box(-hw + w, hw - w, w, s.y - w, 0.0, 0.045))
				for y0: float in [0.0, s.y - w]:
					out.append(_box(-hw, hw, y0, y0 + w, 0.0, deep))
				for x0: float in [-hw, hw - w]:
					out.append(_box(x0, x0 + w, w, s.y - w, 0.0, deep))
		"mu_shelf":
			for y: float in shelf_tops(d.y):
				out.append(_box(-d.x * 0.5, d.x * 0.5, 0.0 if y < 0.2 else y - 0.04, y, -d.z * 0.5, d.z * 0.5))   # (the lowest: closed under it)
			for sg: float in [-1.0, 1.0]:
				out.append(_box(sg * d.x * 0.5 - (0.04 if sg > 0.0 else 0.0), sg * d.x * 0.5 + (0.0 if sg > 0.0 else 0.04), 0.0, d.y, -d.z * 0.5, d.z * 0.5))
			out.append(_box(-d.x * 0.5, d.x * 0.5, 0.0, d.y, -d.z * 0.5, -d.z * 0.5 + 0.02))
	return out


static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, glass := false) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, glass]


static func _hull(pts: Array) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	return [c, Vector3.ZERO, false]


# A round one from y0 to y1, radius r0 at its foot, r1 at its top (its corners where the drawn one's are).
static func _drum(y0: float, y1: float, r0: float, r1: float, n: int) -> Array:
	var pts := []
	for j in n:
		var a := TAU * j / n
		pts.append(Vector3(cos(a) * r0, y0, sin(a) * r0))
		pts.append(Vector3(cos(a) * r1, y1, sin(a) * r1))
		if r1 < r0 and y1 - y0 < 0.4 and y1 - y0 > 0.02:   # (its side is upright, only its rim is eased)
			pts.append(Vector3(cos(a) * r0, y1 - 0.008, sin(a) * r0))
	return _hull(pts)


static func _taper(y0: float, y1: float, h0: float, h1: float) -> Array:
	var pts := []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * h0, y0, sz * h0))
			pts.append(Vector3(sx * h1, y1, sz * h1))
	return _hull(pts)


# ---------------------------------------------------------------- shapes

static func al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# A thing with four sides about the y axis, as FK.turn is one with many: prof [[out, y, alpha?, new group?, shade?], ...] traced up the
# outside and then in over the top; `out` is from the half sizes hx, hz. Its upright corners are cut off by ch. mask: which sides (1 +z,
# 2 +x, 4 -z, 8 -x). UV: meters along the side and up the profile; `up`: the other way about (wood that stands).
static func _square(st: SurfaceTool, hx: float, hz: float, prof: Array, col: Color, ch := 0.003, seed := 0.0, mask := 15, up := false) -> void:
	for s in 4:
		if mask & (1 << s) == 0:
			continue
		var b := Basis(Vector3.UP, PI * 0.5 * s)
		var half := hx if s % 2 == 0 else hz
		var dist := hz if s % 2 == 0 else hx
		for corner in (2 if ch > 0.0 else 1):
			FK.grp(st, seed)
			var along := 0.0
			for i in prof.size() - 1:
				var p: Array = prof[i]
				var q: Array = prof[i + 1]
				if i > 0 and p.size() > 3 and p[3]:
					FK.grp(st, seed)
				var d := Vector2(float(q[0]) - p[0], float(q[1]) - p[1])
				if d.length() < 0.00001:   # (only the color changes)
					FK.grp(st, seed)
					continue
				var c := []
				for e: Array in [[p, 0], [p, 1], [q, 1], [q, 0]]:
					var o: float = e[0][0]
					var a: float = e[0][2] if e[0].size() > 2 else col.a
					var sh: float = e[0][4] if e[0].size() > 4 else 1.0
					var v := along if e[0] == p else along + d.length()
					var at: Vector3
					if corner == 0:
						at = Vector3((half + o - ch) * (1.0 if e[1] == 1 else -1.0), e[0][1], dist + o)
					else:
						at = Vector3(half + o - ch, e[0][1], dist + o) if e[1] == 0 else Vector3(half + o, e[0][1], dist + o - ch)
					var uv := Vector2(at.x if corner == 0 else half + e[1] * ch, v)
					c.append([b * at, Color(col.r * sh, col.g * sh, col.b * sh, a), Vector2(uv.y, uv.x) if up else uv])
				FK.quad(st, c[0], c[1], c[2], c[3], b * (Vector3(0, -d.x, d.y) if corner == 0 else Vector3(d.y, -d.x * 2.0, d.y)))
				along += d.length()


# The flat top (or underside) of such a thing: y exactly.
static func _lid(st: SurfaceTool, hx: float, hz: float, y: float, col: Color, ch := 0.003, seed := 0.0, up := true) -> void:
	FK.grp(st, seed)
	var pts := []
	for e: Array in ([[1, 1, 0, 1], [1, 1, 1, 0], [1, -1, 1, 0], [1, -1, 0, 1], [-1, -1, 0, 1], [-1, -1, 1, 0], [-1, 1, 1, 0], [-1, 1, 0, 1]] if ch > 0.0 else [[1, 1, 0, 0], [1, -1, 0, 0], [-1, -1, 0, 0], [-1, 1, 0, 0]]):
		var p := Vector2(e[0] * (hx - ch * e[3]), e[1] * (hz - ch * e[2])) if ch > 0.0 else Vector2(e[0] * hx, e[1] * hz)
		pts.append([Vector3(p.x, y, p.y), col, p])
	for i in range(1, pts.size() - 1):
		FK.tri(st, pts[0], pts[i], pts[i + 1], Vector3.UP if up else Vector3.DOWN)


# A flat face looking along xf's +z.
static func _face(st: SurfaceTool, xf: Transform3D, r: Rect2, z: float, col: Color, seed := 0.0, up := false) -> void:
	FK.grp(st, seed)
	var q := []
	for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		q.append([xf * Vector3(p.x, p.y, z), col, Vector2(p.y, p.x) if up else p])
	FK.quad(st, q[0], q[1], q[2], q[3], xf.basis.z)


# Joinery: a face w x h about xf's origin, its stiles sw wide and its rails lo and hi, and let into it a panel with a molding round it,
# prof as F.mitred's from [0, 0]. sts: what the frame, the molding and the panel are made of; cols: their colors. Every corner meets one.
static func _framed(sts: Array, xf: Transform3D, w: float, h: float, sw: float, lo: float, hi: float, prof: Array, cols: Array, seed := 0.0) -> void:
	var hx := w * 0.5
	var hy := h * 0.5
	for sg: float in [-1.0, 1.0]:
		var x0 := minf(sg * hx, sg * (hx - sw))
		FK.grp(sts[0], seed + (0.0 if sg < 0.0 else 0.31))
		for y: Array in [[-hy, -hy + lo], [-hy + lo, hy - hi], [hy - hi, hy]]:
			var q := []
			for p: Vector2 in [Vector2(x0, y[0]), Vector2(x0 + sw, y[0]), Vector2(x0 + sw, y[1]), Vector2(x0, y[1])]:
				q.append([xf * Vector3(p.x, p.y, 0.0), cols[0], Vector2(p.y, p.x)])
			FK.quad(sts[0], q[0], q[1], q[2], q[3], xf.basis.z)
	_face(sts[0], xf, Rect2(-hx + sw, -hy, w - sw * 2.0, lo), 0.0, cols[0], seed + 0.47)
	_face(sts[0], xf, Rect2(-hx + sw, hy - hi, w - sw * 2.0, hi), 0.0, cols[0], seed + 0.63)
	var at := Transform3D(xf.basis, xf * Vector3(0, (lo - hi) * 0.5, 0))
	var left := F.mitred(sts[1], w - sw * 2.0, h - lo - hi, prof, cols[1], at, seed + 0.1)
	_face(sts[2], at, Rect2(-left * 0.5, left), prof[prof.size() - 1][1], cols[2], seed + 0.77, true)


# The way out of side s of something hx, hz about the y axis, at height y.
static func _side(s: int, hx: float, hz: float, y: float) -> Transform3D:
	var b := Basis(Vector3.UP, PI * 0.5 * s)
	return Transform3D(b, b.z * (hz if s % 2 == 0 else hx) + Vector3(0, y, 0))


# A small turned knob, on a face looking along `out`.
static func _knob(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color, n := 8) -> void:
	FK.into(st, Transform3D(F._aim(out), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 0.55, -0.001, col], [r * 0.45, r * 0.7], [r, r * 1.2], [r * 0.8, r * 1.8], [0.0, r * 2.0]], n))


# ---------------------------------------------------------------- letters

static var _texts := {}
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)

# A line of text as triangles, its left edge at x 0, its foot at y 0 and its capitals 1 high; and how long it is.
static func _glyphs(txt: String, font: String, step: float) -> Array:
	var key := "%s %s %s" % [font, step, txt]
	_guard.lock()
	if not _texts.has(key):
		var got := []
		for t: String in ["H", txt]:
			var tm := TextMesh.new()
			tm.text = t
			tm.depth = 0.0
			tm.font_size = 64
			tm.curve_step = step
			tm.font = load("res://assets/fonts/" + font)
			var arr := tm.get_mesh_arrays()
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var pts := PackedVector2Array()
			var box := Rect2(v[0].x, v[0].y, 0.0, 0.0)
			for i: int in arr[Mesh.ARRAY_INDEX]:
				pts.append(Vector2(v[i].x, v[i].y))
				box = box.expand(pts[pts.size() - 1])
			got.append([box, pts])
		var cap: Rect2 = got[0][0]
		var out := PackedVector2Array()
		for p: Vector2 in got[1][1]:
			out.append(Vector2(p.x - got[1][0].position.x, p.y - cap.position.y) / cap.size.y)
		_texts[key] = [out, got[1][0].size.x / cap.size.y]
	var had: Array = _texts[key]
	_guard.unlock()
	return had


# The same, placed: its capitals h high (or less, to fit `wide`), its foot at `at`; side -1: `at` is its left end, 0 its middle.
static func _line(txt: String, at: Vector2, h: float, side := 0, wide := 0.0, font := "Inter-SemiBold.otf", step := 6.0) -> PackedVector2Array:
	var t := _glyphs(txt, font, step)
	if wide > 0.0:
		h = minf(h, wide / float(t[1]))
	if side == 0:
		at.x -= float(t[1]) * h * 0.5
	var out := PackedVector2Array()
	for p: Vector2 in t[0]:
		out.append(at + p * h)
	return out


# Triangles of a plane (three points each) lying flat at z on xf.
static func _flat(st: SurfaceTool, tris: PackedVector2Array, xf: Transform3D, z: float, col: Color, seed := 0.0) -> void:
	FK.grp(st, seed)
	for i in range(0, tris.size(), 3):
		var q := []
		for j in 3:
			var p := tris[i + j]
			q.append([xf * Vector3(p.x, p.y, z), col, p])
		FK.tri(st, q[0], q[1], q[2], xf.basis.z)


# ...and with a body: cut out of a board, from z0 (left open: something is behind it) to z1.
static func _cut(st: SurfaceTool, tris: PackedVector2Array, xf: Transform3D, z0: float, z1: float, col: Color, seed := 0.0) -> void:
	_flat(st, tris, xf, z1, col, seed)
	var rim := {}   # (an edge that only one triangle has)
	for i in range(0, tris.size(), 3):
		for j in 3:
			var a := tris[i + j]
			var b := tris[i + (j + 1) % 3]
			var ka := Vector2i((a * 20000.0).round())
			var kb := Vector2i((b * 20000.0).round())
			var key := [ka, kb] if ka < kb else [kb, ka]
			if rim.has(key):
				rim[key] = []
			else:
				rim[key] = [a, b, tris[i + (j + 2) % 3]]
	for e: Array in rim.values():
		if e.is_empty():
			continue
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var out := (b - a).orthogonal()
		if out.dot((e[2] as Vector2) - a) > 0.0:
			out = -out
		FK.grp(st, seed)
		var l := a.distance_to(b)
		FK.quad(st, [xf * Vector3(a.x, a.y, z0), col, Vector2(0, z0)], [xf * Vector3(b.x, b.y, z0), col, Vector2(l, z0)], [xf * Vector3(b.x, b.y, z1), col, Vector2(l, z1)], [xf * Vector3(a.x, a.y, z1), col, Vector2(0, z1)], xf.basis * Vector3(out.x, out.y, 0.0))


# Polygons (each a PackedVector2Array) as triangles.
static func _tris(polys: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for poly: PackedVector2Array in polys:
		for i: int in Geometry2D.triangulate_polygon(poly):
			out.append(poly[i])
	return out


static func _moved(poly: PackedVector2Array, by: Vector2, k := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(p * k + by)
	return out


static func _star(points: int, r0: float, r1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		out.append(Vector2.from_angle(PI * 0.5 + PI * i / points) * (r0 if i % 2 == 0 else r1))
	return out


# ---------------------------------------------------------------- pedestals

const COLUMN_N := 26
const STAGE_N := 44

static func _pedestal(k: Dictionary, look: int) -> void:
	var p: Vector3 = PEDESTALS[look]
	var hx := p.x * 0.5
	var hz := p.z * 0.5
	match look:
		0, 1: _block(FK.s(k, "mt_paint"), Vector2(hx, hz), p.y, WHITE, 1.13 + 0.2 * look)
		2: _oak(k, hx, p.y)
		3: _column(k, p.y)
		4: _stage(k, p.y)
		5:   # two of them pushed together
			for sg: float in [-1.0, 1.0]:
				FK.into(FK.s(k, "mt_paint"), Transform3D(Basis(), Vector3(sg * hx * 0.5, 0, 0)), func(t: SurfaceTool) -> void: _block(t, Vector2(hx * 0.5, hz), p.y, WHITE, 1.5 + 0.21 * sg))
		6:
			_block(FK.s(k, "mt_paint"), Vector2(hx, hz), p.y, BLACK, 1.3)
			for y: float in [0.09, p.y - 0.05]:   # a line of brass let in at its foot and under its top
				_square(FK.s(k, "x_steel"), hx, hz, [[-0.002, y - 0.0065], [0.0024, y - 0.0035, 0.6], [0.0034, y, 0.9], [0.0024, y + 0.0035, 0.6], [-0.002, y + 0.0065]], BRASS)
		_: _gilded(k, hx, p.y)


# A gallery's block: painted board, a dark gap under it so that it seems to float.
static func _block(st: SurfaceTool, half: Vector2, h: float, col: Color, seed: float) -> void:
	_square(st, half.x, half.y, [[-0.03, 0.0, 1.0, false, 0.1], [-0.03, 0.06, 1.0, true, 0.1], [-0.003, 0.06, 1.0, true, 0.25], [-0.003, 0.06], [0.0, 0.063, col.a, true], [0.0, h - 0.003, col.a, true], [-0.003, h]], col, 0.003, seed)
	_lid(st, half.x - 0.003, half.y - 0.003, h, col, 0.003, seed)


# Oak: a molded foot and cap, a raised panel let into each side.
static func _oak(k: Dictionary, h: float, top: float) -> void:
	var st := FK.s(k, "x_stave")
	_square(st, h, h, [[0.0, 0.0, 1.0], [0.0, 0.1, 0.3], [-0.005, 0.106, 0.2, true], [-0.014, 0.112, 0.6], [-0.018, 0.124, 0.6], [-0.03, 0.135, 0.3], [-0.036, 0.142, 0.4, true], [-0.05, 0.148, 0.8]], OAK, 0.003, 0.12)
	_square(st, h, h, [[-0.05, top - 0.112, 0.8], [-0.042, top - 0.106, 0.3], [-0.036, top - 0.09, 0.6], [-0.022, top - 0.07, 0.5], [-0.01, top - 0.062, 0.3, true], [-0.01, top - 0.054, 0.5, true], [0.0, top - 0.05, 0.4, true], [0.0, top - 0.006, 0.4], [-0.004, top - 0.0015, 0.2], [-0.008, top, 0.5]], OAK, 0.003, 0.38)
	_lid(st, h - 0.008, h - 0.008, top, OAK, 0.003, 0.71)
	var tall := top - 0.112 - 0.148
	for s in 4:
		_framed([st, st, st], _side(s, h - 0.05, h - 0.05, 0.148 + tall * 0.5), (h - 0.05) * 2.0, tall, 0.085, 0.085, 0.085,
				[[0.0, 0.0, 0.3], [0.006, 0.007, 0.2], [0.014, 0.007, 0.5], [0.022, -0.008, 0.4], [0.03, -0.009, 0.6, true], [0.075, -0.002, 0.5], [0.078, 0.001, 0.2, true]], [OAK, OAK, OAK.lightened(0.05)], 0.05 + 0.21 * s)


# A short marble column: a turned foot, a shaft that swells a little, a round table on it, a ring of gilt round its neck.
static func _column(k: Dictionary, top: float) -> void:
	var st := FK.s(k, "mt_marble")
	var c := STONE
	var e := al(STONE, 0.0)
	var r: float = PEDESTALS[3].x * 0.5
	FK.turn(st, [[0.285, 0.0, c], [0.285, 0.055, e], [0.28, 0.06, e, true], [0.262, 0.063, c, true], [0.275, 0.08, c], [0.275, 0.1, c], [0.258, 0.118, c], [0.24, 0.122, e, true], [0.236, 0.132, c, true],
			[0.218, 0.155, c], [0.21, 0.2, c], [0.207, 0.5, c], [0.198, 0.88, c]], COLUMN_N, 0.2)
	FK.turn(st, [[0.198, 0.915, c], [0.206, 0.945, c], [0.23, 0.975, c], [0.262, 0.99, e], [0.262, 1.0, c, true], [r - 0.004, 1.002, e, true], [r, 1.008, c], [r, top - 0.008, e], [r - 0.006, top, e]], COLUMN_N, 0.2)
	FK.disc(st, r - 0.006, top, c, COLUMN_N, true, 0.2)
	FK.turn(FK.s(k, "x_gilt"), [[0.196, 0.876, al(GILT, 0.3)], [0.214, 0.884, al(GILT, 0.0)], [0.219, 0.898], [0.214, 0.912], [0.196, 0.92, al(GILT, 0.3)]], COLUMN_N, 0.3)


# A round stage under a dark cloth, held down by a brass rim. The brass lies level with the cloth.
static func _stage(k: Dictionary, top: float) -> void:
	var r: float = PEDESTALS[4].x * 0.5
	var cl := FK.s(k, "mt_felt")
	var c := Color(0.05, 0.07, 0.15)
	FK.turn(cl, [[r - 0.06, 0.0, c.darkened(0.7)], [r - 0.06, 0.045, c.darkened(0.7)], [r - 0.012, 0.045, c.darkened(0.4), true], [r - 0.008, 0.05, c], [r - 0.006, top - 0.034, c]], STAGE_N, 0.4, Callable(), Callable(), 0.0, 0.36)
	FK.turn(FK.s(k, "x_steel"), [[r - 0.007, top - 0.036, al(BRASS, 0.3)], [r, top - 0.034, al(BRASS, 0.7), true], [r, top - 0.004, al(BRASS, 0.7), true], [r - 0.004, top, al(BRASS, 0.9), true], [r - 0.03, top, al(BRASS, 0.6)]], STAGE_N)
	FK.grp(cl, 0.4)
	for j in STAGE_N:
		var q := [[Vector3(0, top, 0), c, Vector2.ZERO]]
		for jj: int in [j, (j + 1) % STAGE_N]:
			var p := Vector2.from_angle(TAU * jj / STAGE_N) * (r - 0.03)
			q.append([Vector3(p.x, top, p.y), c, p])
		FK.tri(cl, q[0], q[1], q[2], Vector3.UP)


# Carved wood under gold leaf: four round feet, a waist drawn in between two moldings, a vine cut in the frieze, a scroll down each
# corner, a shell on each side, and a slab of dark marble on it.
static func _gilded(k: Dictionary, h: float, top: float) -> void:
	var g := FK.s(k, "x_gilt")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			FK.into(g, Transform3D(Basis(), Vector3(sx * 0.262, 0.0, sz * 0.262)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.038, 0.0, al(GILT, 0.6)], [0.056, 0.014, al(GILT, 0.2)], [0.057, 0.032, al(GILT, 0.0)], [0.036, 0.054, al(GILT, 0.5)]], 10))
	_lid(g, 0.3, 0.3, 0.05, al(GILT.darkened(0.4), 1.0), 0.0, 0.0, false)
	var ring := func(z: float, y: float, a := 0.4, new := false) -> Array: return [z - h, y, a, new]
	_square(g, h, h, [ring.call(0.3, 0.05, 1.0), ring.call(0.318, 0.052, 0.1), ring.call(0.322, 0.058, 0.0), ring.call(0.322, 0.088, 0.1), ring.call(0.314, 0.094, 0.5, true), ring.call(0.304, 0.098, 0.8), ring.call(0.306, 0.116, 0.0),
			ring.call(0.296, 0.132, 0.2), ring.call(0.284, 0.136, 0.8, true), ring.call(0.262, 0.16, 0.7), ring.call(0.23, 0.205, 0.8), ring.call(0.21, 0.27, 0.9), ring.call(0.202, 0.36, 0.9), ring.call(0.208, 0.45, 0.8), ring.call(0.232, 0.53, 0.7), ring.call(0.272, 0.588, 0.5), ring.call(0.3, 0.602, 0.1)], GILT, 0.0, 0.1)
	_square(g, h, h, [ring.call(0.3, 0.602, 0.1), ring.call(0.304, 0.61, 0.0), ring.call(0.302, 0.618, 0.5)], GILT, 0.0, 0.1)
	for s in 4:   # the frieze: a vine (the kit's own: v from -1 to 1 across it, its seed over 1)
		var xf := _side(s, 0.302, 0.302, 0.0)
		FK.grp(g, 1.2 + 0.1 * s)
		var q := []
		for e: Array in [[-0.302, 0.618, -1.0], [0.302, 0.618, -1.0], [0.302, 0.69, 1.0], [-0.302, 0.69, 1.0]]:
			q.append([xf * Vector3(e[0], e[1], 0.0), al(GILT, 0.6), Vector2(e[0], e[2])])
		FK.quad(g, q[0], q[1], q[2], q[3], xf.basis.z)
	_square(g, h, h, [ring.call(0.302, 0.69, 0.5), ring.call(0.31, 0.695, 0.0), ring.call(0.312, 0.703, 0.1), ring.call(0.32, 0.71, 0.6, true), ring.call(0.334, 0.725, 0.2), ring.call(0.339, 0.736, 0.0), ring.call(0.33, 0.742, 0.4)], GILT, 0.0, 0.1)
	var m := FK.s(k, "mt_marble")
	_square(m, h, h, [[-0.02, top - 0.06, 1.0], [-0.004, top - 0.06, 1.0, true], [0.0, top - 0.055, 0.0, true], [0.0, top - 0.01, 0.0], [-0.003, top - 0.003, 0.0], [-0.01, top, 0.0]], STONE_DARK, 0.004, 0.6)
	_lid(m, h - 0.01, h - 0.01, top, STONE_DARK, 0.004, 0.6)
	for s in 4:
		var turned := Basis(Vector3.UP, PI * 0.5 * s + PI * 0.25)
		var pts := []
		for e: Array in [[0.3, 0.594], [0.281, 0.562], [0.246, 0.508], [0.222, 0.44], [0.215, 0.35], [0.224, 0.265], [0.246, 0.206], [0.274, 0.172], [0.29, 0.148]]:   # (a corner is the root of 2 further out than a side)
			pts.append(turned * Vector3(0.0, e[1], e[0] * 1.39))
		FK.sweep(g, pts, [Vector2(0.034, 0.018), Vector2(0.046, 0.026), Vector2(0.036, 0.024), Vector2(0.028, 0.021), Vector2(0.026, 0.02), Vector2(0.029, 0.021), Vector2(0.037, 0.024), Vector2(0.048, 0.027), Vector2(0.036, 0.018)], al(GILT, 0.05), 6, 0.2, turned.x)
		# a shell: seven ribs out of one point
		var at := _side(s, 0.206, 0.206, 0.33)
		for i in 5:
			var a := deg_to_rad(90.0 + (i - 2) * 33.0)
			var out := Vector3(cos(a), sin(a), 0.0)
			var l := 0.15 - 0.012 * absf(i - 2.0)
			FK.sweep(g, [at * Vector3(0, 0, 0.004), at * (out * l * 0.55 + Vector3(0, 0, 0.016)), at * (out * l + Vector3(0, 0, 0.018))], [Vector2(0.009, 0.008), Vector2(0.025, 0.016), Vector2(0.031, 0.009)], al(GILT, 0.05), 4, 0.1 * i, at.basis * Vector3(-out.y, out.x, 0.0))


# ---------------------------------------------------------------- glass cases

const SILL := 0.03   # the bronze bars, as thick as what is solid of a pane

static func _case(k: Dictionary, look: int) -> void:
	var c: Vector3 = CASES[look]
	var y: float = CASE_FLOOR[look]
	var hx := c.x * 0.5
	var hz := c.z * 0.5
	var top := c.y - 0.06
	var br := FK.s(k, "x_steel")
	if look == 2:   # a white base
		_square(FK.s(k, "mt_paint"), hx, hz, [[-0.045, 0.0, 1.0, false, 0.1], [-0.045, 0.07, 1.0, true, 0.1], [-0.007, 0.07, 1.0, true, 0.25], [-0.007, 0.07], [-0.006, 0.071, 1.0, true], [-0.006, y - 0.036, 1.0, true], [-0.012, y - 0.032, 1.0]], WHITE, 0.003, 1.4)
	else:           # joinery
		var wd := FK.s(k, "x_stave")
		var f1 := y - 0.056
		_square(wd, hx, hz, [[-0.04, 0.0, 1.0, false, 0.3], [-0.04, 0.03, 1.0, true, 0.3], [-0.002, 0.03, 1.0, true, 0.5], [-0.002, 0.03], [0.0, 0.033, 0.3], [0.0, 0.082, 0.3], [-0.006, 0.09, 0.2, true], [-0.014, 0.096, 0.6], [-0.02, 0.1, 0.5]], WALNUT, 0.003, 0.15)
		_square(wd, hx, hz, [[-0.02, f1, 0.6], [-0.014, f1 + 0.003, 0.2], [-0.008, f1 + 0.013, 0.4], [-0.006, f1 + 0.017, 0.2], [-0.006, y - 0.036, 0.5, true], [-0.012, y - 0.032, 0.7]], WALNUT, 0.003, 0.52)
		for s in 4:
			var long := (hx if s % 2 == 0 else hz) * 2.0 - 0.04
			var n: int = [[2, 2], [3, 1]][look][s % 2]
			var xf := _side(s, hx - 0.02, hz - 0.02, (0.1 + f1) * 0.5)
			for i in n:
				var one := Transform3D(xf.basis, xf * Vector3(long * ((i + 0.5) / n - 0.5), 0, 0))
				_framed([wd, wd, wd], one, long / n, f1 - 0.1, 0.06, 0.055, 0.055, [[0.0, 0.0, 0.3], [0.006, 0.006, 0.2], [0.013, 0.005, 0.5], [0.02, -0.009, 0.5], [0.05, -0.003, 0.4, true]], [WALNUT, WALNUT.lightened(0.04), WALNUT.lightened(0.06)], 0.03 + 0.17 * i + 0.09 * s)
	# the floor: felt to the bars, and at the open back a strip of bronze let in level with it
	_face(FK.s(k, "mt_felt"), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, y, 0)), Rect2(-hx + 0.02, -hz + 0.02, hx * 2.0 - 0.04, hz * 2.0 - 0.042), 0.0, [Color(0.25, 0.035, 0.055), Color(0.055, 0.095, 0.21), Color(0.43, 0.4, 0.355)][look], 0.3)
	F.board(br, Vector3(0, y - 0.017, -hz + 0.011), Vector3(hx * 2.0 - 0.05, 0.034, 0.022), BRONZE, 0, 0.0015, 0.0)
	# the bars at the glass's foot and head, front and sides, and a post at each corner
	_square(br, hx, hz, [[-0.009, y - 0.034], [-0.0035, y - 0.031, 0.25, true], [-0.0035, y + 0.02, 0.25, true], [-0.0065, y + 0.023, 0.5, true], [-SILL + 0.0065, y + 0.023, 0.5, true], [-SILL + 0.0035, y + 0.02, 0.25, true], [-SILL + 0.0035, y - 0.002]], BRONZE, 0.0, 0.1, 11)
	_square(br, hx, hz, [[-SILL + 0.0035, top + 0.002], [-SILL + 0.0035, top - 0.018, 0.25, true], [-0.0035, top - 0.018, 0.25, true], [-0.0035, top + 0.002]], BRONZE, 0.0, 0.1, 11)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			F.board(br, Vector3(sx * (hx - SILL * 0.5), (y + top) * 0.5 - 0.015, sz * (hz - SILL * 0.5)), Vector3(SILL, top - y + 0.036, SILL), BRONZE, 1, 0.003, 0.0)
	# its top: a molded bronze edge round a board
	_square(br, hx, hz, [[-0.002, top, 0.2], [0.0, top + 0.002, 0.5, true], [0.0, c.y - 0.016, 0.25, true], [-0.004, c.y - 0.012, 0.6], [-0.012, c.y - 0.009, 0.3], [-0.018, c.y - 0.002, 0.6], [-0.022, c.y, 0.5, true], [-0.05, c.y, 0.3]], BRONZE, 0.003, 0.2)
	var lid := FK.s(k, "mt_paint" if look == 2 else "x_stave")
	_lid(lid, hx - 0.05, hz - 0.05, c.y, WHITE if look == 2 else WALNUT, 0.003, 0.33)
	_lid(FK.s(k, "mt_paint"), hx - 0.002, hz - 0.002, top, CREAM, 0.003, 0.4, false)
	# a lock on the front bar
	FK.into(br, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(hx - 0.12, y - 0.006, hz - 0.004)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0115, 0.0, BRASS], [0.0115, 0.004], [0.009, 0.006], [0.0, 0.0065]], 12))
	F.board(br, Vector3(hx - 0.12, y - 0.006, hz + 0.0026), Vector3(0.002, 0.01, 0.0012), al(BRONZE.darkened(0.7), 0.0), 1, 0.0002, 0.0)
	# the panes (a long front is three, edge to edge)
	var gl := FK.s(k, "mt_glass")
	var y0 := y + 0.023
	var y1 := top - 0.018
	var n := 3 if c.x > 2.0 else 1
	var w := (hx - SILL) * 2.0 / n
	for i in n:
		_pane(gl, Transform3D(Basis(), Vector3((i - (n - 1) * 0.5) * w, (y0 + y1) * 0.5, hz - SILL * 0.5)), Vector2(w - (0.002 if n > 1 else 0.0), y1 - y0), 0.2 + 0.27 * i)
	for sg: float in [-1.0, 1.0]:
		_pane(gl, Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3(sg * (hx - SILL * 0.5), (y0 + y1) * 0.5, 0)), Vector2((hz - SILL) * 2.0, y1 - y0), 0.5 + 0.3 * sg)


static func _pane(st: SurfaceTool, xf: Transform3D, s: Vector2, phase: float) -> void:
	FK.grp(st)
	st.set_uv2(s * 0.5)   # (its shader finds the edges with it)
	var q := []
	for p: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		q.append([xf * Vector3(p.x * s.x, p.y * s.y, 0), Color(0.62, 0.8, 0.76, phase), p * s])
	FK.quad(st, q[0], q[1], q[2], q[3], xf.basis.z)


# ---------------------------------------------------------------- the queue rope

static func _posts(w: float) -> Array:
	var n := maxi(roundi((w - 0.36) / ROPE_BAY), 1)
	var out := []
	for i in n + 1:
		out.append(lerpf(-w * 0.5 + 0.18, w * 0.5 - 0.18, float(i) / n))
	return out


static func _queue(k: Dictionary, look: int, w: float) -> void:
	var posts := _posts(w)
	var st := FK.s(k, "x_iron" if look == 1 else "x_steel")
	var col: Color = [BRASS, IRON, STEEL][look]
	var hook := 0.868
	for i in posts.size():
		var x: float = posts[i]
		FK.into(st, Transform3D(Basis(), Vector3(x, 0, 0)), func(t: SurfaceTool) -> void:
			if look == 2:   # a flat foot, a plain tube, the drum its belts wind into
				FK.turn(t, [[0.16, 0.0, al(col, 0.1)], [0.16, 0.012, al(col, 0.3)], [0.153, 0.018, al(col, 0.3), true], [0.022, 0.026, al(col, 0.0)]], 18, 0.1)
				FK.turn(t, [[0.022, 0.02, al(col, 0.0)], [0.022, 0.6, al(col, 0.0)]], 8, 0.3)
				FK.turn(t, [[0.022, 0.6, Color(0.1, 0.1, 0.11, 0.2)], [0.034, 0.603, Color(0.1, 0.1, 0.11, 0.2), true], [0.034, 0.925, Color(0.1, 0.1, 0.11, 0.2), true], [0.0385, 0.9255, al(col, 0.4), true], [0.0385, 0.994, al(col, 0.2), true], [0.033, 1.0, al(col, 0.6), true], [0.0, 1.0, al(col, 0.2)]], 9, 0.5)
				return
			var worn := al(col, 0.35) if look == 1 else al(col, 0.85)
			FK.turn(t, [[0.16, 0.0, col], [0.16, 0.016, worn], [0.148, 0.026, col], [0.06, 0.036, col], [0.021, 0.049, worn]], 18, 0.1)
			FK.turn(t, [[0.021, 0.045, col], [0.019, 0.84, col]], 8, 0.3)
			FK.turn(t, [[0.019, 0.838, col], [0.031, 0.848, worn, true], [0.031, 0.888, worn, true], [0.017, 0.903, col], [0.02, 0.922, worn]] if look == 0 else [[0.019, 0.838, col], [0.03, 0.85, worn, true], [0.03, 0.886, worn, true], [0.016, 0.9, col], [0.016, 0.918, worn]], 8, 0.4)
			if look == 0:   # a ball
				FK.turn(t, [[0.02, 0.92, worn], [0.037, 0.944, worn], [0.039, 0.966, worn], [0.026, 0.991, worn], [0.0, 1.0, worn]], 10, 0.5)
			else:           # a spike, blunted
				FK.turn(t, [[0.016, 0.916, col], [0.034, 0.934, worn, true], [0.026, 0.948, col, true], [0.012, 0.985, worn], [0.0, 1.0, worn]], 8, 0.5))
		if i == posts.size() - 1 or float(posts[i + 1]) - x < 0.2:
			continue
		var x1: float = posts[i + 1]
		if look == 2:
			var belt := FK.s(k, "x_strap")
			for y: float in [0.845, 0.665]:
				FK.grp(belt, 0.3)
				var rows := []
				for j in 5:
					var t := j / 4.0
					rows.append([lerpf(x + 0.033, x1 - 0.033, t), y - 0.012 * (1.0 - pow(2.0 * t - 1.0, 2.0))])
				for j in 4:
					var q := []
					for e: Array in [[j, -1.0], [j + 1, -1.0], [j + 1, 1.0], [j, 1.0]]:
						q.append([Vector3(rows[e[0]][0], float(rows[e[0]][1]) + e[1] * 0.036, 0.0), Color(0.06, 0.17, 0.5, 1.0), Vector2(rows[e[0]][0], e[1])])
					FK.quad(belt, q[0], q[1], q[2], q[3], Vector3.BACK)
				F.board(st, Vector3(x1 - 0.041, y, 0.0), Vector3(0.016, 0.082, 0.012), al(col, 0.2), 1, 0.003, 0.0)   # the clip it ends in
			continue
		# a hook in the collar at each end, a brass sleeve on the rope, and the rope: it hangs as its own weight pulls it
		var a := x + 0.082
		var b := x1 - 0.082
		var sag := minf((b - a) * 0.15, 0.225)
		var at := func(t: float) -> Vector3: return Vector3(lerpf(a, b, t), hook - 0.012 - sag * (1.0 - pow(2.0 * t - 1.0, 2.0)), 0.0)
		var pts := []
		for j in 11:
			pts.append(at.call(j / 10.0))
		var along := 0.0
		var rope := FK.s(k, "mt_rope")
		var tmp := {}
		FK.sweep(FK.s(tmp, "r"), pts, pts.map(func(_p: Vector3) -> float: return 0.0185), Color(0.43, 0.025, 0.05, 1.0) if look == 0 else Color(0.88, 0.36, 0.05, 0.0), 7, 0.2, Vector3.UP, false)
		along = (b - a) + 8.0 * sag * sag / (3.0 * (b - a))
		_stretched(rope, tmp["r"], along)
		for sg: float in [-1.0, 1.0]:
			var e: Vector3 = at.call(0.0 if sg < 0.0 else 1.0)
			var way: Vector3 = (e - (at.call(0.06 if sg < 0.0 else 0.94) as Vector3)).normalized()
			FK.sweep(st, [e - way * 0.034, e + way * 0.006, e + way * 0.018], [0.0225, 0.0225, 0.009], al(BRASS if look == 0 else col, 0.6), 6, 0.1, Vector3.BACK)
			var post := x if sg < 0.0 else x1
			FK.sweep(st, [e + way * 0.012, Vector3(post - sg * 0.046, hook + 0.006, 0.0), Vector3(post - sg * 0.026, hook, 0.0)], [0.006, 0.007, 0.006], al(BRASS if look == 0 else col, 0.6), 4, 0.1, Vector3.BACK, false)


# A sweep's UVs run 0 to 1 along it: here in meters, for a rope `long` meters long.
static func _stretched(dst: SurfaceTool, src: SurfaceTool, long: float) -> void:
	var arr := src.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in v.size():
		dst.set_smooth_group(int(g[i].x))
		dst.set_uv2(g[i])
		dst.set_uv(Vector2(u[i].x, u[i].y * long))
		dst.set_color(c[i])
		dst.add_vertex(v[i])


# ---------------------------------------------------------------- the ticket desk

const DESK_BOW := 0.1       # its front swells so far toward the visitors
const DESK_BAYS := 8
const DESK_END := 2.07      # its body; the tops go 3 cm further
const DESK_BACK := 0.33     # the counter's back: behind it the lower worktop, to DESK_STAFF
const DESK_STAFF := -0.06
const WORKTOP := 0.75
const TILL_X := -1.05
const ROLL_X := -0.4

# How far forward the counter's edge is at x.
static func desk_front(x: float) -> float:
	return DESK.z * 0.5 - DESK_BOW * pow(x / (DESK.x * 0.5), 2.0)


# make(kk) builds along a straight front whose edge is z = 0; it lands bent to the desk's.
static func _bowed(k: Dictionary, make: Callable) -> void:
	var kk := {}
	make.call(kk)
	for b: String in kk:
		var arr: Array = kk[b].commit_to_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		var dst := FK.s(k, b)
		for i in v.size():
			dst.set_smooth_group(int(g[i].x))
			dst.set_uv2(g[i])
			dst.set_uv(u[i])
			dst.set_color(c[i])
			dst.add_vertex(v[i] + Vector3(0, 0, desk_front(v[i].x)))


# F.run along all the bays at once, so that the bend is smooth from each to the next.
static func _ribbon(st: SurfaceTool, prof: Array, col: Color, xf: Transform3D, seed := 0.0) -> void:
	var along := 0.0
	for i in prof.size() - 1:
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		if i == 0 or (a.size() > 3 and a[3]):
			FK.grp(st, seed)
		var d := Vector2(float(b[0]) - a[0], float(b[1]) - a[1])
		for j in DESK_BAYS:
			var q := []
			for e: Array in [[a, j, along], [a, j + 1, along], [b, j + 1, along + d.length()], [b, j, along + d.length()]]:
				var x := lerpf(-DESK_END, DESK_END, float(e[1]) / DESK_BAYS)
				var sh: float = e[0][4] if e[0].size() > 4 else 1.0
				q.append([xf * Vector3(x, e[0][1], e[0][0]), Color(col.r * sh, col.g * sh, col.b * sh, e[0][2]), Vector2(x, e[2])])
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * Vector3(0.0, -d.x, d.y))
		along += d.length()


static func _desk(k: Dictionary) -> void:
	var top := DESK.y
	var under := top - 0.055
	var cream := al(CREAM, 0.45)
	var blue := al(BLUE, 0.3)
	var each := DESK_END * 2.0 / DESK_BAYS
	var rail := 0.19
	var skirt := [[-0.05, 0.0, 0.9, false, 0.25], [-0.05, 0.05, 0.9, true, 0.25], [0.008, 0.05, 0.9, true], [0.012, 0.054, 0.3], [0.012, 0.128, 0.3], [0.008, 0.136, 0.3, true], [0.002, 0.142, 0.3], [0.0, 0.15, 0.3]]
	var molding := [[0.0, 0.0, 0.5], [0.004, 0.011, 0.1], [0.012, 0.014, 0.0], [0.02, 0.008, 0.2], [0.024, 0.001, 0.6, true], [0.03, -0.006, 0.2]]
	# the front: eight panels in frames, a post between each two, a skirting, a gilt line under the top, a brass rail for one's foot
	_bowed(k, func(kk: Dictionary) -> void:
		var pt := FK.s(kk, "mt_paint")
		var g := FK.s(kk, "x_gilt")
		var br := FK.s(kk, "x_steel")
		var face := Transform3D(Basis(), Vector3(0, 0, -0.045))
		for i in DESK_BAYS:
			var x0 := -DESK_END + each * i
			var at := face.translated(Vector3(x0 + each * 0.5, (0.15 + under) * 0.5, 0))
			_framed([pt, g, pt], at, each, under - 0.15, 0.068, 0.085, 0.09, molding, [cream, GILT, blue], 0.1 * i)
			_cut(g, _tris([_moved(_star(8, 0.062, 0.027), Vector2(0, -0.0025))]), at, -0.007, 0.002, al(GILT, 0.05), 0.1 * i)
			if i > 0:
				F.board(pt, Vector3(x0, 0.1005, -0.036), Vector3(0.082, 0.113, 0.038), blue, 0, 0.004, 0.0)   # (its foot, over the skirting)
				F.board(pt, Vector3(x0, (0.15 + under - 0.03) * 0.5, -0.04), Vector3(0.066, under - 0.18, 0.026), cream, 1, 0.004, 0.0)
				F.board(g, Vector3(x0, (0.15 + under - 0.03) * 0.5, -0.0275), Vector3(0.018, under - 0.34, 0.007), al(GILT, 0.1), 1, 0.003, 0.0)
		_ribbon(pt, skirt, blue, face, 0.3)
		_ribbon(g, [[0.0, under - 0.034, 0.5], [0.01, under - 0.03, 0.1], [0.014, under - 0.022, 0.0], [0.01, under - 0.014, 0.2], [0.01, under + 0.002, 0.5, true]], GILT, face, 0.2)
		var pts := []
		for i in DESK_BAYS + 1:
			pts.append(Vector3(lerpf(-1.99, 1.99, float(i) / DESK_BAYS), rail, 0.0))
		FK.sweep(br, pts, pts.map(func(_p: Vector3) -> float: return 0.0155), BRASS, 8, 0.0, Vector3.UP)
		for i: int in [1, 3, 5, 7]:   # its brackets, each on a post
			var x := -DESK_END + each * i
			FK.sweep(br, [Vector3(x, rail, -0.03), Vector3(x, rail, -0.002)], [0.0085, 0.0085], BRASS, 6, 0.0, Vector3.UP, false)
			FK.into(br, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, rail, -0.0275)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.024, 0.0, BRASS], [0.024, 0.004], [0.01, 0.008]], 10)))
	# both ends, and a post at every corner of the body
	var pt := FK.s(k, "mt_paint")
	var g := FK.s(k, "x_gilt")
	var corner := desk_front(DESK_END) - 0.045
	for sg: float in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, sg * PI * 0.5)
		_framed([pt, g, pt], Transform3D(b, Vector3(sg * DESK_END, (0.15 + under) * 0.5, (DESK_BACK + corner) * 0.5)), corner - DESK_BACK, under - 0.15, 0.062, 0.085, 0.09, molding, [cream, GILT, blue], 0.4)
		_framed([pt, g, pt], Transform3D(b, Vector3(sg * DESK_END, (0.15 + WORKTOP - 0.04) * 0.5, (DESK_BACK + DESK_STAFF) * 0.5)), DESK_BACK - DESK_STAFF, WORKTOP - 0.19, 0.062, 0.085, 0.06, molding, [cream, GILT, blue], 0.6)
		var a := -sg * corner
		F.run(pt, skirt, minf(a, -sg * DESK_STAFF), maxf(a, -sg * DESK_STAFF), blue, Transform3D(b, Vector3(sg * DESK_END, 0, 0)), false, 0.3)
		F.board(pt, Vector3(sg * (DESK_END - 0.016), under * 0.5 + 0.001, corner - 0.014), Vector3(0.064, under + 0.002, 0.064), cream, 1, 0.004, 0.0)
		F.board(pt, Vector3(sg * (DESK_END - 0.016), (WORKTOP - 0.02) * 0.5, DESK_STAFF + 0.018), Vector3(0.064, WORKTOP - 0.02, 0.064), cream, 1, 0.004, 0.0)
		F.board(pt, Vector3(sg * (DESK_END - 0.016), (WORKTOP + under) * 0.5 - 0.01, DESK_BACK + 0.018), Vector3(0.064, under - WORKTOP + 0.024, 0.064), cream, 1, 0.004, 0.0)
	# the counter: a slab of stone
	var m := FK.s(k, "mt_marble")
	var cut := []   # its section: [from the front edge, or from the back's, y]
	for e: Array in [[0, -0.075, under], [0, -0.012, under], [0, -0.0035, under + 0.0035], [0, 0.0, under + 0.012], [0, 0.0, top - 0.012], [0, -0.0035, top - 0.0035], [0, -0.012, top], [1, -0.012, top], [1, -0.02, top - 0.003], [1, -0.024, top - 0.011], [1, -0.024, under + 0.006], [1, -0.02, under], [1, 0.03, under]]:
		cut.append(e)
	var at := func(i: int, x: float) -> Vector3: return Vector3(x, cut[i][2], float(cut[i][1]) + (desk_front(x) if cut[i][0] == 0 else DESK_BACK))
	for part: Array in [[0, 1], [1, 6], [6, 7], [7, 11], [11, 12]]:
		FK.sheet(m, part[1] - part[0], DESK_BAYS, func(i: int, j: int) -> Array:
			var x := lerpf(-DESK.x * 0.5, DESK.x * 0.5, float(j) / DESK_BAYS)
			var p: Vector3 = at.call(part[0] + i, x)
			return [p, al(STONE, 1.0 if part[0] in [0, 6] else 0.3), Vector2(p.x, p.z)], false, 0.45)
	for sg: float in [-1.0, 1.0]:
		var poly := PackedVector2Array()
		for i in cut.size():
			var p: Vector3 = at.call(i, sg * DESK.x * 0.5)
			poly.append(Vector2(p.z, p.y))
		FK.grp(m, 0.45)
		var tris := Geometry2D.triangulate_polygon(poly)
		for i in range(0, tris.size(), 3):
			var q := []
			for j in 3:
				var p := poly[tris[i + j]]
				q.append([Vector3(sg * DESK.x * 0.5, p.y, p.x), STONE, p])
			FK.tri(m, q[0], q[1], q[2], Vector3(sg, 0, 0))
	# the staff's side: a worktop of oak over drawers and doors, panels up to the counter
	var wd := FK.s(k, "x_stave")
	var br := FK.s(k, "x_steel")
	var back := Basis(Vector3.UP, PI)
	F.board(wd, Vector3(0, WORKTOP - 0.02, (DESK_BACK + 0.01 + DESK_STAFF - 0.03) * 0.5), Vector3(DESK.x, 0.04, DESK_BACK - DESK_STAFF + 0.04), OAK, 0, 0.004, 0.012)
	F.run(pt, [[-0.05, 0.0, 0.9, false, 0.25], [-0.05, 0.08, 0.9, true, 0.25], [0.0, 0.08, 0.9, true, 0.5], [0.0, 0.08, 0.9, true, 0.35], [0.0, WORKTOP - 0.035, 0.9, false, 0.35]], -DESK_END, DESK_END, cream, Transform3D(back, Vector3(0, 0, DESK_STAFF)), false, 0.7)
	for i in 4:
		var w := (DESK_END * 2.0 - 0.1) / 4.0
		var x := (i - 1.5) * w
		var up := Transform3D(back, Vector3((i - 1.5) * DESK_END * 0.5, (WORKTOP + under) * 0.5, DESK_BACK))
		_framed([pt, g, pt], up, DESK_END * 0.5, under - WORKTOP, 0.05, 0.05, 0.05, molding, [cream, GILT, blue], 0.2 * i)
		F.board(wd, Vector3(x, 0.625, DESK_STAFF - 0.007), Vector3(w - 0.012, 0.15, 0.018), OAK, 0, 0.003, 0.0)
		_knob(br, Vector3(x, 0.625, DESK_STAFF - 0.016), Vector3.FORWARD, 0.014, BRASS)
		for sg: float in [-1.0, 1.0]:
			F.board(wd, Vector3(x + sg * w * 0.25, 0.32, DESK_STAFF - 0.007), Vector3(w * 0.5 - 0.009, 0.44, 0.018), OAK.lightened(0.03 + 0.03 * sg), 1, 0.003, 0.0)
			_knob(br, Vector3(x + sg * 0.05, 0.44, DESK_STAFF - 0.016), Vector3.FORWARD, 0.012, BRASS)
	_till(k)
	_ticket_roll(k)


# The cash register, let into the desk: it stands on the worktop, and the counter is cut round it.
static func _till(k: Dictionary) -> void:
	var pt := FK.s(k, "mt_paint")
	var br := FK.s(k, "x_steel")
	var red := al(CRIMSON, 0.0)
	var xf := Transform3D(Basis(), Vector3(TILL_X, 0, 0))
	F.run(pt, [[0.465, 1.09, 0.0], [0.465, 1.262, 0.0, true], [0.458, 1.292, 0.0], [0.436, 1.318, 0.0], [0.4, 1.333, 0.0], [0.33, 1.333, 0.0], [0.292, 1.32, 0.0], [0.27, 1.296, 0.0], [0.262, 1.262, 0.0, true], [0.262, 1.12, 0.0, true], [0.07, 0.925, 0.0, true], [0.036, 0.913, 0.0],
			[0.022, 0.892, 0.0], [0.02, 0.87, 0.0, true], [0.02, 0.745, 0.0, true], [0.34, 0.745, 0.0, true], [0.34, 1.09, 0.0, true], [0.465, 1.09, 0.0]], -0.2, 0.2, red, xf, true, 0.2)
	# a brass collar where it comes out of the stone
	var z0 := DESK_BACK - 0.012
	F.board(br, Vector3(TILL_X, DESK.y + 0.002, 0.474), Vector3(0.436, 0.01, 0.018), BRASS, 0, 0.003, 0.0)
	for sg: float in [-1.0, 1.0]:
		F.board(br, Vector3(TILL_X + sg * 0.209, DESK.y + 0.002, (z0 + 0.465) * 0.5), Vector3(0.018, 0.01, 0.465 - z0), BRASS, 2, 0.003, 0.0)
	# what is owed, to both sides
	for e: Array in [[Transform3D(Basis(), Vector3(TILL_X, 1.196, 0.465)), 0.3], [Transform3D(Basis(Vector3.UP, PI), Vector3(TILL_X, 1.206, 0.262)), 0.3]]:
		var at: Transform3D = e[0]
		var left := F.mitred(br, e[1], 0.106, [[0.0, -0.001], [0.0, 0.007], [0.004, 0.01], [0.011, 0.01], [0.015, 0.0045]], BRASS, at)
		_face(pt, at, Rect2(-left * 0.5, left), 0.0045, al(Color(0.035, 0.045, 0.05), 0.0), 0.1)
		_flat(FK.s(k, "mt_ink"), _line("0.00", Vector2(0, -0.022), 0.044), at, 0.0062, CREAM)
	# its keys, on the slope
	var n := Vector3(0.0, 0.192, -0.195).normalized()
	var down := Vector3(0.0, -0.195, -0.192).normalized()
	for i in 4:
		for j in 6:
			var c := CREAM if j < 4 else (al(BLUE.lightened(0.15), 0.3) if i < 3 else al(BRASS, 1.0))
			FK.into(pt, Transform3D(Basis(Vector3.LEFT, n, down), Vector3(TILL_X, 1.12, 0.262) + down * (0.044 + 0.056 * i) + Vector3(-0.1375 + 0.055 * j, 0, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.017, -0.001, c.darkened(0.35)], [0.017, 0.008, al(c, 0.2)], [0.0145, 0.011, al(c, 0.2)], [0.0, 0.0095, al(c, 0.2)]], 8, 0.1 * j))
	# the drawer
	F.board(pt, Vector3(TILL_X, 0.815, 0.016), Vector3(0.36, 0.1, 0.014), al(CRIMSON.lightened(0.05), 0.0), 0, 0.004, 0.0)
	FK.sweep(br, [Vector3(TILL_X - 0.06, 0.82, 0.01), Vector3(TILL_X - 0.05, 0.815, -0.012), Vector3(TILL_X + 0.05, 0.815, -0.012), Vector3(TILL_X + 0.06, 0.82, 0.01)], [0.006, 0.006, 0.006, 0.006], BRASS, 6, 0.0, Vector3.UP, false)
	# a molding of brass over its shoulders, along the very corners of its section
	for sg: float in [-1.0, 1.0]:
		FK.sweep(br, [Vector3(TILL_X + sg * 0.2, 1.104, 0.465), Vector3(TILL_X + sg * 0.2, 1.262, 0.465), Vector3(TILL_X + sg * 0.2, 1.292, 0.458), Vector3(TILL_X + sg * 0.2, 1.318, 0.436), Vector3(TILL_X + sg * 0.2, 1.333, 0.4), Vector3(TILL_X + sg * 0.2, 1.333, 0.33), Vector3(TILL_X + sg * 0.2, 1.32, 0.292), Vector3(TILL_X + sg * 0.2, 1.296, 0.27), Vector3(TILL_X + sg * 0.2, 1.262, 0.262), Vector3(TILL_X + sg * 0.2, 1.124, 0.262)], [0.008, 0.008, 0.008, 0.008, 0.008, 0.008, 0.008, 0.008, 0.008, 0.008], BRASS, 6)


# A roll of tickets in a brass cradle screwed to the stone, the next one out through its slot.
static func _ticket_roll(k: Dictionary) -> void:
	var br := FK.s(k, "x_steel")
	var ink := FK.s(k, "mt_ink")
	var at := Vector3(ROLL_X, DESK.y, 0.43)
	F.board(br, at + Vector3(0, 0.003, 0.02), Vector3(0.15, 0.008, 0.17), BRASS, 0, 0.003, 0.0)
	for sx: float in [-1.0, 1.0]:
		F.board(br, at + Vector3(sx * 0.052, 0.045, 0), Vector3(0.007, 0.08, 0.05), BRASS, 1, 0.002, 0.0)
		_knob(br, at + Vector3(sx * 0.0555, 0.074, 0), Vector3(sx, 0, 0), 0.011, BRASS)
		for sz: float in [-1.0, 1.0]:
			F.screw(br, at + Vector3(sx * 0.064, 0.007, 0.02 + sz * 0.07), Vector3.UP, 0.006, BRASS, 0.4 + sz)
	var pink := Color(0.86, 0.42, 0.36, 1.0)
	FK.into(ink, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(0.044, 0.074, 0)), func(t: SurfaceTool) -> void:
		var side := CREAM.darkened(0.08)
		FK.turn(t, [[0.0, 0.0, side], [0.062, 0.0, side], [0.062, 0.0005, pink, true], [0.062, 0.0875, pink], [0.062, 0.088, side, true], [0.0, 0.088, side]], 20))
	# the loose end: off the roll, under a bar, and out
	var strip := [Vector2(0.0615, 0.074), Vector2(0.066, 0.045), Vector2(0.074, 0.021), Vector2(0.09, 0.0105), Vector2(0.155, 0.0095)]
	for i in strip.size() - 1:
		FK.grp(ink)
		for up: float in [-1.0, 1.0]:
			var d := (strip[i + 1] - strip[i] as Vector2).normalized()
			var nrm := Vector2(-d.y, d.x) * up
			var q := []
			for e: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
				var p: Vector2 = strip[e[0]] + nrm * 0.0006
				q.append([at + Vector3(e[1] * 0.036, p.y, p.x), pink, Vector2.ZERO])
			FK.quad(ink, q[0], q[1], q[2], q[3], Vector3(0, nrm.y, nrm.x))
	F.board(br, at + Vector3(0, 0.016, 0.092), Vector3(0.1, 0.008, 0.012), BRASS, 0, 0.002, 0.0)
	for sx: float in [-1.0, 1.0]:
		F.board(br, at + Vector3(sx * 0.045, 0.01, 0.092), Vector3(0.01, 0.012, 0.012), BRASS, 0, 0.002, 0.0)
	F.board(ink, at + Vector3(0, 0.0104, 0.127), Vector3(0.072, 0.0008, 0.0015), CREAM, 0, 0.0002, 0.0)   # (where it tears)


static func _desk_solids() -> Array:
	var body := []
	var slab := []
	for i in DESK_BAYS + 1:
		var x := lerpf(-DESK.x * 0.5, DESK.x * 0.5, float(i) / DESK_BAYS)
		for y: float in [0.0, DESK.y - 0.05]:
			body.append(Vector3(clampf(x, -DESK_END - 0.012, DESK_END + 0.012), y, desk_front(x) - 0.024))
		for y: float in [DESK.y - 0.055, DESK.y]:
			slab.append(Vector3(x, y, desk_front(x)))
	for sg: float in [-1.0, 1.0]:
		for y: float in [0.0, DESK.y - 0.05]:
			body.append(Vector3(sg * (DESK_END + 0.012), y, DESK_BACK - 0.01))
		for y: float in [DESK.y - 0.055, DESK.y]:
			slab.append(Vector3(sg * DESK.x * 0.5, y, DESK_BACK - 0.024))
	var till := []
	var keys := []
	for sg: float in [-1.0, 1.0]:
		for e: Vector2 in [Vector2(0.465, 1.09), Vector2(0.465, 1.27), Vector2(0.436, 1.318), Vector2(0.4, 1.333), Vector2(0.33, 1.333), Vector2(0.292, 1.32), Vector2(0.262, 1.27), Vector2(0.262, 1.09)]:
			till.append(Vector3(TILL_X + sg * 0.205, e.y, e.x))
		for e: Vector2 in [Vector2(0.02, WORKTOP - 0.01), Vector2(0.02, 0.89), Vector2(0.06, 0.925), Vector2(0.255, 1.125), Vector2(0.33, 1.125), Vector2(0.33, WORKTOP - 0.01)]:
			keys.append(Vector3(TILL_X + sg * 0.2, e.y, e.x))
	return [_hull(slab), _hull(body), _box(-DESK.x * 0.5, DESK.x * 0.5, 0.0, WORKTOP, DESK_STAFF - 0.03, DESK_BACK), _hull(till), _hull(keys),
		_box(ROLL_X - 0.06, ROLL_X + 0.06, DESK.y - 0.01, DESK.y + 0.136, 0.43 - 0.062, 0.43 + 0.066)]


# ---------------------------------------------------------------- labels

static func _label(k: Dictionary, look: int, d: Vector3) -> void:
	var st := FK.s(k, "mt_ink")   # (all of it, so that a room of labels is a draw each and no more)
	var xf := Transform3D(Basis(), Vector3(0, d.y * 0.5, 0))
	var trim: Color = [al(BRASS, 0.0), al(Color(0.12, 0.11, 0.11), 0.0), al(BRASS, 0.0)][look % 3]
	var card: Color = [CREAM.lightened(0.25), Color(0.94, 0.935, 0.915), Color(0.94, 0.935, 0.915)][look % 3]
	var z := 0.0135
	_face(st, Transform3D(Basis(Vector3.UP, PI), xf.origin), Rect2(-d.x * 0.5, -d.y * 0.5, d.x, d.y), 0.0, card.darkened(0.3))
	var left := F.mitred(st, d.x, d.y, [[0.0, 0.0, 0.0], [0.0, 0.0145, 0.0, true], [0.002, 0.0168, 0.0], [0.0055, 0.0168, 0.0], [0.0075, z, 0.0]], trim, xf)
	_face(st, xf, Rect2(-left * 0.5, left), z, card)
	var title: Array = LABELS[look][0]
	var small: Array = LABELS[look][1]
	var h := 0.036 if title.size() > 1 else 0.042
	var step := h * 1.42
	var least := 0.0165
	var tall := h + step * (title.size() - 1) + 0.046 + 0.027 * (small.size() - 1) + least
	var y := minf(tall * 0.5 + 0.004, d.y * 0.5 - 0.03) - h
	var x := -d.x * 0.5 + 0.024
	for t: String in title:
		_flat(st, _line(t, Vector2(x, y), h, -1, d.x - 0.046), xf, z + 0.001, INK)
		y -= step
	y += step - 0.026
	_face(st, xf, Rect2(x, y - 0.0012, 0.036, 0.0024), z + 0.001, [CRIMSON, al(BLUE.lightened(0.1), 1.0)][look % 2])
	y -= 0.02 + least
	for t: String in small:
		_flat(st, _line(t, Vector2(x, y), least, -1, d.x - 0.046), xf, z + 0.001, Color(0.2, 0.2, 0.24))
		y -= 0.027


# ---------------------------------------------------------------- signs

# A sign's board w x h: its back, a frame (prof as F.mitred's, from [0, 0]) and the field in it. Returns where the field is.
static func _board(k: Dictionary, s: Vector3, frame: String, prof: Array, trim: Color, field: Color) -> Transform3D:
	var xf := Transform3D(Basis(), Vector3(0, s.y * 0.5, 0))
	var pt := FK.s(k, "mt_paint")
	_face(pt, Transform3D(Basis(Vector3.UP, PI), xf.origin), Rect2(-s.x * 0.5, -s.y * 0.5, s.x, s.y), 0.0, al(field.darkened(0.4), 1.0))
	var left := F.mitred(FK.s(k, frame), s.x, s.y, prof, trim, xf, 0.1)
	var z: float = prof[prof.size() - 1][1]
	_face(pt, xf, Rect2(-left * 0.5, left), z, field, 0.3)
	return xf.translated_local(Vector3(0, 0, z))


static func _sign(k: Dictionary, look: int) -> void:
	var s: Vector3 = SIGNS[look]
	var pt := FK.s(k, "mt_paint")
	var slim := [[0.0, 0.0, 0.3], [0.0, s.z - 0.006, 0.5, true], [0.004, s.z, 0.8], [0.016, s.z, 0.5], [0.021, s.z - 0.006, 0.8], [0.021, s.z - 0.022, 0.3, true]]
	var blue := al(BLUE, 0.7)
	var ink := al(BLUE, 0.6)
	match look:
		0:
			var xf := _board(k, s, "x_gilt", [[0.0, 0.0, 0.6], [0.0, 0.044, 0.2], [0.006, 0.054, 0.0], [0.016, 0.06, 0.5, true], [0.026, 0.078, 0.2], [0.042, 0.088, 0.0], [0.058, 0.084, 0.1], [0.068, 0.07, 0.4], [0.072, 0.062, 0.8, true], [0.088, 0.062, 0.8, true], [0.092, 0.07, 0.1], [0.101, 0.071, 0.0], [0.107, 0.062, 0.3], [0.11, 0.036, 0.6]], GILT, blue)
			F.mitred(pt, s.x - 0.27, s.y - 0.27, [[0.0, -0.001], [0.0015, 0.0034, 0.6, true], [0.0085, 0.0034, 0.6, true], [0.01, -0.001]], CREAM, xf)
			var g := FK.s(k, "x_gilt")
			for sx: float in [-1.0, 1.0]:   # a turned boss over each corner's joint
				for sy: float in [-1.0, 1.0]:
					FK.into(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx * (s.x * 0.5 - 0.055), s.y * 0.5 + sy * (s.y * 0.5 - 0.055), 0.0)), func(t: SurfaceTool) -> void:
						FK.turn(t, [[0.054, 0.05, al(GILT, 0.5)], [0.054, 0.086, al(GILT, 0.1)], [0.048, 0.094, al(GILT, 0.0)], [0.038, 0.09, al(GILT, 0.6)], [0.03, 0.092, al(GILT, 0.7), true], [0.024, 0.103, al(GILT, 0.0)], [0.0, 0.11, al(GILT, 0.0)]], 18, 0.1))
			_cut(pt, _line("PLEASE", Vector2(0.36, 0.115), 0.11, 0, 0.0, "Inter-SemiBold.otf", 3.0), xf, 0.0, 0.007, CREAM)
			_cut(pt, _line("DO NOT TOUCH", Vector2(0.36, -0.205), 0.2, 0, 1.8, "Inter-SemiBold.otf", 3.0), xf, 0.0, 0.007, CREAM)
			_no_hand(pt, xf.translated_local(Vector3(-0.96, 0, 0)), 0.285)
		1:
			var xf := _board(k, s, "x_steel", slim, BRASS, al(CREAM, 0.8))
			_cut(pt, _line("THE MUSEUM IS", Vector2(0, 0.17), 0.105, 0, 0.0, "Inter-SemiBold.otf", 3.0), xf, 0.0, 0.006, ink)
			_cut(pt, _line("NOW CLOSING", Vector2(0, -0.085), 0.175, 0, 1.86, "Inter-SemiBold.otf", 3.0), xf, 0.0, 0.006, ink)
			_flat(pt, _line("Thank you for looking with your eyes.", Vector2(0, -0.265), 0.062, 0, 1.86, "Inter-Regular.otf", 4.0), xf, 0.0014, CRIMSON)
			F.board(pt, xf * Vector3(0, -0.146, 0.002), Vector3(0.5, 0.007, 0.004), CRIMSON, 0, 0.0005, 0.0)
		2:
			var xf := _board(k, s, "x_steel", [[0.0, 0.0, 0.3], [0.0, 0.017, 0.5, true], [0.003, 0.02, 0.8], [0.009, 0.02, 0.5], [0.012, 0.014, 0.8]], BRASS, al(CREAM, 0.5))
			_cut(pt, _line("STAFF ONLY", Vector2(0, -0.046), 0.092, 0, 0.72, "Inter-SemiBold.otf", 3.0), xf, 0.0, 0.004, ink)
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					F.screw(FK.s(k, "x_steel"), xf * Vector3(sx * 0.41, sy * 0.11, 0.0), Vector3.BACK, 0.011, BRASS, sx + 0.7 * sy)
		3:
			var xf := _board(k, s, "x_gilt", [[0.0, 0.0, 0.6], [0.0, 0.05, 0.2], [0.006, 0.058, 0.0], [0.014, 0.06, 0.5, true], [0.024, 0.074, 0.1], [0.036, 0.079, 0.0], [0.048, 0.074, 0.1], [0.054, 0.062, 0.4], [0.058, 0.056, 0.8, true], [0.066, 0.056, 0.3], [0.07, 0.034, 0.6]], GILT, al(CRIMSON, 0.7))
			_cut(FK.s(k, "mt_brass"), _line("GIFT SHOP", Vector2(0, -0.045), 0.235, 0, 2.06, "Inter-SemiBold.otf", 3.0), xf, 0.0, 0.014, SATIN)
			_cut(pt, _line("Now you may touch.", Vector2(0, -0.235), 0.088, 0, 1.9, "Inter-Regular.otf", 3.0), xf, 0.0, 0.004, CREAM)
			for sx: float in [-1.0, 1.0]:
				_cut(FK.s(k, "mt_brass"), _tris([_moved(_star(8, 0.05, 0.021), Vector2(sx * 0.88, -0.198))]), xf, 0.0, 0.01, SATIN)
		4, 5, 6, 7, 8:
			var xf := _board(k, s, "x_steel", slim, BRASS, blue)
			F.mitred(FK.s(k, "mt_brass"), s.x - 0.1, s.y - 0.1, [[0.0, -0.001], [0.0015, 0.0034, 1.0, true], [0.0095, 0.0034, 1.0, true], [0.011, -0.001]], SATIN, xf)
			var word: String = WINGS[look - 4]
			var t := _line(word, Vector2(0, -0.088), 0.176, 0, 1.92, "Inter-SemiBold.otf", 3.0)
			_cut(FK.s(k, "mt_brass"), t, xf, 0.0, 0.013, SATIN)
			var end := 0.0
			for p in t:
				end = maxf(end, p.x)
			for sx: float in [-1.0, 1.0]:
				_cut(FK.s(k, "mt_brass"), _tris([_moved(_star(4, 0.052, 0.018), Vector2(sx * (end + 0.105), 0.0))]), xf, 0.0, 0.01, SATIN)
		_:
			var xf := _board(k, s, "x_steel", slim, BRASS, al(CREAM, 0.8))
			if look == 9:
				_cut(pt, _line("TICKETS", Vector2(0, -0.0875), 0.175, 0, 1.36, "Inter-SemiBold.otf", 3.0), xf, 0.0, 0.006, ink)
			else:   # (the arrow points to the reader's right)
				_cut(pt, _line("WAY OUT", Vector2(-0.68, -0.076), 0.152, -1, 1.02, "Inter-SemiBold.otf", 3.0), xf, 0.0, 0.006, ink)
				_cut(pt, _tris([PackedVector2Array([Vector2(0.4, -0.021), Vector2(0.56, -0.021), Vector2(0.56, -0.088), Vector2(0.69, 0.0), Vector2(0.56, 0.088), Vector2(0.56, 0.021), Vector2(0.4, 0.021)])]), xf, 0.0, 0.006, CRIMSON)


# An open hand in a red ring, a red bar across it. r: the ring's outside.
static func _no_hand(st: SurfaceTool, xf: Transform3D, r: float) -> void:
	var stick := func(a: Vector2, b: Vector2, w0: float, w1: float) -> PackedVector2Array:   # a finger, round at both ends
		var out := PackedVector2Array()
		var d := (b - a).angle()
		for i in 7:
			out.append(b + Vector2.from_angle(d - PI * 0.5 + PI * i / 6.0) * w1)
		for i in 7:
			out.append(a + Vector2.from_angle(d + PI * 0.5 + PI * i / 6.0) * w0)
		return out
	var hand := PackedVector2Array([Vector2(-0.2, 0.06), Vector2(-0.215, -0.1), Vector2(-0.2, -0.27), Vector2(-0.15, -0.4), Vector2(-0.07, -0.47), Vector2(0.07, -0.48), Vector2(0.16, -0.43), Vector2(0.215, -0.32), Vector2(0.235, -0.15), Vector2(0.235, 0.05)])
	for f: Array in [[Vector2(-0.15, 0.0), Vector2(-0.2, 0.4)], [Vector2(-0.03, 0.02), Vector2(-0.045, 0.49)], [Vector2(0.085, 0.0), Vector2(0.105, 0.44)], [Vector2(0.185, -0.04), Vector2(0.24, 0.28)], [Vector2(-0.12, -0.3), Vector2(-0.36, -0.02)]]:
		var got := Geometry2D.merge_polygons(hand, stick.call(f[0], f[1], 0.052, 0.046))
		for p: PackedVector2Array in got:
			if not Geometry2D.is_polygon_clockwise(p):
				hand = p
	var n := 48
	var inner := PackedVector2Array()
	var ring := PackedVector2Array()
	for i in n:
		inner.append(Vector2.from_angle(TAU * i / n) * r * 0.86)
	for i in n:
		for e: Array in [[i, r], [i + 1, r], [i + 1, r * 0.86], [i, r], [i + 1, r * 0.86], [i, r * 0.86]]:
			ring.append(Vector2.from_angle(TAU * (int(e[0]) % n) / n) * float(e[1]))
	var bar := func(w: float) -> PackedVector2Array:
		var d := Vector2.from_angle(-PI * 0.25)
		var o := d.orthogonal() * w
		return PackedVector2Array([-d * r - o, d * r - o, d * r + o, -d * r + o])
	var red := Color(0.72, 0.1, 0.07, 0.6)
	_cut(st, _tris(Geometry2D.clip_polygons(_moved(hand, Vector2(-0.01, 0.0) * r, r * 1.42), bar.call(r * 0.125))), xf, 0.0, 0.007, CREAM)
	_cut(st, ring, xf, 0.0, 0.009, red)
	_cut(st, _tris(Geometry2D.intersect_polygons(bar.call(r * 0.07), inner)), xf, 0.0, 0.009, red)


# ---------------------------------------------------------------- the gift shop's shelf

static func _shelf(k: Dictionary, look: int, d: Vector3) -> void:
	var hx := d.x * 0.5
	var hz := d.z * 0.5
	var bucket: String = ["mt_paint", "x_stave"][look]
	var st := FK.s(k, bucket)
	var col: Color = [al(WHITE, 0.6), OAK][look]
	var dark: Color = [al(BLUE, 0.6), OAK_DARK][look]
	var br := FK.s(k, "mt_brass")
	for sg: float in [-1.0, 1.0]:   # its sides, brass down their front edges
		F.board(st, Vector3(sg * (hx - 0.02), d.y * 0.5, -0.001), Vector3(0.04, d.y, d.z - 0.006), col, 1, 0.004, 0.0, Basis(), 0.3 + 0.1 * sg)
		F.board(br, Vector3(sg * (hx - 0.02), d.y * 0.5, hz - 0.003), Vector3(0.018, d.y - 0.03, 0.006), SATIN, 1, 0.0015, 0.0)
	# the back: boards side by side
	var inner := d.x - 0.08
	var n := maxi(roundi(inner / 0.24), 2)
	for i in n:
		F.board(st, Vector3(-inner * 0.5 + inner * (i + 0.5) / n, d.y * 0.5, -hz + 0.01), Vector3(inner / n, d.y - 0.004, 0.016), dark if look == 0 else dark.lightened(0.05 * (i % 3)), 1, 0.003, 0.0, Basis(), fposmod(0.17 + 0.37 * i, 0.99))
	var tops := shelf_tops(d.y)
	for i in tops.size():
		var y: float = tops[i]
		F.board(st, Vector3(0, y - 0.0175, 0.005), Vector3(inner + 0.004, 0.035, d.z - 0.034), col, 0, 0.003, 0.0, Basis(), 0.11 + 0.23 * i)
		# the price rail, leaning back a little, below the board's top
		var rail := Transform3D(Basis(), Vector3(0, y, hz - 0.013))
		F.run(br, [[0.0, -0.034, 0.3], [0.011, -0.034, 0.5, true], [0.012, -0.0315, 0.8, true], [0.0075, -0.0295, 0.3, true], [0.004, -0.0045, 0.5, true], [0.006, -0.002, 0.8], [0.004, -0.001, 0.8], [0.0, -0.001, 0.5, true], [0.0, -0.034, 0.3]], -inner * 0.5, inner * 0.5, SATIN, rail)
		var cards := maxi(roundi(inner / 0.42), 1)
		var lean := Transform3D(Basis(Vector3.RIGHT, -0.139), Vector3(0, y - 0.017, hz - 0.0072))
		for j in cards:
			var x := -inner * 0.5 + inner * (j + 0.5) / cards + 0.04 * sin(j * 2.3 + i * 1.7)
			var ink := FK.s(k, "mt_ink")
			_face(ink, lean, Rect2(x - 0.018, -0.0105, 0.054, 0.021), 0.0033, CREAM.lightened(0.3))
			_face(ink, lean, Rect2(x - 0.036, -0.0105, 0.018, 0.021), 0.0033, [CRIMSON, al(BLUE.lightened(0.1), 1.0)][(i + j) % 2])
		if i == 0:   # closed down to the floor
			_face(st, Transform3D(), Rect2(-inner * 0.5 - 0.002, 0.0, inner + 0.004, y - 0.03), hz - 0.045, dark, 0.6)
	F.board(st, Vector3(0, d.y - 0.03, -hz + 0.029), Vector3(inner + 0.004, 0.06, 0.022), col, 0, 0.004, 0.0, Basis(), 0.83)   # (a rail along its head)
