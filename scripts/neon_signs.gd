# Neon for the city at night (Dec 23 2026): bent glass tubes on painted sheet metal, for the shops of the map Last Call. All words and
# pictures are our own. Kinds:
#   neon_sign   flat on a wall, eight looks        neon_blade  stands out from a wall on steel arms, read from both sides, eight looks
#   neon_arch   a lattice arch over a whole street, bulbs along its edges, a word between a halo and a pair of horns, three looks
#   neon_wall   a wall of lights that closes a street's end: a billboard of tubes on a steel frame, three looks
# Two surfaces each: METAL (everything solid, the tubes' light painted on it) and GLASS (what is lit), both in neon_shaders.gd; the
# alphabet, the pictures and the pen that draws them are in neon_shapes.gd. No lights in here: glow() says what a sign sheds.
extends RefCounted

const N = preload("res://scripts/neon_shapes.gd")
const S = preload("res://scripts/neon_shaders.gd")

const KINDS := {"neon_sign": "Neon sign (flat on a wall)", "neon_blade": "Neon sign (stands out from a wall)", "neon_arch": "Neon street arch", "neon_wall": "Wall of lights"}
const SIZES := {"neon_sign": Vector3(2.4, 1.0, 0.16), "neon_blade": Vector3(0.24, 2.4, 1.1), "neon_arch": Vector3(12.6, 7.2, 0.6), "neon_wall": Vector3(9.0, 5.0, 0.3)}   # x, y, z in metres; origin = bottom middle; flat signs and the wall: back flat at z = 0, front +z; the blade sticks out along +z
const LOOKS := {"neon_sign": ["Last Call", "Hot coffee", "Wash all night", "Play it loud", "Odds & Ends", "We fix it", "Prime cuts", "We buy luck"],
		"neon_blade": ["Bar", "Cafe", "Wash", "Music", "Open late", "Repair", "Meats", "Cash"],
		"neon_arch": ["Night Market", "Open Late", "All Night"], "neon_wall": ["Sunset", "One more?", "Cheers"]}   # (up to 8 each: map_data.gd)

# The gas in the tubes, as seen.
const PINK := Color(1.0, 0.2, 0.62)
const RED := Color(1.0, 0.16, 0.12)
const ORANGE := Color(1.0, 0.45, 0.1)
const WARM := Color(1.0, 0.76, 0.3)
const GREEN := Color(0.25, 1.0, 0.36)
const TEAL := Color(0.06, 0.95, 0.76)
const CYAN := Color(0.25, 0.78, 1.0)
const VIOLET := Color(0.66, 0.34, 1.0)
const WHITE := Color(1.0, 0.93, 0.82)

const CHROME := Color(0.55, 0.56, 0.58)
const BRASS := Color(0.62, 0.47, 0.2)
const STEEL := Color(0.33, 0.34, 0.36)
const NONE := Color(0, 0, 0, 0)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


# ---------------------------------------------------------------- how a tube moves (neon_shaders.gd, level())

static func _steps(period: float, of: int, i: int, on := 1.0) -> Vector4:   # step i of a round of `of`, each on for `on` steps
	return Vector4(1, period, fposmod(1.0 - float(i) / of, 1.0), on / of)


static func _flicker(every: float) -> Vector4:
	return Vector4(2, every, 0, 0)


static func _breath(period: float, phase := 0.0) -> Vector4:
	return Vector4(3, period, phase, 0)


static func _chase(period: float) -> Vector4:
	return Vector4(4, period, 0, 0)


# ---------------------------------------------------------------- flat on a wall

const FACE := 0.074   # the board's front, off the wall

static func _sign(p: N.Pen, look: int) -> void:
	p.f = Transform3D(Basis(), Vector3(0, 0, FACE))
	match look:
		0:   # LAST CALL, a cocktail with an olive on a pitchfork (the bar)
			var teal := p.group(TEAL)
			var pink := p.group(PINK, _flicker(9.0))
			var a := p.group(CYAN, _steps(2.4, 2, 0))
			var b := p.group(CYAN, _steps(2.4, 2, 1))
			var green := p.group(GREEN)
			var red := p.group(RED)
			var warm := p.group(WARM)
			p.board(_union(N.rrect(-0.62, 0.05, 1.17, 0.89, 0.17), N.arc(Vector2(-0.72, 0.465), 0.445, 0, 360, 0.0, 0.2)), FACE, Color(0.075, 0.09, 0.2), BRASS)
			p.fill(N.arc(Vector2(-0.72, 0.465), 0.37, 0, 360, 0.0, 0.2), Color(0.10, 0.2, 0.27))
			p.coat = 0.0085
			p.at(Vector2(-0.755, 0.425), 0.57, -9)
			N.cocktail(p, teal, green, red, a, b, Color(0.10, 0.34, 0.34))
			p.home()
			p.tube(N.fillet([[-0.2, 0.825], [1.105, 0.825, 0.12], [1.105, 0.115, 0.12], [-0.2, 0.115]]), warm)
			p.word("LAST", Vector2(0.43, 0.52), 0.24, pink, {"wide": 1.15, "gap": 0.26, "paint": Color(0.62, 0.14, 0.36)})
			p.word("CALL", Vector2(0.43, 0.18), 0.24, pink, {"wide": 1.15, "gap": 0.26, "paint": Color(0.62, 0.14, 0.36)})
			_fittings(p, 0.62, 0.89, 0)
		1:   # hot coffee under a tilting halo (the coffee house)
			var white := p.group(WHITE)
			var gold := p.group(WARM, _breath(5.0))
			var a := p.group(CYAN, _steps(3.0, 2, 0))
			var b := p.group(CYAN, _steps(3.0, 2, 1))
			var orange := p.group(ORANGE)
			var pink := p.group(PINK)
			p.board(N.arc(Vector2(0, 0.465), Vector2(1.17, 0.445), 0, 360, 0.0, 0.13), FACE, Color(0.27, 0.075, 0.085), Color(0.72, 0.62, 0.44))
			p.paint_line(N.arc(Vector2(0, 0.465), Vector2(1.115, 0.392), 0, 360, 0.0, 0.13), 0.014, Color(0.72, 0.60, 0.42), 0.004, true)
			p.at(Vector2(-0.58, 0.385), 0.53)
			N.coffee(p, white, orange, Color(0.62, 0.53, 0.42))
			N.steam(p, Vector2(-0.04, 0.2), 0.62, a, 1.0)
			p.lift = 0.016
			N.steam(p, Vector2(-0.04, 0.22), 0.62, b, -1.0)
			p.lift = 0.0
			N.halo(p, Vector2(-0.02, 0.66), 0.29, gold, 13)
			p.home()
			p.word("Hot", Vector2(0.24, 0.475), 0.3, orange, {"script": true, "paint": Color(0.55, 0.26, 0.10), "brush": 0.1})
			p.word("COFFEE", Vector2(0.36, 0.185), 0.2, pink, {"gap": 0.24, "paint": Color(0.70, 0.60, 0.44), "brush": 0.16})
			_fittings(p, 0.05, 0.905, 1)
		2:   # WASH, ALL NIGHT: a drum that turns, bubbles rising (the laundromat)
			var cyan := p.group(CYAN)
			var white := p.group(WHITE)
			var a := p.group(TEAL, _steps(1.8, 2, 0))
			var b := p.group(TEAL, _steps(1.8, 2, 1))
			var pink := p.group(PINK)
			var up: Array = [p.group(CYAN, _steps(3.6, 3, 0)), p.group(CYAN, _steps(3.6, 3, 1)), p.group(CYAN, _steps(3.6, 3, 2))]
			p.board(N.rrect(-1.17, 0.045, 1.17, 0.885, 0.415), FACE, Color(0.36, 0.55, 0.54), Color(0.13, 0.24, 0.27))
			p.fill(N.rrect(-1.09, 0.125, 1.09, 0.805, 0.335), Color(0.10, 0.22, 0.26))
			p.coat = 0.0085
			p.at(Vector2(-0.74, 0.465), 0.62)
			N.drum(p, white, cyan, a, b, Color(0.17, 0.36, 0.40))
			p.home()
			p.word("WASH", Vector2(0.19, 0.415), 0.32, cyan, {"gap": 0.24, "paint": Color(0.40, 0.62, 0.62)})
			p.word("ALL NIGHT", Vector2(0.17, 0.19), 0.13, pink, {"gap": 0.3, "wide": 1.1})
			for e: Array in [[0.9, 0.27, 0.042, 0], [0.99, 0.36, 0.034, 0], [0.9, 0.43, 0.036, 1], [0.99, 0.52, 0.044, 1], [0.9, 0.6, 0.034, 2], [0.94, 0.695, 0.038, 2]]:
				N.ring(p, Vector2(e[0], e[1]), e[2], up[e[3]])
			_fittings(p, 0.3, 0.885, 2)
		3:   # a guitar with wings (the music store)
			var warm := p.group(WARM)
			var white := p.group(WHITE)
			var a := p.group(CYAN, _steps(1.9, 2, 0))
			var b := p.group(CYAN, _steps(1.9, 2, 1))
			var pink := p.group(PINK)
			var violet := p.group(VIOLET)
			p.board(N.fillet([[-1.06, 0.045], [-1.17, 0.89], [1.17, 0.89], [1.06, 0.045]], true, 0.11), FACE, Color(0.085, 0.07, 0.11), CHROME)
			p.fill(N.fillet([[-1.0, 0.1], [-1.1, 0.835], [-0.12, 0.835], [-0.3, 0.1]], true, 0.07), Color(0.24, 0.10, 0.30))
			p.coat = 0.0085
			p.at(Vector2(-0.66, 0.41), 0.5, -14)
			N.guitar(p, warm, pink, white, Color(0.55, 0.24, 0.10))
			for q: Array in [[a, 0.16, 0.0], [b, -0.1, 0.016]]:
				p.lift = q[2]
				for side: float in [-1.0, 1.0]:
					N.wing(p, Vector2(0.23 * side, -0.02), 0.72, side, q[0], q[1])
			p.lift = 0.0
			p.home()
			p.word("play it", Vector2(0.40, 0.6), 0.265, white, {"script": true, "brush": 0.09, "paint": Color(0.5, 0.42, 0.55)})
			p.word("LOUD", Vector2(0.42, 0.155), 0.27, pink, {"wide": 1.3, "gap": 0.26, "paint": Color(0.52, 0.10, 0.34)})
			p.tube([Vector2(-0.02, 0.09), Vector2(0.9, 0.09)], violet)
			_fittings(p, 0.7, 0.89, 3)
		4:   # a horned grin and a pitchfork to follow (the demon's odds and ends)
			var red := p.group(RED, _flicker(7.0))
			var warm := p.group(WARM)
			var violet := p.group(VIOLET)
			var orange := p.group(ORANGE)
			var open := p.group(WARM, Vector4(1, 5.0, 0.0, 0.8))
			var shut := p.group(WARM, Vector4(1, 5.0, 0.2, 0.2))
			var run: Array = [p.group(GREEN, _steps(2.1, 3, 0)), p.group(GREEN, _steps(2.1, 3, 1)), p.group(GREEN, _steps(2.1, 3, 2))]
			p.board(_union(N.rrect(-0.6, 0.05, 1.17, 0.87, 0.1), N.arc(Vector2(-0.73, 0.465), 0.445, 0, 360, 0.0, 0.2)), FACE, Color(0.16, 0.055, 0.15), Color(0.42, 0.13, 0.10))
			p.at(Vector2(-0.73, 0.44), 0.74)
			N.imp(p, red, red, orange, warm, open, shut, Color(0.36, 0.06, 0.09))
			p.home()
			p.word("ODDS", Vector2(0.4, 0.635), 0.175, violet, {"wide": 1.25, "gap": 0.34, "paint": Color(0.34, 0.16, 0.5)})
			p.word("& ENDS", Vector2(0.42, 0.375), 0.175, violet, {"wide": 1.1, "gap": 0.28, "paint": Color(0.34, 0.16, 0.5)})
			p.at(Vector2(-0.2, 0.185))
			N.fork(p, 0.92, 0.5, red, run)
			p.home()
			_fittings(p, 0.5, 0.87, 4)
		5:   # a computer that winks, and a spanner (the repair shop)
			var green := p.group(GREEN)
			var cyan := p.group(CYAN)
			var open := p.group(GREEN, Vector4(1, 4.4, 0.0, 0.78))
			var shut := p.group(GREEN, Vector4(1, 4.4, 0.22, 0.22))
			var blink := p.group(GREEN, _steps(1.6, 2, 0))
			var warm := p.group(WARM)
			p.board(N.fillet([[-1.17, 0.15], [-1.17, 0.79], [-1.07, 0.885], [1.07, 0.885], [1.17, 0.79], [1.17, 0.15], [1.07, 0.045], [-1.07, 0.045]], true, 0.03), FACE, Color(0.07, 0.17, 0.16), CHROME)
			p.at(Vector2(-0.76, 0.455), 0.66)
			N.computer(p, cyan, green, open, shut, blink, Color(0.04, 0.10, 0.09))
			p.home()
			p.word("WE FIX IT", Vector2(0.37, 0.49), 0.225, warm, {"gap": 0.24, "paint": Color(0.60, 0.42, 0.16)})
			p.at(Vector2(0.38, 0.25), 1.12)
			N.spanner(p, cyan, Color(0.19, 0.31, 0.34))
			p.home()
			_fittings(p, 0.75, 0.885, 5)
		6:   # a bone and a cleaver that chops (the butcher)
			var red := p.group(RED)
			var white := p.group(WHITE)
			var a := p.group(CYAN, _steps(2.6, 2, 0))
			var b := p.group(CYAN, _steps(2.6, 2, 1))
			var warm := p.group(ORANGE, _flicker(12.0))
			var edge := []   # (a scalloped edge, like an awning)
			for i in 12:
				var u := lerpf(1.17, -1.17, i / 12.0)
				edge.append([u, 0.14, 0.0])
				edge.append([u - 0.0975, 0.045, 0.08])
			edge.append([-1.17, 0.14, 0.0])
			edge.append([-1.17, 0.885, 0.05])
			edge.append([1.17, 0.885, 0.05])
			p.board(N.fillet(edge, true), FACE, Color(0.70, 0.62, 0.47), Color(0.42, 0.07, 0.06))
			p.fill(N.arc(Vector2(-0.68, 0.5), Vector2(0.43, 0.345), 0, 360, 0.0, 0.2), Color(0.32, 0.05, 0.06))
			p.fill(N.rrect(-0.2, 0.17, 1.12, 0.835, 0.06), Color(0.32, 0.05, 0.06))
			p.coat = 0.0085
			p.at(Vector2(-0.7, 0.42), 0.68, 28)
			N.bone(p, white, Color(0.62, 0.55, 0.42))
			p.lift = 0.022
			for q: Array in [[a, -20.0, 0.66, false], [b, -44.0, 0.56, true]]:
				p.at(Vector2(-0.66, q[2]), 0.62, q[1])
				N.cleaver(p, q[0], q[0], NONE)
			p.lift = 0.0
			p.home()
			p.word("Prime", Vector2(0.38, 0.58), 0.27, warm, {"script": true, "brush": 0.1, "paint": Color(0.70, 0.60, 0.44)})
			p.word("CUTS", Vector2(0.45, 0.22), 0.23, red, {"wide": 1.25, "gap": 0.32, "paint": Color(0.70, 0.60, 0.44)})
			_fittings(p, 0.45, 0.885, 6)
		_:   # two dice with horns, thrown again and again (the pawn shop)
			var green := p.group(GREEN)
			var warm := p.group(WARM)
			var red := p.group(RED)
			var a := p.group(WHITE, _steps(3.4, 2, 0))
			var b := p.group(WHITE, _steps(3.4, 2, 1))
			var pink := p.group(PINK)
			p.board(_union(N.rrect(-1.17, 0.1, 1.17, 0.83, 0.05), N.rrect(-1.08, 0.045, 1.08, 0.885, 0.05)), FACE, Color(0.055, 0.12, 0.085), BRASS)
			p.paint_line(N.rrect(-1.04, 0.09, 1.04, 0.84, 0.03), 0.012, BRASS, 0.004, true)
			N.die(p, Vector2(-0.84, 0.39), 0.36, 9, pink, red, a, b, 6, 3, Color(0.24, 0.07, 0.15))
			N.die(p, Vector2(-0.43, 0.33), 0.32, -13, warm, red, a, b, 2, 5, Color(0.26, 0.17, 0.06))
			p.word("WE BUY", Vector2(0.43, 0.59), 0.17, warm, {"gap": 0.3, "wide": 1.1, "paint": Color(0.52, 0.38, 0.14)})
			p.word("LUCK", Vector2(0.43, 0.17), 0.3, green, {"wide": 1.15, "gap": 0.27, "paint": Color(0.10, 0.42, 0.18)})
			_fittings(p, 0.35, 0.885, 7)


