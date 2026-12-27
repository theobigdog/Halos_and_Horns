# Volleyball nets (Dec 22): three "building" kinds, structures you can't be, all with a net of the real size.
#   "volley_net"   the net on its two stanchions, nothing under it
#   "volley_sand"  the same on a sand court (16 x 8 m, taped lines), beach stanchions on guy lines
#   "volley_gym"   the same on a gym floor (18 x 9 m, the lines painted on maple), padded stanchions
# The net runs along x, its middle over the origin; the court runs along z. Top 2.43 m up, the net 1 m deep, so its foot is
# 1.43 m off the floor: a ball is stopped, a demon and most disguises walk under it, an angel ducks under or goes round the
# stanchions (left clear on purpose). Real sizes: tape along the top and the foot, a side band and an antenna over each
# sideline (1.8 m, red and white, 80 cm of it above the tape).
# The mesh is one see-through sheet (NET_SHADER): its cords are worked out for the size of a pixel, so it neither shimmers
# far off nor costs anything. A ball goes by the net's true lines (hoop_play.gd, meta "hoop": _lines()): it drops off the
# mesh almost dead, and rolls off the top tape instead of lying along it. Other bodies meet a thin solid; what is thrown, the
# crosshair and the camera go through (Play.NET_LAYER).
# The courts are one shallow slab with a slope all round (walked up without a step), their lines drawn by the floor's own
# shader: no second surface lies on the floor, so nothing can flicker there.
#
# Any size (Dec 24): a map piece's "size" is a scale on each axis, as for every building that has one (hollow_buildings.gd
# `scalable`). Nothing is stretched by it: whoever scales the node gets one made again at that size (Fitted), its box the
# unit's times the scale, with 10 cm squares in the net, posts as thick, lines and tapes as wide and a floor as high as ever.
# x: how wide the court is and how far out the posts stand; y: how high the net hangs, and how deep it is; z: how long the
# court is (the net on its own: how far fore and aft its guy lines go; padded posts have none, so nothing). dims() has it all,
# and the ball's lines (_lines) and the solids are made from the same numbers. At size 1 it is what it always was.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const Play = preload("res://scripts/hoop_play.gd")

const KINDS := {"volley_net": "Volleyball net", "volley_sand": "Volleyball net on a sand court", "volley_gym": "Volleyball net on a gym floor"}
const LOOKS := {
	"volley_net": ["Padded posts, blue", "Padded posts, red", "Beach posts on guy lines, yellow tape", "Beach posts on guy lines, blue tape"],
	"volley_sand": ["Blue lines, yellow tape", "Red lines, white tape", "Yellow lines, blue tape"],
	"volley_gym": ["Maple floor, blue surround, blue pads", "Maple floor, red surround, red pads", "Plain maple, green pads", "Dark walnut, black and gold"],
}

const TOP := 2.43
const DEEP := 1.0
const GYM := Vector2(9.0, 18.0)       # the court (x, z), to the outside of its lines
const BEACH := Vector2(8.0, 16.0)
const GYM_OUT := Vector2(1.7, 1.5)    # floor past the lines
const BEACH_OUT := Vector2(2.6, 1.8)
const GYM_HIGH := 0.045
const SAND_HIGH := 0.07
const SLOPE_GYM := 0.16               # how wide the slope at the edge is
const SLOPE_SAND := 0.7
const SUNK := 0.05                    # the slope's foot, under the ground
const POST_OUT := [0.75, 0.85]        # from the sideline out to the post: indoors, on the beach
const GUY := Vector2(0.62, 0.785)     # the way a guy line goes (x, z)...
const GUY_LONG := 1.55                # ...and how far
const KEPT := 24                      # sizes other than 1 kept ready (one is pulled through many of them in Creative)

const WHITE := Color(0.95, 0.95, 0.93, 0.35)
const STEEL := Color(0.7, 0.71, 0.73, 0.25)

static var _cache := {}
static var _sized := []               # (the keys of those in _cache, oldest first)
static var _mats := {}


# The node a net is: scaled, it is made again at the size it then has, under a node of its own that undoes the scale.
class Fitted extends Node3D:
	@export var kind := ""            # (exported: a copy of the node knows them too)
	@export var look := 0
	@export var made_at := Vector3.ONE

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/volley_net.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind := "volley_net") -> Array:
	return LOOKS.get(kind, [])


static func beach(kind: String, look: int) -> bool:
	return kind == "volley_sand" or (kind == "volley_net" and look >= 2)


static func court(kind: String, look := 0) -> Vector2:
	return BEACH if beach(kind, look) else GYM


# How far out along x the stanchions stand.
static func post_x(kind: String, look := 0) -> float:
	return court(kind, look).x * 0.5 + (0.85 if beach(kind, look) else 0.75)


static func floor_y(kind: String) -> float:
	return SAND_HIGH if kind == "volley_sand" else (GYM_HIGH if kind == "volley_gym" else 0.0)


# Half the floor, to the top of its slope.
static func _half(kind: String) -> Vector2:
	return (BEACH * 0.5 + BEACH_OUT) if kind == "volley_sand" else (GYM * 0.5 + GYM_OUT)


