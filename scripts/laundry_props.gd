# The loose things of a laundromat (Dec 27): what they
# are and what E does to them. household_props.gd has the rest (they are one set), laundry_props_shapes.gd their shapes. White enamel, sea green
# and chrome, so that they stand well in any of the laundromat's four looks (laundromat.gd). Washers and dryers stay on until they are switched
# off; the clothes behind their windows tumble in the shader, off the clock alone (household_props_look.gd "live").
# Every number here is a first guess.
extends RefCounted

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)

# id: [label, size (measured), E kind, its palette sections]
const SPECS := {
	"laundry_washer": ["Washing machine", Vector3(0.68, 1.099, 0.741), "l_washer", ["Laundromat", "Household"]],
	"laundry_dryer": ["Tumble dryers", Vector3(0.68, 1.875, 0.735), "l_dryer", ["Laundromat", "Household"]],
	"laundry_cart": ["Laundry cart", Vector3(0.662, 1.678, 0.525), "l_cart", ["Laundromat"]],
	"laundry_table": ["Laundry folding table", Vector3(1.262, 1.086, 0.602), "l_fold", ["Laundromat", "Household", "Furniture"]],
	"laundry_detergent": ["Laundry detergent", Vector3(0.28, 0.428, 0.18), "l_bubbles", ["Laundromat", "Household"]],
	"laundry_powder": ["Box of soap powder", Vector3(0.31, 0.44, 0.157), "l_sneeze", ["Laundromat", "Household"]],
	"laundry_change": ["Change machine", Vector3(0.56, 1.515, 0.461), "l_change", ["Laundromat"]],
	"laundry_vending": ["Soap vending machine", Vector3(0.76, 1.675, 0.454), "l_vend", ["Laundromat"]],
	"laundry_sock_jar": ["Lost sock jar", Vector3(0.304, 0.452, 0.306), "l_puppet", ["Laundromat", "Household"]],
}
const TOGGLES := {"l_washer": ["off", "washing"], "l_dryer": ["off", "drying"], "l_fold": ["laid out", "folded"]}
const TIME := {"l_washer": 1.4, "l_dryer": 1.4, "l_fold": 1.9, "l_cart": 2.6, "l_bubbles": 2.6, "l_sneeze": 1.9, "l_change": 2.9, "l_vend": 2.6, "l_puppet": 3.6}
const VERBS := {"l_washer": "wash / stop", "l_dryer": "dry / stop", "l_fold": "fold / shake out the shirt", "l_cart": "spin round", "l_bubbles": "blow bubbles", "l_sneeze": "sneeze",
		"l_change": "give change", "l_vend": "drop a box of soap", "l_puppet": "look out"}


# The change machine's coins: when the rattle of them begins, and how far into it each of the nine lands (measured in change_coins.ogg)
const COINS := 0.55
const LANDS := [0.05, 0.54, 0.76, 1.04, 1.17, 1.24, 1.35, 1.54, 1.63]


static func sounds(kind: String) -> Array:
	match kind:
		"l_cart": return [[0.0, "n_wheels", -13.0], [2.30, "y_clank", -17.0]]
		"l_bubbles": return [[0.0, "pop", -13.0], [0.12, "glug", -13.0], [2.25, "t_tap", -14.0]]
		"l_sneeze": return [[0.28, "y_rustle", -20.0], [0.98, "t_puff", -8.0], [1.45, "t_tap", -14.0]]
		"l_change": return [[0.0, "vend_key", -9.0], [0.14, "change_motor", -9.0], [COINS, "change_coins", -5.0]]
		"l_vend": return [[0.0, "coin_slot", -13.0], [0.1, "vend_coil", -12.0], [0.78, "vend_drop", -11.0], [1.28, "vend_flap", -9.0], [1.75, "coins_back", -9.0]]
		"l_puppet": return [[0.0, "y_rustle", -18.0], [0.5, "sock_hm", -9.0], [1.15, "y_rustle", -25.0], [1.62, "y_rustle", -25.0], [2.1, "sock_dunno", -9.0], [3.0, "h_flump", -15.0]]
	return []


static func toggle_sounds(kind: String, opening: bool) -> Array:
	if kind == "l_fold":
		return [[0.02, "y_rustle", -14.0], [0.34, "y_rustle", -17.0], [0.72, "h_flump", -15.0]]
	return [[0.0, "h_click", -12.0], [0.03, kind + ("_off" if opening else "_on"), -12.0]]


static func _shift(acts: Dictionary, p: String, by: Transform3D) -> void:
	var n: Node3D = acts[p]
	n.transform = (n.get_meta("rest") as Transform3D) * by


