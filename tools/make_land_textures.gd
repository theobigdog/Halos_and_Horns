# Draws the pictures finish_land.gd's rocks, hills and pines wear (all our own: every needle, blade and leaf is modelled
# here and photographed from above, the stone is worked out in a shader). Needs a window: run it hidden, then --import.
#
#   tools\render_hidden.ps1 -s res://tools/make_land_textures.gd '--' [--only=cards,turf,rock] [--out=<folder>]
#
#   cards.png / cards_n.png   things cut out of a card (finish_land.gd CARDS says where each is): R how light, G how woody
#                             or dry, B how near a tip, A the cut-out; _n its normals (x right, y up the picture) in RG
#   turf.png / turf_n.png     2 m of grass from above, tiling: R how light, G dry, B clover; normals
#   rock.png / rock_n.png     2 m of broken stone, tiling: R tone, G cracks and pits, B lichen, A grain; normals RG, height B
extends SceneTree

const DIR := "res://assets/textures/land/"

const PASS := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform int what = 0;
vec3 raw(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }   // (undoes the screen's curve: the file holds these numbers)
void fragment() {
	vec3 n = normalize(NORMAL);
	if (n.z < 0.0) { n = -n; }
	ALBEDO = raw(what == 0 ? COLOR.rgb : n * 0.5 + 0.5);
}
"""

var out_dir := DIR
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	out_dir = str(args.get("out", DIR))
	if not out_dir.ends_with("/"):
		out_dir += "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var only := str(args.get("only", "cards,turf,rock")).split(",")
	if "cards" in only:
		await _cards()
	if "turf" in only:
		await _turf()
	if "rock" in only:
		await _rock()
	OS.kill(OS.get_process_id())


# ---------------------------------------------------------------- drawing with geometry

var v := PackedVector3Array()
var nn := PackedVector3Array()
var cc := PackedColorArray()


func _t(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cd: Color) -> void:
	v.append_array([a, b, c])
	nn.append_array([na, nb, nc])
	cc.append_array([ca, cb, cd])


# A needle: a thin three-sided spike.
func _spike(p: Vector3, d: Vector3, l: float, r: float, c0: Color, c1: Color) -> void:
	var s := d.cross(Vector3(0.13, 0.21, 0.97)).normalized()
	var u := s.cross(d).normalized()
	var tip := p + d * l
	var mid := p + d * l * 0.55
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var b := TAU * (i + 1) / 3.0 + 0.5
		var n0 := s * cos(a) + u * sin(a)
		var n1 := s * cos(b) + u * sin(b)
		var cm := c0.lerp(c1, 0.6)
		_t(p + n0 * r * 0.7, p + n1 * r * 0.7, mid + n1 * r, n0, n1, n1, c0, c0, cm)
		_t(p + n0 * r * 0.7, mid + n1 * r, mid + n0 * r, n0, n1, n0, c0, cm, cm)
		_t(mid + n0 * r, mid + n1 * r, tip, n0, n1, (n0 + n1).normalized(), cm, cm, c1)


func _stick(pts: Array, r0: float, r1: float, c: Color) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var s := d.cross(Vector3(0.1, 0.2, 0.97)).normalized()
		var u := s.cross(d).normalized()
		var ra := lerpf(r0, r1, float(i) / (pts.size() - 1))
		var rb := lerpf(r0, r1, float(i + 1) / (pts.size() - 1))
		for k in 6:
			var n0 := s * cos(TAU * k / 6.0) + u * sin(TAU * k / 6.0)
			var n1 := s * cos(TAU * (k + 1) / 6.0) + u * sin(TAU * (k + 1) / 6.0)
			_t(a + n0 * ra, a + n1 * ra, b + n1 * rb, n0, n1, n1, c, c, c)
			_t(a + n0 * ra, b + n1 * rb, b + n0 * rb, n0, n1, n0, c, c, c)


# A twig set with needles all along it; deep: how far under the others it lies (darker).
func _needled(pts: Array, needle: float, gap: float, deep: float, thick: float) -> void:
	_stick(pts, thick, thick * 0.35, Color(0.52 - 0.2 * deep, 1.0, 0.0))
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector3).distance_to(pts[i + 1])
	var at := 0.0
	var turn := rng.randf() * TAU
	while at < total:
		var rest := at
		var i := 0
		while i < pts.size() - 2 and rest > (pts[i] as Vector3).distance_to(pts[i + 1]):
			rest -= (pts[i] as Vector3).distance_to(pts[i + 1])
			i += 1
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var s := d.cross(Vector3(0, 0, 1)).normalized()
		var u := s.cross(d).normalized()
		var f := at / total
		turn += 2.39996
		var round_ := s * cos(turn) + u * sin(turn)
		if round_.z < -0.35:
			round_.z *= -0.4   # (few hang under: they'd never be seen)
		var open := lerpf(1.0, 0.45, smoothstep(0.82, 1.0, f))       # they close up toward the tip
		var dir := (d * rng.randf_range(0.75, 1.0) + round_ * open * rng.randf_range(0.8, 1.05)).normalized()
		var l := needle * rng.randf_range(0.78, 1.12) * lerpf(1.0, 0.72, smoothstep(0.75, 1.0, f))
		var up := clampf(round_.z, 0.0, 1.0)
		var lit := (0.5 + 0.3 * up + rng.randf_range(-0.09, 0.09)) * (1.0 - 0.42 * deep)
		var new_growth := smoothstep(0.72, 1.0, f)
		_spike(a + d * rest, dir, l, needle * 0.034, Color(lit * 0.62, 0.0, new_growth * 0.6), Color(minf(lit * 1.32, 1.0), 0.0, maxf(new_growth, 0.25)))
		at += gap


# A spruce bough seen from above: `o` its base, `l` long, `w` wide; full: how filled in it is.
func _bough(o: Vector3, l: float, w: float, full: float, bend: float) -> void:
	var stem := []
	for i in 9:
		var f := i / 8.0
		stem.append(o + Vector3(bend * sin(f * 2.6) * l * 0.06, f * l * 0.93, 0.0))
	var n := int(21 * full)
	for i in n:
		var f := (i + 0.6) / float(n)
		var side := 1.0 if i % 2 == 0 else -1.0
		var k := f * 8.0
		var at: Vector3 = (stem[int(k)] as Vector3).lerp(stem[mini(int(k) + 1, 8)], k - int(k))
		# (widest a third of the way out, then running in to the tip: a spear, not a fan)
		var reach := w * 0.5 * (smoothstep(-0.12, 0.3, f) * (1.0 - pow(f, 1.7))) * rng.randf_range(0.82, 1.08) / 0.8
		if reach < 0.03:
			continue
		var ang := lerpf(1.0, 0.62, f) + rng.randf_range(-0.07, 0.07)
		var d := Vector3(sin(ang) * side, cos(ang), 0.0)
		var br := []
		for j in 5:
			var g := j / 4.0
			br.append(at + d * reach * g + Vector3(0, reach * 0.16 * g * g, -0.012 - 0.02 * g))
		var deep := 0.35 + 0.25 * rng.randf()
		# its own twigs first (they lie under it)
		var subs := int(reach / 0.034)
		for q in subs:
			var g := (q + 0.7) / float(subs + 0.4)
			var s2 := 1.0 if q % 2 == 0 else -1.0
			var from: Vector3 = (br[int(g * 4.0)] as Vector3).lerp(br[mini(int(g * 4.0) + 1, 4)], fmod(g * 4.0, 1.0))
			var a2 := ang * side + s2 * rng.randf_range(0.6, 0.8)
			var d2 := Vector3(sin(a2), cos(a2), 0.0)
			var l2 := reach * 0.56 * (1.0 - g * 0.72) * rng.randf_range(0.8, 1.1)
			if l2 > 0.02:
				_needled([from + Vector3(0, 0, -0.02), from + d2 * l2 * 0.5 + Vector3(0, 0, -0.024), from + d2 * l2 + Vector3(0, l2 * 0.08, -0.03)], 0.034, 0.0021, deep + 0.3, 0.0022)
		_needled(br, 0.037, 0.0019, deep * 0.6, 0.0034)
	_needled(stem, 0.04, 0.0017, 0.0, 0.0062)


# A blade of grass: a bent, tapering ribbon with a fold down its middle.
func _blade(p: Vector3, d: Vector3, l: float, w: float, droop: Vector3, c0: Color, c1: Color, face := Vector3(0, 0, 1)) -> void:
	var s := d.cross(face).normalized()
	var prev: Vector3 = p
	var n := 5
	for i in n:
		var f0 := i / float(n)
		var f1 := (i + 1) / float(n)
		var a := p + d * l * f0 + droop * l * f0 * f0
		var b := p + d * l * f1 + droop * l * f1 * f1
		var wa := w * (1.0 - pow(f0, 1.8)) * (0.7 + 0.3 * smoothstep(0.0, 0.3, f0))
		var wb := w * (1.0 - pow(f1, 1.8)) * (0.7 + 0.3 * smoothstep(0.0, 0.3, f1))
		var ca := c0.lerp(c1, f0)
		var cb := c0.lerp(c1, f1)
		for sd: float in [-1.0, 1.0]:
			var nr := (face + s * sd * 0.7).normalized()
			_t(a, b, b + s * sd * wb, nr, nr, nr, ca * Color(0.86, 1, 1), cb * Color(0.86, 1, 1), cb)
			_t(a, b + s * sd * wb, a + s * sd * wa, nr, nr, nr, ca * Color(0.86, 1, 1), cb, ca)
		prev = b


# An ivy leaf: five blunt lobes, its veins a little lighter.
func _ivy(p: Vector3, d: Vector3, s: float, lit: float) -> void:
	var x := Vector3(d.y, -d.x, 0)
	var rim := [[0.0, -0.05], [0.26, -0.2], [0.44, -0.02], [0.58, 0.2], [0.36, 0.34], [0.3, 0.52], [0.13, 0.72], [0.0, 1.0]]
	for sd: float in [-1.0, 1.0]:
		for i in rim.size() - 1:
			var a := p + (x * float(rim[i][0]) * sd + d * float(rim[i][1])) * s + Vector3(0, 0, 0.01)
			var b := p + (x * float(rim[i + 1][0]) * sd + d * float(rim[i + 1][1])) * s + Vector3(0, 0, 0.01)
			var m := p + d * s * 0.25 + Vector3(0, 0, 0.016)
			var nr := (Vector3(0, 0, 1) + x * sd * 0.45 + d * (float(rim[i][1]) - 0.3) * 0.4).normalized()
			_t(m, a, b, nr, nr, nr, Color(lit * 1.2, 0.12, 0.35), Color(lit * 0.86, 0.0, 0.1), Color(lit * 0.86, 0.0, 0.1))


# ---------------------------------------------------------------- the cards: 2048 x 1024, 512 pixels a metre

func _cards() -> void:
	v.clear(); nn.clear(); cc.clear()
	rng.seed = 512
	_bough(Vector3(0.5, 0.012, 0), 1.96, 0.88, 1.35, 0.5)            # x 0..512
	_bough(Vector3(1.47, 0.012, 0), 1.96, 0.76, 1.2, -0.7)          # x 512..1024
	# the leader: needles all round an upright shoot, four short arms at its foot (x 1024..1280, y 0..512)
	var o := Vector3(2.25, 1.012, 0)
	for a: float in [-0.75, 0.7, -0.5, 0.45]:
		var y := 0.1 + 0.16 * absf(a)
		if absf(a) < 0.6:
			y += 0.24
		var d := Vector3(sin(a), cos(a), 0)
		var l := 0.3 if absf(a) > 0.6 else 0.2
		_needled([o + Vector3(0, y, -0.02), o + Vector3(0, y, -0.02) + d * l * 0.6, o + Vector3(0, y + 0.03, -0.02) + d * l], 0.036, 0.0019, 0.25, 0.0032)
	_needled([o, o + Vector3(0.004, 0.45, 0), o + Vector3(0, 0.93, 0)], 0.042, 0.0015, 0.0, 0.006)
	# ivy: a strand hanging down (x 1280..1536, y 0..512; its root at the top)
	for s in 3:
		var x0 := 2.75 + (s - 1) * 0.1
		var pts := []
		var len_: float = [0.72, 0.95, 0.6][s]
		for i in 12:
			pts.append(Vector3(x0 + sin(i * 0.9 + s * 2.0) * 0.022 + (s - 1) * i * 0.004, 1.985 - len_ * i / 11.0, 0))
		_stick(pts, 0.005, 0.002, Color(0.4, 1.0, 0.0))
		for i in int(len_ * 34):
			var f := i / (len_ * 34.0)
			var p: Vector3 = (pts[int(f * 11.0)] as Vector3).lerp(pts[mini(int(f * 11.0) + 1, 11)], fmod(f * 11.0, 1.0))
			var sd := 1.0 if i % 2 == 0 else -1.0
			var d := Vector3(sd * rng.randf_range(0.6, 1.1), -rng.randf_range(0.35, 1.0), 0).normalized()
			_ivy(p + d * 0.012 + Vector3(0, 0, rng.randf() * 0.04), d, lerpf(0.088, 0.038, f) * rng.randf_range(0.85, 1.15), rng.randf_range(0.5, 0.85))
	# a fern's frond (x 1536..1792, y 0..512)
	var fo := Vector3(3.25, 1.012, 0)
	var rib := []
	for i in 9:
		rib.append(fo + Vector3(sin(i * 0.35) * 0.02, 0.96 * i / 8.0, 0))
	for i in 26:
		var f := (i + 1.5) / 28.0
		var k := f * 8.0
		var at: Vector3 = (rib[int(k)] as Vector3).lerp(rib[mini(int(k) + 1, 8)], k - int(k))
		var reach := 0.235 * smoothstep(0.02, 0.3, f) * pow(1.0 - f, 0.75) * 1.28
		for sd: float in [-1.0, 1.0]:
			var d := Vector3(sd, 0.34, 0).normalized()
			var m := maxi(int(reach / 0.0105), 3)
			_stick([at, at + d * reach], 0.0018, 0.0008, Color(0.5, 0.35, 0.2))
			for j in m:
				var g := (j + 0.5) / m
				var ll := 0.03 * (1.0 - g * 0.75)
				for s3: float in [-1.0, 1.0]:
					var d3 := (d * 0.75 + Vector3(-d.y, d.x, 0) * s3).normalized()
					var lit := rng.randf_range(0.52, 0.72)
					_blade(at + d * reach * g, d3, ll, 0.0055, Vector3.ZERO, Color(lit * 0.8, 0.0, 0.1), Color(lit * 1.2, 0.0, 0.5))
	_stick(rib, 0.006, 0.0018, Color(0.55, 0.55, 0.1))
	# four tufts of grass (x 1792..2048 and 1024..1536 / y as CARDS has it): blades from one foot, a seed head or two
	for t in 4:
		var c: Vector3 = [Vector3(3.75, 1.512, 0), Vector3(3.75, 1.012, 0), Vector3(2.25, 0.512, 0), Vector3(2.75, 0.512, 0)][t]
		for i in 44:
			var a := rng.randfn(0.0, 0.42)
			a = clampf(a, -1.05, 1.05)
			var l := rng.randf_range(0.2, 0.44) * (1.0 - 0.3 * absf(a))
			var lit := rng.randf_range(0.42, 0.95)
			var dry := 0.75 if rng.randf() < 0.1 else 0.0
			var d := Vector3(sin(a), cos(a), 0)
			var droop := Vector3(signf(a) * rng.randf_range(0.0, 0.28), -rng.randf_range(0.0, 0.22), 0)
			_blade(c + Vector3(rng.randf_range(-0.045, 0.045), 0, rng.randf() * 0.05), d, l, rng.randf_range(0.0042, 0.0078), droop, Color(lit * 0.45, dry * 0.6, 0.0), Color(lit, dry, 0.8))
		if t % 2 == 1:
			for q in 3:
				var a := rng.randf_range(-0.3, 0.3)
				var top := c + Vector3(sin(a), cos(a), 0) * 0.42 + Vector3(0, 0, 0.06)
				_stick([c + Vector3(0, 0, 0.05), top], 0.0026, 0.0018, Color(0.75, 0.75, 0.6))
				for j in 14:
					_spike(top - Vector3(sin(a), cos(a), 0) * 0.007 * j, Vector3(sin(a) + (0.5 if j % 2 == 0 else -0.5), cos(a), 0.2).normalized(), 0.02, 0.0024, Color(0.7, 0.9, 0.6), Color(0.95, 0.9, 0.9))
	var fringe_from := v.size()
	# the turf's fringe, tiling along x (x 1024..2048, y 768..1024 of the picture): blades standing over the edge...
	for i in 420:
		var x := rng.randf() * 2.0
		var l := rng.randf_range(0.12, 0.4) * rng.randf_range(0.6, 1.0)
		var a := rng.randf_range(-0.5, 0.5)
		var lit := rng.randf_range(0.42, 0.92)
		var dry := 0.7 if rng.randf() < 0.08 else 0.0
		for wrap: float in [-2.0, 0.0, 2.0]:
			if x + wrap > -0.35 and x + wrap < 2.35:
				var p := Vector3(2.0 + x + wrap, 0.004, rng.randf() * 0.0 + float(i % 40) * 0.002)
				_blade(p, Vector3(sin(a), cos(a), 0), l, 0.004 + 0.004 * float(i % 7) / 7.0, Vector3(sin(a) * 0.35, -0.12, 0), Color(lit * 0.42, dry * 0.5, 0.0), Color(lit, dry, 0.8))
	# (nothing may run out of its own field)
	var clip := func(x0: float, x1: float, y0: float, y1: float, from: int, to: int) -> void:
		for i in range(from, to):
			v[i] = Vector3(clampf(v[i].x, x0, x1), clampf(v[i].y, y0, y1), v[i].z)
	clip.call(0.0, 4.0, 0.0, 2.0, 0, fringe_from)
	clip.call(2.0, 4.0, 0.0, 0.5, fringe_from, v.size())
	await _shoot("cards", Vector2i(2048, 1024), Vector2(4.0, 2.0), true)


# ---------------------------------------------------------------- turf from above, tiling every 2 m

func _turf() -> void:
	v.clear(); nn.clear(); cc.clear()
	rng.seed = 77
	var lum := FastNoiseLite.new()
	lum.seed = 5
	lum.frequency = 1.0
	var tile_noise := func(x: float, y: float, f: float) -> float:   # (goes round a torus: tiles)
		var a := x * PI
		var b := y * PI
		return lum.get_noise_3d(cos(a) * f + sin(b) * f * 0.7, sin(a) * f + 3.0, cos(b) * f) * 0.5 + 0.5
	# what shows between the blades
	var back := Color(0.16, 0.25, 0.0)
	_t(Vector3(-1, -1, -0.2), Vector3(3, -1, -0.2), Vector3(3, 3, -0.2), Vector3.BACK, Vector3.BACK, Vector3.BACK, back, back, back)
	_t(Vector3(-1, -1, -0.2), Vector3(3, 3, -0.2), Vector3(-1, 3, -0.2), Vector3.BACK, Vector3.BACK, Vector3.BACK, back, back, back)
	for i in 46000:
		var x := rng.randf() * 2.0
		var y := rng.randf() * 2.0
		var z := (i / 46000.0) * 0.1
		var clump: float = tile_noise.call(x, y, 2.2)
		var a := rng.randf() * TAU
		var hgt := z / 0.1
		var lit := (0.28 + 0.5 * hgt) * rng.randf_range(0.75, 1.12) * (0.8 + 0.4 * clump)
		var dry := rng.randf_range(0.5, 1.0) if rng.randf() < 0.05 + 0.12 * smoothstep(0.55, 0.75, tile_noise.call(y, x, 1.4)) else 0.0
		var l := rng.randf_range(0.035, 0.085)
		var wd := rng.randf_range(0.0024, 0.0046)
		var col0 := Color(lit * 0.55, dry * 0.6, 0.0)
		var col1 := Color(minf(lit * 1.1, 1.0), dry, 0.0)
		for ox: float in [-2.0, 0.0, 2.0]:
			for oy: float in [-2.0, 0.0, 2.0]:
				var p := Vector3(x + ox, y + oy, z)
				if p.x > -0.1 and p.x < 2.1 and p.y > -0.1 and p.y < 2.1:
					_blade(p, Vector3(cos(a), sin(a), 0), l, wd, Vector3(-sin(a), cos(a), 0) * 0.25, col0, col1)
	# clover in patches: three round leaves with a pale chevron
	for i in 1500:
		var x := rng.randf() * 2.0
		var y := rng.randf() * 2.0
		if tile_noise.call(x + 0.7, y, 1.7) < 0.6:
			continue
		var a := rng.randf() * TAU
		var s := rng.randf_range(0.008, 0.013)
		var lit := rng.randf_range(0.5, 0.8)
		for ox: float in [-2.0, 0.0, 2.0]:
			for oy: float in [-2.0, 0.0, 2.0]:
				var p := Vector3(x + ox, y + oy, 0.112 + i * 0.000005)
				if p.x < -0.1 or p.x > 2.1 or p.y < -0.1 or p.y > 2.1:
					continue
				for q in 3:
					var d := Vector3(cos(a + TAU * q / 3.0), sin(a + TAU * q / 3.0), 0)
					var sdv := Vector3(-d.y, d.x, 0)
					var prev := p
					for k in 9:
						var g := TAU * k / 8.0
						var r := p + d * s * (0.95 + 0.95 * cos(g)) + sdv * s * 0.86 * sin(g)
						if k > 0:
							_t(p + d * s * 0.9, prev, r, Vector3(0, 0, 1), (Vector3(0, 0, 1) + (prev - p) * 40.0).normalized(), (Vector3(0, 0, 1) + (r - p) * 40.0).normalized(),
									Color(lit * 1.25, 0.0, 1.0), Color(lit * 0.8, 0.0, 1.0), Color(lit * 0.8, 0.0, 1.0))
						prev = r
	await _shoot("turf", Vector2i(1024, 1024), Vector2(2.0, 2.0), false)


# ---------------------------------------------------------------- photographing it

func _shoot(name: String, size: Vector2i, metres: Vector2, cut: bool) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = cc
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var vp := SubViewport.new()
	vp.size = size * 4   # (no antialiasing: its half-covered edges come out in the wrong colour; sixteen looks a pixel instead)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = metres.x
	cam.position = Vector3(metres.x * 0.5, metres.y * 0.5, 5.0)
	cam.near = 0.1
	cam.far = 10.0
	vp.add_child(cam)
	cam.current = true
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var sh := Shader.new()
	sh.code = PASS
	vp.add_child(mi)
	var pics := []
	for what in 2:
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("what", what)
		mi.material_override = sm
		for f in 4:
			await process_frame
		RenderingServer.force_draw(false)
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		pics.append(img)
	vp.queue_free()
	for what in 2:
		var img: Image = pics[what]
		img.resize(size.x * 2, size.y * 2, Image.INTERPOLATE_BILINEAR)
		img.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
		if cut:
			_bleed(img)
		if what == 1 or not cut:
			img.convert(Image.FORMAT_RGB8)
		var path := ProjectSettings.globalize_path(out_dir + name + ("_n" if what == 1 else "") + ".png")
		print(name, " ", what, " ", error_string(img.save_png(path)), " ", path, " triangles ", v.size() / 3)


# Where nothing was drawn, the colour of the nearest thing that was: or every edge would shrink into a dark (or, in the
# normals, a crooked) rim once the picture is scaled down.
func _bleed(img: Image) -> void:
	# (it comes premultiplied: halved again and again, then the holes are filled from the smaller one)
	var cur: Image = img.duplicate()
	var levels := [cur]
	while cur.get_width() > 8 and cur.get_height() > 8:
		cur = cur.duplicate()
		cur.resize(cur.get_width() / 2, cur.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		levels.append(cur)
	var under: Image = null
	for l in range(levels.size() - 1, 0, -1):
		var im: Image = levels[l]
		var d := im.get_data()
		var u := PackedByteArray()
		if under != null:
			under.resize(im.get_width(), im.get_height(), Image.INTERPOLATE_BILINEAR)
			u = under.get_data()
		for i in range(0, d.size(), 4):
			var a := d[i + 3]
			if a >= 24 or under == null:
				if a > 0:
					d[i] = mini(d[i] * 255 / a, 255)
					d[i + 1] = mini(d[i + 1] * 255 / a, 255)
					d[i + 2] = mini(d[i + 2] * 255 / a, 255)
					d[i + 3] = 255
			else:
				d[i] = u[i]
				d[i + 1] = u[i + 1]
				d[i + 2] = u[i + 2]
				d[i + 3] = 255
		under = Image.create_from_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, d)
	under.resize(img.get_width(), img.get_height(), Image.INTERPOLATE_BILINEAR)
	var ud := under.get_data()
	var od := img.get_data()
	for i in range(0, od.size(), 4):
		var a := od[i + 3]
		if a >= 128:
			od[i] = mini(od[i] * 255 / a, 255)
			od[i + 1] = mini(od[i + 1] * 255 / a, 255)
			od[i + 2] = mini(od[i + 2] * 255 / a, 255)
		else:
			od[i] = ud[i]
			od[i + 1] = ud[i + 1]
			od[i + 2] = ud[i + 2]
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, od)


# ---------------------------------------------------------------- stone, tiling every 2 m

const ROCK := """
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform int what = 0;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 h2(vec2 p) { return vec2(h1(p + 0.31), h1(p + 7.77)); }
// value noise with period n
float vn(vec2 p, float n) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 a = mod(i, n); vec2 b = mod(i + 1.0, n);
	return mix(mix(h1(a), h1(vec2(b.x, a.y)), f.x), mix(h1(vec2(a.x, b.y)), h1(b), f.x), f.y);
}
float fb(vec2 u, float n) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 6; i++) { s += a * vn(u * n + float(i) * 0.0, n); n *= 2.0; a *= 0.5; }
	return s;
}
// broken faces: each cell a flat facet with its own tilt; x the height, y how near its edge, z which
vec3 facets(vec2 u, float n, float tilt) {
	vec2 p = u * n; vec2 i = floor(p); vec2 f = fract(p);
	float d1 = 9.0; float d2 = 9.0; vec2 best = vec2(0.0); vec2 to = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 id = mod(i + g, n);
		vec2 r = g + 0.12 + 0.76 * h2(id + 3.0) - f;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; best = id; to = r; } else if (d < d2) { d2 = d; }
	}
	vec2 g = (h2(best + 19.0) - 0.5) * 2.0;
	return vec3(dot(g, to) * tilt + h1(best + 5.0) * tilt * 0.6, sqrt(d2) - sqrt(d1), h1(best + 41.0));
}
float ht(vec2 u, out float crack, out float tone) {
	vec2 w = vec2(fb(u + 0.13, 4.0), fb(u + 0.57, 4.0)) - 0.5;
	vec2 q = u + w * 0.07;
	vec3 a = facets(q, 5.0, 0.55);
	vec3 b = facets(q + w * 0.03, 13.0, 0.26);
	vec3 c = facets(q + w * 0.02, 31.0, 0.1);
	float grain = fb(u, 32.0);
	float h = a.x + b.x * (0.5 + a.z) + c.x + (fb(u + 0.3, 6.0) - 0.5) * 0.7 + (grain - 0.5) * 0.12;
	// cracks: some of the big faces' edges, wandering, opening and closing
	float run = smoothstep(0.52, 0.68, fb(u + 0.71, 3.0));
	vec3 k = facets(u + w * 0.16, 3.0, 0.0);
	float wide = 0.008 + 0.022 * run;
	crack = (1.0 - smoothstep(wide * 0.4, wide, k.y)) * run;
	crack = max(crack, (1.0 - smoothstep(0.01, 0.035, a.y)) * 0.3 * smoothstep(0.56, 0.72, fb(u + 0.9, 5.0)));
	float pit = smoothstep(0.6, 0.72, fb(u + 0.11, 48.0)) * smoothstep(0.45, 0.6, fb(u + 0.21, 8.0));
	h -= crack * 0.45 + pit * 0.06;
	tone = 0.5 + (a.z - 0.5) * 0.34 + (b.z - 0.5) * 0.2 + (fb(u + 0.44, 5.0) - 0.5) * 0.75 + (grain - 0.5) * 0.4;
	crack = max(crack, pit * 0.7);
	return h;
}
void fragment() {
	vec2 u = UV;
	float cr; float tn; float c2; float t2;
	float h = ht(u, cr, tn);
	if (what == 0) {
		// lichen: round crusts, thicker at the rim, in colonies
		float li = 0.0;
		for (int s = 0; s < 3; s++) {
			float n = 9.0 + 8.0 * float(s);
			vec2 p = u * n + (vec2(fb(u, 24.0), fb(u + 0.5, 24.0)) - 0.5) * 0.5; vec2 i = floor(p); vec2 f = fract(p);
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y)); vec2 id = mod(i + g, n);
				if (h1(id + float(s) * 9.1) < 0.72) continue;
				float r = length(g + 0.2 + 0.6 * h2(id + 2.0) - f); float rr = 0.18 + 0.32 * h1(id + 6.0);
				float ring = smoothstep(rr, rr * 0.86, r) * (0.55 + 0.45 * smoothstep(rr * 0.35, rr * 0.85, r));
				li = max(li, ring);
			}
		}
		li *= smoothstep(0.46, 0.6, fb(u + 0.37, 3.0)) * (0.75 + 0.5 * vn(u * 128.0, 128.0));
		COLOR = vec4(clamp(tn, 0.0, 1.0), clamp(cr, 0.0, 1.0), clamp(li, 0.0, 1.0), clamp(vn(u * 256.0, 256.0) * 0.6 + vn(u * 128.0 + 0.5, 128.0) * 0.4, 0.0, 1.0));
	} else {
		float e = 1.0 / 1024.0;
		float hx = ht(u + vec2(e, 0.0), c2, t2); float hy = ht(u + vec2(0.0, e), c2, t2);
		float lx = ht(u - vec2(e, 0.0), c2, t2); float ly = ht(u - vec2(0.0, e), c2, t2);
		// (heights are in tenths of a metre over 2 m of stone; the picture's y runs down)
		vec3 n = normalize(vec3(-(hx - lx) * 0.05 / (2.0 * e), (hy - ly) * 0.05 / (2.0 * e), 1.0));
		COLOR = vec4(n * 0.5 + 0.5, 1.0);
		COLOR.b = clamp(h * 0.55 + 0.3, 0.0, 1.0);
	}
}
"""


func _rock() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var r := ColorRect.new()
	r.size = Vector2(1024, 1024)
	vp.add_child(r)
	var sh := Shader.new()
	sh.code = ROCK
	for what in 2:
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("what", what)
		r.material = sm
		for f in 4:
			await process_frame
		RenderingServer.force_draw(false)
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8 if what == 0 else Image.FORMAT_RGB8)
		print("rock ", what, " ", error_string(img.save_png(ProjectSettings.globalize_path(out_dir + ("rock_n" if what == 1 else "rock") + ".png"))))
	vp.queue_free()
