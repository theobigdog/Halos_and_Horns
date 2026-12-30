# What the coffee shop's, the market's and the carnival's props share (Dec 27): how one is put together out of its parts, the pen they
# are drawn with, their printed sheet, their few shaders, and the one door the game goes through (has, act, make, pose...), so the
# shared files name this file alone. A set is a file of numbers and moves (SETS) and one of shapes, read when the first is built.
#
# Parts: a bucket "x_steel:Lever" belongs to the part Lever, a node of its own (Act_Lever) that pose() moves. k["@Lever"]: where it is
# as built; k["!Lever"]: hidden as built. Whatever moves on E is a sum of the seconds since the press (pose) or of how far a toggle is
# (toggle), and ends exactly as built: a disguise and the real thing cannot differ. What moves by itself does it in its shader, by the clock.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const DG = preload("res://scripts/display_goods.gd")

const SETS := {
	"coffee_": preload("res://scripts/coffee_props.gd"),
	"market_": preload("res://scripts/market_props.gd"),
	"carnival_": preload("res://scripts/carnival_props.gd"),
	"camera_": preload("res://scripts/camera_props.gd"),   # (Dec 28)
	"cutout_": preload("res://scripts/cutout_props.gd"),   # (Dec 29)
}
const PRINT := "res://assets/textures/shop/print.png"   # (tools/make_shop_print.py draws it)

static var _cache := {}
static var _mats := {}


static func kit(id: String) -> GDScript:
	return SETS.get(id.left(id.find("_") + 1))


static func has(id: String) -> bool:
	var g := kit(id)
	return g != null and g.SPECS.has(id.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0))


static func scale_of(id: String) -> float:
	return kit(id).SCALE.get(id, 1.0)


static func act(id: String) -> String:   # (each has a move of its own, called what it is called)
	return id


static func ids() -> Array:
	var out := []
	for g: GDScript in SETS.values():
		out.append_array(g.SPECS.keys())
	return out


static func cats(id: String) -> Array:
	return (kit(id).SPECS[id][2] as Array).duplicate() if has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in ids():
		var sp: Array = kit(id).SPECS[id]
		var s: Vector3 = sp[1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		var d := {"shape": "box", "size": s, "label": sp[0], "cat": sp[2][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		if sp[3]:   # (a round one: its radius)
			d.erase("size")
			d.merge({"shape": "cylinder", "radius": s.x * 0.5, "height": s.y}, true)
		out[id] = d
	return out


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		_cache[id] = _put_together(id)
	var c: Array = _cache[id]
	var root := Node3D.new()
	var sized := Node3D.new()   # (drawn life size; some are shown larger, or nobody could see or hit them: SCALE)
	sized.scale = Vector3.ONE * scale_of(id)
	root.add_child(sized)
	var body := Node3D.new()
	body.name = "Act_Body"
	body.position = c[1]
	sized.add_child(body)
	var nodes := {"Body": body}
	for part: String in c[2]:
		var n := Node3D.new()
		n.name = "Act_" + part
		n.transform = c[2][part][0]
		n.visible = not c[2][part][1]
		body.add_child(n)
		nodes[part] = n
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = "m_%s_%s" % [e[1], e[0]]
		mi.mesh = e[2]
		mi.material_override = material(e[0])
		FK.dress(mi, e[0])
		if String(e[0]).begins_with("fx_") and not FX[e[0]]["code"] in ["SKIN", "FK", "LAMP", "BALL", "WATER", "WOOD"]:   # (its shader moves it past its own box)
			mi.extra_cull_margin = 0.8
			mi.set_meta("no_grime", true)
			if FX[e[0]].has("soft"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(nodes[e[1]] as Node3D).add_child(mi)
	return root


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, hidden?]}, size
static func _put_together(id: String) -> Array:
	var p := Pen.new()
	kit(id).shapes().build(id, p)
	var k := p.k
	var out := []
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] != "@" and b[0] != "!":
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b.get_slice(":", 0), b.get_slice(":", 1) if ":" in b else "Body", mesh])
	var box := AABB()
	var first := true
	var at := {}
	for e: Array in out:
		var hidden: bool = k.has("!" + e[1])
		var xf: Transform3D = k.get("@" + e[1], Transform3D())
		if e[1] != "Body":
			at[e[1]] = [xf, hidden]
		if hidden or String(e[0]).begins_with("fx_wisp"):   # (steam is not in anybody's way)
			continue
		for v in (e[2] as ArrayMesh).get_faces():
			box = AABB(xf * v, Vector3.ZERO) if first else box.expand(xf * v)
			first = false
	var mid := Vector3.ZERO if kit(id).SPECS[id][3] else box.get_center()   # (a round one stands on its own middle, whatever sticks out)
	return [out, -Vector3(mid.x, box.position.y, mid.z), at, box.size * scale_of(id)]


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- E