# Is this spot (x, z from the court's middle, in meters) on its flat floor? `s`: the piece's size.
static func on_floor(kind: String, at: Vector2, s := Vector3.ONE) -> bool:
	if floor_y(kind) <= 0.0:
		return false
	var h: Vector2 = dims(kind, 0, s)["half"]
	return absf(at.x) <= h.x and absf(at.y) <= h.y


# Every measure of one at size `s`, in meters:
#   court   the court (x, z)      half   half its floor, to the top of the slope      slope   how wide that is
#   f       how many times as high as a real one      top, deep   the net, from the floor      w   half as long
#   px      out to the posts      rod    an antenna    guy   from a beach post to its stakes (x, z)      attack   the gym's attack lines
static func dims(kind: String, look := 0, s := Vector3.ONE) -> Dictionary:
	var by := beach(kind, look)
	var c := court(kind, look)
	var out: float = POST_OUT[1 if by else 0]
	var d := {"court": c, "half": _half(kind), "slope": SLOPE_SAND if kind == "volley_sand" else SLOPE_GYM, "f": 1.0, "top": TOP, "deep": DEEP,
			"w": c.x * 0.5 + 0.25, "px": c.x * 0.5 + out, "rod": 1.8, "guy": GUY.normalized() * GUY_LONG, "attack": 3.0}
	if s.is_equal_approx(Vector3.ONE):
		return d
	var box: Vector3 = _built(kind, look)[2]   # (size 1's own)
	var guy: Vector2 = d["guy"]
	var off := out
	if kind == "volley_net":   # what stands past the posts (their feet, the guy lines) stays as it is
		var px: float = maxf(box.x * 0.5 * s.x - (box.x * 0.5 - float(d["px"])), 0.4)
		off = out * clampf(px / float(d["px"]), 0.4, 1.35)
		d["court"] = Vector2((px - off) * 2.0, c.y * s.z)
		if by:
			guy.y = maxf(box.z * 0.5 * s.z - (box.z * 0.5 - guy.y), 0.35)
	else:                      # the slope round the edge stays as it is; court and surround share what is left as they did
		var h: Vector2 = d["half"]
		var edge := Vector2(box.x, box.z) * 0.5 - h
		var full := Vector2(box.x * s.x, box.z * s.z) * 0.5
		var k := minf(1.0, 0.3 * minf(full.x, full.y) / edge.x)   # (a tiny one: less of it)
		d["half"] = full - edge * k
		d["slope"] = float(d["slope"]) * k
		var g: Vector2 = (d["half"] as Vector2) / h
		d["court"] = c * g
		d["attack"] = 3.0 * g.y
		off = minf(out * clampf(g.x, 0.4, 1.35), ((d["half"] as Vector2).x - c.x * g.x * 0.5) * 0.6)
		guy = Vector2(minf(guy.x * clampf(g.x, 0.4, 1.25), (d["half"] as Vector2).x - c.x * g.x * 0.5 - off - 0.12), minf(guy.y * clampf(g.y, 0.35, 1.5), (d["half"] as Vector2).y - 0.15)).max(Vector2(0.05, 0.05))
	d["guy"] = guy
	var side: float = (d["court"] as Vector2).x * 0.5
	d["px"] = side + off
	# (whole squares of 10 cm, both ways: the cords stand at 5, 15, 25... from the net's middle)
	var w := ceilf((side + 0.25 * off / out - 0.05) * 10.0 - 0.001) * 0.1 + 0.05
	while w > side + off - 0.09 and w > 0.2:
		w -= 0.1
	d["w"] = w
	var y := floor_y(kind)
	var f := maxf((box.y * s.y - y) / (box.y - y), 0.2)
	d["f"] = f
	d["top"] = TOP * f
	d["deep"] = clampf(roundf(DEEP * f * 10.0) * 0.1, 0.2, TOP * f - 0.15)
	d["rod"] = 0.802 * f + float(d["deep"]) - 0.002   # (its top is what the box's height is measured to)
	return d


static func size(kind: String) -> Vector3:
	return _built(kind, 0)[2]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, looks(kind).size() - 1)
	var root := Fitted.new()
	root.name = "VolleyNet"
	root.kind = kind
	root.look = look
	_fill(root, kind, look, Vector3.ONE)
	return root


