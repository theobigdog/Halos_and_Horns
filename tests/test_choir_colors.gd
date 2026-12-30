# The colors of the opera house's parts and of its chairs, of stools, benches and signs (choir_colors.gd, Dec 28 and 29). Without a color each is what it always was, mesh for mesh;
# with one only the paint or the cloth changes: no shape, no gilding, no wood, no material. What a map says is checked, and a color survives a
# file, a copy and a change of size. A demon who looks like a colored chair looks like that chair: a practice bot, a player, and that player as
# everybody else is shown him, on every graphics setting. What is written on a sign can be read on every color.
# The medieval street's signs and its coach are models (village_signs.gd, village_coach.gd): the same rules, through Models.tint, in every look and
# in rows. The enamel ceiling lamp (ceiling_lamps.gd): its shade, dimmed or not.
#   godot --headless --fixed-fps 60 -s res://tests/test_choir_colors.gd
extends "res://tests/test_shoves.gd"

const Colors = preload("res://scripts/choir_colors.gd")
const Pieces = preload("res://scripts/choir_pieces.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Models = preload("res://scripts/models.gd")
const Street = preload("res://scripts/village_street.gd")
const Village = preload("res://scripts/village_signs.gd")
const RED := Color(0.62, 0.07, 0.09)
const HIGH := [["choir_opening", 8], ["choir_vent", 8]]
const PLAIN := ["choir_loft", "choir_bridge", "choir_scene"]   # (bare wood and iron, painted pictures)
const SIGNS := {"choir_sign": 19, "mu_sign": 11, "hw_sign": 12, "wd_sign": 3, "tn_sign": 10, "sale_sign": 18, "lf_sign": 13, "mu_label": 16}   # how many of its looks take one
const BOARDS := ["#9e1b22", "#f2d21c", "#4aa3df", "#ffffff", "#000000", "#808080", "#2f8f3a", "#ff7ab8", "#c98a2b"]


func _run() -> void:
	await frames(5)
	_pieces()
	_sizes()
	_signs()
	_models()
	_coach()
	_shade()
	_maps()
	await _creative()
	await start({"size": 40, "pieces": []})
	await _disguises()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func meshes(n: Node) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false)


# What changed in `b` against `a`, the same piece without a color: [colors that did, those that didn't, is all else the same]
func between(a: Node, b: Node) -> Array:
	var ma := meshes(a)
	var mb := meshes(b)
	var changed := {}
	var stayed := {}
	var same := ma.size() == mb.size()
	for i in mini(ma.size(), mb.size()):
		same = same and (ma[i].name == mb[i].name or String(ma[i].name).begins_with("@")) and ma[i].material_override == mb[i].material_override and ma[i].material_overlay == mb[i].material_overlay \
				and ma[i].cast_shadow == mb[i].cast_shadow and ma[i].get_meta_list() == mb[i].get_meta_list() and ma[i].transform == mb[i].transform
		if ma[i].mesh == mb[i].mesh:
			continue
		same = same and ma[i].mesh.get_surface_count() == mb[i].mesh.get_surface_count() and ma[i].mesh.get_aabb().is_equal_approx(mb[i].mesh.get_aabb())
		for s in ma[i].mesh.get_surface_count():
			var x: Array = ma[i].mesh.surface_get_arrays(s)
			var y: Array = mb[i].mesh.surface_get_arrays(s)
			for what in Mesh.ARRAY_MAX:
				if what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
					same = same and x[what] == y[what]
				elif what != Mesh.ARRAY_COLOR:
					same = same and (x[what] == null) == (y[what] == null)
			for v in x[Mesh.ARRAY_COLOR].size():
				var p: Color = x[Mesh.ARRAY_COLOR][v]
				var q: Color = y[Mesh.ARRAY_COLOR][v]
				same = same and p.a == q.a
				if p == q:
					stayed[p] = true
				else:
					changed[p] = q
	return [changed, stayed, same]


func gold(c: Color) -> bool:
	return c.r > c.g * 1.2 and c.g > c.b * 1.5 and c.r > 0.35