static func _union(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	return N.clean(Geometry2D.merge_polygons(a, b)[0], true)


# What holds a flat sign up and feeds it: a transformer on top with its conduit, lugs bolted to the wall, screws round the board.
static func _fittings(p: N.Pen, u: float, top: float, look: int) -> void:
	for q: Array in SCREWS[look]:
		p.rivet(Vector2(q[0], q[1]), 0.0, 0.011, Color(0.50, 0.49, 0.46))
	var side := 1.0
	var y := top + 0.052
	p.box(Transform3D(Basis(), Vector3(u, y, 0.047)), Vector3(0.26, 0.09, 0.075), Color(0.20, 0.21, 0.22), N.PAINT, 0.1)
	for i in 5:
		p.box(Transform3D(Basis(), Vector3(u - 0.07 + i * 0.035, y, 0.087)), Vector3(0.012, 0.05, 0.006), Color(0.12, 0.12, 0.13), N.PAINT, 0.1)
	for s: float in [-1.0, 1.0]:
		p.box(Transform3D(Basis(), Vector3(u + s * 0.146, y - 0.02, 0.006)), Vector3(0.034, 0.04, 0.010), STEEL, N.STEEL, 0.1)
	var x0 := u - 0.13 * side
	p.pipe([Vector3(x0 + 0.02 * side, y + 0.012, 0.03), Vector3(x0 - 0.06 * side, y + 0.012, 0.03), Vector3(x0 - 0.13 * side, y - 0.004, 0.03), Vector3(x0 - 0.16 * side, y - 0.035, 0.03), Vector3(x0 - 0.165 * side, top - 0.05, 0.03)], 0.011, CHROME, N.STEEL)


# Where each flat board is screwed on.
const SCREWS := [[[1.138, 0.47], [0.0, 0.858], [0.0, 0.08], [0.9, 0.858], [0.9, 0.08], [-1.135, 0.465]], [[1.143, 0.465], [-1.143, 0.465], [0.62, 0.825], [0.62, 0.105], [-0.62, 0.105], [-0.62, 0.825]],
		[[0.0, 0.085], [0.0, 0.845], [0.7, 0.085], [0.7, 0.845], [-0.7, 0.085], [-0.7, 0.845], [1.13, 0.465], [-1.13, 0.465]], [[-1.105, 0.852], [1.105, 0.852], [-1.02, 0.082], [1.02, 0.082], [0.0, 0.862]],
		[[1.135, 0.8], [1.135, 0.12], [0.1, 0.845], [0.1, 0.073]], [[1.138, 0.22], [1.138, 0.72], [-1.138, 0.22], [-1.138, 0.72], [0.0, 0.858], [0.0, 0.072]],
		[[1.138, 0.85], [-1.138, 0.85], [1.138, 0.2], [-1.138, 0.2], [0.0, 0.86]], [[1.11, 0.2], [1.11, 0.73], [-1.11, 0.2], [-1.11, 0.73], [0.0, 0.862], [0.0, 0.068]]]


# ---------------------------------------------------------------- out from a wall

const HALF := 0.042   # half the box's thickness
const MID := 0.69     # its middle, out from the wall

static func _blade(p: N.Pen, look: int) -> void:
	for s in 2:
		var x := -1.0 if s else 1.0
		p.f = Transform3D(Basis(Vector3(0, 0, -x), Vector3.UP, Vector3(x, 0, 0)), Vector3(HALF * x, 0, MID))
		p.into = x
		p.shift = 1.0 * s
		var from := p.trace.size()
		_blade_face(p, look, HALF * 2.0 if s == 0 else 0.0)
		for i in range(from, p.trace.size()):
			p.trace[i].append(p.shift)
	p.shift = 0.0
	_arms(p, look)


# The box's outline and trim: s = the second side adds only its face.
static func _box(p: N.Pen, outline: PackedVector2Array, deep: float, col: Color, trim: Color) -> void:
	p.board(outline, deep, col, trim, 0.011, false)


static func _stack(p: N.Pen, text: String, foot: float, h: float, gap: float, g: int, o := {}, u := 0.0) -> void:
	for i in text.length():
		p.word(text[i], Vector2(u, foot + (text.length() - 1 - i) * (h + gap)), h, g, o)


static func _blade_face(p: N.Pen, look: int, deep: float) -> void:
	var i := p.into
	match look:
		0:   # BAR: the cocktail, and bulbs that run to the door
			var teal := p.group(TEAL)
			var pink := p.group(PINK)
			var a := p.group(CYAN, _steps(2.4, 2, 0))
			var b := p.group(CYAN, _steps(2.4, 2, 1))
			var green := p.group(GREEN)
			var red := p.group(RED)
			var warm := p.group(WARM, _chase(1.8))
			var o := _union(_union(N.rrect(-0.235, 0.42, 0.235, 1.75, 0.08), N.arc(Vector2(0, 1.965), 0.405, 0, 360, 0.0, 0.2)), _arrow(i, 0.27))
			_box(p, o, deep, Color(0.075, 0.09, 0.2), BRASS)
			p.at(Vector2(-0.045, 1.92), 0.5, -8)
			N.cocktail(p, teal, green, red, a, b, Color(0.10, 0.34, 0.34))
			p.home()
			_stack(p, "BAR", 0.56, 0.28, 0.085, pink, {"paint": Color(0.62, 0.14, 0.36), "wide": 1.05})
			_arrow_bulbs(p, i, 0.27, warm)
		1:   # CAFE: a cup under a halo
			var white := p.group(WHITE)
			var gold := p.group(WARM, _breath(5.0))
			var a := p.group(CYAN, _steps(3.0, 2, 0))
			var b := p.group(CYAN, _steps(3.0, 2, 1))
			var orange := p.group(ORANGE)
			_box(p, _union(N.rrect(-0.405, 1.44, 0.405, 2.385, 0.34), N.rrect(-0.2, 0.05, 0.2, 1.7, 0.2)), deep, Color(0.27, 0.075, 0.085), Color(0.72, 0.62, 0.44))
			p.at(Vector2(0.0, 1.79), 0.62)
			N.coffee(p, white, orange, Color(0.62, 0.53, 0.42))
			N.steam(p, Vector2(-0.04, 0.2), 0.62, a, 1.0)
			p.lift = 0.016
			N.steam(p, Vector2(-0.04, 0.22), 0.62, b, -1.0)
			p.lift = 0.0
			N.halo(p, Vector2(-0.02, 0.68), 0.32, gold, 13)
			p.home()
			_stack(p, "CAFE", 0.18, 0.235, 0.075, orange, {"paint": Color(0.70, 0.60, 0.44)})
		2:   # WASH: bubbles rising from a drum
			var cyan := p.group(CYAN)
			var white := p.group(WHITE)
			var a := p.group(TEAL, _steps(1.8, 2, 0))
			var b := p.group(TEAL, _steps(1.8, 2, 1))
			var up: Array = [p.group(CYAN, _steps(3.6, 3, 0)), p.group(CYAN, _steps(3.6, 3, 1)), p.group(CYAN, _steps(3.6, 3, 2))]
			_box(p, _union(N.arc(Vector2(0, 0.45), 0.405, 0, 360, 0.0, 0.2), N.rrect(-0.22, 0.5, 0.22, 2.38, 0.22)), deep, Color(0.10, 0.22, 0.26), Color(0.44, 0.62, 0.60))
			p.at(Vector2(0, 0.45), 0.68)
			N.drum(p, white, cyan, a, b, Color(0.17, 0.36, 0.40))
			p.home()
			_stack(p, "WASH", 0.93, 0.225, 0.07, cyan, {"paint": Color(0.40, 0.62, 0.62), "wide": 1.05})
			for e: Array in [[-0.05, 2.11, 0.045, 0], [0.09, 2.13, 0.03, 0], [0.04, 2.21, 0.04, 1], [-0.09, 2.22, 0.028, 1], [-0.03, 2.3, 0.032, 2], [0.09, 2.29, 0.024, 2]]:
				N.ring(p, Vector2(e[0], e[1]), e[2], up[e[3]])
		3:   # MUSIC: a note with wings
			var pink := p.group(PINK, _flicker(10.0))
			var warm := p.group(WARM)
			var a := p.group(CYAN, _steps(1.9, 2, 0))
			var b := p.group(CYAN, _steps(1.9, 2, 1))
			_box(p, _union(N.fillet([[-0.41, 1.72, 0.14], [-0.41, 2.38, 0.14], [0.41, 2.38, 0.14], [0.41, 1.72, 0.14], [0, 1.36, 0.2]], true), N.rrect(-0.21, 0.05, 0.21, 1.7, 0.08)), deep, Color(0.085, 0.07, 0.11), CHROME)
			p.at(Vector2(0.0, 2.0), 0.6)
			N.note(p, warm, Color(0.50, 0.33, 0.12))
			for q: Array in [[a, 0.2, 0.0], [b, -0.12, 0.016]]:
				p.lift = q[2]
				N.wing(p, Vector2(-0.12, 0.06), 0.6, -1.0, q[0], q[1])
				N.wing(p, Vector2(0.2, -0.12), 0.46, 1.0, q[0], q[1])
			p.lift = 0.0
			p.home()
			_stack(p, "MUSIC", 0.15, 0.205, 0.058, pink, {"paint": Color(0.52, 0.10, 0.34)})
		4:   # OPEN LATE: a horned grin that winks
			var red := p.group(RED)
			var warm := p.group(WARM)
			var orange := p.group(ORANGE)
			var green := p.group(GREEN)
			var open := p.group(WARM, Vector4(1, 5.0, 0.0, 0.8))
			var shut := p.group(WARM, Vector4(1, 5.0, 0.2, 0.2))
			_box(p, N.fillet([[-0.405, 0.05, 0.12], [-0.405, 2.3, 0.1], [-0.3, 2.385, 0.1], [0.3, 2.385, 0.1], [0.405, 2.3, 0.1], [0.405, 0.05, 0.12]], true), deep, Color(0.16, 0.055, 0.15), Color(0.42, 0.13, 0.10))
			p.at(Vector2(0, 1.96), 0.72)
			N.imp(p, red, red, orange, warm, open, shut, Color(0.36, 0.06, 0.09))
			p.home()
			_stack(p, "OPEN", 0.17, 0.255, 0.095, green, {"paint": Color(0.10, 0.42, 0.18)}, -0.2)
			_stack(p, "LATE", 0.17, 0.255, 0.095, warm, {"paint": Color(0.52, 0.38, 0.14)}, 0.2)
		5:   # REPAIR: an eye that winks
			var cyan := p.group(CYAN)
			var green := p.group(GREEN, _flicker(8.0))
			var open := p.group(CYAN, Vector4(1, 4.4, 0.0, 0.78))
			var shut := p.group(CYAN, Vector4(1, 4.4, 0.22, 0.22))
			var iris := p.group(WARM, Vector4(1, 4.4, 0.0, 0.78))
			_box(p, _union(N.arc(Vector2(0, 2.02), Vector2(0.405, 0.35), 0, 360, 0.0, 0.2), N.rrect(-0.2, 0.05, 0.2, 1.8, 0.06)), deep, Color(0.07, 0.17, 0.16), CHROME)
			p.at(Vector2(0, 2.02))
			N.eye(p, Vector2(0, 0.02), 0.62, open, shut, iris)
			for q: float in [-24.0, 0.0, 24.0]:
				p.tube([Vector2(0, 0.245).rotated(deg_to_rad(-q)), Vector2(0, 0.31).rotated(deg_to_rad(-q))], cyan)
			p.home()
			_stack(p, "REPAIR", 0.13, 0.19, 0.062, green, {"paint": Color(0.10, 0.42, 0.18)})
		6:   # MEATS: a bone that wags
			var red := p.group(RED)
			var orange := p.group(ORANGE)
			var a := p.group(WHITE, _steps(2.2, 2, 0))
			var b := p.group(WHITE, _steps(2.2, 2, 1))
			_box(p, _union(N.rrect(-0.405, 1.62, 0.405, 2.385, 0.12), N.rrect(-0.22, 0.05, 0.22, 1.8, 0.05)), deep, Color(0.70, 0.62, 0.47), Color(0.42, 0.07, 0.06))
			p.fill(N.rrect(-0.35, 1.675, 0.35, 2.33, 0.08), Color(0.32, 0.05, 0.06))
			p.fill(N.rrect(-0.165, 0.1, 0.165, 1.56, 0.04), Color(0.32, 0.05, 0.06))
			p.coat = 0.0085
			for q: Array in [[a, 24.0, 0.0], [b, -16.0, 0.02]]:
				p.at(Vector2(0, 2.0), 0.58, q[1])
				p.lift = q[2]
				N.bone(p, q[0], NONE)
			p.lift = 0.0
			p.home()
			p.tube(N.rrect(-0.32, 1.705, 0.32, 2.3, 0.06), orange, true)
			_stack(p, "MEATS", 0.17, 0.205, 0.072, red, {"paint": Color(0.70, 0.60, 0.44)})
		_:   # CASH: two dice with horns, and bulbs that run to the door
			var green := p.group(GREEN)
			var warm := p.group(WARM)
			var red := p.group(RED)
			var a := p.group(WHITE, _steps(3.4, 2, 0))
			var b := p.group(WHITE, _steps(3.4, 2, 1))
			var pink := p.group(PINK)
			var run := p.group(WARM, _chase(1.8))
			_box(p, _union(_union(N.rrect(-0.405, 1.58, 0.405, 2.385, 0.05), N.rrect(-0.225, 0.42, 0.225, 1.8, 0.05)), _arrow(i, 0.27)), deep, Color(0.055, 0.12, 0.085), BRASS)
			N.die(p, Vector2(-0.13, 2.08), 0.3, 10, pink, red, a, b, 6, 3, Color(0.24, 0.07, 0.15))
			N.die(p, Vector2(0.17, 1.78), 0.26, -12, warm, red, a, b, 2, 5, Color(0.26, 0.17, 0.06))
			_stack(p, "CASH", 0.53, 0.2, 0.063, green, {"paint": Color(0.10, 0.42, 0.18), "wide": 1.08})
			_arrow_bulbs(p, i, 0.27, run)


# An arrow at a blade's foot, pointing to the wall and the door.
static func _arrow(i: float, v: float) -> PackedVector2Array:
	var q := N.fillet([[-0.235 * i, v + 0.3, 0.0], [-0.235 * i, v - 0.1, 0.12], [0.1 * i, v - 0.1, 0.0], [0.1 * i, v - 0.22, 0.02], [0.405 * i, v, 0.03], [0.1 * i, v + 0.22, 0.02], [0.1 * i, v + 0.3, 0.0]], true)
	return q


static func _arrow_bulbs(p: N.Pen, i: float, v: float, g: int) -> void:
	var line := N.fillet([[-0.13 * i, v + 0.17], [-0.13 * i, v, 0.1], [0.32 * i, v]])
	var l := N.length(line)
	for k in 7:
		p.bulb(N.point_at(line, l * (k + 0.1) / 6.4)[0], 0.0, g, -k / 3.5, 0.02)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			p.bulb(Vector2(0.32 * i, v) + Vector2(-0.075 * i, 0.062 * s) * (k + 1), 0.0, g, -(6.0 - k * 0.6) / 3.5, 0.02)


static func _arms(p: N.Pen, look: int) -> void:
	p.f = Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(0, 0, MID))
	p.weight = 1.0
	var high := 1.98
	var low := 0.8 if look != 2 else 0.45
	for y: float in [high, low]:
		p.box(Transform3D(Basis(), Vector3(0, y, 0.006)), Vector3(0.17, 0.26, 0.012), STEEL, N.STEEL, 0.1)
		p.box(Transform3D(Basis(), Vector3(0, y, 0.30)), Vector3(0.045, 0.045, 0.58), STEEL, N.STEEL, 0.25)
		for q: Vector2 in [Vector2(-0.055, 0.095), Vector2(0.055, 0.095), Vector2(-0.055, -0.095), Vector2(0.055, -0.095)]:
			p.pipe([Vector3(q.x, y + q.y, 0.010), Vector3(q.x, y + q.y, 0.024)], 0.012, CHROME, N.STEEL, 0.1, 6)
	# a stay under the upper arm, and the transformer sitting on the lower one, fed from the wall
	p.bar(Vector3(0, high - 0.10, 0.012), Vector3(0, high - 0.018, 0.2), 0.026, 0.026, Vector3.RIGHT, STEEL, N.STEEL)
	p.bar(Vector3(0, low - 0.10, 0.012), Vector3(0, low - 0.018, 0.2), 0.026, 0.026, Vector3.RIGHT, STEEL, N.STEEL)
	p.box(Transform3D(Basis(), Vector3(0, low + 0.080, 0.15)), Vector3(0.12, 0.11, 0.17), Color(0.20, 0.21, 0.22), N.PAINT, 0.15)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			p.box(Transform3D(Basis(), Vector3(0.0625 * s, low + 0.08, 0.11 + 0.04 * k)), Vector3(0.006, 0.07, 0.014), Color(0.12, 0.12, 0.13), N.PAINT, 0.1)
	p.pipe([Vector3(0, low + 0.13, 0.17), Vector3(0, low + 0.20, 0.17), Vector3(0, low + 0.26, 0.21), Vector3(0, low + 0.28, 0.28), Vector3(0, low + 0.28, 0.56)], 0.011, CHROME, N.STEEL)


