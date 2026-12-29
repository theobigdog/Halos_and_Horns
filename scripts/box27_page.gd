# Sets the papers of Box 27 (box27_words.gd): which hand writes with which font, where the lines break, how high a paper gets, the
# little drawings on them. Everything is measured in desk units (the desk is 1080 high); `u` is how many dots one of them gets.
#   var laid := Page.lay(block, 500)            # {w, h, ops}: no picture needed for it, so a test can measure
#   Page.paint(canvas_item, laid, u)            # from its _draw
#   var f := Page.flow(["Some ", {"s": {"bold": 1}, "c": ["words"]}], Page.style({"px": 18, "lh": 24}), 300, u)
#   Page.write(canvas_item, f, at, u)
extends RefCounted

const FONTS := "res://assets/fonts/"
const PICTURES := "res://assets/box27/"
const INK := "#2c2622"
const U := 2.0                                 # letters on a paper are set twice as big and drawn at half: whole sizes only, else
# Who writes with what: the file, its weight (for a font that comes in any), how big against the size the words ask for.
const HANDS := {
	"plain": ["Gelasio-Variable.ttf", 400, 1.0], "mj": ["Gelasio-Italic-Variable.ttf", 400, 1.0],
	"rock": ["Rokkitt-Variable.ttf", 400, 1.06], "type": ["CourierPrime-Bold.ttf", 0, 1.0],
	"soot": ["GochiHand-Regular.ttf", 0, 1.08], "bouncer": ["PatrickHand-Regular.ttf", 0, 1.1],
	"saucier": ["Mansalva-Regular.ttf", 0, 0.92], "karen": ["Merienda-Variable.ttf", 400, 0.98],
	"keeper": ["LaBelleAurore.ttf", 0, 1.3], "imp": ["Damion-Regular.ttf", 0, 0.98],
	"sugar": ["ShortStack-Regular.ttf", 0, 0.94], "witch": ["Macondo-Regular.ttf", 0, 1.12],
	"guardian": ["Kalam-Regular.ttf", 0, 1.0], "garg": ["Neucha.ttf", 0, 1.06],
}
const HANDED_DOWN := ["hand", "px", "lh", "ink", "bold", "slant", "under", "al", "ls", "op"]    # what a block's insides take over from it

static var _fonts := {}
static var _pictures := {}
static var _asked := {}           # pictures being read in the background
static var _grain: ImageTexture
static var _shake: FastNoiseLite


static func font(hand: String, bold := false, slant := false, apart := 0) -> Font:
	var key := "%s %s %s %d" % [hand, bold, slant, apart]
	if _fonts.has(key):
		return _fonts[key]
	var h: Array = HANDS[hand]
	if slant and hand == "plain":
		h = HANDS["mj"]
	var v := FontVariation.new()
	v.base_font = load(FONTS + h[0])
	if h[1] > 0:
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700 if bold else h[1]}
	elif bold and hand != "type":
		v.variation_embolden = 0.55
	if slant and not hand in ["plain", "mj"]:
		v.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	v.spacing_glyph = apart
	_fonts[key] = v
	return v


static func picture(name: String) -> Texture2D:
	if not _pictures.has(name):
		_pictures[name] = ResourceLoader.load_threaded_get(_file(name)) if _asked.has(name) else load(_file(name))
		_asked.erase(name)
	return _pictures[name]


# These are wanted soon: read in the background. (A big one takes a third of a second, and an ending stood still for it.)
static func ask(names: Array) -> void:
	for n in names:
		if not _pictures.has(n) and not _asked.has(n) and ResourceLoader.load_threaded_request(_file(n)) == OK:
			_asked[n] = true


static func _file(name: String) -> String:
	return PICTURES + name + (".webp" if name.begins_with("p_") else ".jpg")


# Nothing of it stays in memory once the box is put away.
static func forget() -> void:
	for n in _asked.keys():
		picture(n)   # (one that was asked for has to be taken, or it stays for good)
	_pictures.clear()
	_fonts.clear()


