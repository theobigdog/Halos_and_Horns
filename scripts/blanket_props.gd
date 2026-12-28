# A blanket, sheet or picnic blanket of any size (Dec 27), a "building" kind, a structure you can't be: a cloth that lies on the ground,
# flat or a little wrinkled, in one of the patterns of blanket_props_look.gd. Made again at its size, never stretched: a bigger one has
# more squares and more flowers, and more wrinkles in the same places.
#   map keys (map_data.gd):  "look"    its pattern
#                            "lie"     absent: a little wrinkled. "flat"
#                            "drape"   how it hangs over what it was dropped on: blanket_props_drape.gd worked it out once, in Creative (Drop)
# Nothing bumps into it, as with rugs and carpets: feet and props stand on the floor under it. Only Creative's mouse feels it.
extends RefCounted

const Looks = preload("res://scripts/blanket_props_look.gd")
const KINDS := {"blanket": "Blanket, sheet or picnic blanket (any size)"}
const SIZE := Vector3(2.0, 0.04, 1.6)      # at size 1
const LIES := ["", "flat"]
const LIE_NAMES := ["A little wrinkled", "Flat"]

# m; all first guesses
const LEAST := 0.3         # its shortest side
const CELL := 0.045        # between two corners of its mesh
const MOST_CELLS := 7600   # a very big one has them farther apart
const UNDER := 0.002       # its underside over the floor
const CORNER := 0.05       # its corners are this round
const FOLD_EACH := 0.50    # one wrinkle in each square of this
const FOLD_HIGH := Vector2(0.010, 0.030)
const FOLD_WIDE := Vector2(0.020, 0.038)
const FOLD_LONG := Vector2(0.16, 0.42)     # half of its length
const KEPT := 60

static var _cache := {}
static var _order := []
static var _guard := Mutex.new()           # (main.gd makes pieces on a worker too)


class Cloth extends Node3D:
	@export var kind := ""
	@export var look := 0
	@export var lie := ""
	@export var drape := ""
	@export var made_at := Vector3.ONE
	@export var picked := false            # Creative: its mouse feels it (Plants.pickable)

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
			if kind != "" and not scale.is_equal_approx(made_at):
				load("res://scripts/blanket_props.gd").fit(self)
			if is_inside_tree():
				load("res://scripts/blanket_props.gd").on_grass(self, true)
		elif what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_EXIT_TREE:
			load("res://scripts/blanket_props.gd").on_grass(self, what == NOTIFICATION_ENTER_TREE)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(_kind: String) -> Array:
	return Looks.names()


static func size(_kind: String) -> Vector3:
	return SIZE


static func cats(_kind: String) -> Array:
	return ["Furniture", "Decorations", "Playground"]


static func materials() -> Array:
	return Looks.materials()


static func clean_lie(v) -> String:
	return v if typeof(v) == TYPE_STRING and v in LIES else ""


static func make(kind: String, look := 0) -> Node3D:
	var c := Cloth.new()
	c.name = "Blanket"
	c.kind = kind
	c.look = clampi(look, 0, Looks.LOOKS.size() - 1)
	fit(c)
	return c


# What a map may say of one (map_data.gd): how it lies.
static func clean(p: Dictionary, c: Dictionary) -> void:
	var lie := clean_lie(p.get("lie"))
	if lie != "":
		c["lie"] = lie
	if p.has("drape"):
		var hang: String = _drape().clean(p["drape"], cloth_size(_scale(c)))      # (of a cloth of this size, or it lies as before)
		if hang != "":
			c["drape"] = hang


static func _scale(p: Dictionary) -> Vector3:
	return Vector3(p["size"][0], p["size"][1], p["size"][2]) if p.has("size") else Vector3.ONE


static func _drape() -> GDScript:
	return load("res://scripts/blanket_props_drape.gd")


# How it lies, from its map piece.
static func set_up(root: Cloth, p: Dictionary) -> void:
	var lie := clean_lie(p.get("lie"))
	var hang := str(p.get("drape", ""))
	if lie != root.lie or hang != root.drape:
		root.lie = lie
		root.drape = hang
		fit(root)