func _pieces() -> void:
	var with := 0
	for kind: String in Pieces.KINDS:
		for look in maxi(Pieces.looks(kind).size(), 1):
			var words: String = HB.color_label(kind, look)
			var a: Node3D = Pieces.make(kind, look)
			if words == "":
				Pieces.paint(a, kind, look, RED)
				var b: Node3D = Pieces.make(kind, look)
				check((kind in PLAIN or (kind == "choir_stair" and look == 2)) and meshes(a).map(func(m): return m.mesh) == meshes(b).map(func(m): return m.mesh), "%s %d: no color, and none does anything" % [kind, look])
				a.free()
				b.free()
				continue
			var r: Node3D = Pieces.make(kind, look)
			Pieces.paint(r, kind, look, RED)
			var again: Node3D = Pieces.make(kind, look)
			Pieces.paint(again, kind, look, RED)
			var d := between(a, r)
			with += 1
			if [kind, look] in HIGH:   # (nothing green on it as it comes: only where it stands higher)
				check(d[2] and d[0].is_empty(), "%s %d, %s: nothing to color as it comes" % [kind, look, words])
				for n: Node3D in [a, r, again]:
					n.scale = Vector3(1, 2.3, 1)
				d = between(a, r)
			check(d[2] and not d[0].is_empty() and not d[0].keys().any(func(c: Color) -> bool: return gold(c) and Colors.own(kind, look).g < 0.5), "%s %d, %s: %d colors of it change, nothing else and no gilding" % [kind, look, words, d[0].size()])
			check(meshes(r).map(func(m): return m.mesh) == meshes(again).map(func(m): return m.mesh), "...and two of one color share their meshes")
			var own: Node3D = Pieces.make(kind, look)
			own.scale = a.scale
			Pieces.paint(own, kind, look, Colors.own(kind, look))
			var most := 0.0
			var o := between(a, own)
			for c: Color in o[0]:
				var e: Color = o[0][c]
				most = maxf(most, maxf(absf(c.r - e.r), maxf(absf(c.g - e.g), absf(c.b - e.b))) if absf(c.r - Colors.own(kind, look).r) < 0.004 and absf(c.g - Colors.own(kind, look).g) < 0.004 and absf(c.b - Colors.own(kind, look).b) < 0.004 else 0.0)
			check(most < 0.012, "...the color its picker starts from is its own (%.3f off)" % most)
			for n in [a, r, again, own]:
				n.free()
	check(with == 81, "%d of them take a color" % with)
	for id: String in Colors.PROPS:
		var a: Node3D = PropLib.make_visual(id)
		var r: Node3D = PropLib.make_visual(PropLib.with_color(id, "#" + RED.to_html(false)))
		var d := between(a, r)
		check(d[2] and not d[0].is_empty() and (gold(Colors.own(id)) or not d[0].keys().any(gold)) and d[1].keys().all(func(c: Color) -> bool: return gold(c) or (id == "restaurant/chair_stool" and c.b > 0.7)), "%s, %s: %d colors change, nothing else (%d of that cloth stay)" % [id, Colors.label(id), d[0].size(), d[1].size()])
		a.free()
		r.free()


# Made again at its size, first painted or first sized. And whatever comes with a size (velvet over a high doorway) has the color too.
func _sizes() -> void:
	for kind: String in Pieces.KINDS:
		for look in maxi(Pieces.looks(kind).size(), 1):
			if Colors.label(kind, look) == "":
				continue
			var left := {}
			for s: Vector3 in [Vector3.ONE, Vector3(1, 2.3, 1), Vector3(3, 1, 1), Vector3(2.5, 2.3, 1), Vector3(1.4, 0.6, 1.4)] if Pieces.fits(kind) else [Vector3.ONE]:
				var n: Node3D = Pieces.make(kind, look)
				n.scale = s
				Pieces.paint(n, kind, look, RED)
				for m in meshes(n):
					for i in m.mesh.get_surface_count():
						var cols = m.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
						for c: Color in cols if cols != null else []:
							for g: Color in [Colors.PEACOCK, Colors.DEEP, Colors.CLOTH, Colors.ORGAN, Color(0.055, 0.467, 0.49)]:
								if absf(c.r - g.r) < 0.004 and absf(c.g - g.g) < 0.004 and absf(c.b - g.b) < 0.004:
									left["%s at %s: %s" % [m.name, s, c.to_html(false)]] = true
				n.free()
			check(left.is_empty(), "%s %d: no peacock green left at any size (%s)" % [kind, look, left.keys()])
	for kind: String in Pieces.FITTED:
		var a: Node3D = Pieces.make(kind, 0)
		a.scale = Vector3(1.4, 1.1, 1.3)
		Pieces.paint(a, kind, 0, RED)
		var b: Node3D = Pieces.make(kind, 0)
		Pieces.paint(b, kind, 0, RED)
		b.scale = Vector3(1.4, 1.1, 1.3)
		var plain: Node3D = Pieces.make(kind, 0)
		plain.scale = Vector3(1.4, 1.1, 1.3)
		var d := between(plain, a)
		check(meshes(a).map(func(m): return m.mesh) == meshes(b).map(func(m): return m.mesh) and d[2] and not d[0].is_empty(), "%s keeps its color at another size" % kind)
		for n in [a, b, plain]:
			n.free()


func light(c: Color) -> float:
	var l := []
	for x: float in [c.r, c.g, c.b]:
		l.append(x / 12.92 if x <= 0.04045 else pow((x + 0.055) / 1.055, 2.4))
	return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2] + 0.05


func ratio(a: Color, b: Color) -> float:
	return maxf(light(a), light(b)) / minf(light(a), light(b))