static func _moves() -> GDScript:
	return load("res://scripts/household_props_moves.gd")


# u: 1 as built .. 0 the other way.
static func toggle(id: String, acts: Dictionary, u: float) -> void:
	var on := 1.0 - u
	match id:
		"laundry_washer", "laundry_dryer":
			load("res://scripts/household_props.gd").switch(acts, smoothstep(0.10, 0.75, on))
			# (it shudders as it gets going, and as it comes to rest)
			var k := sin(on * PI)
			var body: Node3D = acts["Body"]
			var rest: Transform3D = body.get_meta("rest")
			body.transform = rest if k < 0.001 else rest * Transform3D(Basis(Z, 0.006 * k * sin(on * 55.0)), Vector3(0.0015 * k * sin(on * 71.0), 0.002 * k * absf(sin(on * 47.0)), 0))
		"laundry_table":
			fold(acts, on)


# The shirt on the table: x 0 laid out flat .. 1 folded. One sleeve in, the other, the tails up over them, and over once more to lie on its front.
static func fold(acts: Dictionary, x: float) -> void:
	var l := smoothstep(0.0, 0.26, x)
	var r := smoothstep(0.14, 0.40, x)
	var tail := smoothstep(0.42, 0.72, x)
	var hop := sin(clampf((x - 0.72) / 0.28, 0.0, 1.0) * PI)
	var lift := Vector3(0, 0.040 * hop, 0)
	var spread := 0.0 if x >= 1.0 or x <= 0.0 else 1.0
	_shift(acts, "chest", Transform3D(Basis(Y, 0.10 * sin(x * PI) * spread), lift))
	var chest: Transform3D = (acts["chest"] as Node3D).transform * ((acts["chest"] as Node3D).get_meta("rest") as Transform3D).affine_inverse()
	for e: Array in [["sleeveL", 1.0, l, 0.0050], ["sleeveR", -1.0, r, 0.0085]]:
		var n: Node3D = acts[e[0]]
		var up: float = float(e[3]) * float(e[2])
		n.transform = chest * (n.get_meta("rest") as Transform3D) * Transform3D(Basis(Z, -float(e[1]) * PI * float(e[2])), Vector3.ZERO).translated(Vector3(0, up, 0)) if x > 0.0 else n.get_meta("rest")
	var t: Node3D = acts["tails"]
	t.transform = chest * (t.get_meta("rest") as Transform3D) * Transform3D(Basis(X, -PI * tail), Vector3(0, 0.0130 * tail, 0)) if x > 0.0 else t.get_meta("rest")


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var M := _moves()
	match id:
		"laundry_cart":
			# (once round on its wheels, faster and slower, what hangs on it flying out)
			var x := clampf(t / 2.3, 0.0, 1.0)
			var s := x * x * x * (x * (x * 6.0 - 15.0) + 10.0)
			var body: Node3D = acts["Body"]
			var rest: Transform3D = body.get_meta("rest")
			var o := rest.origin
			body.transform = Transform3D(Basis(), o) * Transform3D(Basis(Y, s * TAU), Vector3.ZERO) * Transform3D(Basis(), -o) * rest if t < 2.3 else rest
			var fast := 30.0 * x * x * (1.0 - x) * (1.0 - x)      # (how fast it turns, 0 .. 1.9)
			for i in 3:
				var after := exp(-3.0 * maxf(t - 2.0, 0.0)) * smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(2.3, 2.6, t))
				var side: float = [-1.0, 0.15, 1.0][i]
				_shift(acts, "g%d" % i, Transform3D(Basis(Z, 0.0) * Basis(X, side * 0.34 * fast * 0.5 + 0.10 * after * sin(t * 9.0 + i)), Vector3.ZERO))
		"laundry_detergent":
			# (its cap jumps, bubbles come out one after the other, the cap comes down on the last)
			var y: float = M._toss(t, 0.0, 2.28, 0.30)
			_shift(acts, "cap", Transform3D(Basis(Y, clampf(t / 2.28, 0.0, 1.0) * TAU * 2.0) * Basis(Z, 0.30 * sin(clampf(t / 2.28, 0.0, 1.0) * TAU)), Vector3(0.10 * sin(clampf(t / 2.28, 0.0, 1.0) * PI), y, 0)))
			var g: float = sin(t * 14.0) * M._held(t, 0.0, 0.2, 1.7, 2.1)
			_shift(acts, "jug", Transform3D(Basis().scaled(Vector3(1.0 + 0.018 * g, 1.0 - 0.020 * g, 1.0 + 0.030 * g)), Vector3.ZERO))
			for i in 7:
				M._cloud(acts, "bub%d" % i, t, 0.14 + 0.22 * i, 1.05, Vector3(0.16 * sin(i * 2.4), 0.36 + 0.04 * (i % 3), 0.14 * cos(i * 1.9)), 1.0)
		"laundry_powder":
			# (ah... ah... CHOO)
			var ah: float = M._held(t, 0.22, 0.42, 0.44, 0.56) * 0.5 + M._held(t, 0.56, 0.92, 0.95, 0.99)
			var choo: float = exp(-7.0 * maxf(t - 0.98, 0.0)) * smoothstep(0.96, 1.0, t)
			_shift(acts, "box", Transform3D(Basis(X, -0.16 * ah + 0.24 * choo) , Vector3(0, M._toss(t, 0.98, 1.26, 0.045), 0)) * Transform3D(Basis().scaled(Vector3(1.0, 1.0 + 0.05 * ah - 0.06 * choo, 1.0)), Vector3.ZERO))
			var box: Transform3D = (acts["box"] as Node3D).transform * ((acts["box"] as Node3D).get_meta("rest") as Transform3D).affine_inverse()
			var f: Node3D = acts["flap"]
			var open: float = 0.45 * ah + 2.1 * M._held(t, 0.96, 1.02, 1.22, 1.44)
			f.transform = box * (f.get_meta("rest") as Transform3D) * Transform3D(Basis(X, -open), Vector3.ZERO)
			for i in 5:
				M._cloud(acts, "puff%d" % i, t, 0.98 + 0.03 * i, 0.72, Vector3([-0.12, 0.13, 0.0, -0.05, 0.07][i], [0.20, 0.17, 0.28, 0.12, 0.24][i], [0.16, 0.14, 0.10, 0.24, 0.20][i]), 1.3)
		"laundry_change":
			# (its lights run, something turns over inside, and a stream of coins falls into the tray)
			load("res://scripts/household_props.gd").switch(acts, M._held(t, 0.0, 0.15, 2.4, 2.8))
			var k: float = M._held(t, 0.18, 0.30, 0.95, 1.30)
			var body: Node3D = acts["Body"]
			body.transform = (body.get_meta("rest") as Transform3D) * Transform3D(Basis(Z, 0.0045 * k * sin(t * 62.0)), Vector3(0, 0.002 * k * absf(sin(t * 49.0)), 0))
			for i in 9:
				var n: Node3D = acts["coin%d" % i]
				var t0: float = COINS + LANDS[i] - 0.52 * 0.42   # (it lands 0.52 of the way through)
				var x := (t - t0) / 0.42
				n.visible = x > 0.0 and x < 1.0
				var from := Vector3(0, 0.0, 0)
				var to := Vector3(0.105 * sin(i * 2.3), -0.108, 0.052 + 0.012 * cos(i * 1.7))
				var y := (0.0 - 0.108 * minf(x / 0.52, 1.0) * minf(x / 0.52, 1.0)) if x < 0.52 else -0.108 + 0.030 * sin((x - 0.52) / 0.48 * PI)
				var p := from.lerp(to, clampf(x, 0.0, 1.0))
				_shift(acts, "coin%d" % i, Transform3D(Basis(X, x * 11.0 + i) * Basis(Z, i * 1.1), Vector3(p.x, y, p.z)))
		"laundry_vending":
			# (a knob turns, a box tips off its shelf and falls behind the glass: a thump at 0.81 s and a softer one at 0.99, vend_drop.ogg; the flap
			# swings; the next one slides up behind)
			var turn := smoothstep(0.0, 0.62, t) * TAU
			_shift(acts, "knob", Transform3D(Basis(Z, -turn) if t < 0.62 else Basis(), Vector3.ZERO))
			load("res://scripts/household_props.gd").switch(acts, M._held(t, 0.0, 0.2, 2.2, 2.55))
			var n: Node3D = acts["box"]
			var fall := clampf((t - 0.39) / 0.42, 0.0, 1.0)
			if t < 1.35:
				n.visible = fall < 1.0
				_shift(acts, "box", Transform3D(Basis(X, 1.9 * fall), Vector3(0, -0.62 * fall * fall, 0.055 * minf(fall * 4.0, 1.0))))
			else:
				n.visible = true
				var x := smoothstep(1.35, 2.15, t)
				_shift(acts, "box", Transform3D(Basis(), Vector3(0, 0, -0.075 * (1.0 - x))))
			_shift(acts, "flap", Transform3D(Basis(X, -0.75 * exp(-3.2 * maxf(t - 1.36, 0.0)) * absf(cos((t - 1.36) * 9.0)) * smoothstep(1.28, 1.36, t) * (1.0 - smoothstep(2.0, 2.5, t))), Vector3.ZERO))
			var body: Node3D = acts["Body"]
			body.transform = (body.get_meta("rest") as Transform3D) * Transform3D(Basis(X, (0.004 * exp(-9.0 * maxf(t - 0.81, 0.0)) * smoothstep(0.79, 0.82, t) + 0.002 * exp(-9.0 * maxf(t - 0.99, 0.0)) * smoothstep(0.97, 1.0, t)) * (1.0 - smoothstep(2.0, 2.5, t)) * sin(t * 60.0)), Vector3.ZERO)
		"laundry_sock_jar":
			# (somebody's in there: a sock looks out, wonders, looks to one side, to the other, can't say, and drops back in. It has no
			# shoulders, so it shrugs with two odd socks out of the pile: up beside its head they come, and turn over like a pair of hands)
			var up: float = smoothstep(0.10, 0.45, t) * (1.0 - pow(clampf((t - 2.72) / 0.28, 0.0, 1.0), 2.0)) + 0.10 * M._toss(t, 0.40, 0.62, 1.0)
			var hm: float = M._held(t, 0.48, 0.60, 0.92, 1.08)
			var look: float = 1.05 * (M._held(t, 1.06, 1.24, 1.50, 1.62) - M._held(t, 1.62, 1.76, 1.96, 2.08))
			var shrug: float = M._held(t, 2.06, 2.20, 2.56, 2.74)
			var talk: float = 0.45 * M._held(t, 0.50, 0.56, 0.86, 1.00) + 0.95 * M._toss(t, 2.10, 2.32, 1.0) + 0.75 * M._toss(t, 2.32, 2.62, 1.0)
			# (its head goes over to one side about where it leaves the jar, or it would go through the rim)
			var neck := Vector3(0, 0.245, 0)
			var bend := Basis(Z, 0.30 * hm - 0.26 * shrug) * Basis(X, 0.06 * sin(t * 6.0) * minf(up, 1.0) - 0.10 * hm)
			var by := Transform3D(Basis(Y, look), Vector3(0, 0.200 * up - 0.012 * shrug, 0)) * Transform3D(Basis(), neck) * Transform3D(bend * Basis().scaled(Vector3(1.0 + 0.05 * shrug, 1.0 - 0.09 * shrug, 1.0 + 0.05 * shrug)), Vector3.ZERO) * Transform3D(Basis(), -neck)
			_shift(acts, "puppet", by)
			var arms: float = smoothstep(1.98, 2.16, t) * (1.0 - pow(clampf((t - 2.66) / 0.26, 0.0, 1.0), 2.0)) + 0.06 * M._toss(t, 2.14, 2.36, 1.0)
			var over: float = M._held(t, 2.08, 2.22, 2.54, 2.72)
			for s: float in [-1.0, 1.0]:
				var side := "L" if s < 0.0 else "R"
				var arm: Node3D = acts["arm" + side]
				var hand: Node3D = acts["hand" + side]
				arm.visible = t > 1.98 and t < 2.92
				hand.visible = arm.visible
				_shift(acts, "arm" + side, Transform3D(Basis(Z, -s * 0.07 * over), Vector3(0, 0.235 * arms, 0)))
				hand.transform = arm.transform * (arm.get_meta("rest") as Transform3D).affine_inverse() * (hand.get_meta("rest") as Transform3D) * Transform3D(Basis(Z, -s * 1.28 * over), Vector3.ZERO)
			var j: Node3D = acts["jaw"]
			var p: Node3D = acts["puppet"]
			j.transform = p.transform * (p.get_meta("rest") as Transform3D).affine_inverse() * (j.get_meta("rest") as Transform3D) * Transform3D(Basis(X, 0.50 * talk), Vector3.ZERO)
			_shift(acts, "socks", Transform3D(Basis(), Vector3(0, 0.010 * M._toss(t, 0.05, 0.40, 1.0) + 0.008 * M._toss(t, 1.94, 2.20, 1.0) + 0.012 * M._toss(t, 2.98, 3.24, 1.0), 0)))
			var body: Node3D = acts["Body"]
			body.transform = (body.get_meta("rest") as Transform3D) * Transform3D(Basis(Z, 0.030 * sin(t * 26.0) * (M._held(t, 0.0, 0.08, 0.25, 0.50) + M._held(t, 2.97, 3.02, 3.10, 3.50))), Vector3.ZERO)