# ---------------------------------------------------------------- over a street

const SPAN := 5.8

static func _low(x: float) -> float:
	return 5.12 + 0.5 * (1.0 - x * x / (SPAN * SPAN))


static func _high(x: float) -> float:
	return 6.02 + 0.82 * (1.0 - x * x / (SPAN * SPAN))


static func _arch(p: N.Pen, look: int) -> void:
	var c: Dictionary = [
			{"word": "NIGHT MARKET", "h": 0.55, "g": PINK, "edge": TEAL, "bulbs": WARM, "halo": WARM, "horns": RED, "board": Color(0.10, 0.06, 0.15), "paint": Color(0.52, 0.10, 0.34), "steel": Color(0.13, 0.27, 0.28)},
			{"word": "OPEN LATE", "h": 0.55, "g": WARM, "edge": GREEN, "bulbs": WARM, "halo": CYAN, "horns": PINK, "board": Color(0.05, 0.12, 0.09), "paint": Color(0.55, 0.36, 0.12), "steel": Color(0.34, 0.12, 0.10)},
			{"word": "ALL NIGHT", "h": 0.55, "g": CYAN, "edge": VIOLET, "bulbs": WHITE, "halo": WARM, "horns": ORANGE, "board": Color(0.07, 0.07, 0.17), "paint": Color(0.12, 0.34, 0.5), "steel": Color(0.20, 0.17, 0.32)}][look]
	var st: Color = c["steel"]
	p.r = 0.017
	p.up = 0.052
	var word := p.group(c["g"], _flicker(13.0) if look == 1 else N.STEADY)
	var edge := p.group(c["edge"])
	var bulbs := p.group(c["bulbs"], _chase(3.2))
	var halo := p.group(c["halo"], _breath(6.0))
	var horn := p.group(c["horns"])
	var ra := p.group(c["halo"], _steps(3.0, 2, 0))
	var rb := p.group(c["halo"], _steps(3.0, 2, 1))
	var fa := p.group(c["horns"], _steps(3.0, 2, 1))
	var fb := p.group(c["horns"], _steps(3.0, 2, 0))
	for s in 2:
		p.f = Transform3D(Basis(Vector3.UP, PI * s), Vector3(0, 0, -0.215 if s else 0.215))
		p.tracing = s == 0
		# the word on its curved board
		var o := PackedVector2Array()
		for i in 15:
			var x := lerpf(-3.45, 3.45, i / 14.0)
			o.append(Vector2(x, _low(x) + 0.09))
		for i in 15:
			var x := lerpf(3.45, -3.45, i / 14.0)
			o.append(Vector2(x, _high(x) - 0.09))
		p.board(o, 0.028, c["board"], st.lightened(0.25), 0.02)
		var line := PackedVector2Array()
		for i in 13:
			var x := lerpf(-3.34, 3.34, i / 12.0)
			line.append(Vector2(x, _high(x) - 0.19))
		p.tube(line, edge)
		line = PackedVector2Array()
		for i in 13:
			var x := lerpf(-3.34, 3.34, i / 12.0)
			line.append(Vector2(x, _low(x) + 0.19))
		p.tube(line, edge)
		p.word(c["word"], Vector2(0, 5.955), c["h"], word, {"arc": 26.0, "gap": 0.26, "wide": 1.2 if look == 0 else 1.7, "paint": c["paint"], "brush": 0.14})
		# a halo at one end, horns at the other
		for side: float in [-1.0, 1.0]:
			var m := Vector2(4.42 * side, (_low(4.42) + _high(4.42)) * 0.5)
			p.at(m)
			p.board(N.arc(Vector2.ZERO, 0.43, 0, 360, 0.0, 0.22), 0.028, c["board"], st.lightened(0.25), 0.018)
			if side < 0.0:
				N.halo(p, Vector2(0, 0.04), 0.27, halo, 12, 0.36)
				N.halo(p, Vector2(0, 0.04), 0.17, halo, 12, 0.36)
			else:
				N.horns(p, Vector2(0, -0.2), 0.2, 0.42, horn, Color(0.36, 0.06, 0.09), 0.36)
			for k in 12:
				var a := deg_to_rad(k * 30.0 + 15.0)
				if side > 0.0 and k in [2, 3] or absf(sin(a)) < 0.3 and side < 0.0:
					continue
				p.tube([Vector2(cos(a), sin(a)) * 0.315, Vector2(cos(a), sin(a)) * 0.385], [[ra, rb], [fa, fb]][0 if side < 0.0 else 1][k % 2], false, 0.8)
			p.home()
		# bulbs along both edges and up the posts
		p.f.origin.z = -0.205 if s else 0.205
		for q: Array in [[_high, 38], [_low, 36]]:
			for i in q[1]:
				var x := lerpf(-5.55, 5.55, (i + 0.5) / q[1])
				p.bulb(Vector2(x, q[0].call(x)), 0.0, bulbs, x * 0.86, 0.036)
		for side: float in [-1.0, 1.0]:
			p.box(Transform3D(Basis(), Vector3(6.0 * side, 3.1, -0.196 if s else 0.196)), Vector3(0.09, 5.2, 0.018), st, N.PAINT, 0.9)
			for i in 14:
				p.bulb(Vector2(6.0 * side, 0.78 + i * 0.36), 0.0, bulbs, i * 0.26, 0.036)
	p.tracing = false
	_lattice(p, st)


