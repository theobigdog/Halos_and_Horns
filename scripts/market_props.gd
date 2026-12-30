# The market's things you can be (Dec 27): numbers and moves; the shapes are in market_props_shapes.gd, all the rest in
# coffee_props_kit.gd (SETS), which is what the game asks. E plays once and ends exactly as built.
extends RefCounted

# id: [label, size (measured: tests/test_shop_props.gd), its palette sections, a round one?]
const SPECS := {
	"market_scale": ["Hanging scale", Vector3(0.424, 1.029, 0.405), ["Market", "Kitchen"], false],
	"market_crate_oranges": ["Crate of oranges", Vector3(0.697, 0.42, 0.465), ["Market", "Food"], false],
	"market_crate_peppers": ["Crate of peppers", Vector3(0.697, 0.405, 0.465), ["Market", "Food"], false],
	"market_crate_corn": ["Crate of corn", Vector3(0.697, 0.404, 0.465), ["Market", "Food"], false],
	"market_crate_eggplants": ["Crate of eggplants", Vector3(0.697, 0.402, 0.465), ["Market", "Food"], false],
	"market_eggs": ["Basket of eggs", Vector3(0.49, 0.422, 0.49), ["Market", "Food"], true],
	"market_fish": ["Fish on ice", Vector3(0.838, 0.441, 0.519), ["Market", "Food"], false],
	"market_cheese": ["Wheel of cheese", Vector3(0.746, 0.241, 0.653), ["Market", "Food"], false],
	"market_register": ["Cash register", Vector3(0.534, 0.688, 0.47), ["Market", "Decorations"], false],
	"market_trolley": ["Shopping trolley", Vector3(0.412, 1.012, 0.48), ["Market", "Street/Road"], false],
	"market_spices": ["Bowls of spice", Vector3(0.787, 0.305, 0.311), ["Market", "Food", "Kitchen"], false],
	"market_sunflowers": ["Bucket of sunflowers", Vector3(0.695, 0.984, 0.387), ["Market", "Plants/landscaping"], false],
}
const SCALE := {"market_crate_oranges": 1.15, "market_crate_peppers": 1.15, "market_crate_corn": 1.15, "market_crate_eggplants": 1.15, "market_fish": 1.1, "market_cheese": 1.2,
	"market_spices": 1.15}   # (larger than drawn)
const TIME := {"market_scale": 3.0, "market_crate_oranges": 2.4, "market_crate_peppers": 2.2, "market_crate_corn": 2.4, "market_crate_eggplants": 2.0, "market_eggs": 3.2,
	"market_fish": 1.9, "market_cheese": 3.2, "market_register": 2.8, "market_trolley": 2.2, "market_spices": 2.4, "market_sunflowers": 3.4}
const VERBS := {"market_scale": "put a thumb on the scale", "market_crate_oranges": "juggle the oranges", "market_crate_peppers": "upset the hot heads", "market_crate_corn": "tell it a corny joke",
	"market_crate_eggplants": "roll the eggplants", "market_eggs": "knock on an egg", "market_fish": "poke the fish", "market_cheese": "take a slice", "market_register": "ring it up",
	"market_trolley": "give it a shove", "market_spices": "sneeze", "market_sunflowers": "make them dance"}