# Made again at the size its node is now.
static func fit(root: Fitted) -> void:
	var s := root.scale
	root.made_at = s
	for c in root.get_children():
		if c.has_meta(&"volley_part"):
			root.remove_child(c)
			if root.is_inside_tree():
				c.queue_free()
			else:
				c.free()
	root.remove_meta(&"hoop")
	root.remove_from_group(Play.GROUP)
	if s.is_equal_approx(Vector3.ONE):
		_fill(root, root.kind, root.look, Vector3.ONE)
		return
	var real := Node3D.new()
	real.name = "Fit"
	real.set_meta(&"volley_part", true)
	real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
	_fill(real, root.kind, root.look, s)
	root.add_child(real)


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var c: Array = _built(kind, look, at)
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.material_override = e[2]
		mi.set_meta(&"volley_part", true)
		if str(e[0]) == "mesh":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif FK.owns(e[0]):
			FK.dress(mi, e[0])
		root.add_child(mi)
	var bodies := {}
	for part: String in ["Body", "Head"]:
		var body := StaticBody3D.new()
		body.name = part
		body.collision_layer = 1
		body.set_meta(&"volley_part", true)
		root.add_child(body)
		bodies[part] = body
	for s: Array in c[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		(bodies["Head" if s.size() > 2 else "Body"] as StaticBody3D).add_child(cs)
	(bodies["Head"] as StaticBody3D).collision_layer = 2 | Play.NET_LAYER
	root.set_meta("hoop", c[3])
	root.add_to_group(Play.GROUP)


# The net's lines, for a ball: a plate (the mesh) and a rounded bar along its top.
static func _lines(d: Dictionary, y: float) -> Dictionary:
	var w: float = d["w"]
	var top: float = y + float(d["top"])
	var deep: float = d["deep"]
	var mid := Vector3(0, top - deep * 0.5, 0)
	return {"sheet": [mid, Vector3.RIGHT, Vector3.UP, Vector2(w, deep * 0.5 - 0.02), 0.012],
			"bars": [[Vector3(-w, top - 0.02, 0), Vector3(w, top - 0.02, 0), 0.02]],
			"ring": mid, "near": w + 0.8 + maxf(Vector2(w, deep * 0.5).length() - w - 0.05, 0.0), "net": deep * 0.5, "wide": w, "front": 0.05}


# Every material these use (fx_warmup.gd draws each once before a round).
static func materials() -> Array:
	return [material("mesh"), material("sand0"), material("gym0")]


static func material(bucket: String) -> Material:
	if FK.owns(bucket):
		return FK.material(bucket)
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		var key := bucket.rstrip("0123456789")
		if not _mats.has("shader " + key):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(NET_SHADER if key == "mesh" else COURT_LIB + (SAND_SHADER if key == "sand" else GYM_SHADER))
			_mats["shader " + key] = sh
		m.shader = _mats["shader " + key]
		var i := int(bucket.trim_prefix(key)) if bucket != key else 0
		if key == "sand":
			m.set_shader_parameter("line_col", [Color(0.1, 0.26, 0.62), Color(0.74, 0.1, 0.08), Color(0.93, 0.74, 0.1)][i])
			m.set_shader_parameter("court", BEACH * 0.5)
		elif key == "gym":
			m.set_shader_parameter("court", GYM * 0.5)
			m.set_shader_parameter("wood", [Color(0.86, 0.66, 0.42), Color(0.86, 0.66, 0.42), Color(0.88, 0.69, 0.45), Color(0.4, 0.26, 0.17)][i])
			m.set_shader_parameter("around", [Color(0.12, 0.25, 0.5, 1.0), Color(0.56, 0.11, 0.1, 1.0), Color(0, 0, 0, 0), Color(0.07, 0.065, 0.065, 1.0)][i])
			m.set_shader_parameter("line_col", [Color(0.96, 0.96, 0.95), Color(0.96, 0.96, 0.95), Color(0.1, 0.3, 0.2), Color(0.86, 0.68, 0.3)][i])
		_mats[bucket] = m
	return _mats[bucket]


# A court's floor at another size than 1: the same paint, its lines elsewhere.
static func _floor_material(bucket: String, d: Dictionary) -> Material:
	var m: ShaderMaterial = material(bucket).duplicate()
	m.set_shader_parameter("court", (d["court"] as Vector2) * 0.5)
	if bucket.begins_with("gym"):
		m.set_shader_parameter("attack", float(d["attack"]))
	return m


# [[bucket, mesh, material], ...], [[shape, transform, head?], ...], size, the ball's lines
static func _built(kind: String, look: int, s := Vector3.ONE) -> Array:
	var unit := s.is_equal_approx(Vector3.ONE)
	var key := "%s%d" % [kind, look] if unit else "%s%d %.4f %.4f %.4f" % [kind, look, s.x, s.y, s.z]
	if _cache.has(key):
		return _cache[key]
	var d := dims(kind, look, s)
	var k := {}
	var shapes := []
	var by := beach(kind, look)
	var y := floor_y(kind)
	_net(k, shapes, kind, look, y, d)
	for sx: float in [-1.0, 1.0]:
		if by:
			_beach_post(k, shapes, kind, look, sx, y, d)
		else:
			_gym_post(k, shapes, kind, look, sx, y, d)
	var meshes := []
	var names := k.keys()
	names.sort()
	var box := AABB()
	var first := true
	for b: String in names:
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() == 0:
			continue
		box = mesh.get_aabb() if first else box.merge(mesh.get_aabb())
		first = false
		meshes.append([b, mesh, material(b)])
	if kind != "volley_net":
		var fl := _floor_mesh(kind, d)
		box = box.merge(fl.get_aabb())
		var paint: String = ("sand%d" if kind == "volley_sand" else "gym%d") % look
		meshes.append([paint, fl, material(paint) if unit else _floor_material(paint, d)])
		_floor_shape(shapes, kind, d)
	var hx := maxf(-box.position.x, box.end.x)
	var hz := maxf(-box.position.z, box.end.z)
	_cache[key] = [meshes, shapes, Vector3(hx * 2.0, box.end.y, hz * 2.0), _lines(d, y)]
	if not unit:
		_sized.append(key)
		if _sized.size() > KEPT:
			_cache.erase(_sized.pop_front())
	return _cache[key]


# ---------------------------------------------------------------- the net

static func _s(k: Dictionary, b: String) -> SurfaceTool:
	return FK.s(k, b)


static func _solid(shapes: Array, c: Vector3, s: Vector3, bas := Basis(), head := false) -> void:
	var bs := BoxShape3D.new()
	bs.size = s
	shapes.append([bs, Transform3D(bas, c), true] if head else [bs, Transform3D(bas, c)])


static func _rod(k: Dictionary, b: String, pts: Array, r: float, col: Color, n := 6, seed := 0.3) -> void:
	var radii := []
	for i in pts.size():
		radii.append(r)
	var up := Vector3.UP if absf(((pts[-1] as Vector3) - (pts[0] as Vector3)).normalized().y) < 0.9 else Vector3.RIGHT
	FK.sweep(_s(k, b), pts, radii, col, n, seed, up, true)


# The tape's colour along the net's top (a beach net's is bright, a gym's white).
static func _tape(kind: String, look: int) -> Color:
	if kind == "volley_sand":
		return [Color(0.95, 0.78, 0.1, 0.3), WHITE, Color(0.12, 0.3, 0.68, 0.3)][look]
	if kind == "volley_net" and look >= 2:
		return Color(0.95, 0.78, 0.1, 0.3) if look == 2 else Color(0.12, 0.3, 0.68, 0.3)
	return WHITE


static func _net(k: Dictionary, shapes: Array, kind: String, look: int, y: float, d: Dictionary) -> void:
	var w: float = d["w"]
	var px: float = d["px"]
	var top: float = y + float(d["top"])
	var deep: float = d["deep"]
	var foot := top - deep
	var tape := _tape(kind, look)
	# the mesh: one sheet, inside the tapes (its uv: metres from the net's middle and from its top)
	var st := _s(k, "mesh")
	FK.grp(st)
	var x1 := w - 0.02
	var v0 := top - 0.03
	var v1 := foot + 0.02
	for p: Vector2 in [Vector2(-x1, v0), Vector2(x1, v0), Vector2(x1, v1), Vector2(-x1, v0), Vector2(x1, v1), Vector2(-x1, v1)]:
		st.set_color(Color.WHITE)
		st.set_uv(Vector2(p.x, top - p.y))
		st.add_vertex(Vector3(p.x, p.y, 0))
	# the tapes: folded over a cable at the top, a cord at the foot, a band up each end
	FK.chunk(_s(k, "x_cloth"), Vector3(0, top - 0.035, 0), Vector3(w * 2.0, 0.07, 0.016), 0.007, tape, Basis(), 0.21, 2)
	FK.chunk(_s(k, "x_cloth"), Vector3(0, foot + 0.025, 0), Vector3(w * 2.0, 0.05, 0.014), 0.006, tape, Basis(), 0.34, 2)
	for sx: float in [-1.0, 1.0]:
		FK.chunk(_s(k, "x_cloth"), Vector3(sx * (w - 0.025), top - deep * 0.5 - 0.0095, 0), Vector3(0.05, deep - 0.123, 0.012), 0.005, tape.darkened(0.04), Basis(), 0.4 + sx * 0.1, 2)
		# the side band over the sideline, and the antenna on its outer edge
		var line: float = (d["court"] as Vector2).x * 0.5 - 0.025
		FK.chunk(_s(k, "x_cloth"), Vector3(sx * line, top - deep * 0.5 - 0.0095, 0), Vector3(0.05, deep - 0.123, 0.009), 0.004, WHITE, Basis(), 0.6 + sx * 0.1, 2)
		_antenna(k, Vector3(sx * (line + 0.034), foot + 0.002, 0.018), d["rod"], deep)
		# the cable and the cords out to the stanchion: at the top, at the foot, two between
		var cord := Color(0.86, 0.85, 0.8, 0.2)
		_rod(k, "x_steel", [Vector3(sx * (w - 0.01), top - 0.026, 0), Vector3(sx * px, top - 0.026, 0)], 0.0035, STEEL)
		_rod(k, "x_rope", [Vector3(sx * (w - 0.01), foot + 0.025, 0), Vector3(sx * px, foot - 0.02, 0)], 0.0045, cord)
		for e: float in [0.33, 0.66]:
			_rod(k, "x_rope", [Vector3(sx * (w - 0.03), top - deep * e, 0), Vector3(sx * px, top - deep * e, 0)], 0.003, cord)
	# solid: a thin wall to people, an open one to a ball (_lines)
	_solid(shapes, Vector3(0, top - deep * 0.5, 0), Vector3(w * 2.0, deep, 0.05), Basis(), true)


# 1.8 m of rod in ten-centimetre bands, held to the net by two clips. (Another length: as many bands as come nearest that.)
static func _antenna(k: Dictionary, at: Vector3, rod: float, deep: float) -> void:
	var n := maxi(roundi(rod * 5.0), 1) * 2
	var one := rod / n
	for i in n:
		var col := Color(0.8, 0.1, 0.08, 0.6) if i % 2 == 1 else Color(0.95, 0.95, 0.93, 0.6)
		_rod(k, "x_paint", [at + Vector3(0, one * i, 0), at + Vector3(0, one * (i + 1) - 0.0005, 0)], 0.006, col, 8, 0.2 + 0.03 * i)
	for y: float in ([0.08, deep - 0.06] if deep > 0.25 else [deep - 0.06]):
		FK.chunk(_s(k, "x_plastic"), at + Vector3(0, y, -0.006), Vector3(0.026, 0.05, 0.026), 0.006, Color(0.12, 0.12, 0.13, 0.3), Basis(), 0.7, 2)


# ---------------------------------------------------------------- the stanchions

# Indoors: a steel post in a thick pad, a winch on it, on a sleeve in the gym's floor or a round base of its own.
static func _gym_post(k: Dictionary, shapes: Array, kind: String, look: int, sx: float, y: float, d: Dictionary) -> void:
	var c := Vector3(sx * float(d["px"]), y, 0)
	var f: float = d["f"]
	var top: float = d["top"]
	var pad: Color = [Color(0.09, 0.22, 0.56, 0.3), Color(0.62, 0.09, 0.09, 0.3), Color(0.08, 0.32, 0.2, 0.3), Color(0.09, 0.09, 0.1, 0.3)][look]
	var foot := 0.012
	if kind == "volley_net":
		MS._turn(_s(k, "x_steel"), MS._at(c), [[0.0, -0.01, STEEL.darkened(0.25)], [0.33, -0.01], [0.335, 0.0], [0.335, 0.028], [0.325, 0.036], [0.07, 0.05], [0.0, 0.05]], 40, 0.3)
		var cy := CylinderShape3D.new()
		cy.radius = 0.335
		cy.height = 0.05
		shapes.append([cy, Transform3D(Basis(), c + Vector3(0, 0.02, 0))])
		foot = 0.05
	else:
		MS._turn(_s(k, "x_steel"), MS._at(c), [[0.0, -0.01, STEEL], [0.115, -0.01], [0.115, 0.0], [0.112, 0.005], [0.07, 0.008], [0.0, 0.008]], 32, 0.3)
	MS._turn(_s(k, "x_steel"), MS._at(c), [[0.0, foot - 0.01, STEEL], [0.048, foot - 0.01], [0.048, top + 0.1], [0.044, top + 0.11], [0.0, top + 0.112]], 24, 0.35)
	# the pad: a soft square sleeve (no higher than it is any use on a higher post)
	var h := minf(1.8 * f, minf(2.2, top - foot - 0.12))
	FK.chunk(_s(k, "x_plastic"), c + Vector3(0, foot + 0.02 + h * 0.5, 0), Vector3(0.23, h, 0.23), 0.06, pad, Basis(), 0.42, 4)
	_solid(shapes, c + Vector3(0, (foot + 0.02 + h) * 0.5, 0), Vector3(0.23, foot + 0.02 + h, 0.23))
	_solid(shapes, c + Vector3(0, (h + top + 0.11) * 0.5, 0), Vector3(0.096, top + 0.11 - h, 0.096))
	# the pulley at the top, the winch and its crank on the outside, the cable down to it, hooks for the cords
	var out := Vector3(sx, 0, 0)
	MS._turn(_s(k, "x_paint"), Transform3D(MS._to(Vector3.BACK), c + Vector3(0, top - 0.026, -0.016)), [[0.0, 0.0, Color(0.13, 0.13, 0.14, 0.6)], [0.062, 0.0], [0.064, 0.006], [0.058, 0.012], [0.058, 0.02], [0.064, 0.026], [0.062, 0.032], [0.0, 0.032]], 24, 0.5)
	if f < 0.6:
		return   # (too low for one: the cable is tied off at the pulley)
	var wy := h + 0.25 * minf(f, 1.0)
	FK.chunk(_s(k, "x_paint"), c + Vector3(0, wy, 0) + out * 0.085, Vector3(0.09, 0.13, 0.075), 0.014, Color(0.13, 0.13, 0.14, 0.6), Basis(), 0.5, 3)
	_rod(k, "x_steel", [c + Vector3(0, top - 0.03, 0) + out * 0.062, c + Vector3(0, wy + 0.05, 0) + out * 0.085], 0.0035, STEEL)
	_rod(k, "x_steel", [c + Vector3(0, wy, 0.03) + out * 0.085, c + Vector3(0, wy, 0.075) + out * 0.085, c + Vector3(0, wy - 0.012, 0.085) + out * 0.085, c + Vector3(0, wy - 0.12, 0.085) + out * 0.085], 0.007, STEEL, 8)
	_rod(k, "x_plastic", [c + Vector3(0, wy - 0.12, 0.078) + out * 0.085, c + Vector3(0, wy - 0.12, 0.15) + out * 0.085], 0.013, Color(0.1, 0.1, 0.1, 0.3), 10)


# On the beach: a round post, two guy lines from its head to stakes, a tensioner on each.
static func _beach_post(k: Dictionary, shapes: Array, kind: String, look: int, sx: float, y: float, dd: Dictionary) -> void:
	var c := Vector3(sx * float(dd["px"]), y, 0)
	var top: float = dd["top"]
	var lo: float = 0.5 * float(dd["f"])
	var hi: float = 0.8 * float(dd["f"])
	var guy: Vector2 = dd["guy"]
	var col := Color(0.88, 0.89, 0.9, 0.3)
	# (a sleeve of colour a little way up, part of the same turned post, and a collar of steel at the head)
	var bright := _tape(kind, look) if _tape(kind, look) != WHITE else Color(0.74, 0.1, 0.08, 0.3)
	MS._turn(_s(k, "x_paint"), MS._at(c), [[0.0, -0.06, col], [0.045, -0.06, col], [0.045, lo, col], [0.049, lo + 0.002, bright], [0.049, hi, bright],
			[0.045, hi + 0.002, col], [0.045, top + 0.07, col], [0.041, top + 0.082, col], [0.0, top + 0.086, col]], 24, 0.3)
	_solid(shapes, c + Vector3(0, (top + 0.08) * 0.5, 0), Vector3(0.09, top + 0.08, 0.09))
	MS._turn(_s(k, "x_steel"), MS._at(c), [[0.043, top - 0.075, STEEL], [0.054, top - 0.073], [0.054, top - 0.018], [0.043, top - 0.016]], 24, 0.4)
	var rope := Color(0.93, 0.93, 0.9, 0.25)
	for sz: float in [-1.0, 1.0]:
		var d := Vector3(sx * guy.x, 0, sz * guy.y).normalized()
		var a := c + Vector3(0, top - 0.045, 0) + d * 0.052
		var b := c + Vector3(0, 0.05, 0) + d * guy.length()
		_rod(k, "x_rope", [a, a.lerp(b, 0.5) + Vector3(0, -0.012, 0), b], 0.0055, rope, 6, 0.5 + sz * 0.1)
		# the tensioner, a little way up, and the slack folded back from it
		var t := b.lerp(a, 0.2)
		var along := (a - b).normalized()
		var side := along.cross(Vector3.UP).normalized()
		FK.chunk(_s(k, "x_plastic"), t, Vector3(0.028, 0.11, 0.018), 0.006, bright, Basis(side, along, side.cross(along)), 0.6, 2)
		_rod(k, "x_rope", [t + side * 0.012, t.lerp(b, 0.45) + side * 0.03 + Vector3(0, -0.03, 0), b + along * 0.12 + side * 0.012], 0.0045, rope, 6)
		# the stake: a bent steel peg, a loop of rope round it
		var lean := (Vector3.UP - along * 0.5).normalized()
		_rod(k, "x_steel", [b - lean * 0.2, b + lean * 0.03, b + lean * 0.045 + d * 0.012, b + lean * 0.04 + d * 0.035], 0.0085, STEEL, 8)
		MS._ring(k, b, 0.013, 0.005, MS._to(lean), "", 14)


# ---------------------------------------------------------------- the floors

# The gym's: flat to the slope's top, down it, under the ground. The sand's: a grid, hardly uneven, its edge wandering.
static func _floor_mesh(kind: String, dd: Dictionary) -> ArrayMesh:
	var h: Vector2 = dd["half"]
	var slope: float = dd["slope"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == "volley_gym":
		var o := h + Vector2.ONE * slope
		var y := GYM_HIGH
		var top := [Vector3(-h.x, y, -h.y), Vector3(h.x, y, -h.y), Vector3(h.x, y, h.y), Vector3(-h.x, y, h.y)]
		var foot := [Vector3(-o.x, -SUNK, -o.y), Vector3(o.x, -SUNK, -o.y), Vector3(o.x, -SUNK, o.y), Vector3(-o.x, -SUNK, o.y)]
		CP._quad(st, top[0], top[1], top[2], top[3], Color.WHITE, Vector3.UP)
		for i in 4:
			var j := (i + 1) % 4
			CP._quad(st, top[i], top[j], foot[j], foot[i], Color.BLACK, Vector3.UP)
		return CP._end(st, false)
	var full := h + Vector2.ONE * slope
	var xs := _cuts(full.x)
	var zs := _cuts(full.y)
	var at := func(i: int, j: int) -> Vector3:
		return Vector3(xs[i], _sand_y(xs[i], zs[j], h, slope), zs[j])
	st.set_smooth_group(1)
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var a: Vector3 = at.call(i, j)
			var b: Vector3 = at.call(i + 1, j)
			var c: Vector3 = at.call(i + 1, j + 1)
			var d: Vector3 = at.call(i, j + 1)
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) <= -SUNK + 0.001:
				continue
			CP._tri(st, a, b, c, Color.WHITE, Vector3.UP)
			CP._tri(st, a, c, d, Color.WHITE, Vector3.UP)
	return CP._end(st, true)


# Where the sand's grid is cut from -full to full: every 35 cm. A bigger court has no more cuts than 64: those near its
# edge stay as they are, and the rest are shared out over its middle, which is as good as flat.
static func _cuts(full: float) -> Array:
	const STEP := 0.35
	const MOST := 64
	const RIM := 8
	var out := []
	var n := ceili(full * 2.0 / STEP)
	if n <= MOST:
		for i in n + 1:
			out.append(lerpf(-full, full, float(i) / n))
		return out
	for i in RIM:
		out.append(-full + STEP * i)
	for i in MOST - RIM * 2 + 1:
		out.append(lerpf(-full + STEP * RIM, full - STEP * RIM, float(i) / (MOST - RIM * 2)))
	for i in range(RIM - 1, -1, -1):
		out.append(full - STEP * i)
	return out


static func _sand_y(x: float, z: float, h: Vector2, slope: float) -> float:
	var in_x := h.x + slope - absf(x)
	var in_z := h.y + slope - absf(z)
	var r := minf(1.4, minf(h.x, h.y) * 0.6)   # (the corners go round)
	var edge := minf(in_x, in_z)
	if in_x < r and in_z < r:
		edge = r - Vector2(r - in_x, r - in_z).length()
	edge -= (0.02 + 0.07 * sin(x * 0.9 + z * 0.7 + 0.7) + 0.03 * sin(z * 1.9 - x * 1.4)) * slope / SLOPE_SAND
	var f := smoothstep(0.0, slope, edge)
	return lerpf(-SUNK, SAND_HIGH, f) + 0.007 * f * sin(x * 1.9 + 0.4) * cos(z * 1.6 + x * 0.5)


# What you walk on: the same slab with its slopes, one convex piece.
static func _floor_shape(shapes: Array, kind: String, d: Dictionary) -> void:
	var h: Vector2 = d["half"]
	var y := floor_y(kind)
	var out: float = d["slope"] if kind == "volley_gym" else float(d["slope"]) * (1.0 - 0.15 / SLOPE_SAND)
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * h.x, y, sz * h.y))
			pts.append(Vector3(sx * (h.x + out), -SUNK, sz * (h.y + out)))
			pts.append(Vector3(sx * (h.x + out), -SUNK - 0.1, sz * (h.y + out)))
	var cv := ConvexPolygonShape3D.new()
	cv.points = pts
	shapes.append([cv, Transform3D()])