# The steel: two trusses tied together, lattice posts on concrete feet, a halo and a pair of horns on their tops.
static func _lattice(p: N.Pen, st: Color) -> void:
	p.f = Transform3D(Basis(), Vector3.ZERO)
	var bays := 16
	var z := 0.17
	var side := Vector3(0, 0, 1)
	for i in bays:
		var x0 := lerpf(-SPAN, SPAN, float(i) / bays)
		var x1 := lerpf(-SPAN, SPAN, float(i + 1) / bays)
		for sz: float in [-1.0, 1.0]:
			for q: Callable in [_low, _high]:   # (each length reaches a little into the next, a hair off its plane)
				var a := Vector3(x0, q.call(x0), z * sz)
				var b := Vector3(x1, q.call(x1), z * sz)
				var d := (b - a).normalized() * 0.006
				p.bar(a - d, b + d, 0.07 - 0.004 * (i % 2), 0.075 - 0.004 * (i % 2), side, st, N.PAINT, 0.8)
			var m := (x0 + x1) * 0.5
			var up := i % 2 == 0
			p.bar(Vector3(x0, _low(x0) if up else _high(x0), (z - 0.008) * sz), Vector3(x1, _high(x1) if up else _low(x1), (z - 0.008) * sz), 0.016, 0.05, side, st, N.PAINT, 0.6)
			if i > 0:
				p.bar(Vector3(x0, _low(x0), (z - 0.004) * sz), Vector3(x0, _high(x0), (z - 0.004) * sz), 0.026, 0.046, side, st, N.PAINT, 0.6)
				p.f = Transform3D(Basis(Vector3.UP, 0.0 if sz > 0.0 else PI), Vector3(0, 0, (z + 0.036) * sz))
				for y: float in [_low(x0) + 0.02, _high(x0) - 0.02]:
					for k: float in [-0.05, 0.05]:
						if absf(x0) > 3.5:
							p.rivet(Vector2(x0 * sz + k, y), 0.0, 0.013, st.lightened(0.15), N.PAINT)
				p.f = Transform3D(Basis(), Vector3.ZERO)
		if i > 0:   # (ties from one truss to the other)
			for y: float in [_low(x0), _high(x0)]:
				p.bar(Vector3(x0, y, -z), Vector3(x0, y, z), 0.04, 0.03, Vector3.RIGHT, st, N.PAINT, 0.3)
		p.bar(Vector3(x0, _high(x0) + 0.004, -z), Vector3(x1, _high(x1) + 0.004, z), 0.022, 0.014, Vector3.UP, st, N.PAINT, 0.2)
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(6.0 * sx, 0, 0)
		p.box(Transform3D(Basis(), c + Vector3(0, 0.19, 0)), Vector3(0.6, 0.38, 0.56), Color(0.36, 0.35, 0.35), N.CLEAN, 0.2)
		p.box(Transform3D(Basis(), c + Vector3(0, 0.40, 0)), Vector3(0.52, 0.04, 0.48), st, N.PAINT, 0.3)
		for qx: float in [-1.0, 1.0]:
			for qz: float in [-1.0, 1.0]:
				p.box(Transform3D(Basis(), c + Vector3(0.18 * qx, 3.22, z * qz)), Vector3(0.07, 5.6, 0.07), st, N.PAINT, 0.7)
				p.f = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.42, 0))
				p.rod(Vector2(c.x + 0.228 * qx, 0.205 * qz), 0.0, 0.035, 0.02, CHROME, N.STEEL, 6)
				p.f = Transform3D(Basis(), Vector3.ZERO)
		for i in 9:   # (lacing on all four sides)
			var y0 := 0.52 + i * 0.6
			var y1 := y0 + 0.6
			var w := 0.18 if i % 2 == 0 else -0.18
			for qz: float in [-1.0, 1.0]:
				p.bar(c + Vector3(-w, y0, (z + 0.012) * qz), c + Vector3(w, y1, (z + 0.012) * qz), 0.012, 0.045, side, st, N.PAINT, 0.7)
				p.bar(c + Vector3((0.18 + 0.012) * qz, y0, -w * z / 0.18), c + Vector3((0.18 + 0.012) * qz, y1, w * z / 0.18), 0.012, 0.045, Vector3.RIGHT, st, N.PAINT, 0.4)
		p.box(Transform3D(Basis(), c + Vector3(0, 6.05, 0)), Vector3(0.52, 0.06, 0.48), st, N.PAINT, 0.4)
		p.box(Transform3D(Basis(), c + Vector3(0, 6.12, 0)), Vector3(0.36, 0.08, 0.34), st, N.PAINT, 0.4)
		p.box(Transform3D(Basis(), c + Vector3(-0.115 * sx, 5.57, 0)), Vector3(0.3, 0.86, 0.29), st.darkened(0.3), N.PAINT, 0.3)   # (the junction box where the truss comes in)
		# a globe lamp on each: one with a halo, one with horns
		p.pipe([c + Vector3(0, 6.12, 0), c + Vector3(0, 6.30, 0)], 0.07, st, N.PAINT, 0.4, 10)
		_globe(p, c + Vector3(0, 6.45, 0), 0.19, p.group(WHITE))
		if sx < 0.0:
			var ring := PackedVector3Array()
			for i in 18:
				var a := TAU * i / 18.0
				ring.append(c + Vector3(0.21 * cos(a), 6.80 + 0.05 * cos(a), 0.21 * sin(a)))
			N.Pen.sweep(p.glass, ring, 0.02, 6, Color.WHITE, Vector2(p.group(WARM), 0), Vector2(0.02, 0), true)
			for q: float in [-1.0, 1.0]:
				p.pipe([c + Vector3(0.15 * q, 6.36, 0), c + Vector3(0.235 * q, 6.52, 0), c + Vector3(0.215 * q, 6.78 + 0.05 * q, 0)], 0.010, BRASS, N.STEEL, 0.4, 5)
		else:
			for q: float in [-1.0, 1.0]:
				var line := []
				for i in 8:
					var t := i / 7.0
					line.append(c + Vector3(q * (0.10 + 0.17 * sin(t * PI * 0.74)), 6.56 + 0.5 * t * t + 0.06 * t, 0))
				_horn(p, line, 0.065, Color(0.55, 0.10, 0.08, 0.1))


