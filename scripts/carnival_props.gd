# The carnival's things you can be (Dec 27): numbers and moves; the shapes are in carnival_props_shapes.gd, all the rest in
# coffee_props_kit.gd (SETS), which is what the game asks. E plays once and ends exactly as built. The balloons' sway, the ducks'
# bobbing, the goldfish's rounds and the running lamps never stop: they go by the clock, in their shaders, everybody's alike.
extends RefCounted

# id: [label, size (measured: tests/test_shop_props.gd), its palette sections, a round one?]
const SPECS := {
	"carnival_popcorn": ["Popcorn machine", Vector3(0.561, 1.022, 0.495), ["Carnival", "Food"], false],
	"carnival_cotton_candy": ["Cotton candy machine", Vector3(0.657, 0.785, 0.588), ["Carnival", "Food"], false],
	"carnival_ducks": ["Duck pond", Vector3(0.755, 0.298, 0.724), ["Carnival", "Playground"], false],
	"carnival_ring_toss": ["Ring toss", Vector3(0.692, 0.589, 0.41), ["Carnival", "Playground"], false],
	"carnival_striker": ["Little high striker", Vector3(0.36, 1.061, 0.5), ["Carnival", "Playground"], false],
	"carnival_balloons": ["Bunch of balloons", Vector3(0.661, 1.464, 0.61), ["Carnival", "Decorations"], false],
	"carnival_teddy": ["Prize teddy", Vector3(0.451, 0.653, 0.36), ["Carnival", "Playground"], false],
	"carnival_goldfish": ["Goldfish bowl", Vector3(0.466, 0.425, 0.466), ["Carnival", "Decorations"], true],
	"carnival_tickets": ["Roll of tickets", Vector3(0.322, 0.553, 0.328), ["Carnival", "Decorations"], false],
	"carnival_fortune": ["Fortune-telling imp", Vector3(0.66, 1.792, 0.599), ["Carnival", "Decorations"], false],
	"carnival_snow_cone": ["Snow cone machine", Vector3(0.443, 0.844, 0.352), ["Carnival", "Food"], false],
}
const SCALE := {"carnival_popcorn": 1.15, "carnival_ring_toss": 1.15, "carnival_goldfish": 1.4, "carnival_tickets": 1.4, "carnival_snow_cone": 1.15}   # (larger than drawn)
const TIME := {"carnival_popcorn": 3.0, "carnival_cotton_candy": 3.0, "carnival_ducks": 3.0, "carnival_ring_toss": 2.6, "carnival_striker": 2.4, "carnival_balloons": 2.4,
	"carnival_teddy": 2.7, "carnival_goldfish": 2.6, "carnival_tickets": 2.8, "carnival_fortune": 4.55, "carnival_snow_cone": 3.0}
const VERBS := {"carnival_popcorn": "pop the corn", "carnival_cotton_candy": "spin the sugar", "carnival_ducks": "race the ducks", "carnival_ring_toss": "toss a ring",
	"carnival_striker": "swing the mallet", "carnival_balloons": "tug the strings", "carnival_teddy": "hug the teddy", "carnival_goldfish": "tap the glass", "carnival_tickets": "pull the tickets",
	"carnival_fortune": "ask the imp", "carnival_snow_cone": "turn the crank"}
