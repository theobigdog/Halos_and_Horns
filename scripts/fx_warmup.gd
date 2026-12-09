# Ted, Nov 26 playtest: the game froze for up to a second the first time someone stomped, flung Hellfire or
# threw a Vacuum Orb (as a guest, and the orb for the host too). The first use of each effect made its sounds
# right then (synthesized in code: the orb's four take about half a second together, Hellfire's about 0.2 s)
# and compiled its shaders on the spot. Now:
#   sounds():          makes all those sounds in the background while the game starts up
#   shaders(camera):   draws every effect shader once, tiny, just in front of the camera for a few frames
#                      when a player's camera appears, so the graphics card has them all ready
extends RefCounted

const Effects = preload("res://scripts/effects.gd")
const Fire = preload("res://scripts/fire.gd")
const Vortex = preload("res://scripts/vortex.gd")
const Projectile = preload("res://scripts/projectile.gd")
const FireSounds = preload("res://scripts/fire_sounds.gd")
const StompSounds = preload("res://scripts/stomp_sounds.gd")
const VacuumSounds = preload("res://scripts/vacuum_sounds.gd")
const BlessingSounds = preload("res://scripts/blessing_sounds.gd")
const Blessings = preload("res://scripts/blessings.gd")
const ChapelBell = preload("res://scripts/chapel_bell.gd")

const VORTEX_SHADERS := ["core", "debris", "ground", "halo", "shell", "streak"]

static var _sounds_started := false


static func sounds() -> void:
	if _sounds_started:
		return
	_sounds_started = true
	var kinds: Array = Blessings.names() + ["book", "vacuum"]
	if not "sara_pixie" in kinds:
		kinds.append("sara_pixie")   # (Pixie Dust: a blessing not in the everyday list)
	WorkerThreadPool.add_task(func():
		# (only the pure _make functions run here; the caches are filled back on the main thread)
		var made := []
		made.append([FireSounds._cache, "whoosh", FireSounds._make_whoosh()])
		made.append([FireSounds._cache, "ignite", FireSounds._make_ignite()])
		made.append([FireSounds._cache, "burn", FireSounds._make_burn()])
		for level in StompSounds.LEVELS:
			made.append([StompSounds._cache, level, StompSounds._make(float(level) / (StompSounds.LEVELS - 1), level)])
		made.append([VacuumSounds._cache, "open", VacuumSounds._make_open()])
		made.append([VacuumSounds._cache, "suck", VacuumSounds._make_suck()])
		made.append([VacuumSounds._cache, "caught", VacuumSounds._make_caught()])
		made.append([VacuumSounds._cache, "close", VacuumSounds._make_close()])
		for k in kinds:
			made.append([BlessingSounds._cache, "impact_" + k, BlessingSounds._make_impact(k)])
			made.append([BlessingSounds._cache, "throw_" + k, BlessingSounds._make_throw(k)])
		made.append([null, "bell", ChapelBell.make_sound()])   # (the chapel's bell: about 0.3 s to make)
		_store.call_deferred(made))


static func _store(made: Array) -> void:
	for m in made:
		if m[0] == null:
			if ChapelBell._sound == null:
				ChapelBell._sound = m[2]
			continue
		var cache: Dictionary = m[0]
		if not cache.has(m[1]):
			cache[m[1]] = m[2]


static func _materials() -> Array:
	var mats := []
	for key in Effects.SHADERS:
		mats.append(Effects._mat(key))
	mats.append(Fire._shader("core", Fire.CORE_SHADER))
	mats.append(Fire._shader("dome", Fire.DOME_SHADER))
	mats.append(Fire._shader("ember", Fire.EMBER_SHADER))
	mats.append(Fire._shader("tongue", Fire.TONGUE_SHADER))
	for name in VORTEX_SHADERS:
		if not Vortex._shaders.has(name):
			var sh := Shader.new()
			sh.code = Vortex._code(name)
			Vortex._shaders[name] = sh
		var m := ShaderMaterial.new()
		m.shader = Vortex._shaders[name]
		mats.append(m)
	var sprite := ShaderMaterial.new()
	sprite.shader = Projectile._shader("sprite", Projectile.SPRITE_SHADER)
	mats.append(sprite)
	var ribbon := ShaderMaterial.new()
	ribbon.shader = Projectile._shader("ribbon", Projectile.RIBBON_SHADER)
	mats.append(ribbon)
	# (a rocket prop bursting is the first firework some rounds ever draw: map_fx.gd, both of its blends)
	var map_fx = load("res://scripts/map_fx.gd")
	mats.append(map_fx.material("fireworks"))
	mats.append(map_fx.material("smoke"))
	# (the Plague Doctor's censer smoke: drawn by every copy of that skin from the first frame it moves)
	mats.append(load("res://scripts/tall/plague_doctor_censer.gd").smoke_material())
	return mats