# A horn along a line in the piece's x, y plane, from r0 thick to a point.
static func _horn(p: N.Pen, line: Array, r0: float, col: Color) -> void:
	var base := p.metal.v.size()
	var m := line.size()
	for i in m:
		var y: Vector3 = (line[mini(i + 1, m - 1)] - line[maxi(i - 1, 0)]).normalized()
		var x := y.cross(Vector3(0, 0, 1))
		for j in 10:
			var a := TAU * j / 10.0
			var o := x * cos(a) + Vector3(0, 0, 1) * sin(a)
			p.metal.add(line[i] + o * r0 * (1.0 - 0.93 * i / (m - 1.0)), o, col, Vector2(0, -50), Vector2(0, N.PAINT))
	for i in m - 1:
		N.Pen._ring(p.metal, base + i * 10, base + (i + 1) * 10, 10)
	var top := p.metal.add(line[m - 1], (line[m - 1] - line[m - 2]).normalized(), col, Vector2(0, -50), Vector2(0, N.PAINT))
	for j in 10:
		p.metal.ix.append_array([top, base + (m - 1) * 10 + j, base + (m - 1) * 10 + (j + 1) % 10])


static func _globe(p: N.Pen, c: Vector3, r: float, g: int) -> void:
	var b := p.glass.v.size()
	for j in 7:
		var la := lerpf(-1.2, PI * 0.5, j / 6.0)
		for i in 13:
			var a := TAU * i / 12.0
			var d := Vector3(cos(a) * cos(la), sin(la), sin(a) * cos(la))
			p.glass.add(c + d * r, d, Color.WHITE, Vector2(g, 0), Vector2(r, 1))
	for j in 6:
		for i in 12:
			var q := b + j * 13 + i
			p.glass.quad(q, q + 1, q + 14, q + 13)


# ---------------------------------------------------------------- the wall of lights

static func _wall(p: N.Pen, look: int) -> void:
	p.r = 0.021
	p.up = 0.085
	p.f = Transform3D(Basis(), Vector3(0, 0, 0.115))
	var c: Color = [Color(0.17, 0.08, 0.20), Color(0.12, 0.045, 0.09), Color(0.05, 0.11, 0.15)][look]
	var trim: Color = [Color(0.10, 0.20, 0.22), Color(0.32, 0.09, 0.08), Color(0.36, 0.28, 0.13)][look]
	# the sheets of the board, a dark gap between them over a dark back
	p.box(Transform3D(Basis(), Vector3(0, 2.72, 0.05)), Vector3(8.9, 4.5, 0.1), Color(0.05, 0.05, 0.06), N.PAINT, 0.4)
	for i in 4:
		for j in 2:
			var u := -4.4 + i * 2.2
			var v := 0.56 + j * 2.15
			p.board(N.rrect(u + 0.004, v + 0.004, u + 2.196, v + 2.146, 0.0), 0.012, c, NONE, 0.0, false)
	match look:
		0: _sunset(p)
		1: _one_more(p)
		_: _cheers(p)
	_wall_frame(p, trim, look)


static func _wall_frame(p: N.Pen, trim: Color, look: int) -> void:
	var chase := p.group([WARM, WARM, WHITE][look], _chase(3.6))
	# the frame round it, with its bulbs
	for q: Array in [[Vector3(0, 4.93, 0.10), Vector3(9.0, 0.14, 0.18)], [Vector3(0, 0.50, 0.10), Vector3(9.0, 0.12, 0.18)], [Vector3(-4.43, 2.715, 0.10), Vector3(0.14, 4.29, 0.172)], [Vector3(4.43, 2.715, 0.10), Vector3(0.14, 4.29, 0.172)]]:
		p.box(Transform3D(Basis(), q[0]), q[1], trim, N.PAINT, 0.8)
	p.f.origin.z = 0.19
	for i in 30:
		p.bulb(Vector2(-4.35 + i * 0.3, 4.93), 0.0, chase, i * 0.25, 0.036)
	p.f.origin.z = 0.186
	for i in 14:
		p.bulb(Vector2(4.43, 4.63 - i * 0.3), 0.0, chase, (30 + i) * 0.25, 0.036)
		p.bulb(Vector2(-4.43, 4.63 - i * 0.3), 0.0, chase, -(1 + i) * 0.25, 0.036)
	# feet: posts to the ground, a sheet skirt behind them, a catwalk to work from
	p.tracing = false
	p.f.origin.z = 0.0
	p.box(Transform3D(Basis(), Vector3(0, 0.2325, 0.045)), Vector3(8.8, 0.455, 0.05), Color(0.10, 0.10, 0.11), N.PAINT, 0.1)      # (half a centimeter off the ground: the posts' foot plates lie under it, and a wall hung up high is seen from below)
	for i in 23:
		p.box(Transform3D(Basis(), Vector3(-4.29 + i * 0.39, 0.23, 0.073)), Vector3(0.14, 0.45, 0.018), Color(0.115, 0.115, 0.125), N.PAINT, 0.1)
	for i in 7:
		var x := -4.35 + i * 1.45
		p.box(Transform3D(Basis(), Vector3(x, 0.225, 0.12)), Vector3(0.1, 0.45, 0.1), STEEL, N.STEEL, 0.3)
		p.box(Transform3D(Basis(), Vector3(x, 0.012, 0.15)), Vector3(0.24, 0.024, 0.28), STEEL, N.STEEL, 0.3)
		p.bar(Vector3(x, 0.24, 0.16), Vector3(x, 0.415, 0.272), 0.035, 0.03, Vector3.RIGHT, STEEL, N.STEEL, 0.3, true)
	for z: float in [0.205, 0.292]:
		p.box(Transform3D(Basis(), Vector3(0, 0.425, z)), Vector3(8.9, 0.05, 0.014), STEEL, N.STEEL, 0.6)
	for i in 60:
		p.box(Transform3D(Basis(), Vector3(-4.42 + i * 0.1498, 0.435, 0.2485)), Vector3(0.022, 0.026, 0.074), STEEL, N.STEEL, 0.6)
	# two transformers under the picture, and the conduit between them
	for x: float in [-3.1, 3.1]:
		p.box(Transform3D(Basis(), Vector3(x, 0.24, 0.13)), Vector3(0.52, 0.26, 0.1), Color(0.20, 0.23, 0.22), N.PAINT, 0.2)
		for k in 6:
			p.box(Transform3D(Basis(), Vector3(x - 0.15 + k * 0.06, 0.24, 0.182)), Vector3(0.022, 0.16, 0.012), Color(0.13, 0.14, 0.14), N.PAINT, 0.2)
	p.pipe([Vector3(-2.86, 0.30, 0.10), Vector3(-2.5, 0.34, 0.10), Vector3(2.5, 0.34, 0.10), Vector3(2.86, 0.30, 0.10)], 0.02, CHROME, N.STEEL)


