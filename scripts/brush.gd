# Landscaping you push your way through (Ted, Dec 20: "players should be able to walk through all of it, including things
# like... bushes and flowers and hell plants and heaven plants... but not wooden things like trees... there is a slowing
# effect, based on the size of what you're going through").
# Hedges are not in here any more (Ted, Dec 23: passing through them was "too OP, because it is now very easy to hide
# there, so let's make hedges as impassable as trees are"): solid again, every kind and the low one too (ground_block.gd).
#
# A leafy piece has no solid body in a game: only a ZONE, an Area3D on layers nothing else uses. Areas are never hit by
# an ordinary ray or sweep (collide_with_areas is off unless asked for), so nothing stands on one, bumps into it or gets
# stuck in it, and only what asks here knows it is there:
#   player.gd, minion.gd   everyone's own mover asks slow_at() and goes that much slower, whatever moves them (running,
#                          a dash, a leap, flying). They only ever go SLOWER, so the host's speed checks never see it
#   knock.gd               a loose prop sliding through goes slower too, as a disguised one does
#   projectile.gd          a blessing flies into a thick one and hits whoever is in there, but not out the other side
#   player.gd _update_boom the camera stays out of a thick one (unless you're in it yourself)
# What it costs is worked out from the size it is placed at: how much of a person it covers, how thick it is, and how
# dense it is (DENSE). First guesses, all of it; the Custom rule "brush" makes it all stronger or weaker.
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")

const LAYER := 1 << 20       # every zone
const THICK_LAYER := 1 << 21 # ...the ones thick enough to stop a blessing coming out the far side, and the camera
const THICK := 0.35          # (what counts as thick: this much speed lost at its own size)
const LEAST := 0.04          # less than this isn't worth slowing anyone for
const MOST := 0.85           # nobody is ever slowed more than this, whatever the rule says: you always get through
const TALL := 1.4            # m: covers a person
const WIDE := 0.9            # m: as thick as it needs to be to count fully
const SINK := 3.0            # m/s: how fast you drop down through something thick (landing on a big bush: you sink into it)

# How dense: the share of your speed something this dense takes at full size.
const GRASS := 0.12
const FLOWERS := 0.16
const LEAFY := 0.32          # ferns, tall flowers, reeds, the big snapping things
const BUSH := 0.72
const DENSE := {
	"evil_grass": GRASS, "evil_grass_tall": GRASS, "evil_grass_giant": 0.18, "evil_fingers": FLOWERS, "evil_weed": FLOWERS,
	"evil_eyes": FLOWERS, "evil_lily": FLOWERS, "evil_rose": FLOWERS, "evil_snapper": LEAFY, "evil_toadstools": FLOWERS,
	"evil_ooze": FLOWERS, "evil_puffballs": FLOWERS, "evil_bush_small": BUSH, "evil_bush_med": BUSH, "evil_bush_large": BUSH,
	"flowers_daisies": FLOWERS, "flowers_tulips": FLOWERS, "flowers_wild": FLOWERS, "flowers_lavender": FLOWERS,
	"flowers_roses_red": LEAFY, "flowers_roses_pink": LEAFY, "flowers_roses_white": LEAFY, "flowers_roses_yellow": LEAFY,
	"flowers_sunflowers": LEAFY, "flowers_hollyhocks": LEAFY, "flowers_rose_bush": BUSH, "flowers_bed_round": FLOWERS,
	"fern": LEAFY, "bush": BUSH, "bush_flowering": BUSH,
	"divine_lilies": FLOWERS, "divine_halo_flowers": FLOWERS, "divine_starbells": FLOWERS, "divine_feather_fern": LEAFY,
	"divine_gilded_bush": BUSH,
}
# Solid, though it grows: a trellis and an arch are timber lattice, the blossom tree has a trunk (plants.gd keeps their
# solid shapes), and ground_block.gd's hedges.
const SOLID := ["flowers_roses_climbing", "flowers_rose_arch", "divine_cloud_blossom",
	"edge_hedge", "hedge_tall", "hedge_tall_wild", "hedge_tall_autumn", "hedge_tall_snow", "hedge_tall_blossom", "hedge_tall_thorn"]
# Models (models.gd make_structure): [how dense, the zone's size or ZERO for the model's own, solid parts too?]
const MODELS := {
	"medieval/waterplant_A": [LEAFY, Vector3.ZERO, false], "medieval/waterplant_B": [LEAFY, Vector3.ZERO, false],
	"medieval/waterplant_C": [LEAFY, Vector3.ZERO, false],
	"medieval/building_grain": [0.34, Vector3(9.9, 1.3, 11.1), true],   # (the field's soil and the scarecrow stay solid)
}


