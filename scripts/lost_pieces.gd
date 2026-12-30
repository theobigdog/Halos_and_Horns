# The building set of the map Lost & Found, heaven's lost-property warehouse: a great barn from the inside in one piece, walls to stand
# in it with their ways through, big racks one can walk on and crawl under, a gallery's parts, a claims counter, hanging signs, an open
# umbrella big enough to stand on, and Mount Sock. "building" kinds, structures you can't be. Shapes, what is solid and surfaces:
# lost_barn.gd (the barn, walls, ways through, doors), lost_racks.gd (racks, gallery, counter, signs), lost_mount.gd, lost_props_shapes.gd.
#
# Origins: the bottom middle; the barn's is the middle of its floor. Walls are 16 cm thick and seen from both sides.
# Any size: what is in FITTED is made again at its true size when scaled, never stretched. Hatches and vents keep their size whatever
# the wall's: an angel crouches through a hatch, only a demon fits a vent, and only a demon fits under a rack.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const WD = preload("res://scripts/well_done_shaders.gd")
const Room = preload("res://scripts/museum_room.gd")             # (a hatch's brass and a vent's steel)
const LS = preload("res://scripts/lost_shaders.gd")
const Barn = preload("res://scripts/lost_barn.gd")
const Racks = preload("res://scripts/lost_racks.gd")
const Mount = preload("res://scripts/lost_mount.gd")
const Brolly = preload("res://scripts/lost_props_shapes.gd")
const PS = preload("res://scripts/lost_props_shaders.gd")
const ParasolFold = preload("res://scripts/parasol_fold.gd")   # (E: the umbrella's)
const COMES_BACK := 5.0      # s the hanging umbrella stays shut: nobody could reach it to open it again (first guess)

const KINDS := {
	"lf_barn": "Great barn from the inside (56 x 48 m)", "lf_wall": "Barn partition", "lf_opening": "Barn doorway",
	"lf_hatch": "Barn staff hatch (both teams, crouching)", "lf_vent": "Barn vent (demons only)", "lf_beltgate": "Baggage hatches for a conveyor belt",
	"lf_doors": "Great barn doors (shut)", "lf_rack": "Big rack (walk on it, crawl under it)", "lf_deck": "Gallery floor", "lf_rail": "Gallery railing",
	"lf_post": "Gallery post", "lf_stair": "Gallery stair", "lf_mount": "Mount Sock", "lf_umbrella": "Hanging umbrella (stand on it)",
	"lf_counter": "Claims counter with a bell", "lf_sign": "Hanging sign (lost property)",
}
const SIZES := {
	"lf_barn": Barn.BARN, "lf_wall": Vector3(3.0, 4.0, 0.3), "lf_opening": Vector3(3.0, 4.0, 0.3), "lf_hatch": Vector3(3.0, 4.0, 0.3), "lf_vent": Vector3(1.5, 4.0, 0.3),
	"lf_beltgate": Vector3(6.0, 4.0, 0.3), "lf_doors": Barn.DOORS, "lf_rack": Racks.RACK, "lf_deck": Vector3(3.0, 0.3, 3.0), "lf_rail": Vector3(3.0, 1.0, 0.13),
	"lf_post": Vector3(0.32, 3.7, 0.32), "lf_stair": Racks.STAIR, "lf_mount": Mount.SIZE, "lf_umbrella": Vector3(2.6, 2.3, 2.6), "lf_counter": Racks.COUNTER, "lf_sign": Racks.SIGN,
}
const FITTED := ["lf_wall", "lf_opening", "lf_hatch", "lf_vent", "lf_beltgate", "lf_rack", "lf_deck", "lf_rail", "lf_post", "lf_sign"]   # (made again at their size)
const FLAT := ["lf_wall", "lf_opening", "lf_hatch", "lf_vent", "lf_beltgate"]
const KEPT := 90                                                     # sizes other than 1 kept ready
const BARNS := ["With its roof", "Open above (no roof)"]
const BROLLIES := ["Red", "Yellow", "Blue", "Green", "Pink"]