# Every sign on every color: the board takes it, frames and screws stay, and the words have at least 4 : 1 to it (or what they always had);
# words that had to change have 7 : 1, or the most there is.
func _signs() -> void:
	for kind: String in SIGNS:
		var with := 0
		for look in HB.look_names(kind).size():
			var a: Node3D = HB.make(kind, look)
			if Colors.label(kind, look) == "":
				var n: Node3D = HB.make(kind, look)
				Pieces.paint(n, kind, look, RED)
				check(meshes(a).map(func(m): return m.mesh) == meshes(n).map(func(m): return m.mesh), "%s %d takes none" % [kind, look])
				a.free()
				n.free()
				continue
			with += 1
			var own := Colors.own(kind, look)
			var row: Array = Colors._row(kind, look)
			var bad := []
			var all_same := true
			var seen_ := 0
			for hex: String in BOARDS:
				var to := Color(hex)
				var b: Node3D = HB.make(kind, look)
				Pieces.paint(b, kind, look, to)
				var again: Node3D = HB.make(kind, look)
				Pieces.paint(again, kind, look, to)
				var d := between(a, b)
				all_same = all_same and d[2] and not d[0].is_empty() and meshes(b).map(func(m): return m.mesh) == meshes(again).map(func(m): return m.mesh)
				var ma := meshes(a)
				var mb := meshes(b)
				for i in ma.size():
					for bucket: String in row[3]:
						if not (String(ma[i].name) == bucket.to_pascal_case() or String(ma[i].name).ends_with(bucket)):
							continue
						var p: PackedColorArray = ma[i].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
						var q: PackedColorArray = mb[i].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
						var done := {}
						for v in p.size():
							if done.has(p[v]) or not (row[3][bucket].is_empty() or row[3][bucket].any(func(k: Color) -> bool: return Colors._is(p[v], k))):
								continue
							done[p[v]] = true
							seen_ += 1
							var enough := ratio(q[v], to) >= minf(4.0, ratio(p[v], own)) - 0.08   # (8 bits a color)
							if not enough or (q[v] != p[v] and ratio(q[v], to) < 6.9 and Color(q[v], 1.0) not in [Color.BLACK, Color.WHITE]):
								bad.append("%s on %s %.1f" % [q[v].to_html(false), hex, ratio(q[v], to)])
				b.free()
				again.free()
			check(all_same, "%s %d, %s: only colors change, and two of one color share their meshes" % [kind, look, Colors.label(kind, look)])
			check(bad.is_empty() and seen_ >= BOARDS.size(), "...what is on it can be read on all %d colors (%s)" % [BOARDS.size(), ", ".join(bad)])
			var o: Node3D = HB.make(kind, look)
			Pieces.paint(o, kind, look, own)
			var off := 0.0
			var od := between(a, o)
			for c: Color in od[0]:
				var e: Color = od[0][c]
				off = maxf(off, maxf(absf(c.r - e.r), maxf(absf(c.g - e.g), absf(c.b - e.b))))
			check(off < (0.06 if kind == "lf_sign" else 0.02), "...the color its picker starts from is its own (%.3f off)" % off)
			a.free()
			o.free()
		check(with == SIGNS[kind], "%s: %d looks take a color" % [kind, with])
	var tall: Node3D = HB.make("lf_sign", 0)
	Pieces.paint(tall, "lf_sign", 0, RED)
	tall.scale = Vector3(1, 1.5, 1)
	var first: Node3D = HB.make("lf_sign", 0)
	first.scale = Vector3(1, 1.5, 1)
	var bare: Node3D = HB.make("lf_sign", 0)
	bare.scale = Vector3(1, 1.5, 1)
	Pieces.paint(first, "lf_sign", 0, RED)
	check(meshes(tall).map(func(m): return m.mesh) == meshes(first).map(func(m): return m.mesh) and not between(bare, tall)[0].is_empty(), "a hanging sign on longer chains keeps its color")
	for n in [tall, first, bare]:
		n.free()


