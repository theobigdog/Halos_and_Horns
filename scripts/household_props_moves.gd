# What E does to the things of the house (household_props.gd): each a small joke or the thing itself at work, and each ends as it began.
# Every time, distance and loudness here is a first guess.
extends RefCounted

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)


static func sounds(kind: String) -> Array:
	match kind:
		"h_stack": return [[0.0, "h_flump", -14.0], [0.68, "h_flump", -11.0], [1.12, "h_flump", -18.0]]
		"h_broom": return [[0.10, "t_brush", -11.0], [0.55, "t_brush", -11.0], [1.00, "t_brush", -13.0], [1.62, "t_tap", -14.0]]
		"h_mop": return [[0.18, "t_slosh", -11.0], [0.72, "t_slosh", -12.0], [1.26, "t_slosh", -10.0], [1.95, "h_drips", -16.0]]
		"h_dustpan": return [[0.30, "t_brush", -14.0], [0.74, "t_brush", -13.0], [1.18, "t_brush", -12.0], [1.52, "y_clack", -12.0], [2.12, "t_tap", -18.0]]
		"h_duster": return [[0.0, "y_rustle", -13.0], [0.75, "y_rustle", -15.0]]
		"h_vacuum": return [[0.0, "h_vacuum", -11.0], [2.62, "t_puff", -11.0]]
		"h_iron": return [[0.10, "t_whish", -14.0], [0.42, "h_steam", -14.0], [1.02, "h_steam", -13.0], [1.62, "h_steam", -15.0], [2.20, "y_clank", -14.0]]
		"h_basket": return [[0.0, "y_creak", -13.0], [0.10, "h_flump", -15.0], [1.12, "h_flump", -13.0]]
		"h_sew": return [[0.0, "h_sew", -11.0]]
		"h_toaster": return [[0.0, "y_latch", -12.0], [0.95, "h_pop", -9.0], [0.99, "ding", -15.0], [1.66, "t_tap", -14.0]]
	return []


static func toggle_sounds(kind: String, opening: bool) -> Array:      # (opening: switched off again)
	return [[0.0, "h_click", -13.0], [0.03, kind + ("_off" if opening else "_on"), -14.0]]


static func toggle(id: String, acts: Dictionary, u: float) -> void:
	var on := 1.0 - u
	match id:
		"house_fan":      # (it looks round once as it starts, and again as it stops)
			load("res://scripts/household_props.gd").switch(acts, smoothstep(0.05, 0.45, on))
			var yaw := 0.55 * sin(on * TAU) * sin(on * PI)
			for p: String in ["head", "blades", "ribbons"]:
				_about(acts, p, Vector3(0, 0.945, 0), Transform3D(Basis(Y, yaw), Vector3.ZERO), on <= 0.0 or on >= 1.0)


# Part `p` moved from where it rests, in its own axes.
static func _shift(acts: Dictionary, p: String, by: Transform3D) -> void:
	var n: Node3D = acts[p]
	n.transform = (n.get_meta("rest") as Transform3D) * by


# Part `p` moved about a point of the whole thing, in the whole thing's axes.
static func _about(acts: Dictionary, p: String, o: Vector3, by: Transform3D, rest := false) -> void:
	var n: Node3D = acts[p]
	n.transform = n.get_meta("rest") if rest else Transform3D(Basis(), o) * by * Transform3D(Basis(), -o) * (n.get_meta("rest") as Transform3D)


# How high something thrown up at t0 is that comes down at t1 (0 outside), at its highest `h`.
static func _toss(t: float, t0: float, t1: float, h: float) -> float:
	var x := (t - t0) / (t1 - t0)
	return 4.0 * h * x * (1.0 - x) if x > 0.0 and x < 1.0 else 0.0


# 0 .. 1 .. 0: in from t0 to t1, out from t2 to t3.
static func _held(t: float, t0: float, t1: float, t2: float, t3: float) -> float:
	return smoothstep(t0, t1, t) * (1.0 - smoothstep(t2, t3, t))


