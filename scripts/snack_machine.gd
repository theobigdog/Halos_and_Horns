# The snack machine (Dec 26, out of office_things.gd; full of snacks and working since Dec 29): sold out but for one bag of chips, which hangs
# caught on its coil, and full. Drawn with office_pen.gd. One drawing for both sorts there are of it: the structure (office_pieces.gd "tn_snack",
# all in one mesh) and the props (office_props.gd "snack_machine", "snack_machine_empty"), whose moving parts are meshes of their own.
#
# E, full: a coil turns, what stands in front of it drops, the flap opens, it slides halfway out, and the machine thinks better of it. Which of
# the two it is goes by the press, so every screen sees the same one. E, sold out: the coil turns, the bag leans out... and stays where it is,
# shake the machine as you like.
extends RefCounted

const Pen = preload("res://scripts/office_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const SIZE := Vector3(1.0, 1.95, 0.85)
const HZ := 0.425
const MID := -0.17                 # the window's middle (0.60 wide)
const COLS := [-0.385, -0.242, -0.099, 0.044]
const ROW := 0.62                  # the lowest shelf, and from one to the next
const UP := 0.235
const COIL := 0.052                # a coil's middle over its shelf
const PITCH := 0.112               # from one turn of it to the next: as far as one press moves a row on
const FRONT := 0.246               # where a row's first snack stands
const HINGE := Vector3(MID, 0.385, HZ - 0.004)   # the flap's upper edge
const STUCK := Vector3(MID + 0.071, ROW + UP * 2 + COIL + 0.044, 0.352)   # where the last bag of the sold-out one hangs from: the end of its coil,
const REACH := 0.048               # which comes this much further out than the others

const RED := Color(0.70, 0.15, 0.10, 1.0)
const DARK := Color(0.12, 0.115, 0.115, 1.0)
const STEEL := Color(0.50, 0.53, 0.54, 1.0)
const WIRE := Color(0.75, 0.75, 0.74, 1.0)
const CREAM := Color(0.86, 0.82, 0.71, 1.0)
const PAPER := Color(0.92, 0.90, 0.83, 1.0)

# What is in it, all of it made up. what: [how it is packed, its words, how large, its color, the band behind the words, the words' color]
const SNACKS := {
	"horns": ["bag", ["HOT", "HORNS"], 0.026, Color(0.80, 0.13, 0.07, 1.0), Color(0.98, 0.70, 0.12, 1.0), Color(0.42, 0.04, 0.03, 1.0)],
	"puffs": ["bag", ["CLOUD", "PUFFS"], 0.026, Color(0.36, 0.66, 0.90, 1.0), Color(0.97, 0.97, 0.95, 1.0), Color(0.12, 0.30, 0.58, 1.0)],
	"rings": ["bag", ["HALO", "RINGS"], 0.026, Color(0.95, 0.72, 0.13, 1.0), Color(0.99, 0.95, 0.78, 1.0), Color(0.62, 0.30, 0.04, 1.0)],
	"forks": ["bag", ["PITCH", "FORKS"], 0.026, Color(0.24, 0.13, 0.33, 1.0), Color(0.93, 0.36, 0.13, 1.0), Color(0.99, 0.93, 0.80, 1.0)],
	"sins": ["box", ["7", "SINS"], 0.030, Color(0.45, 0.10, 0.30, 1.0), Color(0.96, 0.62, 0.72, 1.0), Color(0.40, 0.05, 0.22, 1.0)],
	"fluff": ["box", ["WING", "FLUFF"], 0.026, Color(0.96, 0.68, 0.76, 1.0), Color(1.0, 0.98, 0.96, 1.0), Color(0.78, 0.24, 0.42, 1.0)],
	"bad": ["bar", ["SO", "BAD"], 0.027, Color(0.27, 0.13, 0.08, 1.0), Color(0.86, 0.16, 0.10, 1.0), Color(0.99, 0.90, 0.66, 1.0)],
	"good": ["bar", ["SO", "GOOD"], 0.027, Color(0.93, 0.90, 0.80, 1.0), Color(0.22, 0.60, 0.50, 1.0), Color(1.0, 0.98, 0.90, 1.0)],
	"mints": ["tin", ["HOLY", "MINTS"], 0.022, Color(0.55, 0.85, 0.70, 1.0), Color(0.98, 0.99, 0.96, 1.0), Color(0.07, 0.42, 0.30, 1.0)],
	"stones": ["tin", ["BRIM", "STONES"], 0.022, Color(0.93, 0.44, 0.08, 1.0), Color(0.16, 0.13, 0.13, 1.0), Color(1.0, 0.76, 0.18, 1.0)],
}
const SHELVES := [["mints", "mints", "stones", "stones"], ["bad", "bad", "good", "good"], ["sins", "sins", "fluff", "fluff"], ["rings", "rings", "forks", "forks"], ["horns", "horns", "puffs", "puffs"]]
const TALL := {"bag": 0.172, "box": 0.150, "bar": 0.158, "tin": 0.088}
const MOVING := [[4, 1], [1, 2]]   # the two places that work: [shelf, column]: a bag of Hot Horns, a bar of So Good


static func place(shelf: int, col: int) -> Vector3:
	return Vector3(COLS[col], ROW + UP * shelf, 0)


# A bag blown up and pressed flat at both ends, w x h, its middle at c; `all_round` false: its front alone.
static func pillow(k: Pen, c: Vector3, w: float, h: float, d: float, b: Basis, all_round: bool, paint: Callable) -> void:
	for sg: float in ([1.0, -1.0] if all_round else [1.0]):
		k.sheet(10, 6, func(i: int, j: int) -> Array:
			var v: float = [-0.5, -0.47, -0.43, -0.36, -0.2, 0.0, 0.2, 0.36, 0.43, 0.47, 0.5][i]
			var u := sin((j / 6.0 - 0.5) * PI) * 0.5
			var full := pow(clampf(1.0 - pow(absf(v) / 0.43, 2.6), 0.0, 1.0), 0.6)
			var narrow := 1.0 - 0.07 * full                    # (drawn in where it is full)
			var z := d * 0.5 * full * sqrt(maxf(1.0 - 4.0 * u * u, 0.0)) + 0.0006
			return [c + b * Vector3(u * w * narrow, v * h, z * sg), paint.call(v), Vector2(u * w, v * h)], b.z * sg, S.GLOSS)


# One snack standing on y 0 at x 0, z 0 of xf, its face to +z. `said` false: one further back, whose words
# nobody reads. `all_round`: with a back to it (one that moves).
static func snack(k: Pen, what: String, xf: Transform3D, said := true, all_round := false) -> void:
	var e: Array = SNACKS[what]
	var how: String = e[0]
	var h: float = TALL[how]
	var was := k.at
	k.at = was * xf
	var mid := Vector3(0, h * 0.5, 0)
	var z := 0.0                                               # where its words are printed
	match how:
		"bag":
			pillow(k, mid, 0.122, h, 0.050, Basis(), all_round, func(v: float) -> Color: return e[4] if absf(v + 0.04) < 0.19 else e[3] if absf(v) < 0.46 else (e[3] as Color).lightened(0.35))
			z = 0.0262
		"bar":
			pillow(k, mid, 0.066, h, 0.026, Basis(), all_round, func(v: float) -> Color: return e[4] if absf(v) < 0.30 else e[3])
			z = 0.0142
		"box":
			k.bar(mid, Vector3(0.112, h, 0.040), e[3], S.GLOSS, 0.002)
			k.bar(mid + Vector3(0, -0.006, 0.0203), Vector3(0.104, 0.082, 0.001), e[4], S.GLOSS, 0.0003)
			z = 0.0212
		"tin":
			k.bar(mid, Vector3(0.106, h, 0.034), e[3], S.GLOSS, 0.010)
			k.bar(mid + Vector3(0, 0, 0.0173), Vector3(0.092, 0.066, 0.001), e[4], S.GLOSS, 0.0003)
			z = 0.0182
	if said:
		var o := {"weight": 0.21, "gap": 0.2, "fit": {"bag": 0.094, "box": 0.092, "bar": 0.088, "tin": 0.080}[how]}
		if how == "bar":                                       # (up the length of it)
			var turned := Transform3D(Basis(Vector3.BACK, PI * 0.5), mid)
			k.words("%s %s" % e[1], func(u: float, v: float, w: float) -> Array:
				var p := turned * Vector3(u, v, 0)
				return [p + Vector3(0, 0, z + w - 0.004 * pow(p.x / 0.033, 2.0)), Vector3(0, 0, 1)], e[2], e[5], o)
		else:
			var big: float = e[2]
			var on := func(y: float) -> Callable:
				return func(u: float, v: float, w: float) -> Array:
					return [Vector3(u, y + v, z + w - (0.010 * pow(u / 0.05, 2.0) if how == "bag" else 0.0)), Vector3(0, 0, 1)]
			if what == "sins":
				k.words("7", on.call(mid.y - 0.008), 0.046, e[5], o)
				k.words("SINS", on.call(mid.y - 0.040), 0.024, e[5], o)
			else:
				k.words(e[1][0], on.call(mid.y + 0.002 - (0.006 if how == "bag" else 0.0)), big, e[5], o)
				k.words(e[1][1], on.call(mid.y - 0.032 - (0.006 if how == "bag" else 0.0)), big, e[5], o)
	k.at = was


static func coil(k: Pen, c: Vector3, turns := 4, ends := 3) -> void:
	var pts := []
	for q in turns * 8 + 1:
		var a := TAU * q / 8.0
		pts.append(c + Vector3(cos(a) * 0.048, sin(a) * 0.048, 0.30 - PITCH * q / 8.0))
	k.tube(pts, 0.003, ends, WIRE, S.METAL, 0)


# The cabinet, its shelves and its keys: all but what moves.
static func cabinet(k: Pen, full: bool) -> void:
	var s := SIZE
	k.bar(Vector3(0, 0.05, 0), Vector3(s.x - 0.06, 0.10, s.z - 0.1), DARK, S.GLOSS, 0.004)
	for e: Array in [[-0.48, 0.04], [0.31, 0.38]]:
		k.bar(Vector3(e[0], 1.02, 0), Vector3(e[1], 1.84, s.z), RED, S.GLOSS, 0.014)
	k.bar(Vector3(MID, 0.945, -HZ + 0.02), Vector3(0.60, 1.69, 0.04), Color(0.86, 0.85, 0.80, 0.5), S.GLOW, 0.004)
	k.bar(Vector3(MID, 1.86, 0), Vector3(0.60, 0.16, s.z), RED, S.GLOSS, 0.01)
	# the front under the window, and the tray in it
	var low := RED.darkened(0.15)
	k.bar(Vector3(MID, 0.445, 0), Vector3(0.60, 0.11, s.z - 0.02), low, S.GLOSS, 0.006)
	k.bar(Vector3(MID, 0.155, 0), Vector3(0.60, 0.11, s.z - 0.02), low, S.GLOSS, 0.006)
	for sg: float in [-1.0, 1.0]:
		k.bar(Vector3(MID + sg * 0.265, 0.30, 0), Vector3(0.07, 0.19, s.z - 0.02), low, S.GLOSS, 0.004)
	k.bar(Vector3(MID, 0.30, 0.10), Vector3(0.47, 0.19, 0.02), DARK.darkened(0.5), S.GLOSS, 0.002)
	k.words("SNACKS", _on(MID, 1.82, HZ + 0.001), 0.085, CREAM, {"weight": 0.2, "gap": 0.24, "fit": 0.5})
	for j in 5:
		var y := ROW + UP * j
		k.bar(Vector3(MID, y - 0.012, 0.0), Vector3(0.58, 0.018, s.z - 0.16), Color(0.72, 0.72, 0.70, 1.0), S.METAL, 0.003)
		for i in 4:
			k.face_two(Vector3(COLS[i], y - 0.012, HZ - 0.075), 0.08, 0.022, Basis(), PAPER)
	# keypad, coin slot
	k.bar(Vector3(0.31, 1.32, HZ + 0.004), Vector3(0.22, 0.34, 0.012), DARK, S.GLOSS, 0.004)
	for i in 12:
		k.bar(Vector3(0.25 + 0.06 * (i % 3), 1.40 - 0.05 * (i / 3), HZ + 0.013), Vector3(0.044, 0.036, 0.010), Color(0.75, 0.75, 0.72, 1.0), S.GLOSS, 0.004)
	k.bar(Vector3(0.31, 1.06, HZ + 0.004), Vector3(0.12, 0.06, 0.012), STEEL, S.METAL, 0.004)
	k.bar(Vector3(0.31, 1.06, HZ + 0.0105), Vector3(0.006, 0.034, 0.002), DARK, S.GLOSS, 0.0005)
	if full:   # what it says over the keys
		k.bar(Vector3(0.31, 1.60, HZ + 0.004), Vector3(0.22, 0.11, 0.012), DARK, S.GLOSS, 0.004)
		k.words("YUM!", _on(0.31, 1.572, HZ + 0.0115), 0.056, Color(0.45, 1.0, 0.55, 1.0), {"weight": 0.2, "gap": 0.26, "fit": 0.17, "sub": S.GLOW})
	else:      # a note
		k.face_two(Vector3(0.31, 1.60, HZ + 0.0025), 0.2, 0.12, Basis(Vector3.BACK, 0.06), PAPER)
		k.words("SOLD", _on(0.31, 1.604, HZ + 0.0045), 0.036, RED, {"weight": 0.2})
		k.words("OUT", _on(0.31, 1.556, HZ + 0.0045), 0.036, RED, {"weight": 0.2})


static func flap(k: Pen, c: Vector3) -> void:
	k.bar(c + Vector3(0, -0.085, 0.0), Vector3(0.452, 0.166, 0.010), Color(0.20, 0.195, 0.19, 1.0), S.GLOSS, 0.003)
	k.words("PUSH", _on(c.x, c.y - 0.102, c.z + 0.0062), 0.034, CREAM, {"weight": 0.2, "gap": 0.26})


# The one bag nobody ever got: its top edge caught in the end of the coil, so it hangs out over the drop, askew.
static func last_bag(k: Pen, c: Vector3) -> void:
	var b := Basis(Vector3.BACK, -0.30) * Basis(Vector3.RIGHT, -0.09)
	var was := k.at
	k.at = was * Transform3D(b, c) * Transform3D(Basis(), Vector3(0.012, -0.160, 0.0))
	snack(k, "rings", Transform3D.IDENTITY, true, true)
	k.at = was


static func _on(x: float, y: float, z: float) -> Callable:
	return Pen.flat(Transform3D(Basis(), Vector3(x, y, z)))


# Its parts: part -> [pen, its place]. `full`: with all its snacks. With `one`, everything is drawn on that pen instead, as built.
static func parts(full: bool, one: Pen = null) -> Dictionary:
	var out := {}
	var to := func(part: String, place := Vector3.ZERO) -> Pen:
		if one != null:
			one.at = Transform3D(Basis(), place)
			return one
		if not out.has(part):
			out[part] = [Pen.new(), place]
		return out[part][0]
	cabinet(to.call("Body"), full)
	flap(to.call("Flap", HINGE), Vector3.ZERO)
	for j in 5:
		for i in 4:
			var p := place(j, i)
			var what: String = SHELVES[j][i]
			var own := MOVING.find([j, i])
			if full and own >= 0:
				coil(to.call("Coil%d" % own, p + Vector3(0, COIL, 0)), Vector3.ZERO)
				snack(to.call("Drop%d" % own, p + Vector3(0, 0, FRONT)), what, Transform3D.IDENTITY, true, true)
				for q in range(1, 4):
					snack(to.call("Row%d" % own, p + Vector3(0, 0, FRONT)), what, Transform3D(Basis(), Vector3(0, 0, -PITCH * q)), q == 1)
			elif full:
				coil(to.call("Body"), p + Vector3(0, COIL, 0), 2)
				for q in 2:
					snack(to.call("Body"), what, Transform3D(Basis(), p + Vector3(0, 0, FRONT - PITCH * q)), q == 0)
			elif j == 2 and i == 2:
				coil(to.call("Coil", p + Vector3(0, COIL, REACH)), Vector3.ZERO, 5, 4)
			else:
				coil(to.call("Body"), p + Vector3(0, COIL, 0), 5, 4)
	if not full:
		last_bag(to.call("Stuck", STUCK), Vector3.ZERO)
	window(to.call("Body"))
	return out


static func window(k: Pen) -> void:
	k.pane(Vector3(MID, 1.145, HZ - 0.02), 0.60, 1.29, Basis(), 0.3)


# All of it on one pen (the structure).
static func whole(k: Pen, full: bool) -> void:
	parts(full, k)
	k.at = Transform3D.IDENTITY
	k.box(Vector3(0, SIZE.y * 0.5, 0), SIZE)


# ---------------------------------------------------------------- E

# (how long each takes, and what is heard: office_props.gd)
const LANDS := 1.32          # whatever it is and however far it has to fall
const OUT := 1.96            # the flap swings up and it slides out
const BACK := 2.56           # and in again


static func pose(kind: String, acts: Dictionary, t: float) -> void:   # (everything stands as built: office_props.gd)
	var body: Node3D = acts["Body"]
	var fl: Node3D = acts["Flap"]
	if kind == "w_stuck":
		var bag: Node3D = acts["Stuck"]
		# the coil turns a little way and back; the bag comes along, and sinks: now it goes...
		var on := smoothstep(0.12, 0.62, t) - smoothstep(2.15, 2.65, t)
		(acts["Coil"] as Node3D).basis = Basis(Vector3.BACK, -1.9 * on)
		# ...and somebody takes the machine by the shoulders: three heaves, each less than the last
		var rock := 0.0
		for e: Array in [[0.78, 0.050], [1.18, -0.042], [1.56, 0.026]]:
			rock += float(e[1]) * sin(PI * clampf((t - float(e[0])) / 0.36, 0.0, 1.0))
		var foot := body.position + Vector3(SIZE.x * (-0.5 if rock > 0.0 else 0.5), 0, 0)
		var b := Basis(Vector3.BACK, rock)
		body.transform = Transform3D(b, foot + b * (body.position - foot))
		var swing := (smoothstep(0.75, 0.95, t) - smoothstep(1.7, 2.4, t)) * 0.42 * sin((t - 0.78) * 13.0)
		bag.position += Vector3(0.012, -0.030, 0.004) * on
		bag.basis = Basis(Vector3.BACK, swing - rock + 0.35 * on)
		fl.basis = Basis(Vector3.RIGHT, -0.10 * absf(sin((t - 0.78) * 9.0)) * (smoothstep(0.80, 0.95, t) - smoothstep(1.7, 2.1, t)))
		return
	var who := posmod(int(body.get_meta("n", 1)) - 1, MOVING.size())
	var on: int = MOVING[who][0]
	var drop: Node3D = acts["Drop%d" % who]
	var row: Node3D = acts["Row%d" % who]
	var from: Vector3 = place(on, MOVING[who][1]) + Vector3(0, 0, FRONT)
	var fall := sqrt(2.0 * (from.y - 0.23) / 9.8)
	var off := LANDS - fall
	# the coil turns once: the whole row one place on, the first of them over the edge
	var turn := smoothstep(0.10, off + 0.02, t)
	(acts["Coil%d" % who] as Node3D).basis = Basis(Vector3.BACK, -TAU * turn)   # (this way round it winds forward)
	row.position.z += PITCH * turn
	if t < LANDS:
		var f := maxf(t - off, 0.0)
		var y := from.y - 4.9 * f * f
		drop.position = Vector3(from.x, y, lerpf(FRONT + PITCH * turn + 0.006 * minf(f / 0.1, 1.0), 0.30, smoothstep(0.52, 0.38, y)))   # (behind the red front)
		drop.basis = Basis(Vector3.RIGHT, 0.05 * smoothstep(off - 0.12, off, t) * smoothstep(0.45, 0.6, y))
	else:   # it lies on its back in the tray; the flap swings in, and out it comes like a tongue; a moment; in again, and the flap slaps shut
		var out := smoothstep(OUT, OUT + 0.24, t) - smoothstep(BACK, BACK + 0.12, t)
		var since := t - BACK - 0.12
		drop.position = Vector3(lerpf(clampf(from.x, MID - 0.13, MID + 0.13), MID, out), 0.236, 0.24 + (0.31 + 0.014 * sin((t - OUT) * 17.0) * exp(-(t - OUT) * 2.6)) * out)
		drop.basis = Basis(Vector3.UP, 0.20 * out) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.30 * out)
		drop.visible = since < 0.0   # (inside, behind the flap)
		fl.basis = Basis(Vector3.RIGHT, 0.95 * clampf(out * 1.6, 0.0, 1.0) + (0.12 * absf(sin(since * 21.0)) * exp(-since * 7.0) if since > 0.0 else 0.0))
		body.position.y += 0.004 * sin(PI * clampf((t - LANDS) / 0.12, 0.0, 1.0))