# Two who should not be friends watch the sun go down over the city from a roof.
static func _sunset(p: N.Pen) -> void:
	var sun := p.group(ORANGE)
	var bands: Array = [p.group(WARM, _breath(7.0, 0.0)), p.group(ORANGE, _breath(7.0, 0.25)), p.group(PINK, _breath(7.0, 0.5))]
	var ra := p.group(WARM, _steps(3.2, 2, 0))
	var rb := p.group(WARM, _steps(3.2, 2, 1))
	var teal := p.group(TEAL)
	var pink := p.group(PINK)
	var white := p.group(WHITE)
	var red := p.group(RED)
	var gold := p.group(WARM)
	var c := Vector2(0, 1.86)
	# the painted sky: bands behind the sun, the far city, the roof they sit on
	p.fill(PackedVector2Array([Vector2(-4.34, 1.3), Vector2(-4.34, 2.3), Vector2(4.34, 2.3), Vector2(4.34, 1.3)]), Color(0.45, 0.16, 0.26), 0.004)
	p.fill(PackedVector2Array([Vector2(-4.34, 2.3), Vector2(-4.34, 3.0), Vector2(4.34, 3.0), Vector2(4.34, 2.3)]), Color(0.31, 0.12, 0.26), 0.004)
	p.fill(N.arc(c, 1.75, -12, 192), Color(0.80, 0.36, 0.13), 0.008)
	var far := PackedVector2Array([Vector2(-4.34, 0.62)])
	for q: Array in [[-4.34, 2.0], [-3.9, 2.0], [-3.9, 2.5], [-3.3, 2.5], [-3.3, 1.85], [-2.95, 1.85], [-2.95, 2.25], [-2.45, 2.25], [-2.45, 1.6], [-1.95, 1.6], [-1.95, 1.9], [-1.6, 1.9], [-1.6, 1.3],
			[1.6, 1.3], [1.6, 1.75], [2.0, 1.75], [2.0, 2.15], [2.5, 2.15], [2.5, 1.55], [2.9, 1.55], [2.9, 2.65], [3.5, 2.65], [3.5, 2.05], [3.95, 2.05], [3.95, 1.8], [4.34, 1.8]]:
		far.append(Vector2(q[0], q[1]))
	far.append(Vector2(4.34, 0.62))
	p.fill(far, Color(0.07, 0.10, 0.17), 0.012)
	for side: float in [-1.0, 1.0]:   # (the rooftops' line, on either side of the sun)
		var line := []
		for i in range(1, far.size() - 1):
			if far[i].x * side > 1.55 and absf(far[i].x) < 4.4 and not (absf(far[i].x) < 1.65 and far[i].y < 1.4):
				line.append([clampf(far[i].x, -4.25, 4.25), far[i].y + 0.03])
		p.tube(N.fillet(line, false, 0.05), teal)
	var lit := 0
	for q: Array in [[-4.12, 1.7], [-4.12, 1.4], [-3.72, 2.2], [-3.48, 2.2], [-3.6, 1.8], [-3.12, 1.55], [-2.8, 1.95], [-2.6, 1.6], [-2.2, 1.3], [-1.78, 1.6], [1.8, 1.45], [2.15, 1.85], [2.36, 1.5], [2.7, 1.3], [3.08, 2.35], [3.32, 2.35], [3.2, 1.95], [3.08, 1.55], [3.7, 1.75], [4.14, 1.5]]:
		p.fill([Vector2(q[0] - 0.055, q[1]), Vector2(q[0] - 0.055, q[1] + 0.16), Vector2(q[0] + 0.055, q[1] + 0.16), Vector2(q[0] + 0.055, q[1])], Color(0.62, 0.42, 0.16), 0.016)
		if lit % 3 == 0:
			p.tube([Vector2(q[0], q[1] + 0.01), Vector2(q[0], q[1] + 0.15)], gold, false, 0.8)
		lit += 1
	# the sun, its bands and its rays
	p.tube(N.arc(c, 1.75, 4, 176), sun)
	for k in 5:
		var y := 0.42 + k * 0.29
		var w := sqrt(1.75 * 1.75 - y * y) - 0.14
		var g: int = bands[2 - mini(2, k / 2)]
		if c.y + y < 2.9:   # (the two of them stand before the lower ones)
			var h := 1.1
			p.tube([c + Vector2(-w, y), c + Vector2(-h, y)], g)
			p.tube([c + Vector2(h, y), c + Vector2(w, y)], g)
			p.tube([c + Vector2(-0.2, y), c + Vector2(0.2, y)], g)
		else:
			p.tube([c + Vector2(-w, y), c + Vector2(w, y)], g)
	for k in 11:
		var a := deg_to_rad(15.0 + k * 15.0)
		var d := Vector2(cos(a), sin(a))
		p.tube([c + d * 1.95, c + d * (2.4 if k % 2 else 2.75)], ra if k % 2 else rb)
	# the roof's edge, and the two of them from behind
	p.fill([Vector2(-1.9, 0.98), Vector2(-1.9, 1.16), Vector2(1.9, 1.16), Vector2(1.9, 0.98)], Color(0.10, 0.09, 0.13), 0.018)
	p.tube([Vector2(-1.85, 1.10), Vector2(1.85, 1.10)], teal)
	for side: float in [-1.0, 1.0]:
		p.weight = 0.3   # (dark against the sun)
		var m := Vector2(0.64 * side, 0)
		var back := N.fillet([[m.x - 0.40, 1.12, 0.05], [m.x - 0.38, 1.98, 0.27], [m.x - 0.1, 2.06, 0.06], [m.x + 0.1, 2.06, 0.06], [m.x + 0.38, 1.98, 0.27], [m.x + 0.40, 1.12, 0.05]], true)
		var top := m + Vector2(0, 2.35)
		p.fill(back, Color(0.055, 0.05, 0.08), 0.022)
		p.fill(N.arc(top, 0.28, 0, 360), Color(0.055, 0.05, 0.08), 0.026)
		p.weight = 1.0
		var g := white if side < 0.0 else red
		p.tube(N.arc(top, 0.28, -62, 242), g)
		if side < 0.0:   # (his wings folded over his back)
			N.halo(p, top + Vector2(0, 0.45), 0.27, gold, 10, 0.32)
			for q: float in [-1.0, 1.0]:
				p.tube(N.spline([m + Vector2(0.06 * q, 1.72), m + Vector2(0.2 * q, 1.99), m + Vector2(0.42 * q, 1.94), m + Vector2(0.5 * q, 1.62), m + Vector2(0.36 * q, 1.3), m + Vector2(0.24 * q, 1.42), m + Vector2(0.12 * q, 1.5)], true), white, true)
				p.tube(N.spline([m + Vector2(0.21 * q, 1.76), m + Vector2(0.33 * q, 1.76), m + Vector2(0.36 * q, 1.54)]), white, false, 0.85)
		else:
			p.tube(N.fillet([[m.x - 0.40, 1.22], [m.x - 0.38, 1.98, 0.27], [m.x - 0.13, 2.05]]), g)
			p.tube(N.fillet([[m.x + 0.13, 2.05], [m.x + 0.38, 1.98, 0.27], [m.x + 0.40, 1.22]]), g)
			p.coat = 0.03
			N.horns(p, top + Vector2(0, 0.27), 0.34, 0.29, red, Color(0.36, 0.06, 0.09), 0.36)
			# (his tail comes round, its tip a heart)
			p.lift = 0.012
			p.tube(N.spline([m + Vector2(0.02, 1.24), m + Vector2(-0.14, 1.46), m + Vector2(-0.44, 1.36), m + Vector2(-0.62, 1.5)]), red, false, 0.9)
			p.tube(_heart(m + Vector2(-0.64, 1.70), 0.15), red, true, 0.9)
			p.lift = 0.0
	p.coat = 0.0165
	p.word("STAY A WHILE", Vector2(0, 0.665), 0.235, pink, {"gap": 0.4, "wide": 1.3, "paint": Color(0.52, 0.10, 0.34)})


static func _heart(c: Vector2, s: float) -> PackedVector2Array:
	var pts := []
	for q: Array in [[0, -1.1], [0.75, -0.25], [1.0, 0.35], [0.6, 0.85], [0.15, 0.7], [0.0, 0.42], [-0.15, 0.7], [-0.6, 0.85], [-1.0, 0.35], [-0.75, -0.25]]:
		pts.append(c + Vector2(q[0], q[1]) * s)
	return N.spline(pts, true)


