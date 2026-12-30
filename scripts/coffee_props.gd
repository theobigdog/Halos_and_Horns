# The coffee shop's things you can be (Dec 27): numbers and moves; the shapes are in coffee_props_shapes.gd, all the rest in
# coffee_props_kit.gd (SETS), which is what the game asks. E plays once, except TOGGLES, which stay as they were left (u 1 as built, 0).
extends RefCounted

# id: [label, size (measured: tests/test_shop_props.gd), its palette sections, a round one?]
const SPECS := {
	"coffee_espresso": ["Espresso machine", Vector3(0.842, 0.829, 0.521), ["Coffee shop", "Kitchen"], false],
	"coffee_grinder": ["Coffee grinder", Vector3(0.366, 0.705, 0.329), ["Coffee shop", "Kitchen"], false],
	"coffee_pourover": ["Pour-over stand", Vector3(0.76, 0.552, 0.325), ["Coffee shop", "Kitchen"], false],
	"coffee_pastry_dome": ["Pastry dome", Vector3(0.495, 0.498, 0.495), ["Coffee shop", "Bakery", "Food"], true],
	"coffee_tip_jar": ["Tip jar", Vector3(0.371, 0.483, 0.371), ["Coffee shop", "Decorations"], true],
	"coffee_menu_board": ["Chalkboard menu", Vector3(0.79, 1.363, 0.42), ["Coffee shop", "Signs"], false],
	"coffee_syrups": ["Syrup bottles", Vector3(0.78, 0.506, 0.223), ["Coffee shop", "Kitchen"], false],
	"coffee_cup_tower": ["Tower of coffee cups", Vector3(0.287, 0.751, 0.287), ["Coffee shop", "Kitchen"], true],
	"coffee_beans": ["Sack of coffee beans", Vector3(0.553, 0.638, 0.553), ["Coffee shop", "Kitchen", "Food"], true],
	"coffee_latte": ["Giant latte", Vector3(0.793, 0.292, 0.793), ["Coffee shop", "Food"], true],
}
const SCALE := {"coffee_pourover": 1.3, "coffee_tip_jar": 1.15, "coffee_syrups": 1.3, "coffee_beans": 1.1}   # (larger than drawn)
const TIME := {"coffee_espresso": 3.6, "coffee_grinder": 3.4, "coffee_pourover": 4.2, "coffee_pastry_dome": 2.6, "coffee_tip_jar": 1.5, "coffee_menu_board": 1.6,
	"coffee_syrups": 1.9, "coffee_cup_tower": 2.4, "coffee_beans": 1.5, "coffee_latte": 2.2}
const VERBS := {"coffee_espresso": "pull a shot", "coffee_grinder": "grind the beans", "coffee_pourover": "pour the water", "coffee_pastry_dome": "peek at the pastries",
	"coffee_tip_jar": "leave a tip", "coffee_menu_board": "turn the board", "coffee_syrups": "pump the syrups", "coffee_cup_tower": "bump the tower",
	"coffee_beans": "toss the beans", "coffee_latte": "stir the foam"}
const TOGGLES := {"coffee_menu_board": ["menu", "rules"], "coffee_latte": ["halo", "horns"]}
# [when (seconds; of a toggle 0..1 of its time), sound (prop_anim_sounds.gd), dB]
const SOUNDS := {
	"coffee_espresso": [[0.0, "y_clank", -17.0], [0.62, "glug", -13.0], [1.15, "foam_spray", -17.0], [2.55, "y_latch", -14.0], [3.1, "ding", -13.0]],
	"coffee_grinder": [[0.0, "t_grind", -13.0], [2.42, "y_scrape", -15.0], [3.05, "thump", -20.0]],
	"coffee_pourover": [[0.1, "y_clank", -22.0], [1.0, "p_slosh", -15.0], [1.9, "glug", -15.0], [3.75, "y_clank", -19.0]],
	"coffee_pastry_dome": [[0.0, "glass_lid_up", -9.0], [0.72, "p_boing", -17.0], [2.1, "glass_lid_down", -9.0]],
	"coffee_tip_jar": [[0.0, "coin_flick", -9.0], [0.58, "coins_in_glass", -5.0]],
	"coffee_menu_board": [[0.019, "board_creak_a", -9.0], [0.275, "board_creak_b", -9.0], [0.5, "board_creak_c", -9.0], [0.806, "board_stops", -9.0], [0.938, "board_settles", -9.0]],
	"coffee_syrups": [[0.1, "k_bar_0", -11.0], [0.16, "squirt", -20.0], [0.5, "k_bar_1", -11.0], [0.56, "squirt", -20.0], [0.9, "k_bar_2", -11.0], [0.96, "squirt", -20.0], [1.3, "k_bar_3", -11.0], [1.36, "squirt", -20.0]],
	"coffee_cup_tower": [[0.0, "cups_rattle", -9.0], [1.62, "cup_down", -9.0]],
	"coffee_beans": [[0.0, "rustle", -11.0], [0.12, "whoosh", -17.0], [0.72, "d_rattle", -13.0]],
	"coffee_latte": [[0.023, "spoon_stirs", -5.0], [0.705, "spoon_taps", -5.0]],
}