static func shaders(camera: Camera3D) -> void:
	if camera == null or DisplayServer.get_name() == "headless":
		return
	# (the textures made in code too: small, but no reason to make them mid-fight)
	Fire._scorch_textures()
	Effects._scorch_tex()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.002
	var dots := []
	for m in _materials():
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0   # (some move their vertices in the shader: keep them drawn anyway)
		camera.add_child(mi)
		mi.position = Vector3(0, 0, -0.3)
		dots.append(mi)
	# One of every thing that gets thrown, really built and held still, tiny, in front of the camera. (Ted,
	# Nov 28: the first Vacuum Orb of a game still froze it. The orb's own shader, the Blessed Water's and the
	# plain glowing materials were never in the list above: only the sprite and the ribbon were.) And the
	# vortex's shaders again on a MultiMesh, the way its streaks and debris draw them.
	# (they hang their trails and motes on whatever they are a child of: a tiny holder of their own, so
	# nothing of them is left on the camera afterwards)
	var held := Node3D.new()
	camera.add_child(held)
	held.position = Vector3(0, 0, -0.3)
	held.scale = Vector3.ONE * 0.004
	dots.append(held)
	var shots: Array = Blessings.names() + ["book", "vacuum"]
	if not "sara_pixie" in shots:
		shots.append("sara_pixie")   # (Pixie Dust: a blessing not in the everyday list)
	for k in shots:
		var shot := Projectile.new()
		shot.kind = k
		shot.book = k == "book"
		shot.color = Blessings.color(k) if k in Blessings.names() else (Color("#c9a3ff") if k == "sara_pixie" else Color(0.65, 0.35, 1.0))
		shot.visual_only = true
		held.add_child(shot)
		shot.set_physics_process(false)   # (it never flies, hits anything or makes a sound)
		for l in shot.find_children("*", "Light3D", true, false):
			l.free()   # (no flash of light on whatever is in front of us)
	for name in ["streak", "debris"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_custom_data(0, Color(0.5, 0.5, 0.5, 0.5))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var vm := ShaderMaterial.new()
		vm.shader = Vortex._shaders[name]
		mmi.material_override = vm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.extra_cull_margin = 4.0
		camera.add_child(mmi)
		mmi.position = Vector3(0, 0, -0.3)
		dots.append(mmi)
	# (a flying demon's fire and every flame kind with a look of its own (Effects.FLAME_LOOKS: the hearts, magma, the
	# deep's glow): drawn on a MultiMesh with colours and custom data in a game, so warm them that way too; the plain
	# quad above draws them once already, being in Effects.SHADERS. Ages of 1 and no jet power: compiled and drawn,
	# but nothing shows.)
	for key in ["fly_fire"] + Effects.FLAME_LOOKS.values():
		var fire := MultiMesh.new()
		fire.transform_format = MultiMesh.TRANSFORM_3D
		fire.use_colors = true
		fire.use_custom_data = true
		fire.mesh = quad
		fire.instance_count = 3
		for i in 3:
			fire.set_instance_transform(i, Transform3D.IDENTITY.scaled(Vector3.ONE * 0.01))
			fire.set_instance_color(i, Color(1.0, 0.45, 0.1))
			fire.set_instance_custom_data(i, Color(1.0 if i < 2 else 0.0, 0.5, 0.0, [0.0, 0.5, 1.0][i]))
		var fmi := MultiMeshInstance3D.new()
		fmi.multimesh = fire
		fmi.material_override = Effects._mat(key)
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fmi.extra_cull_margin = 4.0
		camera.add_child(fmi)
		fmi.position = Vector3(0, 0, -0.3)
		dots.append(fmi)
	var glass := MeshInstance3D.new()   # (a broken window's hole: main.gd)
	glass.mesh = quad
	glass.material_override = load("res://scripts/main.gd").glass_material()
	camera.add_child(glass)
	glass.position = Vector3(0, 0, -0.3)
	dots.append(glass)
	var tree := camera.get_tree()
	for i in 4:
		await tree.process_frame
	for d in dots:
		if is_instance_valid(d):
			d.queue_free()