static var _cache := {}
static var _sized := []
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)


class Fitted extends Node3D:
	@export var kind := ""
	@export var look := 0
	@export var made_at := Vector3.ONE
	@export var color := ""   # (a sign's: choir_colors.gd)

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/lost_pieces.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func fits(kind: String) -> bool:
	return kind in FITTED


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	match kind:
		"lf_barn": return BARNS
		"lf_rack": return Racks.RACKS
		"lf_post": return Racks.POSTS
		"lf_umbrella": return BROLLIES
		"lf_sign": return Racks.SIGNS
	return []


static func cats(kind: String) -> Array:
	match kind:
		"lf_sign": return ["Warehouse", "Signs"]
		"lf_rack", "lf_counter": return ["Warehouse", "Furniture"]
		"lf_mount", "lf_umbrella", "lf_barn": return ["Warehouse"]
	return ["Warehouse", "Fences/pillars/walls"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	var out := []
	for p: GDScript in [LS, Mount, PS]:
		out.append_array(p.materials())
	return out


# A bucket's material by its name alone. "lf_...", "lm_...", "lp_...", "mr_...": the shape files' own surfaces; the rest are the kits'.
static func material(b: String) -> Material:
	for p: GDScript in [LS, Mount, PS, Room]:
		if p.owns(b):
			return p.material(b)
	return WD.material(b)


static func dress(mi: MeshInstance3D, b: String) -> void:
	for p: GDScript in [LS, Mount, PS, Room]:
		if p.owns(b):
			mi.material_override = p.material(b)
			mi.set_meta("no_grime", true)
			p.dress(mi, b)
			return
	WD.dress(mi, b)


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, maxi(looks(kind).size() - 1, 0))
	var root: Node3D
	if fits(kind):
		var f := Fitted.new()
		f.kind = kind
		f.look = look
		root = f
	else:
		root = Node3D.new()
	root.name = kind.to_pascal_case()
	_fill(root, kind, look, Vector3.ONE)
	return root