# The share of your speed something this dense takes, `size` m as it stands (0..1), before the rule.
static func loss(dense: float, size: Vector3) -> float:
	var cover := clampf(size.y / TALL, 0.0, 1.0)
	var through := clampf(minf(size.x, size.z) / WIDE, 0.0, 1.0)
	var l := dense * pow(cover, 0.8) * lerpf(0.55, 1.0, through)
	return l if l >= LEAST else 0.0


static func thick(l: float) -> bool:
	return l >= THICK


# The zone for a piece (null: too slight to slow anyone). `size` is its size as built; a piece resized in Creative is
# worked out as it stands (slow_at reads the zone's scale).
static func zone(dense: float, shape: Shape3D, at: Vector3, size: Vector3) -> Area3D:
	if loss(dense, size) <= 0.0:
		return null
	var a := Area3D.new()
	a.name = "Brush"
	a.monitoring = false
	a.monitorable = false
	a.collision_mask = 0
	a.collision_layer = LAYER | (THICK_LAYER if thick(loss(dense, size)) else 0)
	a.set_meta("dense", dense)
	a.set_meta("brush_size", size)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	a.add_child(cs)
	return a


static func box_zone(dense: float, size: Vector3) -> Area3D:
	var b := BoxShape3D.new()
	b.size = size
	return zone(dense, b, Vector3.UP * size.y * 0.5, size)


# How much of its speed a body with this shape loses standing here (0 in the open).
static func loss_at(space: PhysicsDirectSpaceState3D, shape: Shape3D, xf: Transform3D) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = xf
	q.collision_mask = LAYER
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var worst := 0.0
	for hit: Dictionary in space.intersect_shape(q, 8):
		var a := hit["collider"] as Area3D
		if a != null and a.has_meta("dense"):
			var size: Vector3 = a.get_meta("brush_size")
			worst = maxf(worst, loss(a.get_meta("dense"), size * a.global_transform.basis.get_scale()))
	return clampf(worst * GameRules.f("brush"), 0.0, MOST)


# Is this point inside something thick?
static func in_thick(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = THICK_LAYER
	q.collide_with_areas = true
	q.collide_with_bodies = false
	return not space.intersect_point(q, 1).is_empty()


# Where a throw going from -> to comes out the far side of something thick, or null. (Rays start outside: one from
# `to` back finds the face it left by.)
static func way_out(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3):
	var q := PhysicsRayQueryParameters3D.create(to, from, THICK_LAYER)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	if in_thick(space, to):
		return null
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else null


# A model that is all leaves (or has some: MODELS) made pushable: no solid body in a game (Creative puts it back to
# click on: plants.gd pickable), and a zone the size of it.
static func soften(body: StaticBody3D, id: String, size: Vector3, scale: Vector3) -> void:
	var m: Array = MODELS[id]
	var sz: Vector3 = size if m[1] == Vector3.ZERO else (m[1] as Vector3) * scale
	if not m[2]:
		body.collision_layer = 0
		body.collision_mask = 0
		body.set_meta("pick_only", true)
	var z := box_zone(m[0], sz)
	if z != null:
		body.add_child(z)


# Leaves brushing past: a soft, papery burst. (Its own random numbers: never the game's shared ones.)
static var _sound: AudioStreamWAV


static func rustle_sound() -> AudioStreamWAV:
	if _sound != null:
		return _sound
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261220
	var rate := 22050
	var n := int(rate * 0.38)
	var data := PackedByteArray()
	data.resize(n * 2)
	var slow := 0.0
	var gust := 0.0
	var want := 0.0
	for i in n:
		var u := float(i) / n
		if i % 260 == 0:
			want = rng.randf_range(0.15, 1.0)   # (little separate brushes of leaf on leaf)
		gust = lerpf(gust, want, 0.012)
		var w := rng.randf_range(-1.0, 1.0)
		slow = lerpf(slow, w, 0.35)
		var s := (w - slow) * 0.35 + slow * 0.4
		data.encode_s16(i * 2, int(clampf(s * gust * sin(PI * pow(u, 0.6)) * 0.22, -1.0, 1.0) * 32767.0))
	_sound = AudioStreamWAV.new()
	_sound.format = AudioStreamWAV.FORMAT_16_BITS
	_sound.mix_rate = rate
	_sound.data = data
	return _sound
