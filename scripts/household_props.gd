# Things of the house and the laundromat you can be (Dec 27): the bashful closet (household_props_closet.gd), a stack of folded clothes
# that gains a garment for every tenth it is sized up, brooms, mops, a vacuum and other appliances (household_props_shapes.gd), and what stands
# in a laundromat (laundry_props.gd). The shapes are made with household_props_kit.gd and electronics_kit.gd, the materials are
# household_props_look.gd's.
#
# Laid out as toy_props.gd and yard_props.gd: Act_ nodes are what E moves, everything ends exactly where it began. Three sorts of E:
#   TIME      something that happens and is over: sounds(), pose()
#   TOGGLES   something that stays as it is left, u 1 as built .. 0 the other way: toggle(), toggle_sounds()
#   TWO_WAY   something that comes back another way than it went (the closet): way_sounds(), go(), now()
# Every number here is a first guess.
extends RefCounted

const Look = preload("res://scripts/household_props_look.gd")
const Laundry = preload("res://scripts/laundry_props.gd")
static var Closet: GDScript:   # (shapes, read when first asked for, not before the menu)
	get:
		if Closet == null:
			Closet = load("res://scripts/household_props_closet.gd")
		return Closet
static var Moves: GDScript:
	get:
		if Moves == null:
			Moves = load("res://scripts/household_props_moves.gd")
		return Moves

const STACK := "house_clothes_stack"
const STACK_N := 10            # how many garments there are at 100%
const STACK_W := 0.36
const STACK_D := 0.30

# id: [label, size (measured), E kind, its palette sections]
const HOUSE := {
	"house_closet": ["Bashful closet", Vector3(1.43, 2.074, 0.692), "h_closet", ["Household", "Furniture"]],
	"house_clothes_stack": ["Stack of folded clothes", Vector3(0.36, 0.4173, 0.30), "h_stack", ["Household", "Laundromat"]],
	"house_broom": ["Broom", Vector3(0.336, 1.442, 0.088), "h_broom", ["Household"]],
	"house_mop_bucket": ["Mop and bucket", Vector3(0.409, 1.388, 0.388), "h_mop", ["Household"]],
	"house_dustpan": ["Dustpan and brush", Vector3(0.296, 0.963, 0.279), "h_dustpan", ["Household"]],
	"house_feather_duster": ["Feather duster", Vector3(0.416, 0.692, 0.422), "h_duster", ["Household"]],
	"house_vacuum": ["Vacuum cleaner", Vector3(0.342, 1.15, 0.501), "h_vacuum", ["Household"]],
	"house_ironing_board": ["Ironing board and iron", Vector3(1.26, 0.976, 0.397), "h_iron", ["Household", "Laundromat"]],
	"house_laundry_basket": ["Laundry basket", Vector3(0.618, 0.438, 0.42), "h_basket", ["Household", "Laundromat"]],
	"house_fan": ["Standing fan", Vector3(0.453, 1.171, 0.36), "h_fan", ["Household"]],
	"house_sewing_machine": ["Sewing machine", Vector3(0.465, 0.364, 0.261), "h_sew", ["Household"]],
	"house_toaster": ["Four-slice toaster", Vector3(0.455, 0.232, 0.279), "h_toaster", ["Household", "Kitchen"]],
}
static var SPECS := {}

const HOUSE_TOGGLES := {"h_fan": ["off", "on"]}
const HOUSE_TIME := {"h_stack": 1.5, "h_broom": 1.75, "h_mop": 2.6, "h_dustpan": 2.2, "h_duster": 1.7, "h_vacuum": 3.45, "h_iron": 2.45, "h_basket": 1.45, "h_sew": 2.1, "h_toaster": 2.0, "h_fan": 1.7}
const TWO_WAY := {"h_closet": ["shut", "open"]}
const HOUSE_VERBS := {"h_closet": "open / shut its doors", "h_stack": "hop", "h_broom": "sweep", "h_mop": "mop", "h_dustpan": "catch a dust bunny", "h_duster": "twirl", "h_vacuum": "vacuum",
		"h_iron": "iron", "h_basket": "toss a sock", "h_sew": "sew", "h_toaster": "pop up the toast", "h_fan": "switch on / off"}
static var TOGGLES := {}       # what they are called at 1 and at 0
static var TIME := {}
static var VERBS := {}

static var _cache := {}


static func _static_init() -> void:
	SPECS = HOUSE.duplicate()
	SPECS.merge(Laundry.SPECS)
	TOGGLES = HOUSE_TOGGLES.duplicate()
	TOGGLES.merge(Laundry.TOGGLES)
	TIME = HOUSE_TIME.duplicate()
	TIME.merge(Laundry.TIME)
	VERBS = HOUSE_VERBS.duplicate()
	VERBS.merge(Laundry.VERBS)


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2]


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": SPECS[id][3][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func state_name(kind: String, n: int) -> String:
	return (TWO_WAY[kind] if TWO_WAY.has(kind) else TOGGLES[kind])[n % 2] if TWO_WAY.has(kind) or TOGGLES.has(kind) else ""


# ---------------------------------------------------------------- the stack: sized up, it gains garments and stays as wide as it was