# ---------------------------------------------------------------- shaders (colours as seen, turned linear once)

# The mesh: 10 cm squares of 3 mm cord, a small knot at each crossing. Each cord is drawn as wide as it is, or a pixel wide
# and that much thinner in tone: it fades to an even veil far off.
const NET_SHADER := """shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled, specular_schlick_ggx;
const float CELL = 0.1;
const float CORD = 0.0034;
float cord(float x, float px) {
	float d = abs(fract(x / CELL) - 0.5) * CELL;
	d = CELL * 0.5 - d;
	float hw = max(CORD * 0.5, px * 0.5);
	float a = (1.0 - smoothstep(max(hw - px * 0.5, 0.0), hw + px * 0.5, d)) * (CORD * 0.5 / hw);
	return mix(a, CORD / CELL, smoothstep(CELL * 0.35, CELL * 0.8, px));
}
void fragment() {
	vec2 px = max(fwidth(UV), vec2(0.00005));
	float ax = cord(UV.x + 0.05, px.x);
	float ay = cord(UV.y + 0.03, px.y);
	vec2 k = (fract((UV + vec2(0.05, 0.03)) / CELL + 0.5) - 0.5) * CELL;
	float m = max(px.x, px.y);
	float knot = (1.0 - smoothstep(0.0034, 0.0044 + m, length(k))) * (1.0 - smoothstep(0.004, 0.012, m));
	ALPHA = max(1.0 - (1.0 - ax) * (1.0 - ay), knot);
	ALBEDO = pow(vec3(0.13, 0.13, 0.14), vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
"""