static func fit(root: Cloth) -> void:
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
	var made: Array = _made(root.look, cloth_size(s), root.lie, root.drape)
	var mi := MeshInstance3D.new()
	mi.name = "Cloth"
	mi.mesh = made[0]
	mi.material_override = Looks.material(root.look)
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
	body.set_meta("soft", true)
	var cs := CollisionShape3D.new()
	cs.shape = made[1]
	cs.position = made[2]
	body.add_child(cs)
	root.add_child(body)


# The grass under those that lie on it stays down (NatureLook.TUFT_SHADER): the first 24 of them, the same on every screen.
static var _spread := []        # the cloths now in a map
static var _telling := false


static func on_grass(c: Cloth, there: bool) -> void:
	_spread.erase(c)
	if there:
		_spread.append(c)
	if not _telling:
		_telling = true
		_tell.call_deferred()


static func _tell() -> void:
	_telling = false
	var at := PackedVector4Array()
	var way := PackedVector4Array()
	for c in _spread:
		if not is_instance_valid(c) or not c.is_inside_tree() or c.drape != "" or at.size() >= 24:
			continue
		var t: Transform3D = c.global_transform
		var x := Vector2(t.basis.x.x, t.basis.x.z).normalized()
		var h := cloth_size(t.basis.get_scale()) * 0.5
		at.append(Vector4(t.origin.x, t.origin.y, t.origin.z, 0.0))
		way.append(Vector4(x.x, x.y, h.x, h.y))
	var many := at.size()
	at.resize(24)
	way.resize(24)
	for m: ShaderMaterial in [load("res://scripts/ground_block.gd")._tufts_mat(), load("res://scripts/flora_meadow.gd")._tuft_mat()]:
		if many > 0:
			m.set_shader_parameter("cloth_at", at)
			m.set_shader_parameter("cloth_way", way)
		if many > 0 or m.get_shader_parameter("cloths") != null:
			m.set_shader_parameter("cloths", many)


static func cloth_size(s: Vector3) -> Vector2:
	return Vector2(maxf(SIZE.x * s.x, LEAST), maxf(SIZE.z * s.z, LEAST))


# [mesh, what Creative's mouse feels, where that is]
static func _made(look: int, d: Vector2, lie: String, hang := "") -> Array:
	var key := "%s %.3f %.3f %.3f %s" % [lie, Looks.thick(look), d.x, d.y, hang.sha1_text() if hang != "" else ""]
	_guard.lock()
	if not _cache.has(key):
		var at: PackedVector3Array = _drape().unpack(hang, d) if hang != "" else PackedVector3Array()
		if at.is_empty():
			var b := BoxShape3D.new()
			b.size = Vector3(d.x, 0.012, d.y)
			_cache[key] = [_lying(d, lie == "flat", Looks.thick(look)), b, Vector3(0, 0.006, 0)]
		else:
			_cache[key] = _drape().mesh(at, d, Looks.thick(look)) + [Vector3.ZERO]
		_order.append(key)
		if _order.size() > KEPT:
			_cache.erase(_order.pop_front())
	var out: Array = _cache[key]
	_guard.unlock()
	return out


# ---------------------------------------------------------------- how it lies

# Where the mesh's lines run across a cloth d long: close together at its edges, for the binding.
static func lines(d: float, cell: float) -> PackedFloat32Array:
	var h := d * 0.5
	var out := PackedFloat32Array([-h, -h + 0.012, -h + 0.034])
	var n := maxi(ceili((d - 0.068) / cell), 1)
	for i in range(1, n):
		out.append(-h + 0.034 + (d - 0.068) * i / n)
	out.append_array([h - 0.034, h - 0.012, h])
	return out


static func cell_for(d: Vector2) -> float:
	return maxf(CELL, sqrt(d.x * d.y / MOST_CELLS))