# The nine signs of the medieval street. Their boards (of the notice board: its paper) take the color; emblem, iron, post, rope, grass and stone
# are the very same meshes or the very same colors, and whatever a look lays over them is what lies on a plain one.
func _models() -> void:
	var ids: Array = Street.BUILDERS.keys().filter(func(id: String) -> bool: return Colors.has_model(id) and id != Colors.COACH)
	check(ids.size() == 9 and Colors.has_model(Colors.COACH) and Colors.label("village/wagon_hay") == "", "nine of the street's models and its coach are colored here, its other wagons as every other model")
	for id: String in ids:
		var words: String = Colors.label(id)
		var own := Colors.own(id)
		var row: Array = Colors._row(id)
		var a: Node3D = Models.make_structure(id)
		var plain: Node3D = Models.make_structure(id)
		check(meshes(a).map(func(m): return m.mesh) == meshes(plain).map(func(m): return m.mesh) and meshes(a).all(func(m): return m.mesh in Street.RM._cached(id, Street._draw.bind(id))[0].map(func(e): return e[1])), "%s without a color: the meshes as drawn" % id)
		plain.free()
		var kept := []      # (parts that change although no list has them)
		var bad := []
		var lettered := 0
		var same := true
		for hex: String in BOARDS:
			var to := Color(hex)
			var b: Node3D = Models.make_structure(id)
			Models.tint(b, to)
			var again: Node3D = Models.make_structure(id)
			Models.tint(again, to)
			var d := between(a, b)
			same = same and d[2] and not d[0].is_empty() and meshes(b).map(func(m): return m.mesh) == meshes(again).map(func(m): return m.mesh)
			var ma := meshes(a)
			var mb := meshes(b)
			for i in ma.size():
				var bucket := String(ma[i].name).trim_prefix("m_")
				if not row[2].has(bucket):
					if ma[i].mesh != mb[i].mesh:
						kept.append("%s on %s" % [bucket, hex])
					continue
				var p: PackedColorArray = ma[i].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				var q: PackedColorArray = mb[i].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				var done := {}
				for v in p.size():
					if done.has(p[v]):
						continue
					done[p[v]] = true
					if row.size() > 3 and row[3].has(bucket) and row[3][bucket].any(func(k: Color) -> bool: return Colors._is(p[v], k)):
						lettered += 1
						if ratio(q[v], to) < 3.92 or (q[v] != p[v] and ratio(q[v], to) < 6.9 and Color(q[v], 1.0) not in [Color.BLACK, Color.WHITE]):
							bad.append("%s on %s %.1f" % [q[v].to_html(false), hex, ratio(q[v], to)])
					elif bucket == "x_boards":
						var board := absf(p[v].a - (Village.TAKES if Village.GROUND.get(id.get_file().trim_prefix("sign_"), Color(0, 0, 0, Village.TAKES)).a < 0.7 else 0.83)) < 0.004
						if board == (p[v] == q[v]) and Color(p[v], 1.0) != to:
							kept.append("%s to %s" % [p[v].to_html(), q[v].to_html()])
			b.free()
			again.free()
		check(same and kept.is_empty(), "%s, %s: it changes on all %d colors, white and black too, and nothing else does (%s)" % [id, words, BOARDS.size(), ", ".join(kept.slice(0, 4))])
		if row.size() > 3:
			check(bad.is_empty() and lettered == BOARDS.size(), "...its words can be read on each (%s)" % ", ".join(bad))
		var o: Node3D = Models.make_structure(id)
		Models.tint(o, own)
		var off := 0.0
		var od := between(a, o)
		for c: Color in od[0]:
			var e: Color = od[0][c]
			off = maxf(off, maxf(absf(c.r - e.r), maxf(absf(c.g - e.g), absf(c.b - e.b))))
		check(off < (0.14 if id == "village/sign_crossroads" else 0.04), "...the color its picker starts from is its own (%.3f off)" % off)   # (the crossroads' boards are not all as gray)
		o.free()
		var looks_ok := true
		for q: bool in [true, false]:   # (without the grime: Low graphics)
			Models.set_grime(q)
			for look in 8:
				var x: Node3D = Models.make_structure(id, Vector3.ONE, look)
				var y: Node3D = Models.make_structure(id, Vector3.ONE, look)
				Models.tint(y, RED, look)
				var d := between(x, y)
				looks_ok = looks_ok and d[2] and not d[0].is_empty() and meshes(x).map(func(m): return m.visible) == meshes(y).map(func(m): return m.visible)
				x.free()
				y.free()
		Models.set_grime(true)
		check(looks_ok, "...in all eight looks what lies over it is what lies on a plain one")
		a.free()
	var line: Node3D = Models.make_row("village/sign_stake", Vector3(1.5, 1, 1), 5, 2, 3)
	Models.tint(line, RED, 3)
	var all := {}
	for m: MeshInstance3D in meshes(line):
		if m.name == "m_x_boards":
			all[m.mesh] = true
	check(line.get_child_count() == 10 and all.size() == 1, "ten stakes in a row share one colored mesh")
	line.free()
	var hay: Node3D = Models.make_structure("village/wagon_hay")
	Models.tint(hay, RED)
	check(meshes(hay).all(func(m): return m.material_overlay != null and Color(m.material_overlay.get_shader_parameter("tint")).is_equal_approx(RED)), "a wagon takes its color all over, as models do")
	hay.free()


func reddish(c: Color) -> bool:
	return c.r > c.g * 3.0 and c.r > c.b * 3.0


func bluish(c: Color) -> bool:
	return c.b > c.r * 1.35 and c.b > c.g * 1.15