# Paper: a little uneven, with a fiber here and there. Lies over a paper's color.
static func grain() -> Texture2D:
	if _grain == null:
		var im := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		var r := RandomNumberGenerator.new()
		r.seed = 7
		for y in 256:
			for x in 256:
				im.set_pixel(x, y, Color(0.35, 0.25, 0.1, r.randf() * 0.045))
		for i in 150:
			var at := Vector2(r.randf(), r.randf()) * 256.0
			var way := r.randf() * TAU
			var ink := Color(0.55, 0.42, 0.24, 0.06 + r.randf() * 0.1)
			var bend := r.randf_range(-0.09, 0.09)
			for n in int(4.0 + r.randf() * 13.0):
				im.set_pixel(posmod(int(at.x), 256), posmod(int(at.y), 256), ink)
				at += Vector2.from_angle(way)
				way += bend
		_grain = ImageTexture.create_from_image(im)
	return _grain


# ---------------------------------------------------------------- words in lines

static func style(own: Dictionary, from := {}) -> Dictionary:
	var st := {"hand": "plain", "px": 16.0, "lh": 19.0, "ink": INK, "bold": 0, "slant": 0, "under": 0, "al": "l", "ls": 0.0, "op": 1.0} if from.is_empty() else from.duplicate()
	for k in HANDED_DOWN:
		if own.has(k):
			st[k] = own[k] if k != "op" else own[k] * st[k]
	return st


static func dots(st: Dictionary, u: float) -> int:
	return maxi(1, roundi(st["px"] * HANDS[st["hand"]][2] * u))


static func _font_of(st: Dictionary, u: float) -> Font:
	return font(st["hand"], st["bold"] > 0, st["slant"] > 0, roundi(st["ls"] * u))


static func _runs(items: Array, st: Dictionary, out: Array) -> void:
	for it in items:
		if it is String:
			out.append([it, st])
		elif it.has("box"):
			out.append([it, st])
		else:
			_runs(it["c"], style(it.get("s", {}), st), out)