static func _lying(d: Vector2, flat: bool, thick: float) -> ArrayMesh:
	var cell := cell_for(d)
	var us := lines(d.x, cell if not flat else maxf(cell, 0.12))
	var vs := lines(d.y, cell if not flat else maxf(cell, 0.12))
	var nu := us.size()
	var nv := vs.size()
	var high := PackedFloat32Array()
	high.resize(nu * nv)
	if not flat:
		_wrinkle(high, us, vs, d, cell)
	var p := PackedVector3Array()
	p.resize(nu * nv)
	for j in nv:
		for i in nu:
			var q := rounded(Vector2(us[i], vs[j]), d * 0.5)
			var edge := minf(d.x * 0.5 - absf(us[i]), d.y * 0.5 - absf(vs[j]))
			var y := UNDER + thick * (0.72 if edge < 0.006 else 1.0) + high[j * nu + i]
			if not flat:      # (the wrinkles have drawn it in a little, here more than there)
				var a := Vector2(sin(q.y * 4.1 + 1.0) + 0.6 * sin(q.y * 9.7 + q.x * 2.0), sin(q.x * 3.7 + 2.0) + 0.6 * sin(q.x * 8.9 + q.y * 2.3)) * 0.0085
				q += a - Vector2(signf(q.x), signf(q.y)) * 0.013 * smoothstep(0.3, 0.0, edge)
			p[j * nu + i] = Vector3(q.x, y, q.y)
	return cloth(p, us, vs, d, thick, 1.0 if flat else 0.0, high)


# The corners of a square turned round.
static func rounded(q: Vector2, h: Vector2, r := CORNER) -> Vector2:
	var c := Vector2(h.x - r, h.y - r)
	var v := Vector2(maxf(absf(q.x) - c.x, 0.0), maxf(absf(q.y) - c.y, 0.0))
	if v.x <= 0.0 or v.y <= 0.0:
		return q
	v *= maxf(v.x, v.y) / v.length()
	return Vector2((c.x + v.x) * signf(q.x), (c.y + v.y) * signf(q.y))


# Soft ridges, one in most squares of a grid laid out from the cloth's middle: they stay where they are when it grows.
static func _wrinkle(high: PackedFloat32Array, us: PackedFloat32Array, vs: PackedFloat32Array, d: Vector2, cell: float) -> void:
	var nu := us.size()
	var c := Vector2i(ceili(d.x * 0.5 / FOLD_EACH) + 1, ceili(d.y * 0.5 / FOLD_EACH) + 1)
	for cy in range(-c.y, c.y):
		for cx in range(-c.x, c.x):
			var h := func(k: float) -> float: return fposmod(sin(cx * 127.1 + cy * 311.7 + k * 74.7) * 43758.5453, 1.0)
			if h.call(1.0) > 0.86:
				continue
			var mid := (Vector2(cx, cy) + Vector2(h.call(2.0), h.call(3.0))) * FOLD_EACH
			var a: float = 0.5 + 1.3 * (h.call(4.0) - 0.5) + (PI * 0.5 if h.call(5.0) > 0.68 else 0.0)
			var along := Vector2(cos(a), sin(a))
			var long: float = lerpf(FOLD_LONG.x, FOLD_LONG.y, h.call(6.0))
			var wide: float = maxf(lerpf(FOLD_WIDE.x, FOLD_WIDE.y, h.call(7.0)), cell * 0.9)
			var up: float = lerpf(FOLD_HIGH.x, FOLD_HIGH.y, h.call(8.0) * h.call(9.0))
			var bend: float = (h.call(10.0) - 0.5) * 1.6
			var far := long + wide * 3.0
			for j in vs.size():
				if absf(vs[j] - mid.y) > far:
					continue
				for i in nu:
					if absf(us[i] - mid.x) > far:
						continue
					var q := Vector2(us[i], vs[j]) - mid
					var s := q.dot(along)
					var t := q.dot(Vector2(-along.y, along.x)) - bend * s * s
					var e := 1.0 - minf(s * s / (long * long), 1.0)
					# (steeper on one side than on the other, as a pushed fold is)
					var w := wide * (1.35 if t > 0.0 else 0.8)
					high[j * nu + i] = maxf(high[j * nu + i], up * e * e * exp(-t * t / (w * w))) + 0.18 * minf(high[j * nu + i], up * e * e * exp(-t * t / (w * w)))