# The noble coach: its red (woodwork, wheels, seat, curtains) and its blue panels change, all of both, and the panels stay the deeper shade.
# Gilt, lace, iron, straps, walnut, lanterns and glass are the very same meshes or colors.
func _coach() -> void:
	var id: String = Colors.COACH
	var a: Node3D = Models.make_structure(id)
	check(Colors.label(id) == "Paint color" and Colors.own(id).is_equal_approx(load("res://scripts/village_coach.gd").RED), "the coach has a Paint color, and its picker starts from its red")
	for hex: String in BOARDS:
		var to := Color(hex)
		var b: Node3D = Models.make_structure(id)
		Models.tint(b, to)
		var again: Node3D = Models.make_structure(id)
		Models.tint(again, to)
		var d := between(a, b)
		var parts := {}
		for i in meshes(a).size():
			if meshes(a)[i].mesh != meshes(b)[i].mesh:
				parts[String(meshes(a)[i].name).trim_prefix("m_")] = true
		var left: Array = d[1].keys().filter(func(c: Color) -> bool: return reddish(c) or (bluish(c) and c.b > 0.15))
		var wrong: Array = d[0].keys().filter(func(c: Color) -> bool: return not reddish(c) and not bluish(c) or gold(c))
		var hue := true
		var deeper := true
		for c: Color in d[0]:
			var e: Color = d[0][c]
			var k := Colors._top(c) / Colors._top(Colors.own(id))   # (as bright next to the new color as it was next to the red; the cloth is brighter than the paint, up to full)
			hue = hue and absf(e.r - minf(to.r * k, 1.0)) < 0.006 and absf(e.g - minf(to.g * k, 1.0)) < 0.006 and absf(e.b - minf(to.b * k, 1.0)) < 0.006
			deeper = deeper and (not bluish(c) or k < 0.75)
		check(d[2] and left.is_empty() and wrong.is_empty() and parts.keys().all(func(k: String) -> bool: return k in ["x_lacquer", "x_damask", "x_leather"]) and parts.size() == 3, "the coach on %s: all its red and blue change, nothing else (left %s, wrong %s, %s)" % [hex, left.slice(0, 3), wrong.slice(0, 3), parts.keys()])
		check(hue and deeper and meshes(b).map(func(m): return m.mesh) == meshes(again).map(func(m): return m.mesh), "...every part a shade of it, the panels a deeper one, and two such coaches share their meshes")
		b.free()
		again.free()
	var looks_ok := true
	for q: bool in [true, false]:
		Models.set_grime(q)
		for look in 8:
			var x: Node3D = Models.make_structure(id, Vector3.ONE, look)
			var y: Node3D = Models.make_structure(id, Vector3.ONE, look)
			Models.tint(y, Color("#2f8f3a"), look)
			var d := between(x, y)
			looks_ok = looks_ok and d[2] and not d[0].is_empty()
			x.free()
			y.free()
	Models.set_grime(true)
	check(looks_ok, "...in all eight looks what lies over it is what lies on a plain one")
	a.free()


# The enamel lamp: its shade, not the dark rim, the white inside, cord or bulb. It can be dimmed as well. The other two ceiling lamps have no color.
func _shade() -> void:
	var kind := "ceiling_enamel"
	var a: Node3D = HB.make(kind, 0)
	check(HB.color_label(kind) == "Shade color" and Colors.own(kind).is_equal_approx(load("res://scripts/ceiling_lamps.gd").TEAL), "the enamel lamp has a Shade color, and its picker starts from its teal")
	check(["chandelier_wheel", "ceiling_globes", "holy_chandelier"].all(func(k: String) -> bool: return HB.color_label(k) == ""), "...the other lamps have none")
	for hex: String in BOARDS:
		var b: Node3D = HB.make(kind, 0)
		Pieces.paint(b, kind, 0, Color(hex))
		var d := between(a, b)
		var parts := []
		for i in meshes(a).size():
			if meshes(a)[i].mesh != meshes(b)[i].mesh:
				parts.append(String(meshes(a)[i].name))
		check(d[2] and parts == ["Enamel"] and d[0].values().all(func(c: Color) -> bool: return Colors._is(c, Color(hex))) and d[1].size() == 1, "the enamel lamp on %s: its shade is that color, its rim stays dark (%s)" % [hex, parts])
		b.free()
	var dim: Node3D = HB.make(kind, 0)
	Pieces.paint(dim, kind, 0, RED)
	var lit := meshes(dim).map(func(m): return m.mesh)
	load("res://scripts/light_dim.gd").apply_piece(dim, {"type": "building", "kind": kind, "bright": 5})
	check(meshes(dim).map(func(m): return m.mesh) == lit and is_equal_approx(dim.find_child("Lamp", true, false).base, a.find_child("Lamp", true, false).base * 0.5), "...and a red one at half its brightness is still red")
	dim.free()
	a.free()