const COURT_LIB := """shader_type spatial;
render_mode diffuse_burley;
uniform vec4 line_col : source_color = vec4(1.0);
uniform vec2 court = vec2(4.5, 9.0);
varying vec3 lp;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// how much of a pixel (px across) lies between a and b
float band(float x, float a, float b, float px) { return clamp((x - a) / px + 0.5, 0.0, 1.0) - clamp((x - b) / px + 0.5, 0.0, 1.0); }
// the lines round the court, 5 cm wide, inside its edge
float box_line(vec2 p, vec2 px) {
	vec2 a = abs(p);
	float in_x = 1.0 - clamp((a.x - court.x) / px.x + 0.5, 0.0, 1.0);
	float in_z = 1.0 - clamp((a.y - court.y) / px.y + 0.5, 0.0, 1.0);
	return max(band(a.x, court.x - 0.05, court.x, px.x) * in_z, band(a.y, court.y - 0.05, court.y, px.y) * in_x);
}
void vertex() { lp = VERTEX; }
"""

const SAND_SHADER := """
void fragment() {
	vec2 p = lp.xz;
	vec2 pw = max(fwidth(p), vec2(0.0004));
	float px = max(pw.x, pw.y);
	float near = 1.0 - smoothstep(0.004, 0.02, px);
	float mid = 1.0 - smoothstep(0.03, 0.12, px);
	float big = vn(p * 0.45 + 3.0) * 0.6 + vn(p * 1.3 + 9.0) * 0.4;
	float grain = mix(0.5, vn(p * 190.0) * 0.6 + vn(p * 90.0 + 5.0) * 0.4, near);
	vec3 col = vec3(0.85, 0.755, 0.585) * (0.9 + 0.14 * big) * (0.93 + 0.14 * grain);
	// played on: scuffs and dents, thickest on the court, wind ripples out by the edge
	vec2 cid = floor(p / 0.42);
	float dent = 0.0;
	float lip = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = cid + vec2(float(i), float(j));
			vec2 at = (g + 0.2 + 0.6 * vec2(h21(g + 1.7), h21(g + 5.1))) * 0.42;
			float an = h21(g + 8.3) * 6.2832;
			vec2 d = p - at;
			d = vec2(d.x * cos(an) + d.y * sin(an), -d.x * sin(an) + d.y * cos(an)) / vec2(0.15, 0.075);
			float r = length(d) + (vn(p * 17.0) - 0.5) * 0.8;
			float on = step(0.35, h21(g + 2.9));
			dent = max(dent, (1.0 - smoothstep(0.35, 1.0, r)) * on);
			lip = max(lip, (1.0 - smoothstep(0.0, 0.35, abs(r - 1.1))) * on);
		}
	}
	float inside = 1.0 - smoothstep(-0.2, 1.4, max(abs(p.x) - court.x, abs(p.y) - court.y));
	float ripple = sin(p.x * 34.0 + p.y * 9.0 + 5.0 * vn(p * 1.1)) * (1.0 - inside) * mid;
	float height = (lip * 0.007 - dent * 0.016) * mix(0.35, 1.0, inside) + ripple * 0.0022 + (grain - 0.5) * 0.0012 * near;
	col *= 1.0 - 0.1 * dent * mid + 0.035 * lip * mid + 0.03 * ripple;
	// the tape lying on it, a little sand blown over
	float wob = (vn(p * 0.9) - 0.5) * 0.02;
	float tape = box_line(p + wob, pw);
	float cover = smoothstep(0.62, 0.8, vn(p * 7.0 + 2.0) * 0.7 + vn(p * 31.0) * 0.3) * mid;
	tape *= 1.0 - 0.85 * cover;
	vec3 band_c = pow(line_col.rgb, vec3(1.0 / 2.2));
	col = mix(col, band_c * (0.92 + 0.08 * mix(0.5, vn(p * 160.0), near)), tape);
	height = mix(height, 0.004, tape * 0.7);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	grad *= min(1.0, abs(det) * 0.5 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * mid);
}
"""