static func shapes() -> GDScript:
	return load("res://scripts/coffee_props_shapes.gd")


static func _k() -> GDScript:
	return load("res://scripts/coffee_props_kit.gd")


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var K := _k()
	var T: float = TIME[id]
	match id:
		"coffee_espresso":   # the lever comes down, coffee runs into the cup, the jug steams, the needle goes to flying; the lever flies back
			var pull := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(2.45, 2.62, t))
			K.move(acts, "Lever", K.turned(Vector3.RIGHT, 1.25 * pull + 0.22 * K.ring(t, 2.6, 5.0, 6.0, T)))
			K.move(acts, "Needle", K.turned(Vector3.BACK, -3.7 * K.there_and_back(t, 0.3, 1.5, 2.5, 3.4) + 0.09 * sin(t * 31.0) * K.hump(t, 1.2, 2.6)))
			var run: float = K.there_and_back(t, 0.55, 0.72, 2.3, 2.5)
			(acts["Stream"] as Node3D).visible = run > 0.01
			var top := smoothstep(2.3, 2.5, t)   # (it runs down out of the spouts, and its tail follows)
			K.move(acts, "Stream", Transform3D(Basis.from_scale(Vector3(1, maxf(smoothstep(0.55, 0.72, t) - top, 0.01), 1)), Vector3(0, -shapes().ESPRESSO_FALL * top, 0)))
			(acts["Brew"] as Node3D).visible = t > 0.7
			K.move(acts, "Brew", Transform3D(Basis.from_scale(Vector3(lerpf(0.78, 1.0, smoothstep(0.7, 2.4, t)), 1, lerpf(0.78, 1.0, smoothstep(0.7, 2.4, t)))), Vector3(0, 0.034 * smoothstep(0.7, 2.4, t) - 0.034 - 0.02 * smoothstep(3.2, 3.6, t), 0)))
			var hiss: float = K.hump(t, 1.1, 2.7)
			K.move(acts, "Jug", Transform3D(Basis(Vector3(1, 0, 1).normalized(), 0.035 * hiss * sin(t * 57.0)), Vector3(0.0, 0.004 * hiss * absf(sin(t * 43.0)), 0)))
			(acts["Steam"] as Node3D).visible = t > 1.1
			K.fx(acts, "Steam", t - 1.1)
			K.move(acts, "Body", Transform3D(Basis(), Vector3(0.0018 * hiss * sin(t * 71.0), 0, 0)))
		"coffee_grinder":   # the crank goes round, the beans with it, the mill dances; then its drawer shows what became of them
			var g := clampf(t / 2.35, 0.0, 1.0)
			var e := smoothstep(0.0, 1.0, g)
			K.move(acts, "Crank", K.turned(Vector3.UP, -TAU * 5.0 * e))
			K.fx(acts, "Beans", g if g < 1.0 else -1.0)
			var busy: float = K.hump(t, 0.0, 2.35)
			K.move(acts, "Body", Transform3D(Basis(Vector3.UP, 0.02 * busy * sin(t * 13.0)) * Basis(Vector3.BACK, 0.007 * busy * sin(t * 47.0)), Vector3(0, 0.003 * busy * absf(sin(t * 41.0)), 0)))
			K.move(acts, "Drawer", Transform3D(Basis(), Vector3(0, 0, 0.115 * K.there_and_back(t, 2.4, 2.62, 2.98, 3.2))))
		"coffee_pourover":   # the kettle rises, leans over and pours round and round; it drips; the kettle goes home
			var up: float = K.there_and_back(t, 0.05, 0.75, 3.05, 3.8)
			var lean: float = K.there_and_back(t, 0.55, 1.0, 2.55, 2.95)
			var circle := Vector3(cos(t * 7.0), 0, sin(t * 7.0)) * 0.014 * lean
			var over: Vector3 = shapes().POUR_BY
			K.move(acts, "Kettle", Transform3D(Basis(Vector3.BACK, 0.72 * lean), over * up + Vector3(0, 0.07 * K.hump(t, 0.05, 1.4), 0) * 0.4 + circle))
			var pour: float = smoothstep(0.98, 1.14, t)
			var tail: float = smoothstep(2.4, 2.58, t)
			(acts["Stream"] as Node3D).visible = t > 0.98 and t < 2.58
			K.move(acts, "Stream", Transform3D(Basis.from_scale(Vector3(1, maxf(pour - tail, 0.01), 1)), Vector3(0, -shapes().POUR_FALL * tail, 0) + circle))
			K.fx(acts, "Steam", t - 1.2)
			(acts["Steam"] as Node3D).visible = t > 1.2
			for i in 3:   # (three drops at a time, one after another)
				var d := fposmod(t * 2.6 + i / 3.0, 1.0)
				var dr: Node3D = acts["Drop%d" % i]
				dr.visible = t > 1.3 + i * 0.12 and t < 3.7 - i * 0.12
				K.move(acts, "Drop%d" % i, Transform3D(Basis(), Vector3(0, -shapes().DRIP_FALL * d * d, 0)))
			K.move(acts, "Coffee", Transform3D(Basis.from_scale(Vector3(1, 1.0 + 0.24 * K.there_and_back(t, 1.4, 3.2, 3.6, 4.2), 1)), Vector3.ZERO))
		"coffee_pastry_dome":   # the glass goes up and leans back; the cupcake hops round once; the glass comes down on them
			var o: float = K.there_and_back(t, 0.0, 0.55, 1.75, 2.2)
			K.move(acts, "Dome", Transform3D(Basis(Vector3.RIGHT, -0.42 * o) * Basis(Vector3.BACK, 0.02 * K.ring(t, 2.2, 7.0, 9.0, T)), Vector3(0, 0.21 * o, -0.07 * o)))
			var h := clampf((t - 0.7) / 0.62, 0.0, 1.0)
			var sq: float = 0.16 * (K.hump(t, 0.58, 0.76) + K.hump(t, 1.3, 1.52))
			K.move(acts, "Treat", Transform3D(Basis(Vector3.UP, TAU * h) * Basis.from_scale(Vector3(1.0 + sq * 0.6, 1.0 - sq, 1.0 + sq * 0.6)), Vector3(0, 0.15 * 4.0 * h * (1.0 - h), 0)))
			K.move(acts, "Donut", Transform3D(Basis(Vector3.RIGHT, 0.25 * K.hump(t, 1.35, 1.7)), Vector3(0, 0.012 * K.hump(t, 1.35, 1.7), 0)))
		"coffee_tip_jar":   # a coin turns over in the air and drops in; everything in the jar jumps
			var f := clampf(t / 0.62, 0.0, 1.0)
			(acts["Coin"] as Node3D).visible = t < 0.64
			K.move(acts, "Coin", Transform3D(Basis(Vector3(0.9, 0.2, 0.4).normalized(), f * 14.0), Vector3(0.04 * sin(f * 5.0), lerpf(0.34, 0.0, f * f), 0.0)))
			var j := maxf(t - 0.62, 0.0)
			K.move(acts, "Coins", Transform3D(Basis(Vector3.UP, 0.3 * K.hump(t, 0.62, 0.95)) * Basis(Vector3.RIGHT, 0.12 * K.ring(t, 0.62, 6.0, 7.0, T)), Vector3(0, 0.035 * K.hump(t, 0.62, 0.85) + 0.012 * K.hump(t, 0.85, 1.0), 0)))
			K.move(acts, "Notes", Transform3D(Basis(Vector3.BACK, 0.1 * K.ring(t, 0.64, 4.0, 5.0, T)), Vector3(0, 0.02 * K.hump(t, 0.62, 0.9), 0)))
			var wob := 0.07 * sin(j * 34.0) * exp(-j * 5.5) * (1.0 - smoothstep(1.3, 1.5, t))
			K.move(acts, "Body", Transform3D(Basis(Vector3.BACK, wob), Vector3(0, absf(wob) * 0.16, 0)))
		"coffee_syrups":   # down they go, one after another, a note each
			for i in 4:
				var s := t - 0.4 * i
				K.move(acts, "Pump%d" % i, Transform3D(Basis(), Vector3(0, -0.034 * K.there_and_back(s, 0.04, 0.14, 0.2, 0.5), 0)))
				var b: float = K.hump(s, 0.08, 0.34)
				K.move(acts, "Bottle%d" % i, Transform3D(Basis.from_scale(Vector3(1.0 + 0.05 * b, 1.0 - 0.05 * b, 1.0 + 0.05 * b)), Vector3.ZERO))
				var dr: Node3D = acts["Drip%d" % i]
				var d := clampf((s - 0.12) / 0.26, 0.0, 1.0)
				dr.visible = d > 0.0 and d < 1.0
				K.move(acts, "Drip%d" % i, Transform3D(Basis(), Vector3(0, -0.15 * d * d, 0)))
		"coffee_cup_tower":   # it leans one way and the other, more the higher up, each cup late; the top one hops off, turns and lands
			var die := (1.0 - smoothstep(1.4, 2.4, t)) * smoothstep(0.0, 0.12, t)
			var x := 0.0
			var z := 0.0
			var step: float = shapes().CUP_STEP
			var many: int = shapes().CUPS
			for i in many:
				var late := t * 9.5 - i * 0.42
				var tilt := Vector2(0.10 * sin(late), 0.045 * sin(late * 0.7 + 1.0)) * die * (0.35 + 0.65 * i / (many - 1.0))
				var hop := 0.0
				var spin := 0.0
				if i == many - 1:
					var h := clampf((t - 0.75) / 0.85, 0.0, 1.0)
					hop = 0.16 * 4.0 * h * (1.0 - h)
					spin = TAU * smoothstep(0.0, 1.0, h)
				var nd: Node3D = acts["Cup%d" % i]
				var r: Transform3D = nd.get_meta("rest")
				nd.transform = Transform3D(Basis(Vector3.BACK, -tilt.x) * Basis(Vector3.RIGHT, tilt.y) * Basis(Vector3.UP, spin) * r.basis, r.origin + Vector3(x, hop + 0.006 * absf(sin(late * 1.7)) * die * (1.0 if i > 0 else 0.0), z))
				x += step * sin(tilt.x)
				z += step * sin(tilt.y)
		"coffee_beans":   # a slap on the sack: it squashes, the top beans fly and rain back in, the scoop turns over once
			var sq: float = K.hump(t, 0.0, 0.24)
			var bulge: float = 0.05 * sq - 0.035 * K.hump(t, 0.2, 0.5) + 0.03 * K.ring(t, 0.7, 5.0, 7.0, T)
			K.move(acts, "Body", Transform3D(Basis.from_scale(Vector3(1.0 + bulge, 1.0 - 1.3 * bulge, 1.0 + bulge)), Vector3.ZERO))
			(acts["Toss"] as Node3D).visible = t > 0.06 and t < 1.35
			K.fx(acts, "Toss", t - 0.06)
			var h := clampf((t - 0.1) / 0.78, 0.0, 1.0)
			K.move(acts, "Scoop", Transform3D(Basis(Vector3.RIGHT, -TAU * h), Vector3.ZERO).translated(Vector3(0, 0.3 * 4.0 * h * (1.0 - h), 0)))