# A big demon winks and holds out a cup on the end of his tail.
static func _one_more(p: N.Pen) -> void:
	var red := p.group(RED)
	var orange := p.group(ORANGE)
	var warm := p.group(WARM)
	var open := p.group(WARM, Vector4(1, 5.2, 0.0, 0.78))
	var shut := p.group(WARM, Vector4(1, 5.2, 0.22, 0.22))
	var white := p.group(WHITE)
	var a := p.group(CYAN, _steps(3.2, 2, 0))
	var b := p.group(CYAN, _steps(3.2, 2, 1))
	var pink := p.group(PINK)
	var teal := p.group(TEAL)
	# painted rings behind him
	for q: Array in [[2.0, Color(0.20, 0.07, 0.17), 0.004], [1.72, Color(0.29, 0.09, 0.22), 0.008]]:
		p.fill(_in_wall(N.arc(Vector2(-2.25, 2.62), q[0], 0, 360)), q[1], q[2])
	p.at(Vector2(-2.25, 2.62), 3.2)
	p.coat = 0.012
	N.imp(p, red, red, orange, warm, open, shut, Color(0.40, 0.06, 0.08))
	p.coat = 0.004
	p.home()
	p.at(Vector2(2.42, 1.62), 1.75, 0, true)
	N.coffee(p, white, teal, Color(0.60, 0.52, 0.42))
	N.steam(p, Vector2(-0.04, 0.2), 0.8, a, 1.0)
	p.lift = 0.02
	N.steam(p, Vector2(-0.04, 0.22), 0.8, b, -1.0)
	p.home()
	p.lift = 0.03   # (the tail goes through the cup's handle)
	var tail := N.spline([Vector2(-1.28, 1.28), Vector2(-0.8, 0.93), Vector2(0.0, 0.78), Vector2(0.95, 0.84), Vector2(1.5, 1.12), Vector2(1.7, 1.55), Vector2(1.52, 1.98)])
	for q: float in [-0.055, 0.055]:
		var l := PackedVector2Array()
		for i in tail.size():
			var d := (tail[mini(i + 1, tail.size() - 1)] - tail[maxi(i - 1, 0)]).normalized()
			l.append(tail[i] + Vector2(-d.y, d.x) * q)
		p.tube(l, red)
	p.at(Vector2(1.5, 2.02), 1.0, 22)
	p.tube(N.fillet([[-0.06, 0.0], [-0.2, -0.03, 0.03], [0.0, 0.4, 0.03], [0.2, -0.03, 0.03], [0.06, 0.0]]), red)
	p.lift = 0.0
	p.home()
	p.word("ONE", Vector2(2.2, 4.0), 0.56, pink, {"wide": 1.2, "gap": 0.28, "paint": Color(0.52, 0.10, 0.34)})
	p.word("MORE?", Vector2(2.25, 3.2), 0.56, pink, {"wide": 1.2, "gap": 0.28, "paint": Color(0.52, 0.10, 0.34)})
	p.tube(N.fillet([[0.95, 3.03], [3.55, 3.03]]), teal)


static func _in_wall(o: PackedVector2Array) -> PackedVector2Array:
	var cut := Geometry2D.intersect_polygons(o, PackedVector2Array([Vector2(-4.34, 0.62), Vector2(-4.34, 4.82), Vector2(4.34, 4.82), Vector2(4.34, 0.62)]))
	return cut[0] if not cut.is_empty() else PackedVector2Array([Vector2(-4.3, 0.63), Vector2(-4.3, 0.64), Vector2(-4.29, 0.63)])


# Two glasses meet: one with a halo and wings, one with horns and a tail.
static func _cheers(p: N.Pen) -> void:
	var teal := p.group(TEAL)
	var cyan := p.group(CYAN)
	var warm := p.group(WARM)
	var gold := p.group(WARM, _breath(5.0))
	var red := p.group(RED)
	var orange := p.group(ORANGE)
	var a := p.group(WHITE, _steps(2.2, 2, 0))
	var b := p.group(WHITE, _steps(2.2, 2, 1))
	var pink := p.group(PINK)
	var green := p.group(GREEN)
	var m := Vector2(-0.02, 3.1)
	p.fill(N.arc(Vector2(0, 2.72), 1.92, 0, 360, 0.0, 0.14), Color(0.09, 0.21, 0.25), 0.004)
	p.fill(N.arc(Vector2(0, 2.72), 1.5, 0, 360, 0.0, 0.14), Color(0.13, 0.30, 0.33), 0.008)
	# the clink
	for k in 5:
		var an := deg_to_rad(74.0 + k * 11.0)
		var d := Vector2(cos(an), sin(an))
		p.tube([m + d * 0.5, m + d * (0.85 if k % 2 else 1.2)], a if k % 2 else b)
	# the angel's: a cocktail glass
	p.at(Vector2(-1.0, 2.52), 2.0, -14)
	p.coat = 0.012
	p.fill(N.fillet([[-0.3, 0.34], [0.3, 0.34], [0, 0.02, 0.03]], true), Color(0.48, 0.42, 0.18), 0.012)
	p.tube(N.fillet([[-0.42, 0.44, 0.03], [0.42, 0.44, 0.03], [0, -0.04, 0.05]], true), cyan, true)
	p.tube([Vector2(-0.24, 0.31), Vector2(0.24, 0.31)], warm)
	p.tube([Vector2(0, -0.10), Vector2(0, -0.52)], cyan)
	p.tube(N.fillet([[-0.27, -0.61], [0, -0.55, 0.3], [0.27, -0.61]]), cyan)
	N.halo(p, Vector2(-0.16, 0.64), 0.26, gold, 14, 0.3)
	N.wing(p, Vector2(-0.18, 0.1), 0.72, -1.0, teal, 0.0, Color(0.20, 0.42, 0.44))
	p.lift = 0.02
	for q: Array in [[-0.1, 0.12, 0.03, a], [0.06, 0.16, 0.025, a], [0.0, 0.22, 0.03, b], [0.12, 0.24, 0.022, b]]:
		N.ring(p, Vector2(q[0], q[1]), q[2], q[3], 0.7)
	p.lift = 0.0
	# the demon's: a big mug with a head on it
	p.at(Vector2(1.02, 2.42), 2.0, 13)
	var mug := N.rrect(-0.3, -0.52, 0.3, 0.28, 0.07)
	p.fill(mug, Color(0.55, 0.26, 0.08), 0.012)
	p.tube(N.fillet([[-0.3, 0.2], [-0.3, -0.52, 0.09], [0.3, -0.52, 0.09], [0.3, 0.2]]), orange)
	p.tube(N.fillet([[0.36, 0.1], [0.58, 0.1, 0.12], [0.58, -0.36, 0.12], [0.36, -0.36]]), orange)
	for u: float in [-0.13, 0.13]:
		p.tube([Vector2(u, 0.06), Vector2(u, -0.36)], warm, false, 0.9)
	var foam := N.fillet([[-0.34, 0.24, 0.05], [-0.4, 0.42, 0.1], [-0.2, 0.5, 0.08], [-0.13, 0.42, 0.02], [0.0, 0.56, 0.1], [0.13, 0.42, 0.02], [0.2, 0.5, 0.08], [0.4, 0.42, 0.1], [0.34, 0.24, 0.05]], true)
	p.fill(foam, Color(0.72, 0.66, 0.55), 0.016)
	p.tube(foam, p.group(WHITE), true)
	N.horns(p, Vector2(0.06, 0.55), 0.4, 0.3, red, Color(0.36, 0.06, 0.09), 0.36)
	p.coat = 0.004
	p.home()
	p.tube(N.spline([Vector2(1.95, 1.42), Vector2(2.75, 1.25), Vector2(3.2, 1.75), Vector2(2.95, 2.25), Vector2(3.35, 2.7)]), red)
	p.tube(N.fillet([[3.35, 2.72], [3.16, 2.74, 0.03], [3.5, 3.14, 0.03], [3.62, 2.62, 0.03], [3.42, 2.66]]), red)
	# stars, and the word
	for q: Array in [[-3.6, 4.2, 0.2, a], [-2.75, 4.45, 0.12, b], [-3.75, 1.5, 0.15, b], [3.55, 4.2, 0.2, b], [2.75, 4.5, 0.12, a], [3.85, 1.35, 0.13, a]]:
		var s: float = q[2]
		var o := Vector2(q[0], q[1])
		p.tube(N.fillet([[o.x, o.y + s, 0.01], [o.x + s * 0.24, o.y + s * 0.24, 0.02], [o.x + s, o.y, 0.01], [o.x + s * 0.24, o.y - s * 0.24, 0.02], [o.x, o.y - s, 0.01], [o.x - s * 0.24, o.y - s * 0.24, 0.02], [o.x - s, o.y, 0.01], [o.x - s * 0.24, o.y + s * 0.24, 0.02]], true), q[3], true, 0.9)
	p.word("CHEERS", Vector2(0, 0.7), 0.42, pink, {"wide": 1.25, "gap": 0.32, "paint": Color(0.52, 0.10, 0.34)})
	for s: float in [-1.0, 1.0]:
		p.tube([Vector2(1.95 * s, 0.91), Vector2(3.9 * s, 0.91)], green)


# ---------------------------------------------------------------- put together

static var _built := {}
static var _drawn := {}   # the same key -> what drawing it came to: [mesh, the light its tubes throw on the metal, the tubes' colors] (kept on disk: map_cache.gd)
static var _guard := Mutex.new()


# [mesh, metal's material, glass's material] of a kind and look, made once.
static func _parts(kind: String, look: int) -> Array:
	var key := "%s:%d" % [kind, look]
	_guard.lock()
	if not _built.has(key):
		var rect := {"neon_sign": Rect2(-1.2, 0.0, 2.4, 1.0), "neon_blade": Rect2(-0.5, 0.0, 2.0, 2.4), "neon_arch": Rect2(-6.4, 0.3, 12.8, 6.9), "neon_wall": Rect2(-4.6, 0.2, 9.2, 4.8)}[kind] as Rect2
		var texel: float = {"neon_sign": 0.025, "neon_blade": 0.025, "neon_arch": 0.08, "neon_wall": 0.06}[kind]
		var soft: Array = {"neon_arch": [0.10, 0.26], "neon_wall": [0.09, 0.26]}.get(kind, [0.045, 0.13])
		if not _drawn.has(key):
			var p := _draw(kind, look)
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p.metal.arrays())
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p.glass.arrays())
			_drawn[key] = [mesh, p.light_picture(rect, texel, soft[0], soft[1]), p.groups]
		var d: Array = _drawn[key]
		var pic: ImageTexture = d[1]
		_built[key] = [d[0], S.material("metal", d[2], pic, rect, pic.get_height() / 3), S.material("glass", d[2])]
	var out: Array = _built[key]
	_guard.unlock()
	return out