func _maps() -> void:
	var bad := ["", "red", "#12", "#gggggg", "#ffffff; drop", "res://main.tscn", 5, 1.5, null, true, [1, 2], {"r": 1}, "#" + "f".repeat(5000)]
	for c in bad:
		var m: Dictionary = MapData.clean({"pieces": [{"type": "building", "kind": "choir_seats", "pos": [0, 0, 0], "color": c}, {"type": "prop", "prop": "choir_chair", "pos": [2, 0, 0], "color": c}]})
		var kept: Array = m["pieces"].filter(func(p): return p["type"] in ["building", "prop"])
		check(kept.size() == 2 and not kept[0].has("color") and not kept[1].has("color") and PropLib.placed(kept[1]) == "choir_chair", "%s is no color: its own" % str(c).left(20))
	var ok: Dictionary = MapData.clean({"pieces": [{"type": "building", "kind": "choir_wall", "look": 3, "pos": [0, 0, 0], "color": "#A01020ff", "size": [1.5, 1, 1]}, {"type": "building", "kind": "choir_loft", "pos": [0, 0, 5], "color": "#a01020"},
			{"type": "building", "kind": "choir_stair", "look": 2, "pos": [0, 0, 9], "color": "#a01020"}, {"type": "prop", "prop": "choir_chair", "pos": [2, 0, 0], "color": "#a01020", "scale": 1.5, "fixed": true}]})
	var p: Array = ok["pieces"]
	check(p[0]["color"] == "#a01020" and not p[1].has("color") and not p[2].has("color") and p[3]["color"] == "#a01020", "a color is kept where there is something to color")
	check(MapData.from_text(MapData.to_text(ok))["pieces"].map(func(q): return q.get("color", "")) == p.map(func(q): return q.get("color", "")), "...and by a map's file")
	check(PropLib.placed(p[3]).begins_with("choir_chair@") and PropLib.placed(p[3]).ends_with("^a01020!"), "a chair is a kind of its own: " + PropLib.placed(p[3]))
	check(PropLib.with_color("choir_chair", "#ffffff") == "choir_chair^ffffff", "white is a color too")
	var more: Array = MapData.clean({"pieces": [{"type": "building", "kind": "choir_sign", "look": 18, "pos": [0, 0, 0], "color": "#A01020"}, {"type": "building", "kind": "sale_sign", "look": 17, "pos": [0, 0, 5], "color": "#a01020"},
			{"type": "building", "kind": "wd_sign", "look": 0, "pos": [0, 0, 9], "color": "#a01020"}, {"type": "building", "kind": "tn_sign", "look": 1, "pos": [0, 0, 12], "color": "#a01020"}, {"type": "building", "kind": "lf_sign", "look": 12, "pos": [0, 0, 15], "color": "red; x"},
			{"type": "prop", "prop": "bench", "pos": [2, 0, 0], "color": "#a01020"}, {"type": "prop", "prop": "med_workbench", "pos": [5, 0, 0], "color": "#a01020"}]})["pieces"].filter(func(q): return q["type"] in ["building", "prop"])
	check(more.map(func(q): return q.get("color", "")) == ["#a01020", "#a01020", "", "", "", "#a01020", ""] and more[0]["look"] == 18 and more[1]["look"] == 17, "a sign keeps its color, the neon one and a painting have none")
	check(PropLib.placed(more[5]) == "bench^a01020" and PropLib.placed(more[6]) == "med_workbench", "...and a bench is a kind of its own")
	var signs := {"pieces": []}
	for c in ["#A01020", "#ffffff", "#000000", "red", 7, null]:
		signs["pieces"].append({"type": "model", "model": "village/sign_notice", "pos": [signs["pieces"].size() * 3, 0, 0], "color": c, "look": 6, "repeat": 4})
	var told: Array = MapData.from_text(MapData.to_text(MapData.clean(signs)))["pieces"].filter(func(q): return q["type"] == "model")
	check(told.map(func(q): return q.get("color", "")) == ["#a01020", "#ffffff", "#000000", "", "", ""] and told[0]["look"] == 6 and told[0]["repeat"] == 4, "a medieval sign keeps its color, white too, and what is no color is none")
	var new := {"pieces": []}
	for c in ["#2F8F3A", "#ffffff", "red", 7]:
		new["pieces"].append({"type": "model", "model": Colors.COACH, "pos": [new["pieces"].size() * 6, 0, 0], "color": c})
		new["pieces"].append({"type": "building", "kind": "ceiling_enamel", "pos": [new["pieces"].size() * 6, 2, 0], "color": c, "bright": 5})
	new["pieces"].append({"type": "building", "kind": "ceiling_globes", "pos": [60, 2, 0], "color": "#2f8f3a"})
	var kept: Array = MapData.from_text(MapData.to_text(MapData.clean(new)))["pieces"].filter(func(q): return q["type"] in ["model", "building"])
	check(kept.map(func(q): return q.get("color", "")) == ["#2f8f3a", "#2f8f3a", "#ffffff", "#ffffff", "", "", "", "", ""] and kept[1]["bright"] == 5, "a coach and an enamel lamp keep their colors, a lamp its brightness too; the glass globes have none")
	var before: Dictionary = MapData.load_file("res://maps/choir_practice.json")
	check(before["pieces"].all(func(q): return not q.has("color") or q["type"] in ["block", "light"]), "the map Choir Practice has no colored piece")