static func time(kind: String) -> float:
	return kit(kind).TIME[kind] if has(kind) else 0.0


static func toggles(kind: String) -> Array:   # (what it is called at 1, as built, and at 0; none: it plays once)
	return kit(kind).TOGGLES.get(kind, []) if has(kind) else []


static func verb(kind: String) -> String:
	return kit(kind).VERBS[kind]


# What prop_animator.gd asks of every set (TIME[kind], SPECS[id][1]); all sets' together.
static var TIME := _all("TIME")
static var SPECS := _all("SPECS")


static func _all(what: String) -> Dictionary:
	var out := {}
	for g: GDScript in SETS.values():
		out.merge(g.get_script_constant_map()[what])
	return out


# [[when, sound (prop_anim_sounds.gd), dB], ...] (`n`: the how-manieth press it is, for what has turns)
static func sounds(kind: String, n := 1) -> Array:
	return kit(kind).said(kind, n) if turns(kind) > 1 else kit(kind).SOUNDS.get(kind, [])


# How many presses it takes till it does the same again (Dec 29: the cutouts), and the press after the nth of one that chooses: power_links.gd.
static func turns(kind: String) -> int:
	return kit(kind).turns(kind) if kind.begins_with("cutout_") and has(kind) else 1


static func another(kind: String, n: int) -> int:
	return kit(kind).another(kind, n) if turns(kind) > 1 else n + 1


# The same for a toggle, `opening` (going back to how it was built) or not; when: 0..1 of its time.
static func toggle_sounds(kind: String, _opening: bool) -> Array:
	return kit(kind).SOUNDS.get(kind, [])


static func ease_of(_kind: String, _opening: bool, x: float) -> float:
	return x


static func toggle(id: String, acts: Dictionary, u: float) -> void:
	home(acts)
	kit(id).toggle(id, acts, u)


static func pose(id: String, acts: Dictionary, t: float) -> void:
	home(acts)
	if t > 0.0 and t < float(TIME[id]):
		kit(id).pose(id, acts, t)


static func home(acts: Dictionary) -> void:
	for n: String in acts:
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest", nd.transform)
		nd.visible = nd.get_meta("shown", true)
	for e: Array in (acts["Body"] as Node3D).get_meta("fx", {}).values():
		(e[0] as ShaderMaterial).set_shader_parameter(e[1], e[2])


# A part moved from where it is as built: `by` in its own axes.
static func move(acts: Dictionary, part: String, by: Transform3D) -> void:
	var nd: Node3D = acts[part]
	nd.transform = (nd.get_meta("rest") as Transform3D) * by


static func turned(axis: Vector3, a: float, at := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(axis, a), at)


static func hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


static func there_and_back(t: float, a: float, b: float, c: float, d: float) -> float:   # (0, up a..b, held, down c..d)
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))


# Shaken at `at` and coming to rest: still before it, and nothing by `end`.
static func ring(t: float, at: float, hz: float, dies: float, end: float) -> float:
	return 0.0 if t <= at else sin((t - at) * TAU * hz) * exp(-(t - at) * dies) * (1.0 - smoothstep(end - 0.25, end, t))


# How far on an effect is (`rest`: where it is when nothing goes on): its uniform, on a material of this one's own from its first press.
static func fx(acts: Dictionary, part: String, v: float, uniform_name := "t", rest := -1.0) -> void:
	var used: Dictionary = (acts["Body"] as Node3D).get_meta("fx", {})
	if used.is_empty():
		(acts["Body"] as Node3D).set_meta("fx", used)
	for mi: Node in (acts[part] as Node3D).get_children():
		if not mi is MeshInstance3D or not String(mi.name).begins_with("m_%s_fx_" % part):
			continue
		if not used.has(mi):
			mi.material_override = (mi.material_override as ShaderMaterial).duplicate()
			used[mi] = [mi.material_override, uniform_name, rest]
		(mi.material_override as ShaderMaterial).set_shader_parameter(uniform_name, v)


