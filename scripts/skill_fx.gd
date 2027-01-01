# What everyone sees and hears of a skill or a power-up going off. A round (main.gd fx) and the Tutorial's clips
# (tutorial_stage.gd) both show it through here, so a clip can never differ from the game.
#   SkillFx.show(self, "stomp", [where, drop])
# `on` is whoever is showing it: main.gd or a clip's stage. It has
#   fx_parent() -> Node                               what the effects hang under
#   _blast_props(center, radius, strength)            the loose props near there fly
#   _shake_near(where, amount, reach)                 the camera shakes, if it's near enough
#   _play_at(stream, where, pitch, db)                a sound from a spot
#   _too_low(where)                                   a stomp from too low: tell whoever did it (a round only)
#   _shriek(where)                                    the Fear skill's shriek, for whoever is near enough
#   stands_off (a clip's stage only)                  how many times as far off as a player's camera it is watched from (_near)
# What a skill does to anybody (hurting, shoving, stunning) isn't here: the host decides that (main.gd, net_game.gd).
extends RefCounted

const Effects = preload("res://scripts/effects.gd")
const Skills = preload("res://scripts/skills.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const DemonBlast = preload("res://scripts/demon_blast.gd")
const StompSounds = preload("res://scripts/stomp_sounds.gd")
const BlessingSounds = preload("res://scripts/blessing_sounds.gd")
const LiquidFire = preload("res://scripts/liquid_fire.gd")
const BlindPowder = preload("res://scripts/blind_powder.gd")
const RighteousChains = preload("res://scripts/righteous_chains.gd")
const NeutralizeFx = preload("res://scripts/neutralize_fx.gd")
const FxWarmup = preload("res://scripts/fx_warmup.gd")
const SoftFlashes = preload("res://scripts/soft_flashes.gd")   # (the switch "Softer flashes")
const Sfx = preload("res://scripts/sfx.gd")

const Arrivals = preload("res://scripts/arrivals.gd")

const KINDS := ["descend", "hit_blast", "teleport", "teleport_out", "teleport_in", "fire_burst", "puddle", "powder", "powder_flash", "kick", "slam", "fear", "minion_pop",
		"stomp", "smite", "word", "neutralize", "neutralized", "struck", "dash", "boot", "book", "swing", "leap", "chains"]

# How far off these are heard (m, from whoever hears them; first guesses): main.gd broadcast_near sends them to nobody further away. What dies
# out only close by does so BEHIND further, or whoever was sent it couldn't hear it: the ear is the camera, some way behind the player.
const BEHIND := 4.0
const REACH := {"teleport_out": 15.0, "teleport_in": 8.0, "leap": 15.0, "minion_pop": 10.0, "fire_burst": 60.0}
# An angel's swing (F): a bamboo stick or a pillow, another of the six each time (main.gd _next_swing; the number goes along, so everybody
# hears the same one), and how far off that one is heard.
const SWINGS := [["melee_stick_1", 25.0], ["melee_pillow_1", 20.0], ["melee_stick_2", 25.0], ["melee_pillow_2", 20.0], ["melee_stick_3", 25.0], ["melee_pillow_3", 20.0]]


static func swing_of(take: int) -> Array:
	return SWINGS[clampi(take, 0, SWINGS.size() - 1)]


static func show(on: Node, kind: String, args: Array) -> void:
	var parent: Node = on.fx_parent()
	match kind:
		"descend":   # (an angel falls out of the sky: where to, from how far up, how long that takes)
			Arrivals.descend(parent, args[0], args[1], args[2], func() -> void:
				_ring(parent, Sfx.file("stomp_1"), args[0], 6.0, 40.0, -4.0)
				on._shake_near(args[0], 0.12, 5.0))
		"hit_blast":
			var hb := DemonBlast.new()
			hb.small = true
			parent.add_child(hb)
			hb.global_position = args[0]
		"teleport":
			Effects.puff(parent, args[0] + Vector3.UP * 0.8, Color(0.15, 0.02, 0.05, 0.85), 1.8)
			Effects.puff(parent, args[1] + Vector3.UP * 0.5, Color(0.15, 0.02, 0.05, 0.6), 0.9)
			Effects.smoke(parent, args[0] + Vector3.UP * 0.5, Color(0.2, 0.05, 0.08), 1.4)
			Effects.smoke(parent, args[1] + Vector3.UP * 0.3, Color(0.2, 0.05, 0.08), 0.8)
		# (the two ends of it are heard apart, so that nobody is told of one they couldn't hear: a match struck where the demon was, and
		# blown out where they land)
		"teleport_out":
			_near(on, parent, Sfx.file("teleport_out"), args[0], REACH["teleport_out"])
		"teleport_in":
			_near(on, parent, Sfx.file("teleport_in"), args[0], REACH["teleport_in"])
		"fire_burst":
			for i in 10:
				var a := TAU * i / 10.0
				Effects.puff(parent, args[0] + Vector3(cos(a), 0.3, sin(a)) * PowerUps.burst_radius() * 0.6, Color(1.0, 0.45, 0.05, 0.85), 2.2)
			Effects.puff(parent, args[0] + Vector3.UP * 0.5, Color(1.0, 0.3, 0.0, 0.9), 3.5)
			Effects.smoke(parent, args[0] + Vector3.UP * 0.5, Color(0.25, 0.12, 0.08), 2.0)
			on._blast_props(args[0], PowerUps.burst_radius(), 6.0)
			on._shake_near(args[0], 0.4, 14.0)
			_ring(parent, Sfx.file("fire_burst"), args[0], 10.0, REACH["fire_burst"])
		"puddle":   # (Liquid Fire: one puddle of a trail)
			var pud := LiquidFire.new()
			pud.radius = clampf(float(args[1]), 0.2, 5.0)
			pud.life_time = clampf(float(args[2]), 0.5, 30.0)
			pud.serial = int(args[3])
			pud.position = args[0]
			parent.add_child(pud)
		"powder":
			var cloud := BlindPowder.new()
			cloud.radius = clampf(float(args[1]), 0.2, 6.0)
			cloud.life_time = clampf(float(args[2]), 0.5, 40.0)
			cloud.position = args[0]
			parent.add_child(cloud)
		"powder_flash":
			BlindPowder.flash(parent, args[0])
		"chains":
			var field := RighteousChains.new()
			field.radius = clampf(float(args[1]), 0.5, 12.0)
			field.life_time = clampf(float(args[2]), 0.1, 20.0)
			field.position = args[0]
			if "stands_off" in on:   # (a clip's: nobody is held by it)
				field.holds = false
				field.stands_off = on.stands_off
			parent.add_child(field)
		"kick":
			Effects.puff(parent, args[0], Color(1.0, 0.95, 0.6, 0.8), 1.2)
		"slam":   # (a kicked demon meets a wall)
			Effects.dust(parent, args[0] + Vector3.DOWN * 0.3, 0.9)
			Effects.puff(parent, args[0], Color(1.0, 0.95, 0.6, 0.9), 1.0)
			_ring(parent, Sfx.file("stomp_1"), args[0], 7.0, 40.0)
			on._shake_near(args[0], 0.2, 8.0)
		"fear":
			for i in 12:
				var a := TAU * i / 12.0
				Effects.puff(parent, args[0] + Vector3(cos(a), 0.4, sin(a)) * Skills.fear_radius() * 0.5, Color(0.25, 0.0, 0.3, 0.7), 2.0)
			Effects.puff(parent, args[0] + Vector3.UP * 1.0, Color(0.15, 0.0, 0.2, 0.85), 3.0)
			on._shriek(args[0])
		"minion_pop":
			Effects.puff(parent, args[0] + Vector3.UP * 0.6, Color(0.35, 0.05, 0.08, 0.8), 1.6)
			Effects.smoke(parent, args[0] + Vector3.UP * 0.4, Color(0.3, 0.06, 0.1), 1.0)
			_near(on, parent, Sfx.file("minion_pop"), args[0], REACH["minion_pop"])   # (the same whatever ended it)
		"stomp":
			_stomp(on, parent, args[0], float(args[1]) if args.size() > 1 else Skills.STOMP_BASE_HEIGHT)
		"smite":
			_smite(on, parent, args[0])
		"word":
			_word(parent, args[0], args[1])
		"neutralize":   # (the Hatred Neutralizer's pulse, and the quench on whatever it caught: neutralize_fx.gd)
			if args.size() >= 2 and args[0] is Vector3 and args[1] is Vector3:
				NeutralizeFx.beam(parent, args[0], args[1], Effects.quality)
		"neutralized":
			if args.size() >= 2 and args[0] is Vector3:
				NeutralizeFx.quench(parent, args[0], clampf(float(args[1]), 0.3, 2.5), Effects.quality,
						clampf(float(args[2]), 0.0, 1.0) if args.size() > 2 else 0.0)
		# (three that are only heard: a Flying Dash taking off, a Holy Kick's swing, the Holy Scripture leaving the hand)
		"dash":
			_ring(parent, Sfx.file("dash"), args[0], 10.0, 70.0)
		"boot":   # EVERY kick, whatever it met: silence, or another sound, would tell an angel what a prop is
			_ring(parent, Sfx.file("kick"), args[0], 8.0, 50.0)
		"swing":   # EVERY swing (F), for the same reason
			var one := swing_of(int(args[1]))
			_near(on, parent, Sfx.file(one[0]), args[0], one[1])
		"leap":   # (somebody else's take-off, from where they left the ground. Our own: leap_of)
			_near(on, parent, Sfx.file("leap"), args[0], REACH["leap"])
		"book":
			_ring(parent, BlessingSounds.throw("book"), args[0], 10.0, 70.0, -4.0)   # (as quiet as any throw: main.gd _build_sounds)
		"struck":
			Effects.burst(parent, args[0] + Vector3.UP * 0.6, Color(1.0, 0.95, 0.6), 30, 7.0, 0.6)
			Effects.puff(parent, args[0] + Vector3.UP * 0.6, Color(1.0, 1.0, 0.85, 0.8), 1.6)


# A Cloud Stomp's landing.
static func _stomp(on: Node, parent: Node, at: Vector3, drop: float) -> void:
	if drop < Skills.stomp_min_drop():
		# too low to count (Ted, Nov 28: no hop-stomping): a scuff of dust and a dull thud
		Effects.dust(parent, at, 0.8, 8)
		on._play_at(StompSounds.landing(0.0), at, 1.25, -8.0)
		on._too_low(at)
		return
	# the higher it came from, the wider the ring, the harder the shove and shake, the bigger the bang
	var reach := Skills.stomp_radius(drop)
	var k := clampf(drop / Skills.STOMP_FULL_HEIGHT, 0.0, 1.0)
	Effects.puff(parent, at + Vector3.UP * 0.2, Color(1.0, 1.0, 1.0, 0.75), reach * 1.2)
	for i in 10:   # a shockwave ring out to the edge of where it hurts
		var a := TAU * i / 10.0
		Effects.puff(parent, at + Vector3(cos(a), 0.3, sin(a)) * reach * 0.8, Color(1.0, 0.97, 0.8, 0.6), 1.6)
	Effects.puff(parent, at + Vector3.UP * 0.6, Color(1.0, 0.95, 0.7, 0.6), 2.0)
	Effects.dust(parent, at, reach * 0.5, 24)
	if Skills.stomp_prop_radius(drop) > 0.1:   # (prop bump reach: its own Custom rules, Dec 13)
		on._blast_props(at, Skills.stomp_prop_radius(drop), 5.0 + 5.0 * k)
	on._shake_near(at, 0.3 + 0.5 * k, 12.0 + 14.0 * k)
	# a superhero landing (Sara, Nov 25: the timpani wasn't it): bigger drops land deeper and longer
	on._play_at(StompSounds.landing(k), at, 1.0, Skills.stomp_sound_db(drop))


# Holy Word's shout: a golden ripple races down the line, and a choir booms one chord.
static func _word(parent: Node, from: Vector3, span: Vector3) -> void:
	var steps := 14
	var puffs := parent.create_tween()   # (the round's: over with it)
	for i in steps:
		var at := from + span * (float(i + 1) / steps)
		puffs.tween_callback(func(): Effects.puff(parent, at, Color(1.0, 0.95, 0.65, 0.55), 0.9 + i * 0.05))
		puffs.tween_interval(0.018)
	_ring(parent, Sfx.file("word_a"), from, 10.0, 80.0)


# Holy Scripture landing: a pillar of light, a golden shockwave, props flying, and a deep church-bell BONG.
static func _smite(on: Node, parent: Node, at: Vector3) -> void:
	var pillar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 1.1
	cyl.height = 16.0
	cyl.radial_segments = 32
	cyl.rings = 1
	pillar.mesh = cyl
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.92, 0.55, 0.3 if SoftFlashes.on else 0.75)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.85, 0.4)
	m.emission_energy_multiplier = 0.6 if SoftFlashes.on else 2.0
	pillar.material_override = m
	parent.add_child(pillar)
	pillar.global_position = at + Vector3.UP * 8.0
	var tw := pillar.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pillar, "scale", Vector3(2.2, 1.0, 2.2), 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.7)
	tw.chain().tween_callback(pillar.queue_free)
	for i in 12:   # a golden ring out to the edge of where it hurts
		var a := TAU * i / 12.0
		Effects.puff(parent, at + Vector3(cos(a), 0.3, sin(a)) * Skills.smite_radius() * 0.8, Color(1.0, 0.9, 0.5, 0.7), 1.4)
	Effects.burst(parent, at + Vector3.UP * 0.5, Color(1.0, 0.95, 0.6), 40, 9.0, 0.8)
	on._blast_props(at, Skills.smite_radius() * 1.2, 6.0)
	on._shake_near(at, 0.4, 16.0)
	_ring(parent, FxWarmup.smite_bell(), at + Vector3.UP, 12.0, 90.0)


# A Leap of Faith's take-off as whoever leaps hears it: it goes up with them (from the ground it was gone in half a second).
static func leap_of(on: Node, who: Node3D) -> void:
	_near(on, who, Sfx.file("leap"), who.global_position + Vector3.UP * 0.9, REACH["leap"])


# One that is only heard close by. A clip is watched from further off than a player's camera is from them: heard from there, most of these were gone.
static func _near(on: Node, parent: Node, stream: AudioStream, at: Vector3, reach: float) -> void:
	var off: float = on.stands_off if "stands_off" in on else 1.0
	_ring(parent, stream, at, 5.0 * off, reach * off if "stands_off" in on else reach + BEHIND)


# A sound of the effect's own, from where it is.
static func _ring(parent: Node, stream: AudioStream, at: Vector3, unit_size: float, reach: float, db := 0.0) -> void:
	var v := AudioStreamPlayer3D.new()
	Sfx.put(v, stream)
	v.volume_db = db
	v.unit_size = unit_size
	v.max_distance = reach
	parent.add_child(v)
	v.global_position = at
	v.play()
	v.finished.connect(v.queue_free)
