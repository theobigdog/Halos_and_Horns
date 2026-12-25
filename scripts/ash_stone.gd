# The ash daylight pieces (Ted, Dec 22: the "bone swamp" picture "as-is" in 3D; Dec 23: "the quality is not good, and the tree
# looks very unnaturally pieced together", so every one was made again from nothing). "building" kinds, not walk-in, origin the
# bottom middle. The pale flagstones with lava between them are the ground kind "lava_flags" (ground_block.gd, ash_ground.gd).
#   stone_tree           one great petrified tree: roots, trunk and limbs run into each other, embers in a few cracks; four
#                        alcoves between its roots to hide in (hollows())
#   slab_mound_small/large    outcrops of tilted, jointed beds; the large one climbs in steps and has a cave under its cap
#   slab_ledge_low/mid/high   level-topped outcrops: hard beds standing out over soft ones, fallen stones at the foot
#   stone_pillar_leaning      a leaning, wind-cut stack
#   charred_*            burnt trees (Dec 24): a tall snapped snag, a leaning one with a few bare limbs, a split trunk a small demon
#                        can stand in, a fallen one, a stump (ash_wood.gd draws them)
#   flame_grass, flame_grass_strip    burning grass (flame_grass.gd): walked through (the body is only for clicking in Creative)
# The stone is sculpted, not built here: tools/ash_sculpt.py says how, ash_rock.gd draws it. This file is the way in: the kinds,
# their sizes, looks, what you bump into and where you can hide. Sizes, tops and alcoves are the first versions' own, so maps
# made with those still fit. Every number is a first guess.
extends RefCounted

const Rock = preload("res://scripts/ash_rock.gd")
const Wood = preload("res://scripts/ash_wood.gd")
const FlameGrass = preload("res://scripts/flame_grass.gd")

const KINDS := {
	"stone_tree": "Great stone tree (ember seams)",
	"slab_mound_small": "Slab mound, small",
	"slab_mound_large": "Slab mound, large (climbable, hollow)",
	"slab_ledge_low": "Slab ledge, low",
	"slab_ledge_mid": "Slab ledge, middle",
	"slab_ledge_high": "Slab ledge, high",
	"stone_pillar_leaning": "Leaning rock pillar",
	"flame_grass": "Flame-grass (patch)",
	"flame_grass_strip": "Flame-grass (strip)",
	"charred_snag": "Charred tree: tall snag",
	"charred_leaning": "Charred tree: leaning, bare limbs",
	"charred_hollow": "Charred tree: split trunk (hollow)",
	"charred_fallen": "Charred tree: fallen trunk",
	"charred_stump": "Charred tree: stump with roots",
}
const TREE_LOOKS := ["Black basalt", "Ash grey", "Rust-brown", "Cold (no embers)"]
const STONE_LOOKS := ["Black basalt", "Ash grey", "Rust-brown"]
const WOOD_LOOKS := ["Black char", "Ash grey", "Cold (no embers)", "Rust-brown"]
const GRASS_LOOKS := FlameGrass.LOOKS
const SIZES := {
	"stone_tree": Vector3(19.5, 13.0, 16.0), "slab_mound_small": Vector3(3.0, 0.9, 2.6), "slab_mound_large": Vector3(6.5, 2.2, 5.5),
	"slab_ledge_low": Vector3(5.0, 0.9, 3.5), "slab_ledge_mid": Vector3(5.0, 1.8, 3.5), "slab_ledge_high": Vector3(5.5, 3.4, 4.0),
	"stone_pillar_leaning": Vector3(3.0, 8.0, 3.0), "flame_grass": Vector3(1.6, 0.35, 1.6), "flame_grass_strip": Vector3(3.0, 0.35, 0.7),
	"charred_snag": Vector3(3.2, 7.6, 3.4), "charred_leaning": Vector3(3.9, 6.0, 2.3), "charred_hollow": Vector3(3.1, 5.3, 3.1),
	"charred_fallen": Vector3(6.4, 1.9, 2.4), "charred_stump": Vector3(3.2, 1.8, 3.5),
}
const GRASS := ["flame_grass", "flame_grass_strip"]
const HOLLOW_AT := [48.0, 140.0, 230.0, 318.0]   # the tree's alcoves: degrees from +x towards +z
const HOLLOW_SPOT := 1.75         # where someone stands in one, from the trunk's middle
const TRUNK_HOLLOW := Vector3(0.0, 0.0, 0.02)  # ...and in the split trunk: a small demon only, an angel is too wide for the split
const MOUND_HOLLOW := Vector2(0.55, 0.45)      # ...and in the large mound's cave
const TREE_LIGHTS := [[Vector3(-2.35, 5.1, 0.7), 0.7, 2.6]]   # where, energy, reach


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind := "") -> Array:
	return WOOD_LOOKS if Wood.has(kind) else TREE_LOOKS if kind == "stone_tree" else (GRASS_LOOKS if kind in GRASS else STONE_LOOKS)