# ---------------------------------------------------------------- the materials: by name alone (map_cache.gd)

# What a name starting with fx_ is made of: its code, its numbers; `soft`: it throws no shadow.
const FX := {
	"fx_wisp": {"code": "PUFF", "soft": true, "idle": 1.0, "rise": 0.2, "wide": 1.0},      # a wisp of steam that is always there
	"fx_steam": {"code": "PUFF", "soft": true, "idle": 0.0, "rise": 0.34, "wide": 1.0},     # a burst of it
	"fx_beans": {"code": "FLY", "kind": 1, "gloss": 0.55, "spin": 9.0},                       # beans whirled round in a hopper
	"fx_toss": {"code": "FLY", "kind": 0, "gloss": 0.5, "high": 0.26, "flight": 0.62, "spread": 0.55, "spin": 11.0},   # beans thrown up, which land where they lie
	"fx_latte": {"code": "LATTE"},
	# (Dec 27, the market's: skins the kit had none of)
	"fx_peel": {"code": "SKIN", "kind": 0}, "fx_waxy": {"code": "SKIN", "kind": 1}, "fx_corn": {"code": "SKIN", "kind": 2}, "fx_shell": {"code": "SKIN", "kind": 3},
	"fx_scales": {"code": "SKIN", "kind": 4}, "fx_seeds": {"code": "SKIN", "kind": 5},
	"fx_pop": {"code": "FLY", "kind": 0, "gloss": 0.15, "high": 0.52, "flight": 0.85, "spread": 0.5, "spin": 9.0},   # popcorn out of a crate, gone where it came from
	"fx_spice": {"code": "PUFF", "soft": true, "idle": 0.0, "rise": 0.26, "wide": 1.6, "gap": 0.3},   # a cloud of spice
	# (the carnival's)
	"fx_plush": {"code": "FK", "mode": 139}, "fx_floss": {"code": "FK", "mode": 139}, "fx_kernel": {"code": "SKIN", "kind": 6},
	"fx_popcorn": {"code": "FLY", "kind": 0, "gloss": 0.15, "from": 1.0, "src": Vector3(0, 0.605, 0), "high": 0.045, "flight": 0.55, "spread": 1.7, "spin": 8.0},   # out of the kettle onto the heap
	"fx_sugar": {"code": "FLY", "kind": 1, "gloss": 0.3, "spin": 6.0}, "fx_drops": {"code": "FLY", "kind": 0, "gloss": 1.0, "high": 0.13, "flight": 0.5, "spread": 0.16, "spin": 4.0},
	"fx_flakes": {"code": "FLY", "kind": 0, "gloss": 0.2, "from": 1.0, "src": Vector3(0, 0.302, 0.07), "high": 0.0, "flight": 0.24, "spread": 1.85, "spin": 5.0},
	"fx_balloon": {"code": "DRIFT", "kind": 0, "tall": 1.2, "amp": 0.055, "glow": 0.30}, "fx_string": {"code": "DRIFT", "kind": 0, "tall": 1.2, "amp": 0.055},
	"fx_weed": {"code": "DRIFT", "kind": 0, "base": 0.05, "tall": 0.12, "amp": 0.007}, "fx_goldie": {"code": "DRIFT", "kind": 2},
	"fx_duck_0": {"code": "DRIFT", "kind": 1, "phase": 0.0}, "fx_duck_1": {"code": "DRIFT", "kind": 1, "phase": 1.3}, "fx_duck_2": {"code": "DRIFT", "kind": 1, "phase": 2.6},
	"fx_duck_3": {"code": "DRIFT", "kind": 1, "phase": 3.9}, "fx_duck_4": {"code": "DRIFT", "kind": 1, "phase": 5.2},
	"fx_water": {"code": "WATER"}, "fx_pond": {"code": "POND", "soft": true}, "fx_bulb": {"code": "LAMP"}, "fx_ball": {"code": "BALL"},
	"fx_flash": {"code": "FLASH", "soft": true}, "fx_photo": {"code": "PHOTO"},   # (Dec 28: camera_props.gd)
	"fx_cut_oak": {"code": "WOOD", "oak": 1.0}, "fx_cut_ply": {"code": "WOOD", "oak": 0.0},   # (Dec 29: cutout_props_shaders.gd)
}

