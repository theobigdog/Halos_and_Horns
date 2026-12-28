# The Demon Den's graffiti, on the OUTSIDE of its walls. (Ted, Dec 1: "maybe adding some demonic graffiti on the
# outer walls of the structure, especially in back. Like demon rune graffiti? See what you can do".)
#
# Every mark is a list of hand strokes: a flat strip laid 1 cm off the wall along a line of points, drawn by one
# shader as a stroke of something daubed on rough brick (ragged edges, a blunt start, a thin dry end, streaks,
# bald patches). No drips (Ted, Nov 30: "chuck all the drips"). Three ways of marking, by the colour's alpha:
#   EMBER  burned in, still alight, breathing, each stroke in its own time, a charred edge and a faint glow
#   BLOOD  dark red daubed on
#   ASH    bone ash, pale and dry
# Runes are a made-up alphabet (RUNES), drawn crooked: nothing is in rows as straight as the ones indoors.
# The pictures, all made up for this game: a horned face in a ring of runes (the back's big sigil), a halo
# snapped in two over a pair of plucked wings, a watching eye, claw marks, a tally of angels seen off.
extends RefCounted

const EMBER := Color(1.0, 0.2, 0.03, 1.0)
const BLOOD := Color(0.42, 0.02, 0.02, 0.2)
const ASH := Color(0.62, 0.57, 0.48, 0.0)

const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// UV: x across the stroke (-1 .. 1; the paint itself fills the middle half), y metres along it.
	// UV2: x how long it is, y which stroke it is.
	float L = UV2.x;
	float sd = UV2.y;
	float s = UV.y;
	float t = s / max(L, 0.001);
	float ember = step(0.6, COLOR.a);
	// (Dec 16: further off than a few metres the finest grain (1-3 cm) and a ragged edge sharper than a pixel
	// glittered as you moved, the pale ash letters most. They fade to their average there, and the edge is never
	// sharper than about a pixel and a half. Close up nothing changes.)
	float fine = 1.0 - smoothstep(0.004, 0.012, fwidth(s));
	float pw = 0.52 * (0.72 + 0.5 * vn(vec2(s * 9.0, sd * 3.1)));
	pw *= mix(1.0, 0.4, smoothstep(0.55, 1.0, t)) * smoothstep(-0.02, 0.035, s) * smoothstep(-0.01, 0.05, L - s);
	float edge = abs(UV.x) + (vn(vec2(UV.x * 5.0 + sd, s * 38.0)) - 0.5) * 0.2 * mix(0.35, 1.0, fine);
	float core = 1.0 - smoothstep(pw * 0.8, pw + max(0.02, fwidth(UV.x) * 1.5), edge);
	float streak = vn(vec2(UV.x * 13.0 + sd * 7.0, s * 2.6));
	float bald = vn(vec2(UV.x * 3.0 + sd, s * 24.0)) * 0.6 + mix(0.5, vn(vec2(UV.x * 8.0, s * 70.0 + sd)), fine) * 0.4;
	float paint = core * smoothstep(0.1, 0.42, streak + 0.4 * (1.0 - t)) * smoothstep(0.14, 0.34, bald);
	float gr = 0.6 + 0.7 * mix(0.5, vn(vec2(UV.x * 9.0 + sd, s * 55.0)), fine);
	vec3 col = COLOR.rgb * gr;
	vec3 emit = COLOR.rgb * 0.26 * gr * step(0.1, COLOR.a);      // (daubed red: just enough to be read in the shade)
	emit = mix(COLOR.rgb * 0.12 * gr, emit, step(0.1, COLOR.a));
	float a = paint * 0.94;
	if (ember > 0.5) {
		float live = 0.35 + 0.65 * vn(vec2(s * 3.1 + sd * 5.0, TIME * 0.35));
		float beat = 0.78 + 0.22 * sin(TIME * (0.7 + 0.5 * fract(sd * 0.37)) + sd * 4.0);
		float inner = 1.0 - smoothstep(0.0, max(pw * 0.75, 0.001), edge);
		float halo = exp(-max(edge - pw, 0.0) * 6.0) * (1.0 - smoothstep(0.6, 1.0, abs(UV.x)))
				* smoothstep(-0.05, 0.06, s) * smoothstep(0.0, 0.08, L - s);
		col = vec3(0.02, 0.008, 0.006);
		emit = mix(vec3(0.75, 0.04, 0.01), vec3(1.0, 0.5, 0.12), inner * live) * paint * (0.45 + 1.0 * live) * beat * gr
				+ vec3(0.8, 0.08, 0.02) * halo * 0.22 * live * beat;
		a = max(core * 0.92, halo * 0.5);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) * mix(1.0, 1.7, ember);
	ALPHA = a;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
