# Character bodies, shared by your own player and everyone else's: KayKit characters dressed in an
# outfit (characters.gd), angels with halos and feathered wings, demons smaller with horns and bat wings.
# Built with their feet at y = 0, facing -Z.
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const Characters = preload("res://scripts/characters.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const BodyBuilder = preload("res://scripts/body_builder.gd")

const BODY_HEIGHT := 1.7       # angel height
const BODY_RADIUS := 0.35
const DEMON_SCALE := 0.6       # demons are 60% of angel size at x1 (the standard rule is x1.1: 66%)


# (Custom rules: each side's size; Nov 27)
static func scale_for(role: String) -> float:
	return GameRules.f("angel_size") if role == "angel" else DEMON_SCALE * GameRules.f("demon_size")


static func height_for(role: String) -> float:
	return BODY_HEIGHT * scale_for(role)


static func make_shape(role: String) -> CapsuleShape3D:
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS * scale_for(role)
	capsule.height = BODY_HEIGHT * scale_for(role)
	return capsule


# What a player bumps into things with in their own body, standing or crouched, with its foot at 0: [shape, transform]. One for all of
# them, only to try things out with (is there room, does it fit through); a body gets its own of make_shape.
const CROUCH_SHARE := 0.62   # (player.gd says why)
static var _solids := {}

static func solid(role: String, low := false) -> Array:
	if not _solids.has([role, low]):
		var cap := make_shape(role)
		if low:
			cap.height = low_height(cap)
		_solids[[role, low]] = [cap, Transform3D(Basis(), Vector3.UP * cap.height * 0.5)]
	return _solids[[role, low]]


static func low_height(cap: CapsuleShape3D) -> float:
	return maxf(cap.height * CROUCH_SHARE, cap.radius * 2.0 + 0.05)


# A player's body: a character dressed in their outfit (characters.gd). Demons are smaller. Built in the background
# (Dec 9: building one on the spot froze the game for a second or more, and players were dropped): a body already built
# comes at once; otherwise a rig that shows the old capsule until its body is ready (body_builder.gd, `pending`).
static func make(role: String, outfit := {}) -> Node3D:
	var c := BodyBuilder.body(role, outfit, BODY_HEIGHT, func() -> Node3D:
		var s := make_capsule(role)
		s.scale = Vector3.ONE   # (the rig itself is scaled below)
		return s)
	if c == null:
		return make_capsule(role)
	if scale_for(role) != 1.0:
		c.scale = Vector3.ONE * scale_for(role)
	return c


# The same, built right here and now (tests and tools: the game itself never waits for a body).
static func make_now(role: String, outfit := {}) -> Node3D:
	var c := Characters.build(role, outfit, BODY_HEIGHT)
	if c != null and c.get_child_count() > 0:
		if scale_for(role) != 1.0:
			c.scale = Vector3.ONE * scale_for(role)
		return c
	return make_capsule(role)


# Builds this look in the background now, so it is there at once when someone wears it.
static func prebuild(role: String, outfit := {}) -> void:
	BodyBuilder.prebuild(role, outfit, BODY_HEIGHT)


# Keeps these looks' pieces on disk, built in the background when nothing else is ([role, outfit] each): body_builder.gd.
static func warm(list: Array) -> void:
	BodyBuilder.warm(list, BODY_HEIGHT)


# Is this look's body ready to put on at once?
static func is_ready(role: String, outfit := {}) -> bool:
	return BodyBuilder.is_ready(role, outfit, BODY_HEIGHT)


# The original placeholder (vertical Tylenol), kept as a fallback.
static func make_capsule(role: String) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	capsule.radial_segments = 24   # (the default, 64 x 8, is 2,000 triangles)
	capsule.rings = 6
	body.mesh = capsule
	body.position.y = BODY_HEIGHT / 2.0
	root.add_child(body)
	if role == "angel":
		body.material_override = PropLib.mat(Color(0.95, 0.95, 1.0))
		var halo := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.rings = 32   # (Godot's default 64 x 32 is ~4000 triangles; Nov 26 audit)
		torus.ring_segments = 12
		torus.inner_radius = 0.18
		torus.outer_radius = 0.25
		halo.mesh = torus
		var gold := PropLib.mat(Color(1.0, 0.85, 0.3))
		gold.emission_enabled = true
		gold.emission = Color(1.0, 0.85, 0.3)
		halo.material_override = gold
		halo.position.y = 1.95
		root.add_child(halo)
	else:
		body.material_override = PropLib.mat(Color(0.75, 0.12, 0.12))
		for side in [-1.0, 1.0]:
			var horn := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.08
			cone.height = 0.3
			cone.radial_segments = 12
			cone.rings = 1
			horn.mesh = cone
			horn.material_override = PropLib.mat(Color(0.15, 0.1, 0.1))
			horn.position = Vector3(0.17 * side, 1.75, 0.0)
			horn.rotation.z = -0.35 * side
			root.add_child(horn)
			var eye := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radial_segments = 12   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
			sphere.rings = 6
			sphere.radius = 0.06
			sphere.height = 0.12
			eye.mesh = sphere
			var yellow := PropLib.mat(Color(1.0, 0.9, 0.1))
			yellow.emission_enabled = true
			yellow.emission = Color(1.0, 0.9, 0.1)
			eye.material_override = yellow
			eye.position = Vector3(0.12 * side, 1.45, -0.31)   # -Z is forward
			root.add_child(eye)
		root.scale = Vector3.ONE * scale_for(role)
	return root