static func size(kind := "stone_tree") -> Vector3:
	return SIZES.get(kind, Vector3.ONE)


# Creative's palette sections.
static func cats(kind: String) -> Array:
	return ["Hell garden", "Plants/landscaping"] if kind == "stone_tree" or kind in GRASS or Wood.has(kind) else ["Ground", "Hell garden"]


# Where someone can stand hidden (on the ground, the piece's own space).
static func hollows(kind := "stone_tree") -> Array:
	if kind == "stone_tree":
		return HOLLOW_AT.map(func(a: float) -> Vector3: return Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * HOLLOW_SPOT)
	if kind == "charred_hollow":
		return [TRUNK_HOLLOW]
	return [Vector3(MOUND_HOLLOW.x, 0, MOUND_HOLLOW.y)] if kind == "slab_mound_large" else []


static func make(kind := "stone_tree", look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "stone_tree"
	look = clampi(look, 0, looks(kind).size() - 1)
	var grass := kind in GRASS
	var root := FlameGrass.make(kind == "flame_grass_strip", look, SIZES[kind]) if grass else Node3D.new()
	root.name = kind.to_pascal_case()
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	if grass:   # (nothing to bump into in a game; Creative clicks it: plants.gd pickable)
		body.collision_layer = 0
		body.collision_mask = 0
		body.set_meta("pick_only", true)
		var b := BoxShape3D.new()
		b.size = (SIZES[kind] as Vector3) * Vector3(0.9, 0.8, 0.9)
		_shape(body, b, Vector3(0, b.size.y * 0.5, 0))
		root.add_child(body)
		return root
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = Rock.mesh(kind)
	mi.material_override = Wood.material(kind, look) if Wood.has(kind) else Rock.material(kind, look)
	root.add_child(mi)
	for s: Shape3D in Rock.shapes(kind):
		_shape(body, s)
	root.add_child(body)
	if kind == "stone_tree" or kind in Wood.TWIGGY:
		var tw := MeshInstance3D.new()
		tw.name = "Twigs"
		tw.mesh = Rock.mesh(kind + "_twigs")
		tw.material_override = Wood.material(kind, look, true) if Wood.has(kind) else Rock.material(kind, look, true)
		tw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tw.set_meta("no_collide", true)
		root.add_child(tw)
	if kind == "stone_tree":
		root.set_meta("hollows", hollows(kind))
		if look != 3:
			for spec: Array in TREE_LIGHTS:
				var l := OmniLight3D.new()
				l.name = "EmberGlow"
				l.light_color = Color(1.0, 0.45, 0.16)
				l.light_energy = spec[1]
				l.omni_range = spec[2]
				l.omni_attenuation = 1.4
				l.shadow_enabled = false
				l.light_specular = 0.0
				l.light_volumetric_fog_energy = 0.0
				l.position = spec[0]
				root.add_child(l)
	return root


static func _shape(body: StaticBody3D, s: Shape3D, at := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.position = at
	body.add_child(cs)


# Every material these use (fx_warmup.gd compiles them before a round).
static func materials() -> Array:
	return Rock.materials() + Wood.materials() + FlameGrass.materials()