static func fit(root: Fitted) -> void:
	var s := root.scale.abs()
	root.made_at = root.scale
	for c in root.get_children():
		if c.has_meta(&"lf_part"):
			root.remove_child(c)
			if root.is_inside_tree():
				c.queue_free()
			else:
				c.free()
	if s.is_equal_approx(Vector3.ONE):
		_fill(root, root.kind, root.look, Vector3.ONE)
	else:
		var real := Node3D.new()
		real.name = "Fit"
		real.set_meta(&"lf_part", true)
		real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
		_fill(real, root.kind, root.look, s)
		root.add_child(real)
	if root.color != "":
		load("res://scripts/choir_colors.gd").paint(root, root.kind, root.look, Color(root.color))


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var c: Array = _made(kind, look, at)
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.set_meta(&"lf_part", true)
		mi.set_meta("no_collide", true)
		dress(mi, e[0])
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.set_meta(&"lf_part", true)
	for s: Array in c[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.position = s[1]
		body.add_child(cs)
	root.add_child(body)
	if c.size() > 2:   # (it folds: its canopy, the first of its solids, is a body of its own)
		var canopy := StaticBody3D.new()
		canopy.collision_layer = 1
		body.get_child(0).reparent(canopy, false)
		var mi := root.get_child(0) as MeshInstance3D
		var top := Brolly.BIG_TALL * Brolly.BIG
		var fold := ParasolFold.hang(root, mi, [mi.mesh] + c[2], canopy, top - Brolly.BIG_DOME * Brolly.BIG, top, Brolly.REACH * Brolly.BIG * cos(PI / 8.0), 0.0)
		fold.set_meta(&"lf_part", true)
		fold.chest_high = top - 0.2
		fold.comes_back = COMES_BACK


# The size a piece has at this scale. (A wall's thickness, a rack's height and depth stay.)
static func _dims(kind: String, at: Vector3) -> Vector3:
	var d: Vector3 = SIZES[kind] * at
	if kind in FLAT:
		return Vector3(maxf(d.x, 0.3), maxf(d.y, 0.6), 0.16)
	match kind:
		"lf_rack": return Vector3(maxf(d.x, 1.6), Racks.RACK.y, Racks.RACK.z)
		"lf_rail": return Vector3(maxf(d.x, 0.4), 1.0, 0.13)
		"lf_deck": return Vector3(maxf(d.x, 0.4), 0.3, maxf(d.z, 0.4))
		"lf_post": return Vector3(0.32, maxf(d.y, 1.2), 0.32)
		"lf_sign": return Vector3(Racks.SIGN.x, maxf(d.y, 1.1), Racks.SIGN.z)   # (longer chains)
	return d


# [[bucket, mesh], ...], [[shape, where], ...]
static func _made(kind: String, look: int, at: Vector3) -> Array:
	var key := "%s#%d" % [kind, look]
	var unit := at.is_equal_approx(Vector3.ONE)
	if not unit:
		key += " %.4f %.4f %.4f" % [at.x, at.y, at.z]
	_guard.lock()
	if _cache.has(key):
		var had: Array = _cache[key]
		_guard.unlock()
		return had
	var d := _dims(kind, at)
	var k := {}
	var solid := []
	var ready := []                  # (meshes that come out of a file)
	match kind:
		"lf_barn":
			Barn.barn(k, look == 0)
			solid = Barn.barn_solids(look == 0)
		"lf_wall", "lf_opening", "lf_hatch", "lf_vent":
			Barn.wall(k, d.x, d.y, kind.trim_prefix("lf_"))
			solid = Barn.wall_solids(d.x, d.y, kind.trim_prefix("lf_"))
		"lf_beltgate":
			Barn.beltgate(k, d.x, d.y)
			solid = Barn.wall_solids(d.x, d.y, "beltgate")
		"lf_doors":
			Barn.doors(k)
			solid = Barn.doors_solids()
		"lf_rack":
			Racks.rack(k, d.x, look)
			solid = Racks.rack_solids(d.x, look)
		"lf_deck":
			Racks.deck(k, d.x, d.z)
			solid = [Barn._box(-d.x * 0.5, d.x * 0.5, 0, 0.3, -d.z * 0.5, d.z * 0.5)]
		"lf_rail":
			Racks.rail(k, d.x)
			solid = [Barn._box(-d.x * 0.5, d.x * 0.5, 0, 1.0, -0.05, 0.05)]
		"lf_post":
			Racks.post(k, d.y, look)
			solid = [Barn._box(-0.1, 0.1, 0, d.y, -0.1, 0.1), Barn._box(-0.16, 0.16, 0, 0.12, -0.16, 0.16)]
		"lf_stair":
			Racks.stair(k)
			solid = Racks.stair_solids()
		"lf_mount":
			ready = Mount.meshes()
			solid = Mount.solids()
		"lf_umbrella":
			Brolly.big_umbrella(k, look)
			solid = Brolly.big_umbrella_solids()
		"lf_counter":
			Racks.counter(k)
			solid = Racks.counter_solids()
		"lf_sign":
			Racks.sign_board(k, look, d.y)
			solid = [Barn._box(-Racks.SIGN.x * 0.5, Racks.SIGN.x * 0.5, -0.03, Racks.BOARD + 0.03, -0.045, 0.045)]
	var out := ready.duplicate()
	var names := k.keys()
	names.sort()
	for b: String in names:
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() > 0:
			out.append([b, mesh])
	_cache[key] = [out, solid] + ([Brolly.big_umbrella_stages(look)] if kind == "lf_umbrella" else [])
	if not unit:
		_sized.append(key)
		if _sized.size() > KEPT:
			_cache.erase(_sized.pop_front())
	var done: Array = _cache[key]
	_guard.unlock()
	return done