static func stack_count(scale: float) -> int:
	return maxi(roundi(STACK_N * scale), 2)


static func stack_size(scale: float) -> Vector3:
	return Vector3(STACK_W, load("res://scripts/household_props_shapes.gd").stack_height(stack_count(scale)), STACK_D)


# ---------------------------------------------------------------- built

static func _shapes(id: String, n: int) -> Dictionary:
	var k := {}
	match id:
		"house_closet": Closet.closet(k)
		STACK: load("res://scripts/household_props_shapes.gd").stack(k, n)
		_:
			if Laundry.SPECS.has(id):
				load("res://scripts/laundry_props_shapes.gd").build(k, id)
			else:
				load("res://scripts/household_props_shapes.gd").build(k, id)
	return k


# One node for all that stays (Act_Body), one for each part that moves. The meshes are made once and shared.
static func make(id: String, scale := 1.0) -> Node3D:
	var n := stack_count(scale) if id == STACK else 0
	var key := id if n == 0 else "%s %d" % [id, n]
	if not _cache.has(key):
		var k := _shapes(id, n)
		var piv: Dictionary = k.get("@piv", {})
		var hid: Array = k.get("@hid", [])
		var got := []
		var box := AABB()
		for b: String in k:
			if not b.begins_with("@"):
				var part := b.get_slice("|", 0)
				got.append([part, b.get_slice("|", 1), k[b].mesh()])
				if not part in hid:
					for v: Vector3 in k[b].v:
						var p: Vector3 = piv[part] * v if piv.has(part) else v
						box = AABB(p, Vector3.ZERO) if box == AABB() else box.expand(p)
		_cache[key] = [got, piv, hid, Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)]   # (stood on the ground, in the middle)
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	body.position = _cache[key][3]
	root.add_child(body)
	var nodes := {"body": body}
	for p: String in _cache[key][1]:
		var node := Node3D.new()
		node.visible = not p in _cache[key][2]
		node.name = "Act_" + p
		node.transform = _cache[key][1][p]
		body.add_child(node)
		nodes[p] = node
	for e: Array in _cache[key][0]:
		var mi := MeshInstance3D.new()
		mi.name = "%s_%s" % [e[0], e[1]]
		mi.mesh = e[2]
		mi.material_override = Look.material(e[1])
		mi.set_meta("mat", e[1])
		Look.dress(mi, e[1])
		(nodes[e[0]] as Node3D).add_child(mi)
	return root


# What lights up, spins or foams, in materials of its own from the first time it does anything: {"lit": ..., "live": ..., "suds": ...}
static func own(acts: Dictionary) -> Dictionary:
	var body: Node3D = acts["Body"]
	if not body.has_meta("own"):
		var mats := {}
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			var m: String = mi.get_meta("mat", "")
			if m in ["lit", "live", "suds"]:
				if not mats.has(m):
					mats[m] = Look.material(m).duplicate()
				mi.material_override = mats[m]
		body.set_meta("own", mats)
	return body.get_meta("own")


static func switch(acts: Dictionary, on: float) -> void:
	if on <= 0.0 and not (acts["Body"] as Node3D).has_meta("own"):
		return   # (one that was never on shares the still materials)
	var o := own(acts)
	for m: String in o:
		(o[m] as ShaderMaterial).set_shader_parameter("on", on)


# ---------------------------------------------------------------- E

static func sounds(kind: String) -> Array:
	return Laundry.sounds(kind) if kind.begins_with("l_") else Moves.sounds(kind)


static func toggle_sounds(kind: String, opening: bool) -> Array:      # (opening: going back to how it was built)
	return Laundry.toggle_sounds(kind, opening) if kind.begins_with("l_") else Moves.toggle_sounds(kind, opening)


static func ease_of(_kind: String, _opening: bool, x: float) -> float:
	return x


static func toggle(id: String, acts: Dictionary, u: float) -> void:
	if Laundry.SPECS.has(id):
		Laundry.toggle(id, acts, u)
	else:
		Moves.toggle(id, acts, u)


# t: seconds since E, exactly at rest at 0 and at its end.
static func pose(id: String, acts: Dictionary, t: float) -> void:
	if t <= 0.0 or t >= float(TIME[act(id)]):
		for p: String in acts:
			if p != "Body":
				(acts[p] as Node3D).transform = (acts[p] as Node3D).get_meta("rest")
				(acts[p] as Node3D).visible = (acts[p] as Node3D).get_meta("shown", true)
		(acts["Body"] as Node3D).transform = (acts["Body"] as Node3D).get_meta("rest")
		switch(acts, 0.0)
	elif Laundry.SPECS.has(id):
		Laundry.pose(id, acts, t)
	else:
		Moves.pose(id, acts, t)


static func way_sounds(kind: String, on: bool) -> Array:
	return Closet.sounds(on) if kind == "h_closet" else []


static func way_time(kind: String, on: bool) -> float:
	return Closet.TIME[0 if on else 1] if kind == "h_closet" else 0.0


static func now(_id: String, acts: Dictionary) -> Array:
	return Closet.now(acts)


static func go(_id: String, acts: Dictionary, on: bool, t: float, from: Array) -> void:
	Closet.go(acts, on, t, from)