# ---------------------------------------------------------------- its mesh

# A cloth through the points p (us x vs of them, row by row), its rim folded down by its thickness. Seen from both sides.
static func cloth(p: PackedVector3Array, us: PackedFloat32Array, vs: PackedFloat32Array, d: Vector2, thick: float, flat: float, high := PackedFloat32Array()) -> ArrayMesh:
	var nu := us.size()
	var nv := vs.size()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	for a in [n, uv, uv2, col]:
		a.resize(nu * nv)
	for j in nv:
		for i in nu:
			var k := j * nu + i
			var du := p[j * nu + mini(i + 1, nu - 1)] - p[j * nu + maxi(i - 1, 0)]
			var dv := p[mini(j + 1, nv - 1) * nu + i] - p[maxi(j - 1, 0) * nu + i]
			n[k] = dv.cross(du).normalized()
			if n[k] == Vector3.ZERO:
				n[k] = Vector3.UP
			uv[k] = rounded(Vector2(us[i], vs[j]), d * 0.5)
			uv2[k] = d * 0.5
			var open := 1.0
			if high.is_empty():         # (hanging: in a hollow of it, as seen from outside)
				var mid := (p[j * nu + maxi(i - 2, 0)] + p[j * nu + mini(i + 2, nu - 1)] + p[maxi(j - 2, 0) * nu + i] + p[mini(j + 2, nv - 1) * nu + i]) * 0.25
				open = clampf(1.0 - (mid - p[k]).dot(n[k]) * 16.0, 0.4, 1.0) if flat == 0.0 else 1.0
			else:                       # (in the valley beside a fold it is darker)
				var round_ := 0.25 * (high[j * nu + maxi(i - 1, 0)] + high[j * nu + mini(i + 1, nu - 1)] + high[maxi(j - 1, 0) * nu + i] + high[mini(j + 1, nv - 1) * nu + i])
				open = clampf(1.0 - (round_ - high[k]) * 70.0, 0.45, 1.0)
			col[k] = Color(open, flat, clampf(minf(d.x * 0.5 - absf(us[i]), d.y * 0.5 - absf(vs[j])) / 0.1, 0.0, 1.0), 1.0)
	var ix := PackedInt32Array()
	for j in nv - 1:
		for i in nu - 1:
			var a := j * nu + i
			var b := a + 1
			var c := a + nu
			var e := c + 1
			# (cut along the shorter way across: folds don't get teeth)
			if p[a].distance_squared_to(p[e]) <= p[b].distance_squared_to(p[c]):
				ix.append_array([a, b, e, a, e, c])
			else:
				ix.append_array([a, b, c, b, e, c])
	# the rim
	var ring := PackedInt32Array()
	for i in nu - 1:
		ring.append(i)
	for j in nv - 1:
		ring.append(j * nu + nu - 1)
	for i in range(nu - 1, 0, -1):
		ring.append((nv - 1) * nu + i)
	for j in range(nv - 1, 0, -1):
		ring.append(j * nu)
	var m := ring.size()
	var base := p.size()
	for r in m:
		var k := ring[r]
		var along := p[ring[(r + 1) % m]] - p[ring[(r + m - 1) % m]]
		var out := along.cross(n[k]).normalized()
		for low in 2:
			p.append(p[k] - (n[k] * thick * 0.72 if low == 1 else Vector3.ZERO))
			n.append(out if out != Vector3.ZERO else Vector3.RIGHT)
			uv.append(uv[k])
			uv2.append(uv2[k])
			col.append(Color(0.55 if low == 1 else 0.95, flat, 0.0, 1.0))
	for r in m:
		var a := base + r * 2
		var b := base + ((r + 1) % m) * 2
		ix.append_array([a, b + 1, a + 1, a, b, b + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out