static func toggle(id: String, acts: Dictionary, u: float) -> void:
	var K := _k()
	match id:
		"coffee_menu_board":   # once and a half round, past the stop and back
			var x := 1.0 - u
			var a := TAU * 1.5 * smoothstep(0.0, 0.8, x) + 0.2 * sin((x - 0.8) * 28.0) * smoothstep(0.78, 0.82, x) * (1.0 - smoothstep(0.82, 1.0, x))
			K.move(acts, "Board", K.turned(Vector3.UP, PI if u <= 0.0 else a))
		"coffee_latte":   # the spoon goes in, stirs, and comes home; the face under it is another
			K.fx(acts, "Art", u, "u", 1.0)
			var s: float = K.there_and_back(u, 0.0, 0.2, 0.8, 1.0)
			if s <= 0.0:
				return
			var nd: Node3D = acts["Spoon"]
			var r: Transform3D = nd.get_meta("rest")
			var an := TAU * 2.0 * u
			var over: Transform3D = shapes().SPOON_IN
			var up := r.interpolate_with(Transform3D(over.basis, over.origin + Vector3(cos(an), 0, sin(an)) * 0.1), s)
			up.origin.y += 0.16 * sin(PI * s) * (1.0 if s < 1.0 else 0.0)
			nd.transform = up