const TOGGLES := {}
# [when (seconds), sound (prop_anim_sounds.gd), dB]
const SOUNDS := {
	"market_scale": [[0.05, "scale_chain_a", -5.0], [0.62, "scale_chain_b", -5.0]],
	"market_crate_oranges": [[0.0, "whoosh", -20.0], [0.42, "p_pat", -13.0], [0.84, "p_pat", -13.0], [1.26, "p_pat", -13.0], [1.68, "p_pat", -13.0], [2.06, "f_clop", -14.0]],
	"market_crate_peppers": [[0.0, "t_rattle", -14.0], [0.35, "foam_spray", -17.0], [1.9, "f_clop", -16.0]],
	"market_crate_corn": [[0.0, "y_rustle", -14.0], [0.3, "b_pops", -13.0], [0.8, "b_pops", -15.0]],
	"market_crate_eggplants": [[0.0, "f_clop", -14.0], [0.3, "p_flop", -15.0], [0.6, "p_flop", -15.0], [0.9, "p_flop", -15.0], [1.45, "thump", -14.0]],
	"market_eggs": [[0.0, "t_tap", -11.0], [0.22, "t_tap", -11.0], [0.7, "p_pat", -17.0], [0.95, "y_cheep", -11.0], [1.75, "y_cheep", -11.0], [2.75, "y_latch", -19.0]],
	"market_fish": [[0.0, "p_flop", -11.0], [0.36, "splat", -13.0], [0.6, "p_flop", -13.0], [0.95, "splat", -15.0]],
	"market_cheese": [[0.0, "cheese_knife", -9.0], [1.0, "cheese_out", -5.0], [2.7, "cheese_back", -5.0]],
	"market_register": [[0.0, "t_ratchet", -20.0], [0.44, "till_bell", -5.0], [1.0, "coins_back", -10.0], [2.3, "till_shut", -5.0]],
	"market_trolley": [[0.05, "cart_rattles", -9.0], [1.75, "vend_flap", -14.0]],
	"market_spices": [[0.0, "o_hm", -13.0], [0.42, "t_puff", -8.0], [0.55, "t_puff", -13.0], [0.68, "t_puff", -15.0]],
	"market_sunflowers": [[0.0, "y_rustle", -12.0], [0.85, "y_rustle", -14.0], [1.7, "y_rustle", -14.0], [2.55, "y_rustle", -14.0]],
}


static func shapes() -> GDScript:
	return load("res://scripts/market_props_shapes.gd")