# Words, with bold and other hands among them, broken into lines `wide` long. {"box": anything, "w": how wide} keeps a place free.
static func flow(items: Array, st: Dictionary, wide: float, u: float) -> Dictionary:
	var runs := []
	_runs(items, st, runs)
	# words: what stands together, and how much room comes after it
	var words := []
	var word := {"p": [], "w": 0.0, "after": 0.0}
	for r in runs:
		var s: Dictionary = r[1]
		if r[0] is Dictionary:
			word["p"].append([r[0], s, r[0]["w"]])
			word["w"] += r[0]["w"]
			continue
		var f := _font_of(s, u)
		var px := dots(s, u)
		var lines: PackedStringArray = r[0].split("\n")
		for l in lines.size():
			if l > 0:
				words.append(word)
				words.append({})
				word = {"p": [], "w": 0.0, "after": 0.0}
			var parts := lines[l].split(" ")
			for i in parts.size():
				if i > 0 and not word["p"].is_empty():
					word["after"] = f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / u
					words.append(word)
					word = {"p": [], "w": 0.0, "after": 0.0}
				if parts[i] != "":
					var t := parts[i].replace("\u00a0", " ")
					var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / u
					word["p"].append([t, s, w])
					word["w"] += w
	words.append(word)
	# lines
	var lines := []
	var line := []
	var x := 0.0
	var most := 0.0
	for w in words:
		if w.is_empty() or not line.is_empty() and x + w["w"] > wide + 0.01:
			lines.append(line)
			line = []
			x = 0.0
			if w.is_empty():
				continue
		if w["p"].is_empty():
			continue
		line.append([x, w])
		most = maxf(most, x + w["w"])
		x += w["w"] + w["after"]
	if not line.is_empty() or lines.is_empty():
		lines.append(line)
	var lh: float = st["lh"]
	var main := _font_of(st, u)
	var up := main.get_ascent(dots(st, u)) / u
	var base := (lh - up - main.get_descent(dots(st, u)) / u) * 0.5 + up
	var out := {"lines": [], "h": lines.size() * lh, "w": most, "boxes": []}
	for i in lines.size():
		var segs := []
		var boxes := []
		var slip := 0.0                        # a line in one go is a little shorter than its words one by one: what comes after it moves up
		var end := 0.0
		for w in lines[i]:
			var at: float = w[0] + slip
			for p in w[1]["p"]:
				var on_it: bool = p[0] is String and not segs.is_empty() and segs[-1]["open"] and segs[-1]["st"] == p[1]
				if not on_it and not segs.is_empty() and segs[-1]["open"]:
					var last: Dictionary = segs[-1]
					last["open"] = false
					var real: float = last["font"].get_string_size(last["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, last["px"]).x / u
					var by: float = last["x"] + real - last["end"]
					last["end"] += by
					slip += by
					at += by
				if p[0] is Dictionary:
					boxes.append([p[0]["box"], Rect2(at, i * lh, p[2], lh)])
				elif on_it:
					segs[-1]["t"] += (" " if at - segs[-1]["end"] > 0.3 else "") + p[0]
					segs[-1]["end"] = at + p[2]
				else:
					segs.append({"t": p[0], "x": at, "end": at + p[2], "st": p[1], "font": _font_of(p[1], u), "px": dots(p[1], u), "open": true})
				at += p[2]
				end = at
		if not segs.is_empty() and segs[-1]["open"]:
			end = segs[-1]["x"] + segs[-1]["font"].get_string_size(segs[-1]["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, segs[-1]["px"]).x / u
			segs[-1]["end"] = end
		var from: float = {"l": 0.0, "c": (wide - end) * 0.5, "r": wide - end}[st["al"]]
		for g in segs:
			g["x"] += from
			g["end"] += from
		for q in boxes:
			q[1].position.x += from
			out["boxes"].append(q)
		out["lines"].append({"segs": segs, "y": i * lh + base})
	return out


static func write(on: CanvasItem, f: Dictionary, at: Vector2, u: float, ink = null, seen := 1.0) -> void:
	for l in f["lines"]:
		for s in l["segs"]:
			var st: Dictionary = s["st"]
			var c := Color(st["ink"]) if ink == null else Color(ink)
			c.a *= st["op"] * seen
			var y: float = at.y + l["y"]
			on.draw_string(s["font"], Vector2(at.x + s["x"], y) * u, s["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, s["px"], c)
			if st["under"]:
				on.draw_rect(Rect2(Vector2(at.x + s["x"], y + 2.0) * u, Vector2(s["end"] - s["x"], 1.4) * u), c)


# ---------------------------------------------------------------- blocks on a paper

static func lay(block: Dictionary, wide: float) -> Dictionary:
	var ops := []
	var h := _block(block, 0.0, 0.0, wide, style({}), ops, [])
	return {"w": wide, "h": h, "ops": ops}


static func _is_block(c) -> bool:
	return c is Dictionary and (c.has("div") or c.has("svg") or c.has("pic") or c.get("s", {}).has("block"))


# One block and all that is in it, from (x, y) down; says how high it is. `loose`: parts with a place of their own (abs) wait there.
static func _block(n: Dictionary, x: float, y: float, w: float, from: Dictionary, ops: Array, loose: Array) -> float:
	var s: Dictionary = n.get("s", {})
	var first := ops.size()
	if n.has("svg"):
		ops.append({"svg": n["svg"], "view": n["view"], "r": Rect2(x, y, s["w"], s["h"]), "op": s.get("op", 1.0)})
		return s["h"]
	if n.has("pic"):
		var t := picture(n["pic"]).get_size()
		ops.append({"pic": n["pic"], "r": Rect2(x, y, w, w * t.y / t.x)})
		return w * t.y / t.x
	var st := style(s, from)
	var pad: Array = s.get("pad", [0, 0, 0, 0])
	var all: float = s["bo"][0] if s.has("bo") else 0.0
	var under := {}
	if s.has("bg"):
		under = {"rect": Rect2(x, y, w, 0), "bg": s["bg"], "paper": s.has("paper")}
		ops.append(under)
	var ix: float = x + pad[3] + all
	var iw: float = w - pad[1] - pad[3] - all * 2.0 - (s["br"][0] if s.has("br") else 0.0)
	var cy: float = y + pad[0] + all + (s["bt"][0] if s.has("bt") else 0.0)
	var mine := [] if s.has("paper") or s.has("rel") else loose
	if s.has("flex"):
		cy += _row(n["c"], ix, cy, iw, s.get("gap", 0.0), st, ops, mine)
	else:
		var words := []
		var free := 0.0
		for c in n["c"] + [null]:
			if c != null and not _is_block(c):
				words.append(c)
				continue
			if not words.is_empty() and words != [" "]:
				cy += free
				free = 0.0
				var f := flow(words, st, iw, U)
				ops.append({"text": f, "at": Vector2(ix, cy), "wide": iw})
				cy += f["h"]
			words = []
			if c == null:
				continue
			var cs: Dictionary = c.get("s", {})
			if cs.has("abs"):
				mine.append([c, st])
				continue
			var mar: Array = cs.get("mar", [0, 0, 0, 0])
			cy += maxf(free, mar[0])
			cy += _block(c, ix + mar[3], cy, cs["w"] if cs.has("w") and not c.has("svg") else iw - mar[1] - mar[3], st, ops, mine)
			free = mar[2]
		cy += free
	var h: float = cy - y + pad[2] + all + (s["bb"][0] if s.has("bb") else 0.0)
	h = maxf(h, s.get("mh", 0.0))
	h = s.get("h", h)
	if not under.is_empty():
		under["rect"] = Rect2(x, y, w, h)
	if s.has("bt"):
		ops.append({"line": Rect2(x, y, w, s["bt"][0]), "kind": s["bt"][1], "ink": st["ink"]})
	if s.has("bb"):
		ops.append({"line": Rect2(x, y + h - s["bb"][0], w, s["bb"][0]), "kind": s["bb"][1], "ink": st["ink"]})
	if s.has("br"):
		ops.append({"line": Rect2(x + w - s["br"][0], y, s["br"][0], h), "kind": s["br"][1], "ink": s["br"][2] if s["br"].size() > 2 else st["ink"]})
	if s.has("bo"):
		ops.append({"frame": Rect2(x, y, w, h), "wide": all, "ink": s["bo"][2] if s["bo"].size() > 2 else st["ink"]})
	if mine != loose or s.has("paper"):
		for l in mine:
			var ls: Dictionary = l[0]["s"]
			var lw: float = ls.get("w", w - ls.get("left", 0.0) - ls.get("right", 0.0))
			var lx: float = x + ls["left"] if ls.has("left") else x + w - ls["right"] - lw
			_block(l[0], lx, y + ls["top"] if ls.has("top") else y + h - ls["bottom"] - ls["h"], lw, l[1], ops, [])
	if s.has("turn"):
		for i in range(first, ops.size()):
			ops[i]["turn"] = [Vector2(x + w * 0.5, y + h * 0.5), deg_to_rad(s["turn"])]
	return h


static func _row(parts: Array, x: float, y: float, w: float, gap: float, st: Dictionary, ops: Array, loose: Array) -> float:
	parts = parts.filter(func(p): return p is Dictionary)
	var fixed := gap * (parts.size() - 1)
	var share := 0
	for p in parts:
		if p.get("s", {}).has("w"):
			fixed += p["s"]["w"]
		else:
			share += 1
	var high := 0.0
	for p in parts:
		var pw: float = p["s"]["w"] if p.get("s", {}).has("w") else (w - fixed) / share
		high = maxf(high, _block(p, x, y, pw, st, ops, loose))
		x += pw + gap
	return high


# ---------------------------------------------------------------- drawing it

static func paint(on: CanvasItem, laid: Dictionary, u: float) -> void:
	for o in laid["ops"]:
		var m := Transform2D.IDENTITY
		if o.has("turn"):
			var c: Vector2 = o["turn"][0] * u
			m = Transform2D(o["turn"][1], c) * Transform2D(0.0, -c)
		on.draw_set_transform_matrix(m)
		if o.has("text"):
			write(on, o["text"], o["at"], u)
		elif o.has("rect"):
			var r := Rect2(o["rect"].position * u, o["rect"].size * u)
			on.draw_rect(r, Color(o["bg"]))
			if o["paper"]:
				on.draw_texture_rect(grain(), r, true)
		elif o.has("line"):
			_line(on, o, u)
		elif o.has("frame"):
			on.draw_rect(Rect2(o["frame"].position * u, o["frame"].size * u).grow(-o["wide"] * u * 0.5), Color(o["ink"]), false, o["wide"] * u)
		elif o.has("pic"):
			on.draw_texture_rect(picture(o["pic"]), Rect2(o["r"].position * u, o["r"].size * u), false, Color(0.985, 0.98, 0.97))
		elif o.has("svg"):
			var v: Array = o["view"]
			var k := Vector2(o["r"].size.x / v[2], o["r"].size.y / v[3]) * u
			var to := m * Transform2D(0.0, k, 0.0, o["r"].position * u - Vector2(v[0], v[1]) * k)
			for d in o["svg"]:
				_drawing(on, d, to, o["op"])
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _line(on: CanvasItem, o: Dictionary, u: float) -> void:
	var r := Rect2(o["line"].position * u, o["line"].size * u)
	var c := Color(o["ink"])
	if o["kind"] == "double":
		on.draw_rect(Rect2(r.position, Vector2(r.size.x, u)), c)
		on.draw_rect(Rect2(r.position + Vector2(0, r.size.y - u), Vector2(r.size.x, u)), c)
	elif o["kind"] == "dashed":
		var y := 0.0
		while y < r.size.y:
			on.draw_rect(Rect2(r.position + Vector2(0, y), Vector2(r.size.x, minf(9.0 * u, r.size.y - y))), c)
			y += 15.0 * u
	else:
		on.draw_rect(r, c)


# A line or shape of a drawing, by hand: it trembles a little ("wob").
static func _drawing(on: CanvasItem, d: Dictionary, to: Transform2D, seen: float) -> void:
	if d.has("t"):
		on.draw_set_transform_matrix(to.scaled_local(Vector2(0.25, 0.25)))      # (small letters: set four times as big)
		var st := style({"hand": d["hand"], "px": d["px"], "ink": d["ink"]})
		on.draw_string(_font_of(st, 1.0), Vector2(d["at"][0], d["at"][1]) * 4.0, d["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, dots(st, 4.0), Color(d["ink"]))
		return
	on.draw_set_transform_matrix(to)
	seen *= d.get("op", 1.0)
	var shapes := []
	if d.has("p"):
		shapes = path(d["p"])
	else:
		var e: Array = d.get("e", [])
		var c := Vector2(d["c"][0], d["c"][1]) if d.has("c") else Vector2(e[0], e[1])
		var pts := PackedVector2Array()
		for i in 65:
			var a := TAU * i / 64.0
			pts.append(c + (Vector2.from_angle(a) * d["c"][2] if d.has("c") else (Vector2(cos(a) * e[2], sin(a) * e[3])).rotated(deg_to_rad(e[4]))))
		shapes = [[pts, true]]
	for sh in shapes:
		var pts: PackedVector2Array = tremble(sh[0]) if d.has("wob") else sh[0]
		if d.has("fill") and pts.size() > 2:
			var inside := pts.duplicate()
			if inside[0].distance_to(inside[-1]) < 0.01:
				inside.remove_at(inside.size() - 1)
			if not Geometry2D.triangulate_polygon(inside).is_empty():
				on.draw_colored_polygon(inside, Color(d["fill"], seen))
		if not d.has("ink"):
			continue
		var ink := Color(d["ink"], seen)
		var strokes := [pts] if not d.has("dash") else dashes(pts, d["dash"], d.get("off", 0.0))
		for q in strokes:
			if q.size() > 1:
				on.draw_polyline(q, ink, d["wide"], true)
			if d.has("round"):
				for p in [q[0], q[-1]]:
					on.draw_circle(p, d["wide"] * 0.5, ink, true, -1.0, true)


static func tremble(pts: PackedVector2Array) -> PackedVector2Array:
	if _shake == null:
		_shake = FastNoiseLite.new()
		_shake.seed = 4
		_shake.frequency = 0.022
		_shake.fractal_octaves = 2
	var out := PackedVector2Array()
	for i in pts.size():
		var steps := 1 if i == 0 else maxi(1, ceili(pts[i].distance_to(pts[i - 1]) / 7.0))
		for j in range(1, steps + 1):
			var p := pts[i] if i == 0 else pts[i - 1].lerp(pts[i], float(j) / steps)
			out.append(p + Vector2(_shake.get_noise_2d(p.x, p.y), _shake.get_noise_2d(p.x + 300.0, p.y)) * 3.0)
	return out


static func dashes(pts: PackedVector2Array, pattern: Array, off: float) -> Array:
	var out := []
	var n := 0
	var left: float = pattern[0]
	off = fposmod(off, pattern.reduce(func(a, b): return a + b, 0.0) * (2.0 if pattern.size() % 2 == 1 else 1.0))
	while off >= left:
		off -= left
		n += 1
		left = pattern[n % pattern.size()]
	left -= off
	var now := PackedVector2Array([pts[0]])
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var long := a.distance_to(pts[i])
		while long > left:
			a = a.move_toward(pts[i], left)
			long -= left
			now.append(a)
			if n % 2 == 0:
				out.append(now)
			now = PackedVector2Array([a])
			n += 1
			left = pattern[n % pattern.size()]
		left -= long
		now.append(pts[i])
	if n % 2 == 0 and now.size() > 1:
		out.append(now)
	return out


# The "d" of an svg path (M L H V C S Q T Z, big and small) as [points, closed] each.
static func path(d: String) -> Array:
	var re := RegEx.create_from_string("[A-Za-z]|-?\\d*\\.?\\d+")
	var tokens := re.search_all(d).map(func(m): return m.get_string())
	var out := []
	var pts := PackedVector2Array()
	var at := Vector2.ZERO
	var held := Vector2.ZERO     # the last curve's handle, for S and T
	var cmd := ""
	var i := 0
	while i < tokens.size():
		if tokens[i].to_lower() != tokens[i].to_upper():
			cmd = tokens[i]
			i += 1
		var small := cmd == cmd.to_lower()
		var o := at if small else Vector2.ZERO
		var n := {"m": 2, "l": 2, "h": 1, "v": 1, "c": 6, "s": 4, "q": 4, "t": 2, "z": 0}[cmd.to_lower()] as int
		var a := tokens.slice(i, i + n).map(func(t): return float(t))
		i += n
		match cmd.to_lower():
			"m":
				if pts.size() > 1:
					out.append([pts, false])
				at = o + Vector2(a[0], a[1])
				pts = PackedVector2Array([at])
				held = at
				cmd = "l" if small else "L"
			"l", "h", "v":
				at = o + Vector2(a[0], a[1]) if n == 2 else Vector2(o.x + a[0], at.y) if cmd.to_lower() == "h" else Vector2(at.x, o.y + a[0])
				pts.append(at)
				held = at
			"c", "s":
				var c1 := o + Vector2(a[0], a[1]) if n == 6 else at * 2.0 - held
				var c2 := o + Vector2(a[n - 4], a[n - 3])
				var to := o + Vector2(a[n - 2], a[n - 1])
				for j in range(1, 25):
					pts.append(at.bezier_interpolate(c1, c2, to, j / 24.0))
				at = to
				held = c2
			"q", "t":
				var c := o + Vector2(a[0], a[1]) if n == 4 else at * 2.0 - held
				var to := o + Vector2(a[n - 2], a[n - 1])
				for j in range(1, 13):
					pts.append(at.bezier_interpolate(at.lerp(c, 2.0 / 3.0), to.lerp(c, 2.0 / 3.0), to, j / 12.0))
				at = to
				held = c
			"z":
				pts.append(pts[0])
				out.append([pts, true])
				at = pts[0]
				pts = PackedVector2Array([at])
	if pts.size() > 1:
		out.append([pts, false])
	return out