func _creative() -> void:
	main.open_editor()
	await frames(5)
	var ed = main.editor
	ed.enter(MapData.clean({"name": "Colors", "pieces": []}))
	var a: int = ed.place("prop:choir_chair", Vector3(2, 0, 2))
	var b: int = ed.place("prop:choir_chair", Vector3(4, 0, 2))
	var c: int = ed.place("building:choir_seats", Vector3(0, 0, 6))
	var loft: int = ed.place("building:choir_loft", Vector3(0, 0, -9))
	var w: int = ed.place("building:choir_wall", Vector3(0, 0, 12))
	ed.placing = ""
	ed.select(a)
	check(ed._rows["color"].visible and ed._color_label.text == "Cushion color" and ed._color_pick.color.is_equal_approx(Colors.own("choir_chair")) and ed._color_own.disabled, "a gilt chair has a Color row: its cushion")
	ed.members = [b]
	ed._color_pick.color_changed.emit(RED)
	var hex := "#" + RED.to_html(false)
	check(ed.piece(a).get("color", "") == hex and ed.piece(b).get("color", "") == hex and not ed._color_own.disabled, "...it colors every chair selected")
	ed._color_own.pressed.emit()
	check(not ed.piece(a).has("color") and not ed.piece(b).has("color"), "...the x beside it puts back their own")
	ed.undo()
	check(ed.piece(a).get("color", "") == hex, "...and Ctrl+Z the color")
	ed.select(c)
	check(ed._rows["color"].visible and ed._color_label.text == "Seat color", "the theater seats have one")
	ed._color_pick.color_changed.emit(RED)
	ed.copy_selected()
	ed.paste() if ed.has_method("paste") else ed._key(_ctrl(KEY_V))
	ed._put_copy(Vector3(8, 0, 6))
	check(ed.selected != c and ed.piece(ed.selected).get("color", "") == hex, "...a copy has the color")
	ed.select(w)
	check(ed._color_label.text == "Velvet color", "a wall of the house: Velvet color")
	ed.set_value(w, "look", 3)
	check(ed._color_label.text == "Felt color", "...in the practice room's felt: Felt color")
	ed.select(loft)
	check(not ed._rows["color"].visible, "the organ loft, all bare wood, has none")
	var stool: int = ed.place("prop:dungeon/stool", Vector3(-6, 0, 2))
	var sign_: int = ed.place("building:choir_sign", Vector3(-6, 0, 6))
	ed.placing = ""
	ed.select(stool)
	check(ed._rows["color"].visible and ed._color_label.text == "Wood color" and ed._color_pick.color.is_equal_approx(Colors.own("dungeon/stool")) and ed._color_own.visible and ed._color_own.disabled, "a plain stool has a Color row: its wood")
	ed._color_pick.color_changed.emit(RED)
	check(ed.piece(stool).get("color", "") == hex, "...it takes the color")
	ed._color_own.pressed.emit()
	check(not ed.piece(stool).has("color"), "...and gives it back")
	ed.select(sign_)
	check(ed._rows["color"].visible and ed._color_label.text == "Enamel color" and ed._color_pick.color.is_equal_approx(Colors.own("choir_sign")), "the big sign has one: its enamel")
	ed._color_pick.color_changed.emit(RED)
	ed.set_value(sign_, "look", 1)
	check(ed._color_label.text == "Paper color" and ed.piece(sign_).get("color", "") == hex, "...a playbill: its paper")
	ed._color_own.pressed.emit()
	check(not ed.piece(sign_).has("color") and ed._color_pick.color.is_equal_approx(Colors.own("choir_sign", 1)), "...and back to its own")
	var trade: int = ed.place("model:village/sign_tavern", Vector3(-6, 0, 10))
	var hay: int = ed.place("model:village/wagon_hay", Vector3(-12, 0, 10))
	ed.placing = ""
	ed.select(trade)
	var bare := meshes(ed.nodes[trade]).map(func(m): return m.mesh)
	check(ed._rows["color"].visible and ed._color_label.text == "Board color" and ed._color_own.visible and ed._color_own.disabled and ed._color_pick.color.is_equal_approx(Colors.own("village/sign_tavern")), "a medieval trade sign has a Color row: its board")
	for look in [0, 3]:
		ed.set_value(trade, "look", look)
		ed._color_pick.color_changed.emit(RED)
		ed.select(trade)
		var n: Node3D = main._piece_node(ed.piece(trade), {})
		check(ed.piece(trade).get("color", "") == hex and not ed._color_own.disabled and meshes(ed.nodes[trade]).map(func(m): return [m.mesh, m.material_overlay]) == meshes(n).map(func(m): return [m.mesh, m.material_overlay])
				and meshes(n).map(func(m): return m.mesh) != bare, "...it takes one in look %d, and a round shows it as Creative does" % look)
		n.free()
		ed._color_own.pressed.emit()
		check(not ed.piece(trade).has("color") and meshes(ed.nodes[trade]).map(func(m): return m.mesh) == bare, "...and the x gives back its own, mesh for mesh")
	ed._color_pick.color_changed.emit(Color.WHITE)
	check(ed.piece(trade).get("color", "") == "#ffffff" and meshes(ed.nodes[trade]).map(func(m): return m.mesh) != bare, "...white is a color too")
	ed.undo()
	check(not ed.piece(trade).has("color") and meshes(ed.nodes[trade]).map(func(m): return m.mesh) == bare, "...and Ctrl+Z")
	var notice: int = ed.place("model:village/sign_notice", Vector3(-6, 0, 14))
	ed.placing = ""
	ed.select(notice)
	check(ed._color_label.text == "Paper color", "the notice board: its paper")
	for e: Array in [["model:village/wagon_coach", "Paint color", Colors.COACH, Vector3(-14, 0, 18)], ["building:ceiling_enamel", "Shade color", "ceiling_enamel", Vector3(-6, 2, 18)]]:
		var i: int = ed.place(e[0], e[3])
		ed.placing = ""
		ed.select(i)
		var plain := meshes(ed.nodes[i]).map(func(m): return m.mesh)
		check(ed._rows["color"].visible and ed._color_label.text == e[1] and ed._color_own.visible and ed._color_own.disabled and ed._color_pick.color.is_equal_approx(Colors.own(e[2])), "%s has a Color row: %s" % [e[2], e[1]])
		ed._color_pick.color_changed.emit(RED)
		var n: Node3D = main._piece_node(ed.piece(i), {})
		var shown := meshes(n).map(func(m): return m.mesh)
		check(ed.piece(i).get("color", "") == hex and shown == meshes(ed.nodes[i]).map(func(m): return m.mesh) and shown != plain, "...it takes one, and a round shows it as Creative does")
		n.free()
		ed._color_own.pressed.emit()
		check(not ed.piece(i).has("color") and meshes(ed.nodes[i]).map(func(m): return m.mesh) == plain, "...and the x gives back its own")
	ed.select(hay)
	check(ed._rows["color"].visible and ed._color_label.text == "Color" and not ed._color_own.visible and ed._color_pick.color == Color.WHITE, "a hay wagon has the plain Color of every model")
	_turned(ed, hex)
	ed.sleep()
	main.close_editor() if main.has_method("close_editor") else null
	await frames(3)