"""

# The demons' letters: lines through points (drawn as curves), in a box a unit tall (y up). Made of horns, hooks,
# tails, eyes and claws, NEVER of straight staves: an alphabet of staves and zigzags comes out as real Norse runes,
# several of which are hate symbols (the first try had them). Look any new letter over for that.
const RUNES := [
	# a spined jawbone
	[[[0.3, 0.46], [-0.12, 0.38], [-0.26, 0.0], [-0.06, -0.38], [0.32, -0.44]], [[-0.18, 0.28], [-0.4, 0.44]], [[-0.26, 0.02], [-0.5, 0.0]], [[-0.16, -0.26], [-0.38, -0.44]], [[0.28, 0.46], [0.22, 0.22]], [[0.3, -0.44], [0.24, -0.2]]],
	# a fork, its tines curling out, its tail hooked
	[[[-0.34, 0.46], [-0.24, 0.1], [0.0, -0.02], [0.24, 0.1], [0.34, 0.46]], [[0.0, 0.36], [0.02, -0.1], [-0.04, -0.4], [0.16, -0.5], [0.26, -0.32]]],
	# a coil
	[[[0.3, 0.42], [-0.1, 0.5], [-0.32, 0.1], [-0.12, -0.3], [0.24, -0.24], [0.24, 0.1], [0.0, 0.14], [-0.02, -0.06]], [[-0.2, -0.36], [-0.3, -0.5]]],
	# a horned ring
	[[[0.0, 0.1], [-0.24, -0.08], [-0.18, -0.4], [0.1, -0.46], [0.24, -0.16], [0.02, 0.11]], [[-0.14, 0.08], [-0.34, 0.26], [-0.26, 0.5]], [[0.14, 0.08], [0.34, 0.26], [0.26, 0.5]]],
	# a barbed hook
	[[[-0.34, 0.16], [-0.1, 0.46], [0.24, 0.3], [0.2, -0.1], [-0.12, -0.48]], [[0.2, 0.36], [0.42, 0.48]], [[0.24, 0.08], [0.46, 0.04]], [[0.12, -0.22], [0.34, -0.36]]],
	# a slit eye
	[[[-0.36, 0.02], [-0.1, 0.3], [0.2, 0.24], [0.38, -0.02]], [[-0.36, 0.0], [-0.1, -0.26], [0.2, -0.24], [0.38, 0.0]], [[0.02, 0.2], [0.07, 0.0], [0.02, -0.2]]],
	# a flame
	[[[0.02, 0.5], [-0.24, 0.12], [-0.22, -0.3], [0.04, -0.48], [0.26, -0.26], [0.16, 0.04], [0.08, 0.2]], [[0.0, 0.0], [-0.06, -0.2], [0.04, -0.3]]],
	# three claws from one knuckle
	[[[-0.34, 0.34], [0.0, 0.46], [0.34, 0.36]], [[-0.24, 0.36], [-0.14, 0.0], [-0.32, -0.4]], [[0.02, 0.42], [0.1, 0.0], [-0.06, -0.48]], [[0.26, 0.36], [0.34, 0.02], [0.2, -0.36]]],
	# two horns and a drop
	[[[-0.04, -0.46], [-0.32, -0.2], [-0.36, 0.14], [-0.22, 0.5]], [[0.04, -0.46], [0.32, -0.2], [0.36, 0.14], [0.22, 0.5]], [[0.0, 0.2], [0.06, 0.0], [0.0, -0.14]]],
	# a barbed tail
	[[[0.36, -0.36], [0.06, -0.5], [-0.24, -0.26], [0.0, 0.0], [0.1, 0.22], [-0.04, 0.46]], [[-0.26, 0.2], [-0.06, 0.5], [0.16, 0.36]]],
]

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


# One wall to draw on: where its middle foot is, which way it looks. Places on it are metres right and up of that.
class Wall:
	var K
	var st: SurfaceTool
	var foot: Vector3
	var n: Vector3
	var right: Vector3
	var count := 0

	func _init(kit, k: Dictionary, at: Vector3, normal: Vector3) -> void:
		K = kit
		st = kit._st(k, "decal_paint")
		foot = at + normal * 0.01
		n = normal
		right = (-normal).cross(Vector3.UP).normalized()
		count = int(absf(at.x * 7.0 + at.z * 11.0))

	func h(i: float) -> float:
		return fposmod(sin(i * 12.9898 + count * 4.1) * 43758.5453, 1.0)

	# A stroke `w` wide through pts (Vector2s).
	func stroke(pts: Array, w: float, col: Color) -> void:
		count += 1
		var ln := 0.0
		for i in pts.size() - 1:
			ln += pts[i].distance_to(pts[i + 1])
		K._flat(st)
		st.set_uv2(Vector2(ln, float(count % 97)))
		var run := 0.0
		var pl := Vector3.ZERO
		var pr := Vector3.ZERO
		for i in pts.size():
			var d0: Vector2 = (pts[i] - pts[maxi(i - 1, 0)]).normalized()
			var d1: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[i]).normalized()
			if i == 0:
				d0 = d1
			if i == pts.size() - 1:
				d1 = d0
			var m := d0 + d1
			m = (m if m.length() > 0.2 else d0).normalized()
			var side := Vector2(-m.y, m.x) * w / maxf(m.dot(d0), 0.6)   # (w is half the strip: the paint is about w wide)
			var p: Vector2 = pts[i]
			var l := at(p + side)
			var r := at(p - side)
			if i > 0:
				var was := run
				run += pts[i].distance_to(pts[i - 1])
				K._t(st, pl, pr, r, col, n, Vector2(-1, was), Vector2(1, was), Vector2(1, run))
				K._t(st, pl, r, l, col, n, Vector2(-1, was), Vector2(1, run), Vector2(-1, run))
			pl = l
			pr = r
		st.set_uv2(Vector2.ZERO)

	func at(p: Vector2) -> Vector3:
		return foot + right * p.x + Vector3.UP * p.y

	# A smooth line through a few points.
	func curve(pts: Array, w: float, col: Color, per := 5) -> void:
		var out := []
		for i in pts.size() - 1:
			var a: Vector2 = pts[maxi(i - 1, 0)]
			var b: Vector2 = pts[i]
			var c: Vector2 = pts[i + 1]
			var d: Vector2 = pts[mini(i + 2, pts.size() - 1)]
			for j in per:
				out.append(b.cubic_interpolate(c, a, d, float(j) / per))
		out.append(pts[pts.size() - 1])
		stroke(out, w, col)

	# A hand-drawn ring from angle a0 to a1 (radians), never quite round.
	func arc(c: Vector2, r: float, a0: float, a1: float, w: float, col: Color, wob := 0.02, flat := 1.0) -> void:
		var pts := []
		var m := maxi(6, int(absf(a1 - a0) / TAU * 40.0))
		for i in m + 1:
			var a := lerpf(a0, a1, float(i) / m)
			var rr := r * (1.0 + wob * sin(a * 2.0 + count) + wob * 0.6 * sin(a * 5.0 + count * 2.0))
			pts.append(c + Vector2(cos(a), sin(a) * flat) * rr)
		stroke(pts, w, col)

	func rune(id: int, c: Vector2, s: float, turn: float, col: Color) -> void:
		var which: Array = RUNES[posmod(id, RUNES.size())]
		for line: Array in which:
			var pts := []
			for q: Array in line:
				var p := Vector2(q[0], q[1]) + Vector2(h(pts.size() + 1.0) - 0.5, h(pts.size() + 9.0) - 0.5) * 0.09
				pts.append(c + p.rotated(turn) * s)
			curve(pts, s * 0.1, col, 3)

	# A line of runes, crooked: from a toward b, each a little off in size, height and turn.
	func line(ids: Array, a: Vector2, b: Vector2, s: float, col: Color) -> void:
		for i in ids.size():
			var t := (i + 0.5) / ids.size()
			var big := s * (0.82 + 0.36 * h(i * 3.0))
			rune(ids[i], a.lerp(b, t) + Vector2(0, (h(i * 5.0) - 0.5) * s * 0.3), big, (b - a).angle() + (h(i * 7.0) - 0.5) * 0.3, col)

	# Four claws dragged down the wall.
	func claws(c: Vector2, ln: float, turn: float, col: Color) -> void:
		for i in 4:
			var x := (i - 1.5) * ln * 0.17
			var short := 1.0 - 0.14 * absf(i - 1.4)
			curve([c + Vector2(x, ln * 0.5 * short).rotated(turn), c + Vector2(x + ln * 0.05, 0.0).rotated(turn), c + Vector2(x - ln * 0.03, -ln * 0.5 * short).rotated(turn)], ln * 0.045, col)

	# Five-bar tallies: so many angels seen off.
	func tally(c: Vector2, n_bars: int, s: float, col: Color) -> void:
		for i in n_bars:
			var g := i / 5
			var j := i % 5
			var o := c + Vector2(g * s * 0.95, 0)
			if j < 4:
				stroke([o + Vector2(j * s * 0.17 + (h(i) - 0.5) * 0.02, s * 0.5), o + Vector2(j * s * 0.17 + (h(i + 5.0) - 0.5) * 0.04, -s * 0.5 * (0.8 + 0.3 * h(i + 2.0)))], s * 0.06, col)
			else:
				stroke([o + Vector2(-s * 0.12, -s * 0.36), o + Vector2(s * 0.64, s * 0.36)], s * 0.06, col)

	# A halo snapped in two over a pair of plucked wings.
	func fallen(c: Vector2, s: float, halo: Color, wings: Color, strike: Color) -> void:
		# the halo's two halves, sprung apart and tipped
		for hs: float in [-1.0, 1.0]:
			var hp := []
			for i in 9:
				var a := lerpf(PI * 0.62, PI * 1.42, i / 8.0)
				hp.append(c + Vector2(hs * s * 0.09, s * (0.62 + hs * 0.05)) + Vector2(cos(a) * s * 0.34 * -hs, sin(a) * s * 0.15).rotated(hs * 0.22))
			stroke(hp, s * 0.05, halo)
		# the wings: an arm out from the middle, long feathers fanned from it, some gone
		for sx: float in [-1.0, 1.0]:
			curve([c + Vector2(sx * s * 0.06, -s * 0.22), c + Vector2(sx * s * 0.16, s * 0.2), c + Vector2(sx * s * 0.42, s * 0.36), c + Vector2(sx * s * 0.74, s * 0.34)], s * 0.055, wings)
			for i in 6:
				if (i == 2 and sx > 0.0) or (i == 4 and sx < 0.0):
					continue   # (plucked)
				var t := i / 5.0
				var root := c + Vector2(sx * s * lerpf(0.72, 0.12, t), s * lerpf(0.33, 0.02, pow(t, 1.6)))
				var th := lerpf(0.1, 1.45, t)
				var d := Vector2(sx * cos(th), -sin(th))
				var ln := s * lerpf(0.42, 0.34, t)
				curve([root, root + d.rotated(-sx * -0.25) * ln * 0.55, root + d.rotated(-sx * 0.2) * ln], s * 0.05, wings, 4)
		# struck out
		curve([c + Vector2(-s * 0.7, s * 0.72), c + Vector2(0.02 * s, s * 0.1), c + Vector2(s * 0.62, -s * 0.62)], s * 0.075, strike, 3)

	# A slit-pupilled eye under a barbed lid.
	func eye(c: Vector2, s: float, lid: Color, pupil: Color) -> void:
		curve([c + Vector2(-s, -s * 0.08), c + Vector2(-s * 0.4, s * 0.36), c + Vector2(s * 0.3, s * 0.38), c + Vector2(s * 1.02, s * 0.1)], s * 0.085, lid)
		curve([c + Vector2(-s * 0.98, -s * 0.06), c + Vector2(-s * 0.3, -s * 0.36), c + Vector2(s * 0.4, -s * 0.28), c + Vector2(s, s * 0.08)], s * 0.075, lid)
		curve([c + Vector2(0, s * 0.4), c + Vector2(s * 0.09, 0), c + Vector2(0, -s * 0.36)], s * 0.13, pupil)
		curve([c + Vector2(0, s * 0.4), c + Vector2(-s * 0.09, 0), c + Vector2(0, -s * 0.36)], s * 0.13, pupil)
		for i in 5:
			var x := lerpf(-0.65, 0.75, i / 4.0)
			stroke([c + Vector2(x * s, s * (0.3 + 0.12 * (1.0 - absf(x)))), c + Vector2(x * s * 1.25, s * (0.66 + 0.16 * (1.0 - absf(x))))], s * 0.06, lid)


# The back's big sigil: a horned, grinning face in a double ring of runes.
static func _sigil(w: Wall, c: Vector2, r: float) -> void:
	w.arc(c, r, 1.9, 1.9 + TAU * 1.03, 0.085, EMBER, 0.012)
	w.arc(c, r * 0.74, 0.4, 0.4 + TAU * 1.02, 0.05, EMBER, 0.012)
	for i in 14:
		var a := TAU * i / 14.0 + PI * 0.5
		w.rune(i * 3 + 1, c + Vector2(cos(a), sin(a)) * r * 0.87, r * 0.19, a - PI * 0.5, EMBER)
	var s := r * 0.62
	for sx: float in [-1.0, 1.0]:
		# horns that break out of the inner ring, the second line giving them body
		w.curve([c + Vector2(sx * s * 0.2, s * 0.34), c + Vector2(sx * s * 0.62, s * 0.6), c + Vector2(sx * s * 0.86, s * 1.02), c + Vector2(sx * s * 0.6, s * 1.5)], 0.06, EMBER)
		w.curve([c + Vector2(sx * s * 0.52, s * 0.22), c + Vector2(sx * s * 0.9, s * 0.56), c + Vector2(sx * s * 0.98, s * 0.98), c + Vector2(sx * s * 0.6, s * 1.5)], 0.05, EMBER)
		# the face's edge, down to a pointed chin
		w.curve([c + Vector2(sx * s * 0.5, s * 0.24), c + Vector2(sx * s * 0.62, -s * 0.06), c + Vector2(sx * s * 0.44, -s * 0.5), c + Vector2(0, -s * 0.96)], 0.055, EMBER)
		# a slanting eye, filled
		for j in 3:
			w.stroke([c + Vector2(sx * s * 0.12, s * (0.0 - 0.03 * j)), c + Vector2(sx * s * 0.46, s * (0.19 - 0.1 * j))], 0.07, EMBER)
		w.stroke([c + Vector2(sx * s * 0.03, s * 0.1), c + Vector2(sx * s * 0.56, s * 0.38)], 0.05, EMBER)
		w.stroke([c + Vector2(sx * s * 0.05, -s * 0.16), c + Vector2(sx * s * 0.1, -s * 0.27)], 0.04, EMBER)
	# a jagged grin
	var grin := []
	for i in 13:
		var t := i / 12.0
		grin.append(c + Vector2(lerpf(-0.46, 0.46, t) * s, -s * (0.62 - 0.22 * pow(absf(t * 2.0 - 1.0), 2.0)) + (s * 0.09 if i % 2 == 0 else -s * 0.05)))
	w.stroke(grin, 0.045, EMBER)
	w.curve([c + Vector2(-0.48 * s, -0.36 * s), c + Vector2(-0.25 * s, -0.5 * s), c + Vector2(0.25 * s, -0.5 * s), c + Vector2(0.48 * s, -0.36 * s)], 0.04, EMBER)


# Into the Den's buckets. hw, hd: half its width and depth (the walls' outside faces).
static func build(kit, k: Dictionary, hw: float, hd: float) -> void:
	# ---- the back: the whole gable is theirs
	var w := Wall.new(kit, k, Vector3(0, 0, -hd), Vector3.FORWARD)
	_sigil(w, Vector2(0.1, 4.05), 1.5)
	w.line([4, 7, 0, 5], Vector2(-0.75, 6.35), Vector2(0.95, 6.45), 0.5, BLOOD)
	w.rune(3, Vector2(0.0, 7.4), 0.8, 0.08, EMBER)
	w.line([1, 8, 3, 6, 2, 9, 0], Vector2(-3.7, 1.95), Vector2(-0.6, 1.75), 0.5, BLOOD)
	w.line([5, 2, 7, 4, 1], Vector2(-3.3, 1.3), Vector2(-1.1, 1.22), 0.42, ASH)
	w.fallen(Vector2(2.72, 1.6), 0.9, ASH, ASH, EMBER)
	w.line([3, 9, 6, 0], Vector2(0.0, 1.7), Vector2(1.6, 1.85), 0.42, EMBER)
	w.tally(Vector2(0.2, 0.95), 13, 0.4, ASH)
	w.eye(Vector2(-2.75, 3.15), 0.52, BLOOD, EMBER)
	w.claws(Vector2(2.75, 3.4), 1.25, 0.28, BLOOD)
	w.line([8, 5], Vector2(-2.35, 4.45), Vector2(-1.75, 5.0), 0.42, ASH)
	w.line([2, 7], Vector2(1.95, 4.95), Vector2(2.5, 4.35), 0.42, EMBER)
	# ---- the right side (local right is toward the back)
	w = Wall.new(kit, k, Vector3(hw, 0, 0), Vector3.RIGHT)
	w.eye(Vector2(0.15, 2.2), 0.72, EMBER, BLOOD)
	w.line([6, 1, 4, 9, 3], Vector2(-1.1, 1.2), Vector2(1.25, 1.35), 0.42, BLOOD)
	w.claws(Vector2(4.0, 2.2), 1.1, -0.25, BLOOD)
	w.line([0, 8, 5], Vector2(3.4, 1.15), Vector2(4.75, 1.1), 0.36, ASH)
	w.line([7, 2], Vector2(-4.5, 2.5), Vector2(-3.4, 2.4), 0.5, EMBER)
	w.tally(Vector2(-4.4, 1.35), 8, 0.42, ASH)
	# ---- the left side (local right is toward the front)
	w = Wall.new(kit, k, Vector3(-hw, 0, 0), Vector3.LEFT)
	w.fallen(Vector2(0.0, 2.0), 1.15, BLOOD, ASH, EMBER)
	w.line([3, 5, 0], Vector2(-4.6, 2.55), Vector2(-3.25, 2.4), 0.46, EMBER)
	w.line([9, 2, 8], Vector2(-4.5, 1.6), Vector2(-3.3, 1.7), 0.38, BLOOD)
	w.line([6, 4, 1], Vector2(-0.95, 1.0), Vector2(0.9, 0.95), 0.4, ASH)
	w.claws(Vector2(4.1, 1.9), 1.2, 0.2, BLOOD)
	# ---- the front: a word down either side, clear of the braziers and the skull
	w = Wall.new(kit, k, Vector3(0, 0, hd), Vector3.BACK)
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			w.rune(int(i * 3 + sx + 1), Vector2(sx * (3.35 + 0.06 * sin(i * 2.0)), 3.05 - i * 0.6), 0.44, 0.06 * sx * (i - 1.5), EMBER if i != 2 else BLOOD)