const TOGGLES := {}
# [when (seconds), sound (prop_anim_sounds.gd), dB]
const SOUNDS := {
	"carnival_popcorn": [[0.0, "d_rattle", -16.0], [0.35, "b_pops", -10.0], [0.95, "b_pops", -12.0], [1.6, "b_pops", -16.0], [2.5, "b_lid", -17.0]],
	"carnival_cotton_candy": [[0.0, "d_click", -13.0], [0.12, "whoosh", -15.0], [1.0, "whoosh", -16.0], [2.6, "d_click", -14.0]],
	"carnival_ducks": [[0.0, "splash_a", -5.0], [0.4, "pond_knock_a", -5.0], [0.95, "splash_b", -5.0], [1.1, "pond_knock_b", -5.0], [1.8, "pond_knock_c", -5.0], [1.9, "splash_c", -5.0]],
	"carnival_ring_toss": [[0.0, "t_whish", -15.0], [0.52, "bottle_ring_a", -5.0], [0.8, "bottle_ring_b", -9.0], [1.7, "t_whish", -18.0], [2.12, "f_clip", -14.0]],
	"carnival_striker": [[0.12, "t_whish", -17.0], [0.32, "striker_up", -9.0], [0.36, "striker_mallet", -5.0], [0.74, "striker_bell", -9.0], [1.2, "striker_down", -9.0], [1.75, "striker_home", -9.0]],
	"carnival_balloons": [[0.0, "balloon_creak_a", -5.0], [0.52, "balloon_creak_b", -9.0], [1.05, "balloon_creak_c", -9.0], [1.5, "balloon_creak_d", -9.0]],
	"carnival_teddy": [[0.0, "s_pat", -12.0], [0.35, "teddy_moo", -9.0], [2.0, "s_pat", -16.0]],
	"carnival_goldfish": [[0.0, "t_tap", -11.0], [0.45, "splat", -15.0], [1.14, "p_slosh", -11.0]],
	"carnival_tickets": [[0.0, "print_run", -13.0], [1.55, "b_paper", -14.0], [2.55, "f_clip", -16.0]],
	"carnival_fortune": [[0.0, "coin_slot", -9.0], [0.45, "o_hm", -12.0], [1.1, "cackle", -11.0], [2.35, "print_run", -15.0], [2.75, "ding", -13.0], [4.1, "b_paper", -18.0]],
	"carnival_snow_cone": [[0.0, "t_shave", -13.0], [0.7, "t_shave", -13.0], [1.4, "t_shave", -14.0], [2.35, "snow_splat", -14.0]],
}


static func shapes() -> GDScript:
	return load("res://scripts/carnival_props_shapes.gd")


