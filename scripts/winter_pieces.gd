# The winter structures of the map Snowed In: the village square's decorated tree and strings of colored lights to hang anywhere.
# Shapes: winter_shapes.gd; materials: winter_shaders.gd. The props (presents, sled) are winter_props.gd's.
extends RefCounted

const Shapes = preload("res://scripts/winter_shapes.gd")
const Mats = preload("res://scripts/winter_shaders.gd")
const FK = preload("res://scripts/fine_kit.gd")
const Timber = preload("res://scripts/refined_timber.gd")

const KINDS := {"winter_tree": "Decorated winter tree", "light_string": "String of colored lights"}
const SIZES := {"winter_tree": Vector3(4.0, 6.6, 4.0), "light_string": Vector3(6.0, 0.6, 0.12)}   # x, y, z in metres; origin = bottom middle (the string: its ends are at the top, x = -3 and 3)
const LOOKS := {"winter_tree": ["Red and gold", "Silver and blue", "Hellish: ember and iron"], "light_string": ["Many colors", "Warm white", "Red and green", "Hellish ember"]}

static var _built := {}   # what it is -> its mesh


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	return ["Decorations", "Plants/landscaping"] if kind == "winter_tree" else ["Decorations", "Lighting"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return Mats.materials()


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, looks(kind).size() - 1)
	if kind == "light_string":
		var y: float = SIZES[kind].y
		var s := string_along(PackedVector3Array([Vector3(-3, y, 0), Vector3(3, y, 0)]), look, 0.22, 0.49)
		s.name = "LightString"
		return s
	return _tree(look)


static func _tree(look: int) -> Node3D:
	var key := "tree|%d" % look
	if not _built.has(key):
		var made := Shapes.tree(look)
		var out := []
		for n: String in made:
			out.append([n, made[n].mesh() if made[n] is Shapes.Bag else made[n]])
		_built[key] = out
	var root := Node3D.new()
	root.name = "WinterTree"
	for e: Array in _built[key]:
		var n: String = e[0]
		var mi := MeshInstance3D.new()
		mi.name = n.capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		if n.begins_with("x_"):
			mi.material_override = FK.material(n)
		elif n == "timber":
			mi.material_override = Timber.material()
		else:
			mi.material_override = Mats.material("embers" if n == "needles" and look == 2 else n)
			if n in ["lights", "glow", "snow"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if n == "glow":
				mi.extra_cull_margin = 0.8   # (its shader draws it bigger than it is)
		root.add_child(mi)
	# solid: the tub, the trunk, and the boughs from 1.35 m up (a demon can duck in under them, an angel cannot)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	for c: Array in [[0.51, 0.0, 0.5], [0.15, 0.5, 1.4]]:
		var cy := CylinderShape3D.new()
		cy.radius = c[0]
		cy.height = c[2] - c[1]
		_solid(body, cy, (c[1] + c[2]) * 0.5)
	for c: Array in [[1.3, 1.35, 0.98, 3.3], [0.98, 3.3, 0.12, 6.0]]:
		var pts := PackedVector3Array()
		for i in 10:
			var d := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0))
			pts.append(d * c[0] + Vector3.UP * c[1])
			pts.append(d * c[2] + Vector3.UP * c[3])
		var cone := ConvexPolygonShape3D.new()
		cone.points = pts
		_solid(body, cone, 0.0)
	root.add_child(body)
	return root


static func _solid(body: StaticBody3D, shape: Shape3D, y: float) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = y
	body.add_child(cs)


# Colored lights along any line of points (at least two): a dark wire, sockets, glass bulbs hanging down, evenly spaced, colors in turn.
# look: as LOOKS of light_string. spacing: metres between bulbs. sag: how far the wire hangs in the middle of each stretch
# between two points. The bulbs reach about 8 cm below the wire. One mesh, one material (one draw call), no shadow, nothing solid;
# the same line asked for twice is built once.
static func string_along(points: PackedVector3Array, look := 0, spacing := 0.22, sag := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Lights"
	look = clampi(look, 0, Shapes.BULBS.size() - 1)
	var key := "%s|%d|%.4f|%.4f" % [points, look, spacing, sag]
	if not _built.has(key):
		var b := Shapes.Bag.new()
		Shapes.lights(b, points, Shapes.BULBS[look], maxf(spacing, 0.06), sag, 17, 1.0, look == 3)
		_built[key] = b.mesh() if not b.v.is_empty() else null
	if _built[key] == null:
		return root
	var mi := MeshInstance3D.new()
	mi.name = "Bulbs"
	mi.mesh = _built[key]
	mi.material_override = Mats.material("lights")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grime", true)
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	return root