static func material(bucket: String) -> Material:
	if DG.owns(bucket):
		return DG.material(bucket)
	if not (bucket in ["shop_print", "shop_paper"] or bucket.begins_with("fx_")):
		return FK.material(bucket)
	if _mats.has(bucket):
		return _mats[bucket]
	var m := ShaderMaterial.new()
	if bucket in ["shop_print", "shop_paper"]:   # (shop_paper: the same with nothing on it, its color the corners' own)
		m.shader = FK.shader(22, true)   # (paper: both its sides)
		m.set_shader_parameter("mode", 22)
		if bucket == "shop_print":
			m.set_shader_parameter("sheet", load(PRINT))
	else:
		var d: Dictionary = FX[bucket]
		if d["code"] == "WOOD":
			m.shader = load("res://scripts/shader_ahead.gd").of(load("res://scripts/cutout_props_shaders.gd").code())
			load("res://scripts/cutout_props_shaders.gd").pictures(m)
		else:
			m.shader = FK.shader(d["mode"]) if d["code"] == "FK" else load("res://scripts/shader_ahead.gd").of(load("res://scripts/coffee_props_shaders.gd").get(d["code"]).replace("NOISE", load("res://scripts/fine_shaders.gd").NOISE))
		for key: String in d:
			if key != "code" and key != "soft":
				m.set_shader_parameter(key, d[key])
		if d.has("soft"):
			m.render_priority = 2   # (after the glass before it)
	_mats[bucket] = m
	return m


# For fx_warmup.gd: one of each shader.
static func materials() -> Array:
	var out := [material("shop_print")]
	for b: String in FX:
		out.append(material(b))
	return out


# ---------------------------------------------------------------- the pen