static func _draw(kind: String, look: int) -> N.Pen:
	var p := N.Pen.new()
	p.tag = "%s %d" % [kind, look]
	match kind:
		"neon_sign": _sign(p, look)
		"neon_blade":
			p.up = 0.045
			p.sides = 5
			p.fine = 0.32
			p.cups = false
			_blade(p, look)
		"neon_arch": _arch(p, look)
		_: _wall(p, look)
	return p


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus): one of each shader.
static func materials() -> Array:
	return [S.material("metal", []), S.material("glass", [])]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS[kind].size() - 1)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var parts := _parts(kind, look)
	var mi := MeshInstance3D.new()
	mi.name = "Neon"
	mi.mesh = parts[0]
	mi.set_surface_override_material(0, parts[1])
	mi.set_surface_override_material(1, parts[2])
	mi.set_meta("no_grime", true)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	match kind:
		"neon_sign":
			_solid(body, Vector3(2.34, 0.86, 0.13), Vector3(0, 0.465, 0.065))
		"neon_blade":
			_solid(body, Vector3(0.2, 2.34, 0.84), Vector3(0, 1.21, MID))
			_solid(body, Vector3(0.12, 0.2, 0.3), Vector3(0, 1.95, 0.15))
			_solid(body, Vector3(0.12, 0.25, 0.3), Vector3(0, 0.8 if look != 2 else 0.45, 0.15))
		"neon_arch":
			for sx: float in [-1.0, 1.0]:
				_solid(body, Vector3(0.6, 0.42, 0.56), Vector3(6.0 * sx, 0.21, 0))
				_solid(body, Vector3(0.46, 5.8, 0.42), Vector3(6.0 * sx, 3.3, 0))
			for i in 8:   # (the truss, straight pieces along its bend)
				var x0 := lerpf(-SPAN, SPAN, i / 8.0)
				var x1 := lerpf(-SPAN, SPAN, (i + 1) / 8.0)
				var hull := ConvexPolygonShape3D.new()
				var pts := PackedVector3Array()
				for x: float in [x0, x1]:
					for z: float in [-0.21, 0.21]:
						pts.append(Vector3(x, _low(x) - 0.04, z))
						pts.append(Vector3(x, _high(x) + 0.04, z))
				hull.points = pts
				var cs := CollisionShape3D.new()
				cs.shape = hull
				body.add_child(cs)
		_:
			_solid(body, Vector3(9.0, 5.0, 0.2), Vector3(0, 2.5, 0.1))
			_solid(body, Vector3(8.9, 0.45, 0.3), Vector3(0, 0.225, 0.15))
	return root


static func _solid(body: StaticBody3D, s: Vector3, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	cs.shape = b
	cs.position = at
	body.add_child(cs)


# What a look sheds: up to 4 of [Rect2 on its front in the piece's own x, y metres (the blade: in its z, y), its color, 0..1 how strong].
# For the wet street's mirror and the map's lights. Measured off the tubes: a new drawing needs new numbers in SHED.
static func glow(kind: String, look: int) -> Array:
	return SHED[kind][clampi(look, 0, SHED[kind].size() - 1)]


const SHED := {
	"neon_arch": [
		[[Rect2(-3.11, 5.69, 6.01, 0.93), PINK, 1.00], [Rect2(-3.49, 5.49, 6.98, 1.30), TEAL, 0.96], [Rect2(-5.23, 5.09, 10.49, 1.89), WARM, 0.66], [Rect2(3.98, 5.42, 0.88, 0.79), RED, 0.29]],
		[[Rect2(-3.80, 5.28, 7.63, 1.59), WARM, 1.00], [Rect2(-3.49, 5.49, 6.98, 1.30), GREEN, 0.81], [Rect2(3.98, 5.42, 0.88, 0.79), PINK, 0.25], [Rect2(-4.83, 5.42, 0.83, 0.84), CYAN, 0.23]],
		[[Rect2(-3.49, 5.49, 6.98, 1.30), VIOLET, 1.00], [Rect2(-2.59, 5.72, 5.17, 0.91), CYAN, 0.84], [Rect2(-5.52, 5.04, 11.08, 1.95), WHITE, 0.54], [Rect2(3.98, 5.42, 0.88, 0.79), ORANGE, 0.30]]],
	"neon_blade": [
		[[Rect2(0.55, 0.62, 0.28, 0.99), PINK, 1.00], [Rect2(0.45, 1.64, 0.48, 0.56), TEAL, 0.68], [Rect2(0.32, 0.10, 0.75, 0.39), WARM, 0.48], [Rect2(0.42, 2.02, 0.55, 0.29), RED, 0.37]],
		[[Rect2(0.41, 0.13, 0.56, 1.44), ORANGE, 1.00], [Rect2(0.35, 1.53, 0.68, 0.39), WHITE, 0.70], [Rect2(0.43, 2.09, 0.51, 0.25), WARM, 0.48], [Rect2(0.51, 1.86, 0.36, 0.27), CYAN, 0.35]],
		[[Rect2(0.39, 0.15, 0.60, 2.12), CYAN, 1.00], [Rect2(0.31, 0.07, 0.76, 0.76), WHITE, 0.63], [Rect2(0.45, 0.24, 0.47, 0.43), TEAL, 0.31]],
		[[Rect2(0.57, 0.11, 0.25, 1.30), PINK, 1.00], [Rect2(0.25, 1.85, 0.85, 0.45), CYAN, 0.91], [Rect2(0.46, 1.66, 0.47, 0.65), WARM, 0.69]],
		[[Rect2(0.34, 1.57, 0.69, 0.82), RED, 1.00], [Rect2(0.36, 0.17, 0.66, 1.35), GREEN, 0.97], [Rect2(0.36, 0.13, 0.66, 2.01), WARM, 0.96], [Rect2(0.42, 1.67, 0.54, 0.37), ORANGE, 0.71]],
		[[Rect2(0.58, 0.15, 0.21, 1.47), GREEN, 1.00], [Rect2(0.34, 1.80, 0.71, 0.55), CYAN, 0.73], [Rect2(0.54, 1.92, 0.30, 0.26), WARM, 0.27]],
		[[Rect2(0.32, 1.66, 0.74, 0.69), ORANGE, 1.00], [Rect2(0.57, 0.14, 0.25, 1.35), RED, 0.97], [Rect2(0.34, 1.76, 0.71, 0.48), WHITE, 0.81]],
		[[Rect2(0.58, 0.48, 0.23, 1.08), GREEN, 1.00], [Rect2(0.34, 0.16, 0.70, 1.80), WARM, 0.91], [Rect2(0.36, 1.88, 0.66, 0.40), PINK, 0.64], [Rect2(0.33, 1.85, 0.72, 0.52), RED, 0.60]]],
	"neon_sign": [
		[[Rect2(-0.04, 0.13, 0.85, 0.68), PINK, 1.00], [Rect2(-0.25, 0.07, 1.41, 0.81), WARM, 0.89], [Rect2(-0.96, 0.11, 0.49, 0.63), TEAL, 0.52], [Rect2(-0.72, 0.54, 0.33, 0.31), RED, 0.28]],
		[[Rect2(-0.83, 0.09, 1.38, 0.72), ORANGE, 1.00], [Rect2(-0.12, 0.14, 0.90, 0.30), PINK, 1.00], [Rect2(-0.81, 0.15, 0.53, 0.34), WHITE, 0.61], [Rect2(-0.79, 0.63, 0.40, 0.21), WARM, 0.39]],
		[[Rect2(-1.01, 0.20, 2.01, 0.59), CYAN, 1.00], [Rect2(-0.32, 0.14, 0.97, 0.23), PINK, 0.55], [Rect2(-1.09, 0.12, 0.70, 0.70), WHITE, 0.52], [Rect2(-0.96, 0.27, 0.44, 0.40), TEAL, 0.26]],
		[[Rect2(-0.71, 0.28, 1.57, 0.61), WHITE, 1.00], [Rect2(-0.68, 0.10, 1.65, 0.74), PINK, 0.88], [Rect2(-1.08, 0.26, 0.93, 0.44), CYAN, 0.62], [Rect2(-0.88, 0.07, 0.36, 0.44), WARM, 0.37]],
		[[Rect2(-0.05, 0.33, 0.93, 0.53), VIOLET, 1.00], [Rect2(-1.08, 0.04, 2.06, 0.84), RED, 0.95], [Rect2(-1.01, 0.14, 0.55, 0.38), ORANGE, 0.48], [Rect2(-0.94, 0.39, 0.42, 0.22), WARM, 0.24]],
		[[Rect2(-1.15, 0.04, 2.10, 0.79), CYAN, 1.00], [Rect2(-0.28, 0.44, 1.29, 0.33), WARM, 0.59], [Rect2(-0.97, 0.32, 0.44, 0.38), GREEN, 0.26]],
		[[Rect2(-0.03, 0.52, 0.84, 0.36), ORANGE, 1.00], [Rect2(-0.05, 0.17, 1.00, 0.33), RED, 0.86], [Rect2(-1.10, 0.12, 0.79, 0.60), WHITE, 0.81], [Rect2(-1.00, 0.33, 0.69, 0.56), CYAN, 0.79]],
		[[Rect2(-0.64, 0.12, 1.52, 0.69), WARM, 1.00], [Rect2(-0.13, 0.12, 0.98, 0.40), GREEN, 0.88], [Rect2(-1.07, 0.16, 0.45, 0.45), PINK, 0.51], [Rect2(-1.08, 0.43, 0.87, 0.30), RED, 0.48]]],
	"neon_wall": [
		[[Rect2(-4.05, 0.95, 8.15, 1.87), TEAL, 1.00], [Rect2(-4.50, 1.46, 9.00, 3.54), WARM, 0.84], [Rect2(-1.85, 1.83, 3.71, 1.92), ORANGE, 0.68], [Rect2(-1.64, 0.52, 3.27, 2.20), PINK, 0.65]],
		[[Rect2(-3.69, 0.68, 5.57, 3.78), RED, 1.00], [Rect2(0.82, 3.05, 2.79, 1.65), PINK, 0.69], [Rect2(-3.38, 1.39, 2.26, 1.50), ORANGE, 0.48], [Rect2(-4.50, 1.18, 9.00, 3.82), WARM, 0.46]],
		[[Rect2(-4.50, 1.20, 9.00, 3.80), WHITE, 1.00], [Rect2(0.00, 1.10, 3.73, 3.18), RED, 0.69], [Rect2(-1.33, 0.55, 2.67, 0.72), PINK, 0.67], [Rect2(-1.70, 1.24, 1.79, 2.45), CYAN, 0.60]]]}