# Put down by a builder who looks at it from the north, and then colored: its front to him (piece_fronts.gd), a wall as walls always came. The
# copy is the same, and so is what everybody else's game makes of what is sent.
func _turned(ed, hex: String) -> void:
	ed.camera.position = Vector3(20, 3, 10)
	ed.camera.look_at(Vector3(20, 0, 20))
	for e: Array in [["prop:choir_chair", 180.0], ["prop:rocking_chair", 180.0], ["prop:med_throne", 180.0], ["building:choir_seats", 180.0], ["building:choir_stage", 180.0], ["building:choir_curtain", 180.0], ["building:choir_doors", 180.0], ["building:choir_wall", 0.0],
			["prop:dungeon/stool", 0.0], ["prop:bench", 180.0], ["prop:halloween/bench", 180.0], ["prop:city/bench", 180.0], ["building:choir_sign", 180.0], ["building:sale_sign", 180.0], ["building:lf_sign", 180.0],
			["model:village/sign_crossroads", 180.0], ["model:village/sign_notice", 180.0], ["model:village/sign_stake", 180.0], ["model:village/sign_smith", 180.0]]:
		ed._arm(e[0])
		var i: int = ed.place(e[0], Vector3(20, 0, 20))
		ed.placing = ""
		ed.set_value(i, "color", hex)
		var p: Dictionary = ed.piece(i)
		check(p.get("color", "") == hex and absf(angle_difference(MapData.rot_rad(p).y, deg_to_rad(e[1]))) < 0.001, "%s from the north: in its color, turned %d degrees" % [e[0], roundi(rad_to_deg(MapData.rot_rad(p).y))])
		ed.select(i)
		ed.copy_selected()
		ed._put_copy(Vector3(26, 0, 20))
		var q: Dictionary = ed.piece(ed.selected)
		check(ed.selected != i and q.get("color", "") == hex and q.get("rot", []) == p.get("rot", []), "...and its copy the same")
		var sent: Dictionary = MapData.clean(JSON.parse_string(JSON.stringify({"pieces": [p]})))["pieces"].filter(func(x): return x["type"] == p["type"])[0]
		var there: Node3D = main._piece_node(sent, {}) if p["type"] != "prop" else PropLib.make_visual(PropLib.placed(sent))
		var a := meshes(there).map(func(m): return m.mesh)
		var b := meshes(ed.nodes[i]).map(func(m): return m.mesh)
		check(sent.get("rot", []) == p.get("rot", []) and not a.is_empty() and a.all(func(m): return m in b), "...and so has everybody else it (%d meshes)" % a.size())
		there.free()


func _ctrl(k: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.ctrl_pressed = true
	ev.pressed = true
	return ev


# Everything that decides how it is drawn, part by part.
func looks(root_: Node3D) -> Array:
	var out := []
	for m: MeshInstance3D in meshes(root_):
		var at := Transform3D.IDENTITY
		var n: Node3D = m
		while n != root_:
			at = n.transform * at
			n = n.get_parent_node_3d()
		out.append(["" if String(m.name).begins_with("@") else String(m.name), m.mesh, m.material_override, m.material_overlay, m.cast_shadow, m.visibility_range_end, m.visibility_range_begin, m.lod_bias, m.layers, m.transparency, m.visible, at])
	return out


func _disguises() -> void:
	for q in [2, 1, 0]:
		main.graphics.set_quality(q) if main.graphics.has_method("set_quality") else main.graphics.apply(q)
		await frames(2)
		for id: String in Colors.PROPS:
			var t: String = PropLib.placed({"type": "prop", "prop": id, "color": "#" + RED.to_html(false)})
			var r := real(t, Vector3(0, 0, -12))
			var b := bot(t, Vector3(0, 0, 0))
			await hide_as(t, Vector3(0, 0, 12))
			as_others_see()
			var want := looks(r.get_child(0))
			var other: Node3D = _other._visual
			check(want.size() > 0 and want == looks(b.visual) and want == looks(player._prop_visual()) and want == looks(other), "%s, graphics %d: a bot, a player and he on another screen are drawn as the real one" % [t, q])
			check(player.possessed_type == t and _other.form == t, "...of the same kind")
			await clear([r, b, player])