class Pen:
	const FK = preload("res://scripts/fine_kit.gd")
	var k := {}
	var part := ""
	var xf := Transform3D()   # everything is drawn through it
	var _n := 0

	func on(name: String, at = Vector3.ZERO, hidden := false) -> void:   # (what follows is this part's, in its own axes; "" the body's)
		part = name
		xf = Transform3D()
		if name != "":
			k["@" + name] = at if at is Transform3D else Transform3D(Basis(), at)
			if hidden:
				k["!" + name] = true

	func b(bucket: String) -> SurfaceTool:
		return FK.s(k, bucket if part == "" else bucket + ":" + part)

	func num() -> float:   # (a number of its own for each thing drawn, the same every time)
		_n += 1
		return fposmod(_n * 0.6180339, 1.0)

	static func at(q) -> Transform3D:
		return q if q is Transform3D else Transform3D(Basis(), q)

	func draw(bucket: String, q, make: Callable) -> void:
		FK.into(b(bucket), xf * at(q), make)

	# Turned on a lathe round its own y: prof [[r, y, color?, sharp?], ...] up the outside, then down the inside.
	func lathe(bucket: String, q, prof: Array, n := 24, col := Color.WHITE, rad := Callable()) -> void:
		var pr := prof.duplicate(true)
		if pr[0].size() < 3:
			pr[0].append(col)
		var sd := num()
		draw(bucket, q, func(st: SurfaceTool) -> void: FK.turn(st, pr, n, sd, rad))

	func disc(bucket: String, q, r: float, col: Color, n := 24, up := true, dome := 0.0) -> void:
		var sd := num()
		draw(bucket, q, func(st: SurfaceTool) -> void: FK.disc(st, r, 0.0, col, n, up, sd, Callable(), dome))

	# A soft-cornered block.
	func block(bucket: String, q, size: Vector3, r: float, col, n := 3) -> void:
		var sd := num()
		draw(bucket, q, func(st: SurfaceTool) -> void: FK.chunk(st, Vector3.ZERO, size, r, col, Basis(), sd, n))

	func egg(bucket: String, q, r: Vector3, col, lat := 8, lon := 12, lump := Callable()) -> void:
		var sd := num()
		draw(bucket, q, func(st: SurfaceTool) -> void: FK.egg(st, r, col, lat, lon, sd, lump))

	func tube(bucket: String, pts: Array, r, col, n := 8, caps := true) -> void:
		var rs := []
		for i in pts.size():
			rs.append(r[i] if r is Array else r)
		var sd := num()
		draw(bucket, Transform3D(), func(st: SurfaceTool) -> void: FK.sweep(st, pts, rs, col, n, sd, Vector3.RIGHT, caps))

	# A smooth line through a few points.
	static func bend(pts: Array, n := 5) -> Array:
		var out := []
		var m := pts.size()
		for i in m - 1:
			for j in n:
				out.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, m - 1)], float(j) / n))
		out.append(pts[m - 1])
		return out

	func hoop(bucket: String, q, big: float, r: float, col: Color, n := 28, m := 8, from := 0.0, to := TAU) -> void:   # (a ring lying flat, or part of one)
		var sd := num()
		var whole := to - from > TAU - 0.001
		draw(bucket, q, func(st: SurfaceTool) -> void:
			FK.sheet(st, n, m, func(i: int, j: int) -> Array:
				var a := from + (to - from) * (float(i % n) / n if whole else float(i) / n)
				var e := TAU * (j % m) / m
				var d := Vector3(cos(a), 0, sin(a))
				return [d * (big + cos(e) * r) + Vector3.UP * sin(e) * r, col, Vector2(float(j) / m, float(i) / n)], false, sd))

	# A board or a plate with its arrises taken off: UVs in metres along and across its longest side (or axis `along`), 100 more on its
	# two ends; alpha 1 its faces, 0.1 its arrises (x_stave, x_lacquer, x_oak, x_ware_sheet).
	func board(bucket: String, q, size: Vector3, col: Color, bev := 0.004, along := -1, used := false) -> void:
		var h := size * 0.5
		var a := along if along >= 0 else size.max_axis_index()
		var sd := num() * 0.98 + (1.0 if used else 0.0)
		var e := minf(bev, size[size.min_axis_index()] * 0.45)
		var edge := Color(col, 0.1)
		var full := Color(col, 1.0)
		var off := num() * 3.0
		draw(bucket, q, func(st: SurfaceTool) -> void:
			var uv := func(p: Vector3, ax: int) -> Vector2:
				if ax == a:
					return Vector2(100.0 + p[(a + 1) % 3], p[(a + 2) % 3])
				return Vector2(p[a] + off, p[3 - a - ax])
			for ax in 3:
				var u := (ax + 1) % 3
				var w := (ax + 2) % 3
				for sg: float in [-1.0, 1.0]:
					var o := Vector3.ZERO
					o[ax] = sg
					var c := []
					for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
						var p := Vector3.ZERO
						p[ax] = sg * h[ax]
						p[u] = s.x * (h[u] - e)
						p[w] = s.y * (h[w] - e)
						c.append([p, full, uv.call(p, ax)])
					FK.grp(st, sd)
					FK.quad(st, c[0], c[1], c[2], c[3], o)
					for sg2: float in [-1.0, 1.0]:   # (the arris to the next side)
						var o2 := Vector3.ZERO
						o2[u] = sg2
						var m := []
						for s: Array in [[false, -1.0], [false, 1.0], [true, 1.0], [true, -1.0]]:
							var p := Vector3.ZERO
							p[ax] = sg * (h[ax] - (e if s[0] else 0.0))
							p[u] = sg2 * (h[u] - (0.0 if s[0] else e))
							p[w] = float(s[1]) * (h[w] - e)
							m.append([p, edge, uv.call(p, ax if ax != a else u)])
						FK.grp(st, sd)
						FK.quad(st, m[0], m[1], m[2], m[3], o + o2)
			for i in 8:   # (its corners)
				var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
				var c := []
				for ax in 3:
					var p := s * h
					for o2 in 3:
						if o2 != ax:
							p[o2] = s[o2] * (h[o2] - e)
					c.append([p, edge, uv.call(p, ax)])
				FK.grp(st, sd)
				FK.tri(st, c[0], c[1], c[2], s))

	# A flat shape with a thickness, lying in q's x and y, its middle at z 0. UVs in metres, or into the sheet if `what` is given.
	func plate(bucket: String, q, outline: PackedVector2Array, thick: float, col: Color, back := true) -> void:
		var sd := num()
		var ix := Geometry2D.triangulate_polygon(outline)
		draw(bucket, q, func(st: SurfaceTool) -> void:
			for z: float in ([1.0, -1.0] if back else [1.0]):
				FK.grp(st, sd)
				for i in range(0, ix.size(), 3):
					var c := []
					for j in 3:
						var p := outline[ix[i + j]]
						c.append([Vector3(p.x, p.y, z * thick * 0.5), col, p])
					FK.tri(st, c[0], c[1], c[2], Vector3(0, 0, z))
			FK.grp(st, sd)
			var turns := Geometry2D.is_polygon_clockwise(outline)
			for i in outline.size():
				var a := outline[i]
				var b2 := outline[(i + 1) % outline.size()]
				var o := (b2 - a).orthogonal() * (-1.0 if turns else 1.0)
				var u := a.distance_to(b2)
				FK.quad(st, [Vector3(a.x, a.y, thick * 0.5), col, Vector2(0, 0)], [Vector3(b2.x, b2.y, thick * 0.5), col, Vector2(u, 0)],
						[Vector3(b2.x, b2.y, -thick * 0.5), col, Vector2(u, thick)], [Vector3(a.x, a.y, -thick * 0.5), col, Vector2(0, thick)], Vector3(o.x, o.y, 0)))

	# A picture from the shop's sheet lying flat in q's x and y, looking along its z. matt 0: glossy.
	func card(what: String, q, s: Vector2, matt := 1.0, tint := Color.WHITE) -> void:
		draw("shop_print", q, func(st: SurfaceTool) -> void:
			FK.grp(st)
			var c := []
			for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				c.append([Vector3((p.x - 0.5) * s.x, (p.y - 0.5) * s.y, 0), Color(tint, matt), sheet_uv(what, p.x, p.y)])
			FK.quad(st, c[0], c[1], c[2], c[3], Vector3.BACK))

	# A round one, cut out of the middle of its picture.
	func badge(what: String, q, r: float, matt := 1.0, n := 28) -> void:
		draw("shop_print", q, func(st: SurfaceTool) -> void:
			FK.grp(st)
			for i in n:
				var c := [[Vector3.ZERO, Color(1, 1, 1, matt), sheet_uv(what, 0.5, 0.5)]]
				for a: float in [TAU * i / n, TAU * (i + 1) / n]:
					c.append([Vector3(cos(a), sin(a), 0) * r, Color(1, 1, 1, matt), sheet_uv(what, 0.5 + 0.495 * cos(a), 0.5 + 0.495 * sin(a))])
				FK.tri(st, c[0], c[1], c[2], Vector3.BACK))

	# The same wrapped round a body whose radius at a height is radius(y), `half` radians either side of +z.
	func label(what: String, q, radius: Callable, y0: float, y1: float, half: float, matt := 1.0, lift := 0.0012, cols := 14, rows := 2) -> void:
		draw("shop_print", q, func(st: SurfaceTool) -> void:
			FK.sheet(st, rows, cols, func(i: int, j: int) -> Array:
				var fy := float(i) / rows
				var fx := float(j) / cols
				var a := PI * 0.5 + half - 2.0 * half * fx
				var y := lerpf(y0, y1, fy)
				var r: float = float(radius.call(y)) + lift
				return [Vector3(cos(a) * r, y, sin(a) * r), Color(1, 1, 1, matt), sheet_uv(what, fx, fy)]))

	static func sheet_uv(what: String, fx: float, fy: float) -> Vector2:
		var rc: Array = load("res://scripts/coffee_props_shaders.gd").SHEET[what]
		return Vector2(float(rc[0]) + fx * float(rc[2]), float(rc[1]) + (1.0 - fy) * float(rc[3])) / 2048.0

	# A small thing that flies (fx_ of the kind FLY): built round its own middle by make(), where it lies when it has landed.
	func fly(bucket: String, c: Vector3, seed: float, make: Callable) -> void:
		var tmp := FK.begin()
		make.call(tmp)
		var arr := tmp.commit_to_arrays()
		var st := b(bucket)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cc: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		for i in v.size():
			st.set_smooth_group(int(g[i].x))
			st.set_uv(Vector2(c.x, c.y))
			st.set_uv2(Vector2(c.z, seed))
			st.set_color(cc[i])
			st.add_vertex(c + v[i])

	# A puff (fx_ of the kind PUFF) rising from c: size metres across when it is grown.
	func puff(bucket: String, c: Vector3, size: float, seed: float, col := Color(1, 1, 1, 0.5)) -> void:
		var st := b(bucket)
		var q := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.set_smooth_group(0)
			st.set_color(col)
			st.set_uv(q[i])
			st.set_uv2(Vector2(seed, size))
			st.add_vertex(c)