static func toggle(_id: String, _acts: Dictionary, _u: float) -> void:
	pass


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var K: GDScript = load("res://scripts/coffee_props_kit.gd")
	var T: float = TIME[id]
	match id:
		"market_scale":   # pulled down by nobody's thumb, let go: it bounces, swings and settles, the needle with it
			var pull := smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(0.58, 0.66, t))
			var free: float = maxf(t - 0.62, 0.0)
			var end := 1.0 - smoothstep(2.4, 3.0, t)
			var low: float = 0.075 * pull - 0.045 * sin(free * 15.0) * exp(-free * 1.9) * end
			var swing: float = 0.11 * sin(free * 5.2) * exp(-free * 0.9) * end
			var hook: Vector3 = shapes().HOOK
			var by := Transform3D(Basis(Vector3.BACK, swing), hook)
			(acts["Dial"] as Node3D).transform = by
			(acts["Pan"] as Node3D).transform = by * Transform3D(Basis(Vector3.BACK, swing * 0.7), Vector3(0, -0.36 - low, 0))
			var n0: Transform3D = (acts["Needle"] as Node3D).get_meta("rest")
			(acts["Needle"] as Node3D).transform = by * Transform3D(Basis(Vector3.BACK, -52.0 * low), n0.origin - hook) * Transform3D(n0.basis, Vector3.ZERO)
		"market_crate_oranges":   # four of them go round in the air, each to the next one's place, till all are home
			var loop: Array = shapes().LOOP
			for i in 4:
				var u: float = clampf((t - 0.1 * i) / 0.42, 0.0, 4.0)
				var k := mini(int(u), 3)
				var f := u - k
				var a: Vector3 = loop[(i + k) % 4]
				var b: Vector3 = loop[(i + k + 1) % 4]
				var far := (i + k) % 4 == 3   # (the last one goes all the way back over the others)
				var rest: Vector3 = (acts["Fruit%d" % i].get_meta("rest") as Transform3D).origin - (loop[i] as Vector3)
				acts["Fruit%d" % i].transform = Transform3D(Basis(Vector3.BACK, -TAU * u * 0.5) if u < 4.0 else Basis(), a.lerp(b, f) + rest + Vector3(0, (0.34 if far else 0.17) * 4.0 * f * (1.0 - f), 0))
		"market_crate_peppers":   # they fume and shake
			var mad: float = K.there_and_back(t, 0.0, 0.3, 1.5, 2.1)
			for i in 4:
				K.move(acts, "Fruit%d" % i, Transform3D(Basis(Vector3.BACK, 0.16 * mad * sin(t * 47.0 + i * 1.9)) * Basis(Vector3.UP, 0.2 * mad * sin(t * 31.0 + i)), Vector3(0, 0.020 * mad * absf(sin(t * 23.0 + i * 1.3)), 0)))
			(acts["Smoke"] as Node3D).visible = t > 0.3
			K.fx(acts, "Smoke", t - 0.3)
			K.move(acts, "Body", Transform3D(Basis(Vector3.UP, 0.008 * mad * sin(t * 53.0)), Vector3(0, 0.004 * mad * absf(sin(t * 41.0)), 0)))
		"market_crate_corn":   # it takes a moment, then half the crate pops
			var lean: float = K.there_and_back(t, 0.0, 0.2, 0.25, 0.4)
			(acts["Pop"] as Node3D).visible = t > 0.28
			K.fx(acts, "Pop", t - 0.28)
			var go := 1.0 - smoothstep(1.2, 1.9, t)
			for i in 4:
				var h: float = K.hump(t, 0.3 + 0.09 * i, 0.62 + 0.09 * i) + 0.4 * K.hump(t, 0.75 + 0.09 * i, 1.0 + 0.09 * i)
				K.move(acts, "Fruit%d" % i, Transform3D(Basis(Vector3.BACK, 0.10 * go * sin(t * 26.0 + i * 2.0) * smoothstep(0.25, 0.4, t)) * Basis(Vector3.RIGHT, 0.12 * h), Vector3(0, 0.075 * h - 0.006 * lean, 0)))
			K.move(acts, "Body", Transform3D(Basis(Vector3.BACK, 0.012 * go * sin(t * 39.0) * smoothstep(0.25, 0.35, t)), Vector3.ZERO))
		"market_crate_eggplants":   # a wave goes along them, there and back; each turns over once
			for i in 4:
				var h: float = K.hump(t, 0.15 * i, 0.15 * i + 0.42)
				var g: float = K.hump(t, 1.0 + 0.12 * (3 - i), 1.36 + 0.12 * (3 - i))
				var roll := TAU * smoothstep(0.15 * i, 0.15 * i + 0.42, t)
				K.move(acts, "Fruit%d" % i, Transform3D(Basis(Vector3.BACK, -roll), Vector3(0, 0.10 * h + 0.035 * g, 0)))
		"market_eggs":   # two knocks; the cap of an egg goes up on somebody's head; he looks about, says so, and shuts the door
			var knock: float = K.hump(t, 0.0, 0.12) + K.hump(t, 0.22, 0.34)
			var up: float = K.there_and_back(t, 0.62, 0.86, 2.45, 2.72)
			(acts["Chick"] as Node3D).visible = up > 0.0
			var look: float = 0.75 * (K.there_and_back(t, 1.0, 1.2, 1.45, 1.6) - K.there_and_back(t, 1.65, 1.85, 2.1, 2.3))
			var peep: float = K.hump(t, 0.93, 1.13) + K.hump(t, 1.73, 1.95)
			var chick := Transform3D(Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, -0.12 * peep), Vector3(0, 0.040 * up + 0.004 * peep, 0))
			K.move(acts, "Chick", chick)
			K.move(acts, "Cap", Transform3D(chick.basis * Basis(Vector3.BACK, -0.24 * up), Vector3(0.006 * up, 0.067 * up + 0.004 * peep, 0) + Vector3(sin(look) * 0.004, 0, 0)))
			K.move(acts, "Shell", Transform3D(Basis(Vector3.BACK, 0.05 * knock * sin(t * 60.0)), Vector3.ZERO))
			K.move(acts, "Body", Transform3D(Basis(Vector3.BACK, 0.010 * knock), Vector3.ZERO))
		"market_fish":   # one good flap, a smaller one, and he remembers what he is
			var h1 := clampf(t / 0.38, 0.0, 1.0)
			var h2 := clampf((t - 0.56) / 0.4, 0.0, 1.0)
			var y := 0.17 * 4.0 * h1 * (1.0 - h1) + 0.055 * 4.0 * h2 * (1.0 - h2)
			var live := (1.0 - smoothstep(0.9, 1.35, t)) * smoothstep(0.0, 0.06, t)
			var body := Transform3D(Basis(Vector3.BACK, 0.20 * sin(t * 24.0) * live) * Basis(Vector3.RIGHT, TAU * smoothstep(0.0, 1.0, h1)), Vector3(0, y, 0))
			var r: Transform3D = acts["Fish"].get_meta("rest")
			acts["Fish"].transform = r * body
			acts["Tail"].transform = r * body * Transform3D(Basis(Vector3.BACK, 0.75 * sin(t * 24.0 + 1.1) * live + 0.35 * K.hump(t, 1.4, 1.6)), shapes().TAIL_AT)
		"market_cheese":   # a knife nobody holds goes through it, stroke by stroke; the slice slides out; there is somebody behind it; it slides back
			var out: float = K.there_and_back(t, 0.98, 1.36, 2.42, 2.86)
			var cut := 0.0
			for at: float in [0.06, 0.42, 0.71, 0.87]:   # (the strokes of cheese_knife.ogg)
				cut += K.hump(t, at, at + 0.2)
			var way := Vector3(cos(1.05), 0, sin(1.05))
			K.move(acts, "Slice", Transform3D(Basis(), way * (0.105 * out + 0.004 * cut) + Vector3(0, 0.004 * K.hump(t, 0.98, 1.36) + 0.002 * cut, 0)))
			var peek: float = K.there_and_back(t, 1.22, 1.45, 2.22, 2.42)
			(acts["Mouse"] as Node3D).visible = peek > 0.0
			var sniff: float = sin(t * 34.0) * 0.05 * peek
			K.move(acts, "Mouse", Transform3D(Basis(Vector3.UP, 0.5 * (K.there_and_back(t, 1.5, 1.62, 1.74, 1.86) - K.there_and_back(t, 1.86, 1.98, 2.1, 2.22))) * Basis(Vector3.RIGHT, sniff) * Basis().scaled(Vector3(lerpf(0.6, 1.0, peek), maxf(peek, 0.06), lerpf(0.6, 1.0, peek))), Vector3(0, 0, 0.012 * peek)))   # (up from a crouch)
		"market_register":   # the crank, a key, the bell: up goes the price and out comes the drawer
			K.move(acts, "Crank", K.turned(Vector3.RIGHT, TAU * smoothstep(0.0, 0.5, t)))
			K.move(acts, "Key", Transform3D(Basis(), Vector3(0, -0.0, 0) + Vector3(0, -0.006, 0) * K.hump(t, 0.40, 0.62)))
			K.move(acts, "Price", Transform3D(Basis(), Vector3(0, 0.0 - 0.080 * (K.there_and_back(t, 0.02, 0.18, 0.44, 0.52)) + 0.006 * K.ring(t, 0.52, 8.0, 9.0, 1.4), 0)))
			var open: float = smoothstep(0.52, 0.72, t) * (1.0 - smoothstep(2.08, 2.42, t))
			K.move(acts, "Drawer", Transform3D(Basis(), Vector3(0, 0, 0.150 * open + 0.008 * K.ring(t, 0.70, 6.0, 8.0, 1.6) * open)))
			K.move(acts, "Body", Transform3D(Basis(Vector3.RIGHT, 0.010 * K.ring(t, 0.52, 7.0, 7.0, 1.6) + 0.008 * K.ring(t, 2.40, 7.0, 9.0, T)), Vector3.ZERO))
		"market_trolley":   # leans back onto its wheels, runs a little way and home again, everything in it hopping
			var axle: Vector3 = shapes().AXLE
			var tip: float = 0.42 * K.there_and_back(t, 0.0, 0.3, 1.45, 1.78) + 0.03 * K.ring(t, 1.78, 5.0, 9.0, T)
			var run: float = 0.22 * sin(TAU * clampf((t - 0.25) / 1.25, 0.0, 1.0)) * K.there_and_back(t, 0.2, 0.4, 1.35, 1.5)
			var home: Transform3D = acts["Body"].get_meta("rest")
			acts["Body"].transform = Transform3D(Basis(), Vector3(0, 0, run)) * home * Transform3D(Basis(Vector3.RIGHT, -tip), axle - Basis(Vector3.RIGHT, -tip) * axle)
			for i in 2:
				K.move(acts, "Wheel%d" % i, K.turned(Vector3.RIGHT, run / axle.y + tip))
			for i in 3:
				var hop := 0.0
				for j in 3:
					hop += (1.0 - 0.25 * j) * K.hump(t, 0.34 + 0.36 * j + 0.07 * i, 0.62 + 0.36 * j + 0.07 * i)
				K.move(acts, "Goods%d" % i, Transform3D(Basis(Vector3.BACK, 0.09 * hop * (1.0 - i)), Vector3(0, 0.055 * hop, 0)))
		"market_spices":   # ah... ah... tchoo: three clouds, and the heaps a little lower for it
			var ah: float = K.there_and_back(t, 0.0, 0.36, 0.40, 0.44)
			for i in 3:
				var at := 0.42 + 0.13 * i
				var gone: float = K.there_and_back(t, at, at + 0.08, 1.5, 2.3)
				var sw: float = 1.0 - 0.36 * gone + 0.05 * ah
				K.move(acts, "Heap%d" % i, Transform3D(Basis.from_scale(Vector3(1.0, sw, 1.0)), Vector3(0, 0.0, 0)))
				(acts["Puff%d" % i] as Node3D).visible = t > at
				K.fx(acts, "Puff%d" % i, t - at)
			K.move(acts, "Scoop", Transform3D(Basis(Vector3.RIGHT, 0.25 * K.ring(t, 0.42, 4.0, 4.0, T)), Vector3(0, 0.05 * K.hump(t, 0.42, 0.8), 0)))
			K.move(acts, "Body", Transform3D(Basis(Vector3.RIGHT, -0.03 * ah + 0.03 * K.ring(t, 0.42, 5.0, 6.0, T)), Vector3.ZERO))
		"market_sunflowers":   # left, right, left, right, down, up: all together but two, who go the other way
			var on: float = K.there_and_back(t, 0.0, 0.35, 2.9, T)
			var beat := t * TAU / 0.85
			for i in 5:
				var way := -1.0 if i in [1, 4] else 1.0
				var lean := Basis(Vector3.BACK, 0.20 * way * on * sin(beat)) * Basis(Vector3.RIGHT, 0.09 * on * sin(beat * 2.0 + i))
				var dip := Vector3(0, -0.018 * on * (0.5 + 0.5 * cos(beat * 2.0 + PI)), 0)
				var f0: Transform3D = acts["Flower%d" % i].get_meta("rest")
				var h0: Transform3D = acts["Head%d" % i].get_meta("rest")
				acts["Flower%d" % i].transform = Transform3D(lean * f0.basis, f0.origin + dip)
				var nod := Basis(Vector3.BACK, 0.45 * way * on * sin(beat + 0.6)) * Basis(Vector3.UP, 0.4 * on * sin(beat * 0.5 + i * 1.3) * (1.0 - 0.0))
				acts["Head%d" % i].transform = Transform3D(nod * h0.basis, f0.origin + dip + lean * (h0.origin - f0.origin))