# A cloud that comes at t0, grows and thins out over `long`, drifting by `way`.
static func _cloud(acts: Dictionary, p: String, t: float, t0: float, long: float, way: Vector3, big := 1.0) -> void:
	if not acts.has(p):
		return
	var n: Node3D = acts[p]
	var x := (t - t0) / long
	n.visible = x > 0.0 and x < 1.0
	if n.visible:
		var s := big * (0.35 + 0.90 * sqrt(x)) * (1.0 - smoothstep(0.55, 1.0, x))
		n.transform = (n.get_meta("rest") as Transform3D) * Transform3D(Basis().scaled(Vector3.ONE * maxf(s, 0.01)), way * x)


static func pose(id: String, acts: Dictionary, t: float) -> void:
	match id:
		"house_clothes_stack":
			# (it bounces: the topmost bundle leaves first, goes highest and lands last, so that none goes through another; each a little askew)
			var i := 0
			while acts.has("s%d" % i):
				var up := 7 - i
				var y := _toss(t, 0.05 + 0.03 * up, 0.66 + 0.02 * i, 0.05 + 0.075 * i) + _toss(t, 0.82 + 0.012 * up, 1.10 + 0.012 * i, 0.012 + 0.014 * i)
				var tw := sin(clampf((t - 0.03 * up) / 1.1, 0.0, 1.0) * TAU) * 0.16 * (1.0 if i % 2 == 0 else -1.0)
				_shift(acts, "s%d" % i, Transform3D(Basis(Y, tw), Vector3(0, y, 0)))
				i += 1
		"house_broom":
			# (three strokes by itself, its foot going to and fro under a stick that leans the other way; a hop, and it stands)
			var live := _held(t, 0.0, 0.12, 1.30, 1.55)
			var s := sin(t * TAU / 0.90) * live
			var lift := absf(cos(t * TAU / 0.90)) * 0.012 * live + _toss(t, 1.42, 1.64, 0.05)
			_shift(acts, "broom", Transform3D(Basis(Z, 0.34 * s) * Basis(X, 0.10 * live), Vector3(0.150 * s, lift + 0.052 * absf(s), 0)))
			for i in 3:
				_cloud(acts, "dust%d" % i, t, 0.22 + 0.45 * i, 0.62, Vector3([-0.16, 0.16, -0.12][i], 0.07, 0.05))
		"house_mop_bucket":
			# (up and down three times; the water swings with it, and bubbles come up)
			var live := _held(t, 0.0, 0.15, 1.65, 1.95)
			var up := (0.5 - 0.5 * cos(t * TAU / 0.54)) * live
			_shift(acts, "mop", Transform3D(Basis(Y, 0.35 * sin(t * 6.0) * live), Vector3(0, 0.125 * up, 0)))
			var sway := exp(-1.3 * maxf(t - 1.6, 0.0)) * smoothstep(0.1, 0.4, t) * (1.0 - smoothstep(2.0, 2.5, t))
			_shift(acts, "water", Transform3D(Basis(Z, 0.075 * sin(t * 9.0) * sway) * Basis(X, 0.06 * sin(t * 7.3) * sway), Vector3(0, 0.006 * sin(t * 11.0) * sway, 0)))
			for i in 5:
				_cloud(acts, "bub%d" % i, t, 0.35 + 0.28 * i, 1.0, Vector3(0.05 * sin(i * 2.1), 0.34 + 0.05 * i, 0.05 * cos(i * 1.7)), 1.0)
		"house_dustpan":
			# (a dust bunny looks out; the brush chases it into the pan, which snaps up after it and sits down again)
			var out := smoothstep(0.02, 0.20, t)
			var b: Node3D = acts["bunny"]
			b.visible = t < 1.52
			var hops := [[0.32, 0.55, 0.035, 0.0, -0.030], [0.76, 0.98, 0.050, 0.035, -0.080], [1.20, 1.46, 0.070, 0.050, -0.185]]
			var at := Vector3.ZERO
			var y := 0.0
			for i in 3:
				var h: Array = hops[i]
				var from: Vector3 = Vector3.ZERO if i == 0 else Vector3(hops[i - 1][3], 0, hops[i - 1][4])
				if t >= float(h[0]):
					at = from.lerp(Vector3(h[3], 0, h[4]), clampf((t - float(h[0])) / (float(h[1]) - float(h[0])), 0.0, 1.0))
				y += _toss(t, h[0], h[1], h[2])
			b.transform = (b.get_meta("rest") as Transform3D) * Transform3D(Basis(Y, 0.4 * sin(t * 7.0)).scaled(Vector3.ONE * maxf(out, 0.02)), at + Vector3(-0.085, y - 0.012, 0.215))
			var go := _held(t, 0.05, 0.28, 1.50, 1.95)
			var stroke := 0.0
			for h: Array in hops:
				stroke += _held(t, float(h[0]) - 0.10, float(h[0]) + 0.02, float(h[0]) + 0.10, float(h[0]) + 0.30)
			_shift(acts, "brush", Transform3D(Basis(X, 0.34 * go - 0.62 * stroke * go) * Basis(Z, 0.10 * go), Vector3(-0.145 * go, 0.075 * sin(go * PI) + 0.02 * go, 0.375 * go - 0.040 * stroke)))
			var snap := _held(t, 1.46, 1.58, 1.74, 2.12)
			_shift(acts, "pan", Transform3D(Basis(X, -0.42 * snap), Vector3(0, 0.0, 0)))
			_cloud(acts, "dust0", t, 1.50, 0.55, Vector3(0, 0.10, 0.26))
		"house_feather_duster":
			# (it hops and twirls on its skirt, one way and back, and lets go of what it has gathered)
			var x := clampf(t / 1.5, 0.0, 1.0)
			var turn := sin(x * TAU) * 2.6 * (1.0 - 0.3 * x)
			var live := _held(t, 0.0, 0.2, 1.3, 1.6)
			_shift(acts, "duster", Transform3D(Basis(Z, 0.16 * sin(t * 13.0) * live) * Basis(X, 0.10 * sin(t * 10.0) * live) * Basis(Y, turn), Vector3(0, 0.045 * live + _toss(t, 0.05, 0.45, 0.06) + _toss(t, 0.75, 1.10, 0.04), 0)))
			for i in 3:
				_cloud(acts, "dust%d" % i, t, 0.18 + 0.32 * i, 0.75, Vector3([-0.14, 0.15, 0.03][i], 0.10, [0.08, 0.05, -0.12][i]))
		"house_vacuum":
			# (it runs up, its bag fills, it goes to and fro twice; then it hiccups, and what it ate comes out of the bag)
			var run := _held(t, 0.05, 0.55, 2.10, 2.55)
			load("res://scripts/household_props.gd").switch(acts, run)
			var far := 0.17 * sin(clampf((t - 0.40) / 1.80, 0.0, 1.0) * TAU * 2.0) * _held(t, 0.40, 0.60, 2.0, 2.2)
			var buzz := 0.0012 * sin(t * 210.0) * run
			var hic := _toss(t, 2.58, 2.86, 0.045)
			var body: Node3D = acts["Body"]
			body.transform = (body.get_meta("rest") as Transform3D) * Transform3D(Basis(X, -0.10 * _toss(t, 2.58, 2.86, 1.0)), Vector3(0, hic + absf(buzz), far))
			_shift(acts, "top", Transform3D(Basis(X, -0.34 * far / 0.17 * 0.45 - 0.16 * run), Vector3(buzz, 0, 0)))
			var burp := _toss(t, 2.52, 2.80, 1.0)
			var full := 0.24 * run + 0.030 * sin(t * 31.0) * run + 0.34 * burp
			_shift(acts, "bag", Transform3D(Basis(X, -0.34 * far / 0.17 * 0.45 - 0.16 * run), Vector3(buzz, 0, 0)) * Transform3D(Basis().scaled(Vector3(1.0 + full, 1.0 + 0.02 * full, 1.0 + full * 1.1)), Vector3(0, 0, 0.030 * full)))
			for i in 3:
				_cloud(acts, "dust%d" % i, t, 2.64 + 0.05 * i, 0.70, Vector3([-0.16, 0.18, 0.02][i], 0.22, [0.0, -0.05, 0.12][i]), 1.25)
		"house_ironing_board":
			# (off its place, along the board to the nose and back, a breath of steam at every turn; set down with a clunk)
			var x := clampf((t - 0.10) / 2.0, 0.0, 1.0)
			var along := 0.5 - 0.5 * cos(x * TAU)
			var wave := sin(x * TAU * 3.0) * sin(x * PI)
			var up := _toss(t, 0.02, 0.24, 0.018) + _toss(t, 1.98, 2.22, 0.030)
			_shift(acts, "iron", Transform3D(Basis(Y, 0.30 * wave) * Basis(Z, 0.05 * sin(x * PI * 2.0)), Vector3(-0.62 * along, up + 0.004 * sin(x * PI), 0.055 * wave)))
			for i in 3:
				_cloud(acts, "steam%d" % i, t, 0.44 + 0.55 * i, 0.80, Vector3(0.03 * sin(i * 2.0), 0.20, 0.03), 1.1)
		"house_laundry_basket":
			# (the heap heaves, and a sock leaps out of it, turns over twice in the air and dives back in)
			var heave := _toss(t, 0.0, 0.34, 0.055) + _toss(t, 1.08, 1.34, 0.030)
			var h := 1.0 + 0.22 * sin(clampf(t / 0.40, 0.0, 1.0) * PI) - 0.16 * sin(clampf((t - 1.06) / 0.34, 0.0, 1.0) * PI)
			_shift(acts, "heap", Transform3D(Basis().scaled(Vector3(1.0, h, 1.0)), Vector3(0, heave * 0.4, 0)))
			var a := clampf((t - 0.12) / 0.98, 0.0, 1.0)
			var spin := a * a * (3.0 - 2.0 * a) * TAU * 2.0
			_shift(acts, "sock", Transform3D(Basis(Z, spin) if a > 0.0 and a < 1.0 else Basis(), Vector3(0.10 * sin(a * PI), _toss(t, 0.12, 1.10, 0.62) + heave - 0.012 * sin(clampf((t - 1.06) / 0.34, 0.0, 1.0) * PI), 0)))
		"house_sewing_machine":
			# (a seam: seven stitches a second would do, it does eleven; the cloth creeps away under the needle and comes back between two seams)
			var live := _held(t, 0.0, 0.25, 1.75, 2.05)
			var a := 11.0 * TAU * (t - 0.12 * smoothstep(0.0, 0.5, t))
			_shift(acts, "needle", Transform3D(Basis(), Vector3(0, 0.0125 * (cos(a) - 1.0) * live, 0)))
			var g := clampf(t / 2.1, 0.0, 1.0)
			_shift(acts, "wheel", Transform3D(Basis(X, -g * g * (3.0 - 2.0 * g) * TAU * 7.0), Vector3.ZERO))
			_shift(acts, "spool", Transform3D(Basis(Y, g * g * (3.0 - 2.0 * g) * TAU * 3.0), Vector3(0, 0.0012 * absf(sin(a * 0.5)) * live, 0)))
			var feed := fposmod(t * 1.7, 1.0)
			_shift(acts, "cloth", Transform3D(Basis(), Vector3(0.0012 * sin(a) * live, 0, -0.012 * (feed if feed < 0.8 else (1.0 - feed) * 4.0) * live)))
			var body: Node3D = acts["Body"]
			body.transform = (body.get_meta("rest") as Transform3D) * Transform3D(Basis(), Vector3(0, 0.0012 * absf(sin(a)) * live, 0))
		"house_toaster":
			# (down goes the lever and the bread, it glows; then all four fly out, turn over in the air and drop back into their slots)
			var down := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.93, 0.97, t))
			load("res://scripts/household_props.gd").switch(acts, _held(t, 0.10, 0.55, 0.92, 1.25))
			_shift(acts, "lever", Transform3D(Basis(), Vector3(0, -0.078 * down, 0)))
			for i in 4:
				var t1 := 1.62 + 0.05 * float([1, 3, 0, 2][i])
				var y := _toss(t, 0.95, t1, 0.46 + 0.07 * float([2, 0, 3, 1][i]))
				var a := clampf((t - 0.99) / (t1 - 1.03), 0.0, 1.0)
				var dip := -0.055 * down - 0.022 * sin(clampf((t - t1) / 0.16, 0.0, 1.0) * PI)
				_shift(acts, "toast%d" % i, Transform3D(Basis(X, a * TAU * (1.0 if i < 2 else -1.0)) if a > 0.0 and a < 1.0 else Basis(), Vector3(0, y + dip, 0)))
			var body: Node3D = acts["Body"]
			body.transform = (body.get_meta("rest") as Transform3D) * Transform3D(Basis(), Vector3(0, _toss(t, 0.95, 1.10, 0.018), 0))