static func toggle(_id: String, _acts: Dictionary, _u: float) -> void:
	pass


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var K: GDScript = load("res://scripts/coffee_props_kit.gd")
	var T: float = TIME[id]
	match id:
		"carnival_popcorn":   # the kettle rattles, its lids fly up, out it comes; the kettle tips the last of it out
			var hot: float = K.there_and_back(t, 0.0, 0.3, 1.9, 2.4)
			K.move(acts, "Kettle", Transform3D(Basis(Vector3.RIGHT, 0.62 * K.there_and_back(t, 1.35, 1.65, 2.0, 2.4)) * Basis(Vector3.BACK, 0.05 * hot * sin(t * 43.0)), Vector3(0, 0.003 * hot * sin(t * 57.0), 0)))
			var kt: Transform3D = (acts["Kettle"] as Node3D).transform
			var l0: Transform3D = acts["Lid"].get_meta("rest")
			var k0: Transform3D = acts["Kettle"].get_meta("rest")
			var up: float = 0.030 * K.there_and_back(t, 0.28, 0.4, 2.2, 2.5) * (0.75 + 0.25 * sin(t * 29.0))
			(acts["Lid"] as Node3D).transform = kt * k0.affine_inverse() * l0 * Transform3D(Basis(Vector3.BACK, 0.22 * hot * sin(t * 21.0)), Vector3(0, up, 0))
			(acts["Pop"] as Node3D).visible = t > 0.3
			K.fx(acts, "Pop", t - 0.3)
			K.move(acts, "Heap", Transform3D(Basis.from_scale(Vector3(1.0, 1.0 + 0.16 * K.there_and_back(t, 0.5, 1.8, 2.1, 3.0) + 0.02 * hot * sin(t * 33.0), 1.0)), Vector3.ZERO))
		"carnival_cotton_candy":   # it whirls, the cloud on its cone grows, and settles as big as it was
			var go: float = K.there_and_back(t, 0.0, 0.35, 2.3, 2.85)
			K.move(acts, "Head", K.turned(Vector3.UP, -TAU * 9.0 * smoothstep(0.0, 1.0, t / T)))
			var fat: float = 1.0 + 0.24 * K.there_and_back(t, 0.3, 1.7, 2.1, 2.9) + 0.04 * K.ring(t, 2.1, 4.0, 4.0, T)
			K.move(acts, "Floss", Transform3D(Basis(Vector3.BACK, 0.10 * go * sin(t * 9.0)) * Basis(Vector3.UP, TAU * 3.0 * smoothstep(0.0, 1.0, t / T)) * Basis.from_scale(Vector3(fat, 1.0 + (fat - 1.0) * 0.45, fat)), Vector3(0, 0.012 * go * absf(sin(t * 8.0)), 0)))
			(acts["Threads"] as Node3D).visible = go > 0.02
			K.fx(acts, "Threads", clampf(t / T, 0.0, 1.0))
		"carnival_ducks":   # once round the tub, all of them, the red one first; one goes under and comes up again
			var n: int = shapes().DUCKS
			for i in n:
				var go := smoothstep(0.05 + 0.04 * ((i + 3) % n), 2.45 + 0.05 * i, t)
				var a := -TAU * go
				var r: Transform3D = acts["Duck%d" % i].get_meta("rest")
				var hop := 0.0
				for j in 5:
					hop += K.hump(t, 0.2 + 0.42 * j + 0.05 * i, 0.44 + 0.42 * j + 0.05 * i)
				var dive: float = K.there_and_back(t, 1.0, 1.2, 1.45, 1.7) if i == 3 else 0.0
				var lean: float = K.there_and_back(t, 0.1, 0.4, 2.0, 2.4)
				var spun := Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * r
				acts["Duck%d" % i].transform = spun * Transform3D(Basis(Vector3.UP, -0.35 * lean) * Basis(Vector3.RIGHT, 1.9 * dive - 0.12 * hop) * Basis(Vector3.BACK, 0.13 * lean * sin(t * 13.0 + i)), Vector3(0, 0.014 * hop - 0.010 * dive, 0))
		"carnival_ring_toss":   # a ring goes up, turning, and rattles down a neck; and it hops home for the next one
			var S := shapes()
			var a := clampf(t / 0.52, 0.0, 1.0)
			var b := clampf((t - 1.7) / 0.46, 0.0, 1.0)
			var from: Vector3 = (acts["Ring"].get_meta("rest") as Transform3D).origin
			var over: Vector3 = S.NECK
			var down := smoothstep(0.52, 1.25, t)
			var on := over - Vector3(0, 0.106 * down, 0)
			var at := from.lerp(over, a) + Vector3(0, 0.34 * 4.0 * a * (1.0 - a), 0) if t < 0.52 else on
			if t > 1.7:
				at = on.lerp(from, b) + Vector3(0, 0.30 * 4.0 * b * (1.0 - b), 0)
			var wob: float = 0.42 * (1.0 - down) * smoothstep(0.50, 0.56, t)
			var way := t * 26.0
			acts["Ring"].transform = Transform3D(Basis(Vector3(cos(way), 0, sin(way)).normalized(), wob) * Basis(Vector3.RIGHT, -TAU * (a if t < 0.52 else 0.0) + TAU * b) * Basis(Vector3.UP, 0.0), at)
		"carnival_striker":   # the mallet, the puck, the bell
			var up: float = smoothstep(0.0, 0.20, t)
			var hit := pow(clampf((t - 0.22) / 0.14, 0.0, 1.0), 2.0)   # (quicker and quicker, till the pad stops it)
			var home := smoothstep(0.66, 1.2, t)
			var m0: Transform3D = acts["Mallet"].get_meta("rest")
			# (from where it lies on its side to standing over the pad, a quarter turned on its handle; down on it with the flat end of its head,
			# like a gavel; a hop, and back to where it lies. `held`: the end of the handle; the head's middle is 0.18 from it.)
			var held := func(tilt: float, at: Vector3) -> Transform3D:
				var b := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, PI * 0.5)
				return Transform3D(b, at - b * Vector3(0, 0.030, 0))
			var high := Vector3(0.0, 0.150, 0.310)
			var low := Vector3(0.0, 0.116 + 0.008 * smoothstep(0.42, 0.52, t), 0.300)   # (the pad comes up again under it)
			var m := m0.interpolate_with(held.call(1.55, high), up)
			if t > 0.22:
				m = held.call(1.55 * (1.0 - hit) + 0.22 * K.hump(t, 0.36, 0.52) + 0.07 * K.hump(t, 0.52, 0.62), high.lerp(low, hit))
			acts["Mallet"].transform = m.interpolate_with(m0, home)
			K.move(acts, "Pad", Transform3D(Basis.from_scale(Vector3(1.0 + 0.10 * K.hump(t, 0.34, 0.52), 1.0 - 0.5 * K.hump(t, 0.34, 0.52), 1.0 + 0.10 * K.hump(t, 0.34, 0.52))), Vector3.ZERO))
			var run: float = shapes().RUN
			var rise := clampf((t - 0.37) / 0.37, 0.0, 1.0)
			var y := run * (1.0 - pow(1.0 - rise, 1.6))
			if t > 0.74:
				var f := clampf((t - 0.80) / 0.95, 0.0, 1.0)
				y = run * (1.0 - f * f) + 0.045 * K.hump(t, 1.75, 1.98) + 0.015 * K.hump(t, 1.98, 2.12)
			K.move(acts, "Puck", Transform3D(Basis(), Vector3(0, y, 0)))
			K.move(acts, "Bell", Transform3D(Basis(Vector3.BACK, 0.20 * K.ring(t, 0.74, 7.0, 3.6, T)) * Basis(Vector3.RIGHT, 0.10 * K.ring(t, 0.74, 9.0, 4.0, T)), Vector3.ZERO))
		"carnival_balloons":   # a tug: down, up, and a good deal of nodding
			var tug: float = K.hump(t, 0.0, 0.42)
			var bob: float = K.ring(t, 0.36, 2.1, 1.7, T)
			K.move(acts, "Bunch", Transform3D(Basis(Vector3.BACK, 0.13 * K.ring(t, 0.2, 1.5, 1.4, T)) * Basis(Vector3.UP, 0.35 * K.ring(t, 0.1, 1.1, 1.3, T)) * Basis.from_scale(Vector3(1.0 + 0.10 * tug, 1.0 - 0.16 * tug + 0.055 * bob, 1.0 + 0.10 * tug)), Vector3.ZERO))
		"carnival_teddy":   # both arms round you, and one long squeeze for as long as it moos (0.4 to 1.95 s); a nod
			var hug: float = K.there_and_back(t, 0.0, 0.32, 1.72, 2.06)
			var sq: float = K.there_and_back(t, 0.36, 0.78, 1.30, 1.95)
			for i in 2:
				var s := -1.0 if i == 0 else 1.0
				K.move(acts, "Arm%d" % i, Transform3D(Basis(Vector3.RIGHT, -1.05 * hug) * Basis(Vector3.BACK, -s * (0.50 * hug + 0.10 * sq)), Vector3.ZERO))
			K.move(acts, "Head", Transform3D(Basis(Vector3.BACK, 0.20 * hug + 0.03 * sin(t * 18.0) * sq) * Basis(Vector3.RIGHT, 0.16 * hug), Vector3(0, -0.008 * sq, 0)))
			K.move(acts, "Body", Transform3D(Basis(Vector3.BACK, 0.035 * K.ring(t, 1.9, 2.4, 3.0, T)) * Basis.from_scale(Vector3(1.0 + 0.030 * sq, 1.0 - 0.050 * sq, 1.0 + 0.030 * sq)), Vector3.ZERO))
		"carnival_goldfish":   # a run-up, clean out over the rim head first, head first back in, and round to where he was (coffee_props_shaders.gd DRIFT)
			K.fx(acts, "Fish", t, "leap", -1.0)
			(acts["Splash"] as Node3D).visible = t > 0.45
			K.fx(acts, "Splash", t - 0.45 if t < 1.14 else t - 1.14)
			K.move(acts, "Body", Transform3D(Basis(Vector3.BACK, 0.018 * K.ring(t, 0.0, 9.0, 7.0, T) + 0.022 * K.ring(t, 1.16, 6.0, 5.0, T)), Vector3.ZERO))
		"carnival_tickets":   # seven more come off the roll and run out along the ground; and are wound back
			var S := shapes()
			var out: float = 7.0 * (smoothstep(0.0, 1.35, t) - smoothstep(1.55, 2.6, t)) + 0.10 * K.ring(t, 1.35, 5.0, 8.0, 1.75)
			for i in int(S.TICKETS):
				var n := 3.0 - 0.5 - i + out
				var nd: Node3D = acts["T%d" % i]
				nd.visible = n > -0.45
				nd.transform = S.strip(maxf(n, 0.0))
			K.move(acts, "Roll", K.turned(Vector3.RIGHT, out * S.TICKET / S.ROLL_R))
		"carnival_fortune":   # a coin goes in; his hands go over the ball, it lights up, he looks at you, laughs, and it is on a card already
			t = maxf(t - 0.15, 0.0)
			var on: float = K.there_and_back(t, 0.15, 0.8, 3.4, 4.1)
			K.fx(acts, "Ball", 0.0 if on <= 0.0 else on, "u", 0.0)
			for i in 2:
				var s := -1.0 if i == 0 else 1.0
				var p := t * 5.2 + i * PI
				K.move(acts, "Hand%d" % i, Transform3D(Basis(Vector3.BACK, 0.14 * on * sin(p)) * Basis(Vector3.UP, 0.16 * on * cos(p)), Vector3(-s * 0.020 + 0.022 * cos(p), 0.026 + 0.020 * sin(p), 0.010 * sin(p * 0.5)) * on))
			var laugh: float = K.there_and_back(t, 0.9, 1.05, 1.9, 2.15)
			var h0: Transform3D = acts["Head"].get_meta("rest")
			acts["Head"].transform = h0 * Transform3D(Basis(Vector3.UP, 0.42 * (K.there_and_back(t, 0.2, 0.5, 0.6, 0.9) - K.there_and_back(t, 2.2, 2.5, 3.0, 3.4))) * Basis(Vector3.RIGHT, 0.24 * K.there_and_back(t, 0.3, 0.6, 0.75, 0.95) - 0.22 * laugh + 0.05 * laugh * sin(t * 34.0)) * Basis(Vector3.BACK, 0.10 * on * sin(t * 2.7)), Vector3(0, 0.006 * laugh * absf(sin(t * 17.0)), 0))
			K.move(acts, "Imp", Transform3D(Basis(Vector3.RIGHT, 0.05 * on * sin(t * 2.6)), Vector3(0, 0.004 * laugh * absf(sin(t * 17.0)), 0)))
			K.move(acts, "Eye", Transform3D(Basis.from_scale(Vector3(1.0, 1.0 - 0.9 * (K.hump(t, 0.05, 0.25) + K.hump(t, 2.0, 2.18) + K.hump(t, 3.9, 4.1)), 1.0)), Vector3(0.0, 0.0, 0.0)))
			var card: float = K.there_and_back(t, 2.2, 2.65, 3.75, 4.2)
			(acts["Card"] as Node3D).visible = card > 0.0
			K.move(acts, "Card", Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.95 * smoothstep(0.75, 1.0, card)), Vector3(0, 0.026 * smoothstep(0.75, 1.0, card), 0.158 * card)))
		"carnival_snow_cone":   # gulp: the snow is gone; the crank goes round, and there is a new one
			var turn := smoothstep(0.15, 2.35, t)
			K.move(acts, "Crank", K.turned(Vector3.UP, -TAU * 4.0 * turn))
			var low: float = K.there_and_back(t, 0.2, 2.0, 2.4, 2.9)
			K.move(acts, "Press", Transform3D(Basis(Vector3.UP, -TAU * 4.0 * turn), Vector3(0, -0.026 * low, 0)))
			var c0: Transform3D = acts["Crank"].transform
			(acts["Crank"] as Node3D).transform = Transform3D(c0.basis, c0.origin + Vector3(0, -0.026 * low, 0))
			K.move(acts, "Ice", Transform3D(Basis(Vector3.UP, 0.05 * sin(t * 24.0) * K.there_and_back(t, 0.15, 0.4, 2.1, 2.35)) * Basis.from_scale(Vector3(1.0, 1.0 - 0.18 * low, 1.0)), Vector3.ZERO))
			(acts["Fall"] as Node3D).visible = t > 0.3
			K.fx(acts, "Fall", t - 0.3)
			var big: float = 1.0 - 0.80 * smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.45, 2.35, t)) + 0.05 * K.ring(t, 2.35, 5.0, 7.0, T)
			K.move(acts, "Snow", Transform3D(Basis.from_scale(Vector3.ONE * big), Vector3(0, -0.026 * (1.0 - minf(big, 1.0)), 0)))
			K.move(acts, "Body", Transform3D(Basis(Vector3.UP, 0.006 * sin(t * 24.0) * K.there_and_back(t, 0.15, 0.4, 2.1, 2.35)), Vector3.ZERO))