const GYM_SHADER := """
uniform vec4 wood : source_color = vec4(0.86, 0.66, 0.42, 1.0);
uniform vec4 around : source_color = vec4(0.12, 0.25, 0.5, 1.0);
uniform float attack = 3.0;
void fragment() {
	vec2 p = lp.xz;
	vec2 pw = max(fwidth(p), vec2(0.0004));
	float px = max(pw.x, pw.y);
	float near = 1.0 - smoothstep(0.003, 0.014, px);
	float mid = 1.0 - smoothstep(0.012, 0.05, px);
	// maple strips laid the long way, 5.7 cm wide, their ends anywhere
	float strip = p.x / 0.057;
	float si = floor(strip);
	float len = 0.7 + 0.8 * h21(vec2(si, 4.0));
	float run = p.y / len + h21(vec2(si, 9.0)) * 7.0;
	vec2 id = vec2(si, floor(run));
	float tone = mix(0.5, h21(id + 0.5), 1.0 - smoothstep(0.04, 0.2, px));
	float gx = min(fract(strip), 1.0 - fract(strip)) * 0.057;
	float gy = min(fract(run), 1.0 - fract(run)) * len;
	float seam = (1.0 - smoothstep(0.0004, 0.0012 + px, min(gx, gy))) * mid;
	vec2 g = vec2(p.x * 1.0, p.y * 0.06) + h21(id) * 31.0;
	float fig = mix(0.5, vn(g * 46.0) * 0.55 + vn(g * vec2(190.0, 70.0)) * 0.45, near);
	vec3 w = pow(wood.rgb, vec3(1.0 / 2.2));
	vec3 col = w * (0.86 + 0.2 * tone) * (0.93 + 0.14 * fig);
	// the surround, stained: the grain shows through
	vec2 a = abs(p);
	float in_c = (1.0 - clamp((a.x - court.x) / pw.x + 0.5, 0.0, 1.0)) * (1.0 - clamp((a.y - court.y) / pw.y + 0.5, 0.0, 1.0));
	vec3 st = pow(around.rgb, vec3(1.0 / 2.2)) * (0.9 + 0.12 * tone) * (0.94 + 0.12 * fig);
	col = mix(col, st, (1.0 - in_c) * around.a);
	col *= 1.0 - 0.24 * seam;
	// the lines: round the court, across the middle, the attack lines a third of the way back, 3 m (dashed on past the court), the service marks
	float ln = box_line(p, pw);
	float in_x = 1.0 - clamp((a.x - court.x) / pw.x + 0.5, 0.0, 1.0);
	ln = max(ln, band(p.y, -0.025, 0.025, pw.y) * in_x);
	float att = band(a.y, attack - 0.05, attack, pw.y);
	ln = max(ln, att * in_x);
	float out_x = a.x - court.x;
	float dash = 0.0;
	for (int i = 0; i < 5; i++) { float s = 0.2 + 0.35 * float(i); dash += band(out_x, s, s + 0.15, pw.x); }
	ln = max(ln, att * min(dash, 1.0));
	ln = max(ln, band(a.y - court.y, 0.2, 0.35, pw.y) * band(a.x, court.x - 0.05, court.x, pw.x));
	col = mix(col, pow(line_col.rgb, vec3(1.0 / 2.2)) * (0.97 + 0.03 * tone) * (1.0 - 0.2 * seam), ln);
	// the ramp at the edge: black rubber
	float ramp = 1.0 - COLOR.r;
	col = mix(col, vec3(0.13) * (0.85 + 0.3 * mix(0.5, vn(p * 60.0), near)), ramp);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	float scuff = vn(p * 2.3) * 0.6 + vn(p * 9.0) * 0.4;
	ROUGHNESS = mix(0.24 + 0.16 * scuff + 0.25 * seam, 0.85, ramp);
	SPECULAR = mix(0.5, 0.25, ramp);
}
"""
