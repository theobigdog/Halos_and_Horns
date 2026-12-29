# The band (Ted, Nov 29: "Can we add some toggleable musical instruments? They would all play the same songs at
# the same time, so if multiple demons were instruments, everything is still on beat and in-tune together. But
# with different instruments, including some percussion if possible").
#
# Fifteen instruments, hand-built with the kitchen's kit (kitchen_parts.gd) like the armoury, and the opera house's harp (GUESTS). A demon disguised as
# one presses E to play and E again to stop (prop_anims.gd kind "band"); what it plays is its own part of the
# band's current song (band_music.gd), and band_player.gd keeps it on the wall clock and moves its sticks,
# bow, bellows, valves... in time.
#
#   SPECS   the props (prop_library.gd merges them in): label, shape, size as built, palette section
#   ANIMS   what moves while it plays
#
# Each model is made of PARTS: a bucket is "part|material" ("stick1|varnish"; no part means "body"), every bucket
# becomes one mesh named m_<part>__<material>, and the parts that move say where they hinge (the model's
# "band_parts" meta). "band_notes" is where the little notes rise from.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var B18: GDScript:   # (the brass, the strings and the organ are drawn there since Dec 23)
	get:
		if B18 == null:
			B18 = load("res://scripts/finish2_b18.gd")
		return B18

const BRASS := Color(0.96, 0.76, 0.26)
const BRASS_D := Color(0.72, 0.5, 0.14)
const SILVER := Color(0.9, 0.9, 0.93)
const CHROME := Color(0.78, 0.8, 0.84)
const IRON := Color(0.16, 0.16, 0.18)
const EBONY := Color(0.07, 0.06, 0.06)
const IVORY := Color(0.94, 0.92, 0.84)
const CREAM := Color(0.93, 0.88, 0.74)
const HEAD := Color(0.93, 0.9, 0.82)        # a drum's skin
const VARNISH := Color(0.6, 0.25, 0.09)     # a fiddle's red-brown
const BASSWOOD := Color(0.5, 0.24, 0.1)
const SPRUCE := Color(0.88, 0.64, 0.3)
const MAHOG := Color(0.4, 0.18, 0.09)
const ROSE := Color(0.36, 0.16, 0.1)
const MAPLE := Color(0.84, 0.69, 0.47)
const OAK := Color(0.5, 0.33, 0.19)
const OAK_D := Color(0.34, 0.21, 0.12)
const RED := Color(0.66, 0.08, 0.08)
const TIN := Color(0.8, 0.82, 0.84)
const X := Vector3(1.0, 0.0, 0.0)
const Y := Vector3(0.0, 1.0, 0.0)
const Z := Vector3(0.0, 0.0, 1.0)

# Stood-up things laid down: their length (y) along x, their front (z) facing up.
const LAY := Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3.ZERO)
const BOW_TURN := 0.6    # rad: how far the fiddle's bow lies off the fiddle's own length

# label, shape, size as built (x, y, z; tests/test_band.gd fails if a model outgrows its line), palette section.
const SPECS := {
	"band_bass": ["Double bass", "box", Vector3(0.66, 1.92, 0.32), "Music"],
	"band_guitar": ["Guitar on a stand", "box", Vector3(0.41, 1.06, 0.46), "Music"],
	"band_violin": ["Fiddle and bow", "box", Vector3(0.83, 0.13, 0.52), "Music"],
	"band_trumpet": ["Trumpet", "box", Vector3(0.68, 0.15, 0.21), "Music"],
	"band_tuba": ["Tuba", "box", Vector3(0.6, 0.95, 0.41), "Music"],
	"band_accordion": ["Accordion", "box", Vector3(0.45, 0.41, 0.22), "Music"],
	"band_organ": ["Little pipe organ", "box", Vector3(0.92, 1.49, 0.55), "Music"],
	"band_xylophone": ["Xylophone", "box", Vector3(0.97, 0.88, 0.56), "Music"],
	"band_snare": ["Snare drum", "box", Vector3(0.4, 0.74, 0.52), "Music"],
	"band_bassdrum": ["Bass drum and cymbal", "box", Vector3(0.72, 0.96, 0.76), "Music"],
	"band_tambourine": ["Tambourine", "cylinder", Vector3(0.31, 0.06, 0.31), "Music"],
	"band_synth": ["Odd Cadet synthesizer", "box", Vector3(0.94, 0.99, 0.41), "Music"],   # (Dec 11: band_synth.gd)
	"band_bagpipes": ["Bagpipes", "box", Vector3(0.74, 1.02, 0.455), "Music"],   # (Dec 20: these three are band_early.gd)
	"band_lute": ["Lute on a cushion", "box", Vector3(0.78, 0.32, 0.42), "Music"],
	"band_harpsichord": ["Harpsichord", "box", Vector3(0.85, 1.48, 1.21), "Music"],
}

# What moves while it plays (band_player.gd): each line is a part, what it does ("do"), about or along which
# way ("axis", in the prop's own space), how far ("amt": radians, metres or a share), and which of its notes
# drive it ("voice": 1 is the bass drum's cymbal; "of": [n, k] is every n-th note starting at the k-th).
static var ANIMS := {
	"band_bass": [{"part": "strings", "do": "shimmer", "axis": Vector3(1, 0, 0), "amt": 0.005}],
	"band_guitar": [{"part": "strings", "do": "shimmer", "axis": Vector3(1, 0, 0), "amt": 0.003}],
	"band_violin": [{"part": "bow", "do": "saw", "axis": Vector3(0.8253, 0.0, -0.5646), "amt": 0.1},
			{"part": "strings", "do": "shimmer", "axis": Vector3(0, 0, 1), "amt": 0.002}],
	"band_trumpet": [{"part": "horn", "do": "swell", "amt": 0.06},
			{"part": "valve1", "do": "press", "axis": Vector3(0, 0, -1), "amt": 0.012, "of": [3, 0]},
			{"part": "valve2", "do": "press", "axis": Vector3(0, 0, -1), "amt": 0.012, "of": [3, 1]},
			{"part": "valve3", "do": "press", "axis": Vector3(0, 0, -1), "amt": 0.012, "of": [3, 2]}],
	"band_tuba": [{"part": "horn", "do": "swell", "amt": 0.045},
			{"part": "valve1", "do": "press", "axis": Vector3(0, -1, 0), "amt": 0.02, "of": [3, 0]},
			{"part": "valve2", "do": "press", "axis": Vector3(0, -1, 0), "amt": 0.02, "of": [3, 1]},
			{"part": "valve3", "do": "press", "axis": Vector3(0, -1, 0), "amt": 0.02, "of": [3, 2]}],
	"band_accordion": [{"part": "bellows", "do": "squeeze", "axis": Vector3(1, 0, 0), "amt": 0.3},
			{"part": "box2", "do": "follow", "axis": Vector3(1, 0, 0), "amt": 0.066}],
	"band_organ": [{"part": "pipes", "do": "swell", "amt": 0.035, "mask": Vector3(0, 1, 0)}],
	"band_xylophone": [{"part": "stick1", "do": "tap", "axis": Vector3(1, 0, 0), "amt": 0.22, "of": [2, 0]},
			{"part": "stick2", "do": "tap", "axis": Vector3(1, 0, 0), "amt": 0.22, "of": [2, 1]}],
	"band_snare": [{"part": "stick1", "do": "tap", "axis": Vector3(1, 0, 0), "amt": 0.3, "of": [2, 0]},
			{"part": "stick2", "do": "tap", "axis": Vector3(1, 0, 0), "amt": 0.3, "of": [2, 1]}],
	"band_bassdrum": [{"part": "stick1", "do": "tap", "axis": Vector3(1, 0, 0), "amt": 0.5, "voice": 0},
			{"part": "cymbal", "do": "rock", "axis": Vector3(0, 0, 1), "amt": 0.22, "voice": 1}],
	"band_tambourine": [{"part": "shake", "do": "shake", "amt": 0.16}],
	"band_synth": [{"part": "lights", "do": "glow", "amt": 1.0}, {"part": "wheel", "do": "rock", "axis": Vector3(1, 0, 0), "amt": 0.25},
			{"part": "key1", "do": "press", "axis": Vector3(0, -1, 0), "amt": 0.007, "of": [3, 0]},
			{"part": "key2", "do": "press", "axis": Vector3(0, -1, 0), "amt": 0.007, "of": [3, 1]},
			{"part": "key3", "do": "press", "axis": Vector3(0, -1, 0), "amt": 0.007, "of": [3, 2]}],
	"band_bagpipes": [{"part": "bag", "do": "breathe", "axis": Vector3(0.12, -1.0, 0.7), "amt": 0.13},
			{"part": "drones", "do": "ride", "axis": Vector3(0, -1, 0), "amt": 0.03, "tip": Vector3(0, 0, 0.035)},
			{"part": "chanter", "do": "ride", "axis": Vector3(0, -1, 0), "amt": 0.0, "tip": Vector3.ZERO, "flick": 0.06}],
	"band_lute": [{"part": "lute", "do": "sway", "axis": Vector3(1, 0, 0), "amt": 0.15, "carries": ["course1", "course2", "course3"]},
			{"part": "course1", "do": "shimmer", "axis": Vector3(0, -0.5, 0.85), "amt": 0.0026, "of": [3, 1]},
			{"part": "course2", "do": "shimmer", "axis": Vector3(0, -0.5, 0.85), "amt": 0.0026, "of": [3, 2]},
			{"part": "course3", "do": "shimmer", "axis": Vector3(0, -0.5, 0.85), "amt": 0.003, "of": [3, 0]}],
	"band_harpsichord": _harpsichord_anims(),
	"choir_harp": [{"part": "strings", "do": "strum", "amt": 1.0}],   # (harp_strings.gd: each string by itself)
}

# Instruments that are props of another set, and play in the band all the same: prop -> its part of the music.
const GUESTS := {"choir_harp": "harp"}   # (Dec 27: choir_props.gd)

static var _types := {}


# Five keys taking the notes in turn, and the jack behind each going up as it goes down.
static func _harpsichord_anims() -> Array:
	var out := [{"part": "strings", "do": "shimmer", "axis": Vector3(1, 0, 0), "amt": 0.0008}]
	for i in 5:
		var turn: int = [2, 0, 3, 1, 4][i]            # (up and down the keyboard, not along it in a row)
		out.append({"part": "key%d" % (i + 1), "do": "press", "axis": Vector3(0, -1, 0), "amt": 0.011, "of": [5, turn]})
		out.append({"part": "jack%d" % (i + 1), "do": "press", "axis": Vector3(0, 1, 0), "amt": 0.012, "of": [5, turn]})
	return out


static func types() -> Dictionary:
	if _types.is_empty():
		for name: String in SPECS:
			var e: Array = SPECS[name]
			var s: Vector3 = e[2]
			var k := pow(maxf(s.x * s.y * s.z, 0.001), 1.0 / 3.0)
			var d := {"shape": e[1], "label": e[0], "cat": e[3],
					"hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
					"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1),
					"mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
			if e[1] == "box":
				d["size"] = s
			else:
				d["radius"] = s.x * 0.5
				d["height"] = s.y
			_types[name] = d
	return _types


static func has(type_name: String) -> bool:
	return SPECS.has(type_name)


# Which part of the music this prop plays ("band_tuba" -> "tuba"; "" if it is not one of the band).
static func instrument(type_name: String) -> String:
	var id := type_name.get_slice("!", 0).get_slice("#", 0).get_slice("@", 0)
	return id.trim_prefix("band_") if SPECS.has(id) else str(GUESTS.get(id, ""))


# Every prop that plays in the band.
static func players() -> Array:
	return SPECS.keys() + GUESTS.keys()


static func make(type_name: String) -> Node3D:
	var root := Node3D.new()
	fill(root, type_name)
	return root


# ---------------------------------------------------------------- the kit

static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not "|" in m:
		m = "body|" + m
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _mat(m: String) -> Material:
	if B18.owns(m):
		return B18.material(m)
	match m:
		"wood": return CP._vmat("wood", 0.78)
		"varnish": return RM._paint(Color.WHITE, 0.2, 0.0)     # (lacquered: a clear coat on it)
		"brass": return RM._paint(Color.WHITE, 0.24, 0.45)     # (more metal than this only mirrors the sky)
		"silver": return RM._paint(Color.WHITE, 0.2, 0.6)
		"iron": return RM._paint(Color.WHITE, 0.5, 0.55)
		"paint": return RM._paint(Color.WHITE, 0.4, 0.0)
		"cloth": return CP._vmat("cloth", 0.95)
		"led": return led_material()                          # (band_synth.gd: lit, and flashed by band_player.gd)
	return CP._vmat("", 0.85)                                  # "matte": skins, felt, keys


# The synth's lights: they glow softly by themselves; band_player.gd gives a playing one its own copy and sets
# `pulse` (1 on a note, dying away) and `note_i` (which note of the loop it is on). A vertex alpha under 1 marks
# a step light, its place in the row being alpha * 32: the one the count has reached lights up.
static var _led: ShaderMaterial
static func led_material() -> ShaderMaterial:
	if _led == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
uniform float pulse = 0.0;
uniform float note_i = -1.0;
varying float glow;
void vertex() {
	float idx = floor(COLOR.a * 32.0 + 0.5);
	float on_step = (COLOR.a < 0.99 && note_i >= 0.0 && abs(mod(note_i, 16.0) - idx) < 0.5) ? 1.0 : 0.0;
	glow = 0.6 + 0.8 * pulse + 2.4 * on_step;
}
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = c * 0.3;
	ROUGHNESS = 0.35;
	EMISSION = c * glow;
}
"""
		_led = ShaderMaterial.new()
		_led.shader = sh
	return _led


# Build `id` into root: one mesh a bucket, stood on the ground and centred.
static func fill(root: Node3D, id: String) -> void:
	var made: Array = RM._cached("band_" + id, func() -> Array:
		if id in B18.BAND:
			return B18.band(id)
		var k := {}
		_compose(k, id)
		var out := []
		var box := AABB()
		var first := true
		for m: String in k:
			if m.begins_with("@"):
				continue
			var mesh: Mesh = B18.end(k[m])
			if mesh.get_surface_count() == 0:
				continue
			box = mesh.get_aabb() if first else box.merge(mesh.get_aabb())
			first = false
			out.append([m, mesh])
		var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		out.append(["@", shift, k.get("@piv", {}), k.get("@notes", box.get_center() + Vector3.UP * box.size.y * 0.5)])
		return out)
	var last: Array = made[made.size() - 1]
	var shift: Vector3 = last[1]
	for e in made:
		if str(e[0]) == "@":
			continue
		var bucket: String = e[0]
		var mi := RM._put(root, e[1], _mat(bucket.get_slice("|", 1)))
		mi.name = "m_%s__%s" % [bucket.get_slice("|", 0), bucket.get_slice("|", 1)]
		mi.position = shift
		if B18.owns(bucket.get_slice("|", 1)):
			B18.dress(mi)
	var pivots := {}
	for part: String in last[2]:
		pivots[part] = (last[2][part] as Vector3) + shift
	root.set_meta("band_parts", pivots)
	root.set_meta("band_notes", (last[3] as Vector3) + shift)


# A copy of everything in `sub`, turned and moved by xf, added to k (hinges and all).
static func _place(k: Dictionary, sub: Dictionary, xf: Transform3D) -> void:
	for m: String in sub:
		if m == "@piv":
			var pv: Dictionary = k.get("@piv", {})
			for part: String in sub[m]:
				pv[part] = xf * (sub[m][part] as Vector3)
			k["@piv"] = pv
		elif m == "@notes":
			k[m] = xf * (sub[m] as Vector3)
		elif not m.begins_with("@"):
			_copy(_s(k, m), sub[m], xf)


static func _copy(dst: SurfaceTool, src: SurfaceTool, xf: Transform3D) -> void:
	var arr := src.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var groups = arr[Mesh.ARRAY_TEX_UV2]
	for i in verts.size():
		var g := int(groups[i].x) if groups != null else 0
		dst.set_smooth_group(g)
		dst.set_uv2(Vector2(g, 0))
		dst.set_color(cols[i])
		dst.add_vertex(xf * verts[i])
	P.grp0(dst)


static func _hinge(k: Dictionary, part: String, at: Vector3) -> void:
	var pv: Dictionary = k.get("@piv", {})
	pv[part] = at
	k["@piv"] = pv


# Standing at `at` with its own up along `dir`.
static func _aim(dir: Vector3, at := Vector3.ZERO) -> Transform3D:
	var y := dir.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


# Turned on a lathe whose axis runs from `at` along `dir`.
static func _turn(st: SurfaceTool, prof: Array, at: Vector3, dir: Vector3, n := 0, squash := Vector2.ONE) -> void:
	P.into(st, _aim(dir, at), func(t: SurfaceTool): P.lathe(t, prof, Vector3.ZERO, n, squash))


# A rod with flat ends from a to b.
static func _rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 0) -> void:
	var l := a.distance_to(b)
	_turn(st, [[0.0, 0.0, col.darkened(0.1)], [r, 0.0, col], [r, l, col.darkened(0.06)], [0.0, l]], a, b - a, n if n > 0 else maxi(8, P.sides(r)))


# A bent pipe through pts: r is one radius or one for each point.
static func _pipe(st: SurfaceTool, pts: Array, r: Variant, col: Color, n := 0) -> void:
	var radii := []
	var widest := 0.0
	for i in pts.size():
		var ri: float = float(r[i]) if r is Array else float(r)
		radii.append(ri)
		widest = maxf(widest, ri)
	CP._tube(st, pts, radii, col, n if n > 0 else maxi(6, P.sides(widest)))


static func _ball(st: SurfaceTool, c: Vector3, r: float, col: Color, n := 0, lat := 6) -> void:
	var prof := []
	for i in lat + 1:
		var a := PI * i / lat
		prof.append([sin(a) * r, -cos(a) * r, col])
	P.lathe(st, prof, c, n if n > 0 else maxi(8, P.sides(r)))


# A tapering board from a to b: half its width and half its thickness at each end, its width lying along `wide`.
static func _board(st: SurfaceTool, a: Vector3, ha: Vector2, b: Vector3, hb: Vector2, col: Color, wide := Vector3.RIGHT) -> void:
	var along := (b - a).normalized()
	var w := (wide - along * wide.dot(along)).normalized()
	var t := along.cross(w)
	var ra := [a - w * ha.x - t * ha.y, a + w * ha.x - t * ha.y, a + w * ha.x + t * ha.y, a - w * ha.x + t * ha.y]
	var rb := [b - w * hb.x - t * hb.y, b + w * hb.x - t * hb.y, b + w * hb.x + t * hb.y, b - w * hb.x + t * hb.y]
	var mid := (a + b) * 0.5
	for j in 4:
		P.grp(st)
		var q := [ra[j], ra[(j + 1) % 4], rb[(j + 1) % 4], rb[j]]
		CP._quad(st, q[0], q[1], q[2], q[3], col.darkened(0.04 * (j % 2)), ((q[0] as Vector3) + (q[2] as Vector3)) * 0.5 - mid)
	P.grp(st)
	CP._quad(st, ra[0], ra[1], ra[2], ra[3], col.darkened(0.08), -along)
	P.grp(st)
	CP._quad(st, rb[0], rb[1], rb[2], rb[3], col.darkened(0.08), along)
	P.grp0(st)


# Rings of points joined into a skin, each band between two rings its own crisp facet (a bellows' folds).
static func _loft(st: SurfaceTool, rings: Array, cols: Array) -> void:
	for i in rings.size() - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var c := Vector3.ZERO
		for p: Vector3 in r0:
			c += p
		for p: Vector3 in r1:
			c += p
		c /= r0.size() + r1.size()
		P.grp(st)
		for j in r0.size():
			var a: Vector3 = r0[j]
			var b: Vector3 = r0[(j + 1) % r0.size()]
			var d: Vector3 = r1[j]
			var e: Vector3 = r1[(j + 1) % r1.size()]
			CP._quad(st, a, b, e, d, cols[i % cols.size()], (a + e) * 0.5 - c)
	P.grp0(st)


# The outline of a waisted body (a guitar, a fiddle) standing on y = 0, L tall: half as wide as w0 low down and
# w1 up top, pinched by `pinch` at `at` (0..1 up it). Round the right side and back down the left.
static func _peanut(L: float, w0: float, w1: float, pinch: float, at: float, wide: float, full := 0.42, n := 24) -> Array:
	var right := []
	for i in n + 1:
		var u := 0.5 - 0.5 * cos(PI * i / n)
		var w := lerpf(w0, w1, smoothstep(0.3, 0.8, u)) * pow(sin(PI * u), full) * (1.0 - pinch * exp(-pow((u - at) / wide, 2.0)))
		right.append(Vector2(w, u * L))
	var out := right.duplicate()
	for i in range(n - 1, 0, -1):
		out.append(Vector2(-right[i].x, right[i].y))
	return out


# A flat-sided body cut to an outline in the xy plane, its back at z0 and its top at z1, both swelling by
# `arch` toward `cen`.
static func _hull(st: SurfaceTool, pts: Array, cen: Vector2, z0: float, z1: float, arch: float, top: Color, side: Color, back: Color) -> void:
	var n := pts.size()
	P.grp(st)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var m := (a + b) * 0.5 - cen
		CP._quad(st, Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1), side, Vector3(m.x, m.y, 0.0))
	for face in [[z1, arch, top, 1.0], [z0, -arch * 0.6, back, -1.0]]:
		var z: float = face[0]
		var up: float = face[1]
		var col: Color = face[2]
		var out := Vector3(0.0, 0.0, face[3])
		P.grp(st)
		for i in n:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % n]
			var ai := cen + (a - cen) * 0.55
			var bi := cen + (b - cen) * 0.55
			CP._quad(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(bi.x, bi.y, z + up * 0.8), Vector3(ai.x, ai.y, z + up * 0.8), col, out)
			CP._tri(st, Vector3(ai.x, ai.y, z + up * 0.8), Vector3(bi.x, bi.y, z + up * 0.8), Vector3(cen.x, cen.y, z + up), col, out)
	P.grp0(st)


# A line inlaid round a body's top, a little in from its edge.
static func _inlay(st: SurfaceTool, pts: Array, cen: Vector2, z: float, inset: float, r: float, col: Color) -> void:
	var loop := []
	for p: Vector2 in pts:
		var q := cen + (p - cen) * inset
		loop.append(Vector3(q.x, q.y, z))
	loop.append(loop[0])
	_pipe(st, loop, r, col, 4)


# ---------------------------------------------------------------- strings

# A fiddle (s = 1: 60 cm) or, much bigger and deeper, a double bass. Standing: its back at z = 0, its top
# facing +z, the bottom of its body at y = 0.
static func g_viol(k: Dictionary, s: float, bass: bool, col: Color) -> void:
	var L := 0.355 * s
	var depth := (0.058 if bass else 0.034) * s
	var arch := 0.011 * s
	var top := depth + arch
	var yn := L + 0.13 * s   # the nut
	var pts := _peanut(L, 0.122 * s, 0.108 * s, 0.4, 0.56, 0.1)
	var cen := Vector2(0.0, L * 0.56)
	var wood := _s(k, "varnish")
	var dark := _s(k, "paint")
	_hull(wood, pts, cen, 0.0, depth, arch, col, col.darkened(0.32), col.darkened(0.2))
	_inlay(dark, pts, cen, depth + arch * 0.12, 0.93, 0.0012 * s, EBONY)
	for sx: float in [-1.0, 1.0]:   # the f-holes
		var f := []
		var fr := []
		for i in 9:
			var u := i / 8.0
			f.append(Vector3(sx * (0.044 + 0.007 * sin(TAU * u)) * s, L * (0.44 + 0.24 * u), depth + arch * 0.6))
			fr.append((0.0038 if i == 0 or i == 8 else 0.0023) * s)
		CP._tube(dark, f, fr, EBONY, 6)
	# neck, fingerboard, pegbox, scroll
	_board(wood, Vector3(0, yn, depth - 0.003 * s), Vector2(0.0115 * s, 0.0105 * s), Vector3(0, L - 0.012 * s, depth + 0.004 * s), Vector2(0.016 * s, 0.014 * s), col.darkened(0.12))
	P.sb(wood, Vector3(0, L - 0.004 * s, depth * 0.5), Vector3(0.03 * s, 0.03 * s, depth * 0.96), 0.006 * s, col.darkened(0.25), Basis(), 2)
	_board(dark, Vector3(0, yn, depth + 0.0105 * s), Vector2(0.012 * s, 0.003 * s), Vector3(0, L * 0.6, top + 0.016 * s), Vector2(0.021 * s, 0.0035 * s), EBONY)
	P.hbox(dark, Vector3(0, yn + 0.001 * s, depth + 0.0135 * s), Vector3(0.025 * s, 0.004 * s, 0.004 * s), IVORY)
	P.sb(wood, Vector3(0, yn + 0.043 * s, depth - 0.008 * s), Vector3(0.027 * s, 0.085 * s, 0.026 * s), 0.008 * s, col.darkened(0.14), Basis(), 2)
	_scroll(wood, Vector3(0, yn + 0.086 * s, depth - 0.008 * s), 0.019 * s, col.darkened(0.14))
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		_turn(dark, [[0.0036 * s, 0.0, EBONY], [0.0036 * s, 0.016 * s], [0.009 * s, 0.022 * s], [0.0115 * s, 0.032 * s], [0.007 * s, 0.041 * s], [0.0, 0.043 * s]],
				Vector3(side * 0.0125 * s, yn + (0.018 + 0.017 * i) * s, depth - 0.008 * s), X * side, 8, Vector2(0.4, 1.0))
	# tailpiece, bridge, the button at the bottom
	_board(dark, Vector3(0, 0.03 * s, top + 0.012 * s), Vector2(0.007 * s, 0.003 * s), Vector3(0, 0.135 * s, top + 0.02 * s), Vector2(0.021 * s, 0.003 * s), EBONY)
	var zb := top - arch * 0.1 + 0.033 * s
	P.hbox(_s(k, "matte"), Vector3(0, L * 0.55, zb - 0.017 * s), Vector3(0.043 * s, 0.0045 * s, 0.034 * s), MAPLE)
	_turn(dark, [[0.0, 0.0, EBONY], [0.006 * s, 0.001 * s], [0.007 * s, 0.008 * s], [0.0, 0.011 * s]], Vector3(0, 0.003 * s, depth * 0.5), -Y, 8)
	if bass:   # it stands on a spike
		_rod(_s(k, "iron"), Vector3(0, -0.055 * s, depth * 0.5), Vector3(0, 0.0, depth * 0.5), 0.0032 * s, CHROME)
		_ball(dark, Vector3(0, -0.055 * s, depth * 0.5), 0.006 * s, EBONY, 8, 4)
	else:      # a chin rest
		P.into(dark, Transform3D(Basis(X, PI * 0.5), Vector3(-0.06 * s, 0.045 * s, depth + arch * 0.25)), func(t: SurfaceTool): P.blob(t, Vector3.ZERO, Vector3(0.04 * s, 0.011 * s, 0.032 * s), EBONY, 0.0, 0.0, Color(-1, 0, 0), 5))
	var strings := _s(k, "strings|silver")
	for i in 4:
		var fx := i - 1.5
		var r := (0.00125 - 0.00018 * i) * s
		CP._tube(strings, [Vector3(fx * 0.0095 * s, 0.135 * s, top + 0.0225 * s), Vector3(fx * 0.0115 * s, L * 0.55, zb + 0.0005 * s), Vector3(fx * 0.0058 * s, yn, depth + 0.0162 * s),
				Vector3(fx * 0.004 * s, yn + (0.022 + 0.012 * i) * s, depth + 0.003 * s)], [r, r, r, r], SILVER, 5)
	_hinge(k, "strings", Vector3(0, L * 0.55, zb))
	k["@notes"] = Vector3(0.0, L * 0.6, top + 0.05 * s)


# The curl at the top of a fiddle's neck: a spiral in the side view, rising, curling forward and in.
static func _scroll(st: SurfaceTool, at: Vector3, r: float, col: Color) -> void:
	var c := at + Vector3(0.0, r * 0.55, r * 0.45)
	var pts := []
	var radii := []
	for i in 17:
		var th := -0.7 + i * 0.48
		var rho := r * (1.3 - 1.05 * i / 16.0)
		pts.append(c + Vector3(0.0, sin(th), -cos(th)) * rho)
		radii.append(r * lerpf(0.58, 0.3, i / 16.0))
	CP._tube(st, pts, radii, col, 8)
	_rod(st, c - X * r * 0.75, c + X * r * 0.75, r * 0.3, col.darkened(0.1), 8)


# A fiddle's bow lying along +x from its frog at the origin, hair down (y = 0).
static func g_bow(k: Dictionary, s: float) -> void:
	var l := 0.74 * s
	var stick := _s(k, "bow|varnish")
	var dark := _s(k, "bow|paint")
	_pipe(stick, [Vector3(-0.02 * s, 0.021 * s, 0), Vector3(l * 0.3, 0.014 * s, 0), Vector3(l * 0.7, 0.011 * s, 0), Vector3(l - 0.01 * s, 0.017 * s, 0), Vector3(l, 0.012 * s, 0)],
			[0.0042 * s, 0.0042 * s, 0.0036 * s, 0.003 * s, 0.0026 * s], Color(0.36, 0.13, 0.07), 6)
	P.sb(dark, Vector3(0.03 * s, 0.01 * s, 0), Vector3(0.048 * s, 0.02 * s, 0.013 * s), 0.004 * s, EBONY, Basis(), 2)
	P.hbox(dark, Vector3(l - 0.006 * s, 0.008 * s, 0), Vector3(0.014 * s, 0.016 * s, 0.009 * s), IVORY)
	P.hbox(_s(k, "bow|matte"), Vector3(l * 0.5 + 0.022 * s, 0.0012 * s, 0), Vector3(l - 0.06 * s, 0.0016 * s, 0.01 * s), CREAM)
	_rod(_s(k, "bow|silver"), Vector3(-0.036 * s, 0.021 * s, 0), Vector3(-0.02 * s, 0.021 * s, 0), 0.0055 * s, SILVER, 8)


# An acoustic guitar, standing as the fiddle does.
static func g_guitar(k: Dictionary) -> void:
	var L := 0.5
	var depth := 0.1
	var top := depth + 0.004
	var yn := 0.825           # the nut; the saddle is 65 cm below it
	var ys := yn - 0.65
	var pts := _peanut(L, 0.213, 0.172, 0.24, 0.6, 0.12)
	var cen := Vector2(0.0, L * 0.6)
	var wood := _s(k, "varnish")
	var dark := _s(k, "paint")
	var metal := _s(k, "silver")
	_hull(wood, pts, cen, 0.0, depth, 0.004, SPRUCE, MAHOG, MAHOG.darkened(0.12))
	_inlay(dark, pts, cen, depth + 0.0006, 0.985, 0.0028, CREAM)
	# the sound hole and its rosette
	_turn(dark, [[0.064, 0.0003, MAHOG], [0.06, 0.0003, CREAM], [0.056, 0.0004, MAHOG], [0.052, 0.0004, EBONY.lightened(0.02)], [0.0, 0.0005]], Vector3(0, 0.345, top), Z, 28)
	# bridge and saddle
	P.sb(dark, Vector3(0, ys - 0.004, top + 0.004), Vector3(0.17, 0.032, 0.011), 0.004, ROSE, Basis(), 2)
	P.hbox(dark, Vector3(0, ys, top + 0.011), Vector3(0.078, 0.004, 0.005), IVORY)
	# neck, heel, fingerboard, frets
	_board(wood, Vector3(0, yn, depth - 0.0055), Vector2(0.021, 0.011), Vector3(0, L - 0.012, depth - 0.008), Vector2(0.028, 0.0135), MAHOG)
	P.sb(wood, Vector3(0, L + 0.012, depth * 0.5), Vector3(0.05, 0.05, depth * 0.96), 0.012, MAHOG, Basis(), 2)
	_board(dark, Vector3(0, yn, depth + 0.0085), Vector2(0.022, 0.003), Vector3(0, 0.4, top + 0.005), Vector2(0.0295, 0.003), ROSE.darkened(0.25))
	P.hbox(dark, Vector3(0, yn + 0.002, depth + 0.0125), Vector3(0.045, 0.005, 0.0055), IVORY)
	for n in range(1, 19):
		var d := 0.65 * (1.0 - pow(2.0, -n / 12.0))
		var u := d / (yn - 0.4)
		P.hbox(metal, Vector3(0, yn - d, lerpf(depth + 0.0118, top + 0.0083, u)), Vector3(lerpf(0.044, 0.059, u), 0.0022, 0.0016), SILVER)
		if n in [3, 5, 7, 9, 12, 15]:
			var dm := 0.65 * (1.0 - pow(2.0, -(n - 0.5) / 12.0))
			P.hbox(dark, Vector3(0, yn - dm, lerpf(depth + 0.0116, top + 0.0081, dm / (yn - 0.4))), Vector3(0.007, 0.007, 0.0006), IVORY)
	# the head, leaning back, three tuners a side
	var lean := Basis(X, -0.22)
	var hc := Vector3(0, yn + 0.004, depth - 0.006)   # where the head starts
	P.sb(wood, hc + lean * Vector3(0, 0.088, -0.005), Vector3(0.074, 0.18, 0.017), 0.006, MAHOG.darkened(0.3), lean, 2)
	var strings := _s(k, "strings|silver")
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		var row := i if i < 3 else 5 - i
		var post := hc + lean * Vector3(side * 0.022, 0.04 + 0.045 * row, 0.0035)
		_rod(metal, post, post + lean * Vector3(0, 0, 0.014), 0.0032, SILVER, 8)
		_turn(dark, [[0.0025, 0.0, SILVER], [0.0025, 0.012], [0.007, 0.015, IVORY], [0.009, 0.024], [0.006, 0.03], [0.0, 0.031]], post + lean * Vector3(side * 0.015, 0, -0.008), lean * (X * side), 8, Vector2(0.45, 1.0))
		var fx := i - 2.5
		var r := 0.0012 - 0.00011 * i
		CP._tube(strings, [Vector3(fx * 0.0108, ys, top + 0.0138), Vector3(fx * 0.0075, yn + 0.002, depth + 0.0156), post + lean * Vector3(0, 0, 0.01)], [r, r, r], SILVER if i > 2 else BRASS, 5)
	_hinge(k, "strings", Vector3(0, 0.4, top + 0.014))
	k["@notes"] = Vector3(0.0, 0.345, top + 0.03)


# A folding stand for it: a tripod, two arms under the body, a rest behind it.
static func g_guitar_stand(k: Dictionary) -> void:
	var iron := _s(k, "iron")
	var hub := Vector3(0, 0.17, -0.1)
	for foot: Vector3 in [Vector3(-0.19, 0.012, 0.06), Vector3(0.19, 0.012, 0.06), Vector3(0, 0.012, -0.3)]:
		_pipe(iron, [hub, foot], 0.008, IRON, 8)
		_ball(iron, foot, 0.012, EBONY, 8, 4)
	_rod(iron, hub + Vector3(0, -0.03, 0), Vector3(0, 0.54, -0.135), 0.009, IRON, 8)
	P.sb(_s(k, "matte"), Vector3(0, 0.53, -0.118), Vector3(0.09, 0.05, 0.02), 0.008, EBONY.lightened(0.05), Basis(), 2)
	for sx: float in [-1.0, 1.0]:
		_pipe(iron, [hub + Vector3(0, -0.01, 0), Vector3(sx * 0.085, 0.062, -0.04), Vector3(sx * 0.09, 0.05, 0.11), Vector3(sx * 0.09, 0.095, 0.128)], 0.007, IRON, 8)
		_ball(_s(k, "matte"), Vector3(sx * 0.09, 0.098, 0.128), 0.011, EBONY.lightened(0.05), 8, 4)


# ---------------------------------------------------------------- brass

# A valve: its casing from a to b, caps at both ends, and the button on its stem (its own part, so it can be
# pressed).
static func _valve(k: Dictionary, part: String, a: Vector3, b: Vector3, r: float) -> void:
	var brass := _s(k, "horn|brass")
	var dir := (b - a).normalized()
	_rod(brass, a, b, r, BRASS, 12)
	_rod(_s(k, "horn|silver"), b, b + dir * r * 0.7, r * 1.12, SILVER, 12)
	_rod(_s(k, "horn|silver"), a - dir * r * 0.6, a, r * 1.1, SILVER, 12)
	_rod(_s(k, part + "|silver"), b + dir * r * 0.7, b + dir * r * 2.4, r * 0.24, SILVER, 6)
	_turn(_s(k, part + "|paint"), [[0.0, 0.0, IVORY.darkened(0.1)], [r * 0.78, 0.0, IVORY], [r * 0.8, r * 0.3], [r * 0.6, r * 0.42], [0.0, r * 0.45]], b + dir * r * 2.4, dir, 10)
	_hinge(k, part, b + dir * r * 2.4)


static func _mouthpiece(st: SurfaceTool, at: Vector3, dir: Vector3, r: float) -> void:
	_turn(st, [[r * 0.42, 0.0, SILVER], [r * 0.45, r * 3.6], [r * 0.7, r * 4.6], [r, r * 5.8], [r * 1.04, r * 6.4], [r * 0.86, r * 6.6, SILVER.darkened(0.2)], [r * 0.4, r * 5.8], [0.0, r * 5.4]], at, dir, 12)


# A trumpet, its bell toward +x, its valves standing up (y).
static func g_trumpet(k: Dictionary) -> void:
	var br := _s(k, "horn|brass")
	# the bell, flaring from the back bow
	_turn(br, [[0.0085, 0.0, BRASS], [0.0095, 0.26], [0.012, 0.32], [0.017, 0.37], [0.026, 0.41], [0.04, 0.44], [0.054, 0.455], [0.063, 0.46], [0.064, 0.462],
			[0.058, 0.457, BRASS_D], [0.038, 0.435], [0.022, 0.4], [0.012, 0.35], [0.0, 0.34]], Vector3(-0.16, 0.045, 0), X, 22)
	var bow := P.arc(Vector3(-0.16, 0, 0), Y, -X, 0.045, 0.0, PI, 10)
	bow.append(Vector3(-0.06, -0.045, 0.008))
	_pipe(br, bow, 0.0078, BRASS, 8)
	# the leadpipe: along the top beside the bell, round the front bow, back to the valves
	var lead := [Vector3(-0.22, 0.045, 0.03), Vector3(0.14, 0.045, 0.03)]
	lead.append_array(P.arc(Vector3(0.14, 0, 0.03), Y, X, 0.045, 0.0, PI, 10).slice(1))
	lead.append(Vector3(0.03, -0.045, 0.022))
	_pipe(br, lead, 0.0062, BRASS, 8)
	_rod(_s(k, "horn|silver"), Vector3(-0.235, 0.045, 0.03), Vector3(-0.19, 0.045, 0.03), 0.0078, SILVER, 8)
	_mouthpiece(_s(k, "horn|silver"), Vector3(-0.225, 0.045, 0.03), -X, 0.0135)
	for i in 3:
		var x := -0.06 + 0.04 * i
		_valve(k, "valve%d" % (i + 1), Vector3(x, -0.075, 0.016), Vector3(x, 0.062, 0.016), 0.0108)
	# the three valve slides
	var first := [Vector3(-0.062, 0.012, 0.004)]
	first.append_array(P.arc(Vector3(-0.115, 0.0, 0.004), Y, -X, 0.012, 0.0, PI, 6))
	first.append(Vector3(-0.062, -0.012, 0.004))
	_pipe(br, first, 0.005, BRASS, 6)
	var third := [Vector3(0.022, -0.004, 0.006)]
	third.append_array(P.arc(Vector3(0.1, -0.017, 0.006), Y, X, 0.013, 0.0, PI, 6))
	third.append(Vector3(0.022, -0.03, 0.006))
	_pipe(br, third, 0.005, BRASS, 6)
	var second := [Vector3(-0.02, 0.008, 0.012)]
	second.append_array(P.arc(Vector3(-0.02, -0.002, -0.014), Y, -Z, 0.01, 0.0, PI, 5))
	second.append(Vector3(-0.02, -0.012, 0.012))
	_pipe(br, second, 0.0048, BRASS, 6)
	for x: float in [-0.13, 0.09]:   # braces between the bell and the leadpipe
		_rod(br, Vector3(x, 0.045, 0.0), Vector3(x, 0.045, 0.03), 0.0025, BRASS_D, 6)
	_pipe(br, [Vector3(0.03, 0.03, 0.032), Vector3(0.036, 0.045, 0.044), Vector3(0.03, 0.058, 0.032)], 0.0022, BRASS_D, 5)   # the finger hook
	_hinge(k, "horn", Vector3(0.0, 0.0, 0.015))
	k["@notes"] = Vector3(0.3, 0.045, 0.0)


# A tuba standing on its bottom bow, bell up: the big oval of its body in the xy plane, the valves in front.
static func g_tuba(k: Dictionary) -> void:
	var br := _s(k, "horn|brass")
	P.lathe(br, [[0.07, 0.0, BRASS], [0.074, 0.12], [0.084, 0.2], [0.103, 0.27], [0.137, 0.33], [0.176, 0.365], [0.198, 0.38], [0.204, 0.384],
			[0.193, 0.378, BRASS_D], [0.138, 0.325], [0.1, 0.255], [0.08, 0.18], [0.0, 0.15]], Vector3(0.11, 0.62, 0), 30)
	var pts := [Vector3(0.11, 0.64, 0), Vector3(0.11, 0.45, 0), Vector3(0.11, 0.26, 0)]
	var rr := [0.07, 0.067, 0.063]
	var low := P.arc(Vector3(-0.04, 0.26, 0), X, Y, 0.15, 0.0, -PI, 12)
	for i in range(1, low.size()):
		pts.append(low[i])
		rr.append(lerpf(0.063, 0.05, float(i) / (low.size() - 1)))
	pts.append_array([Vector3(-0.19, 0.42, 0), Vector3(-0.19, 0.6, 0)])
	rr.append_array([0.046, 0.04])
	var high := P.arc(Vector3(-0.11, 0.6, 0), X, Y, 0.08, PI, 0.0, 10)
	for i in range(1, high.size()):
		pts.append(high[i])
		rr.append(lerpf(0.04, 0.03, float(i) / (high.size() - 1)))
	pts.append(Vector3(-0.03, 0.47, 0.02))
	rr.append(0.025)
	CP._tube(br, pts, rr, BRASS, 16)
	# the inner coil, in front of the body
	var coil := []
	for q: Vector2 in P.round_rect(0.17, 0.3, 0.055, 5):
		coil.append(Vector3(-0.04 + q.x, 0.41 + q.y, 0.072))
	coil.append(coil[0])
	_pipe(br, coil, 0.017, BRASS, 10)
	for i in 3:
		var x := -0.085 + 0.045 * i
		_valve(k, "valve%d" % (i + 1), Vector3(x, 0.33, 0.112), Vector3(x, 0.53, 0.112), 0.0185)
		var yb := 0.2 + 0.035 * i
		var slide := [Vector3(x - 0.011, 0.34, 0.112), Vector3(x - 0.011, yb, 0.112)]
		slide.append_array(P.arc(Vector3(x, yb, 0.112), X, Y, 0.011, PI, TAU, 6).slice(1))
		slide.append(Vector3(x + 0.011, 0.34, 0.112))
		_pipe(br, slide, 0.0075, BRASS, 8)
	_pipe(br, [Vector3(-0.115, 0.43, 0.105), Vector3(0.035, 0.43, 0.105)], 0.012, BRASS, 8)
	_pipe(br, [Vector3(0.035, 0.43, 0.105), Vector3(0.06, 0.43, 0.08), Vector3(0.075, 0.43, 0.04)], 0.012, BRASS, 8)
	# the leadpipe, round the side to the mouthpiece
	var lead := [Vector3(-0.115, 0.43, 0.105), Vector3(-0.15, 0.48, 0.115), Vector3(-0.2, 0.6, 0.105), Vector3(-0.235, 0.72, 0.085), Vector3(-0.245, 0.8, 0.06)]
	_pipe(br, lead, [0.011, 0.0095, 0.0085, 0.008, 0.008], BRASS, 8)
	_mouthpiece(_s(k, "horn|silver"), lead[4], (lead[4] as Vector3) - (lead[3] as Vector3), 0.02)
	for y: float in [0.34, 0.56]:   # stays between the two sides of the body
		_rod(br, Vector3(-0.15, y, 0), Vector3(0.05, y, 0), 0.006, BRASS_D, 8)
	_hinge(k, "horn", Vector3(-0.04, 0.05, 0.0))
	k["@notes"] = Vector3(0.11, 1.02, 0.0)


# ---------------------------------------------------------------- keys and reeds

# White keys in a row from a, each `step` along `along`, `size` (along, out, deep); black keys in twos and threes.
static func _keys(st: SurfaceTool, a: Vector3, along: Vector3, out: Vector3, n: int, step: float, size: Vector3, start := 0) -> void:
	var deep := along.cross(out).normalized()
	var bas := Basis(along, out, deep)
	for i in n:
		P.hbox(st, a + along * step * (i + 0.5) + out * size.y * 0.5, Vector3(size.x, size.y, size.z), IVORY.darkened(0.03 * (i % 2)), bas)
		if i < n - 1 and (i + start) % 7 in [0, 1, 3, 4, 5]:
			P.hbox(st, a + along * step * (i + 1.0) + out * size.y * 1.25 - deep * size.z * 0.2, Vector3(size.x * 0.55, size.y * 0.9, size.z * 0.6), EBONY, bas)


# A piano accordion sitting on its base: the keyboard side on the right (+x), the buttons on the left, the
# bellows between (their own part, and the button side another: it pumps).
static func g_accordion(k: Dictionary) -> void:
	var H := 0.4
	var D := 0.2
	var paint := _s(k, "paint")
	var matte := _s(k, "matte")
	P.sb(paint, Vector3(0.15, H * 0.5, 0), Vector3(0.08, H, D), 0.018, RED, Basis(), 3)
	# the grille over the reeds: a chrome plate with slots cut in it
	P.sb(_s(k, "silver"), Vector3(0.148, H * 0.5, D * 0.5), Vector3(0.052, H * 0.76, 0.006), 0.0025, CHROME, Basis(), 2)
	for i in 13:
		var slot := 0.034 if i % 4 != 0 else 0.022
		P.hbox(matte, Vector3(0.148, H * (0.17 + 0.055 * i), D * 0.5 + 0.0031), Vector3(slot, 0.008, 0.0006), EBONY)
	P.sb(paint, Vector3(0.219, H * 0.5, 0.05), Vector3(0.066, H * 0.94, 0.085), 0.012, EBONY.lightened(0.03), Basis(), 2)
	_keys(matte, Vector3(0.221, H * 0.05, 0.0925), Y, Z, 15, H * 0.06, Vector3(H * 0.055, 0.012, 0.056))
	# the button side
	var box2 := _s(k, "box2|paint")
	P.sb(box2, Vector3(-0.15, H * 0.5, 0), Vector3(0.08, H, D), 0.018, RED, Basis(), 3)
	var studs := _s(k, "box2|matte")
	for c in 4:
		for r in 12:
			_turn(studs, [[0.0052, 0.0, IVORY if (c + r) % 5 != 0 else EBONY], [0.0052, 0.004], [0.0, 0.0056]], Vector3(-0.174 + c * 0.016 + (r % 2) * 0.004, H * 0.14 + r * 0.025, D * 0.5 - 0.0005), Z, 8)
	P.hbox(_s(k, "box2|cloth"), Vector3(-0.1915, H * 0.5, 0.0), Vector3(0.004, H * 0.74, 0.05), EBONY.lightened(0.08))
	for y: float in [H * 0.13, H * 0.87]:
		P.hbox(_s(k, "box2|silver"), Vector3(-0.192, y, 0.0), Vector3(0.005, 0.012, 0.06), SILVER)
	# the bellows
	var rings := []
	var folds := 8
	for i in folds * 2 + 1:
		var x := 0.11 - 0.22 * i / (folds * 2.0)
		var grow := 0.97 if i % 2 == 1 else 0.86
		var ring := []
		for q: Vector2 in P.round_rect(D * grow, H * grow, 0.02, 3):
			ring.append(Vector3(x, H * 0.5 + q.y, q.x))
		rings.append(ring)
	_loft(_s(k, "bellows|cloth"), rings, [Color(0.09, 0.08, 0.08), Color(0.45, 0.1, 0.1)])
	for x: float in [0.106, -0.106]:   # the frames the bellows are tacked to
		var frame := []
		for q: Vector2 in P.round_rect(D * 0.99, H * 0.99, 0.02, 3):
			frame.append(Vector3(x, H * 0.5 + q.y, q.x))
		frame.append(frame[0])
		_pipe(_s(k, "silver" if x > 0.0 else "box2|silver"), frame, 0.004, SILVER, 4)
	_hinge(k, "bellows", Vector3(0.11, H * 0.5, 0.0))
	_hinge(k, "box2", Vector3(-0.11, H * 0.5, 0.0))
	k["@notes"] = Vector3(0.0, H + 0.03, 0.0)


# A little pipe organ: a case with a keyboard, a row of tin pipes above it between two posts.
static func g_organ(k: Dictionary) -> void:
	var wood := _s(k, "wood")
	var matte := _s(k, "matte")
	var W := 0.86
	P.hbox(wood, Vector3(0, 0.03, 0), Vector3(W + 0.04, 0.06, 0.44), OAK_D)
	P.hbox(wood, Vector3(0, 0.39, 0), Vector3(W, 0.66, 0.4), OAK)
	for x: float in [-0.28, 0.0, 0.28]:
		P.hbox(wood, Vector3(x, 0.32, 0.2005), Vector3(0.22, 0.4, 0.004), OAK_D)
		P.hbox(wood, Vector3(x, 0.32, 0.203), Vector3(0.17, 0.35, 0.004), OAK.lightened(0.04))
	P.hbox(wood, Vector3(0, 0.74, 0.01), Vector3(W + 0.06, 0.04, 0.46), OAK_D)
	# the keyboard on its shelf, a cheek at each end, stop knobs beside it
	P.hbox(wood, Vector3(0, 0.615, 0.265), Vector3(0.7, 0.03, 0.13), OAK_D)
	_keys(matte, Vector3(-0.3, 0.63, 0.268), X, Y, 22, 0.6 / 22.0, Vector3(0.025, 0.012, 0.1), 0)
	for sx: float in [-1.0, 1.0]:
		P.hbox(wood, Vector3(sx * 0.327, 0.645, 0.265), Vector3(0.046, 0.03, 0.13), OAK)
		for j in 3:
			_turn(matte, [[0.006, 0.0, EBONY], [0.006, 0.016], [0.013, 0.018, IVORY], [0.014, 0.026], [0.0, 0.03]], Vector3(sx * 0.385, 0.56 + j * 0.045, 0.2), Z, 10)
	# the posts, the board behind the pipes, the pipes
	for sx: float in [-1.0, 1.0]:
		P.hbox(wood, Vector3(sx * 0.4, 1.06, -0.02), Vector3(0.07, 0.6, 0.3), OAK)
		P.hbox(wood, Vector3(sx * 0.4, 1.37, -0.02), Vector3(0.09, 0.025, 0.32), OAK_D)
		for j in 4:   # a pointed cap
			var c0 := Vector3(sx * 0.4, 1.3825, -0.02)
			var q0 := Vector3(0.045 if j in [0, 3] else -0.045, 0.0, 0.16 if j < 2 else -0.16)
			var q1 := Vector3(0.045 if j in [2, 3] else -0.045, 0.0, 0.16 if j in [3, 0] else -0.16)
			P.grp(wood)
			CP._tri(wood, c0 + q0, c0 + q1, c0 + Vector3(0, 0.1, 0), OAK_D.lightened(0.05 * (j % 2)), q0 + q1 + Vector3(0, 0.05, 0))
		P.grp0(wood)
	P.hbox(wood, Vector3(0, 1.02, -0.15), Vector3(0.74, 0.52, 0.03), OAK_D.darkened(0.25))
	var pipes := _s(k, "pipes|silver")
	for i in 11:
		var off := absf(i - 5.0)
		var h := 0.66 - 0.062 * off
		var r := 0.028 - 0.0022 * off
		var at := Vector3((i - 5) * 0.066, 0.76, 0.05)
		P.lathe(pipes, [[0.008, 0.0, TIN.darkened(0.08)], [r, 0.1, TIN], [r, h, TIN.darkened(0.1)], [r * 0.84, h, Color(0.12, 0.12, 0.13)], [r * 0.84, h - 0.06], [0.0, h - 0.06]], at, 14)
		P.hbox(pipes, at + Vector3(0, 0.118, r * 0.93), Vector3(r * 1.05, 0.011, 0.006), Color(0.1, 0.1, 0.11))
		P.hbox(pipes, at + Vector3(0, 0.14, r * 0.95), Vector3(r * 1.05, 0.03, 0.004), TIN.lightened(0.08), Basis(X, 0.12))
	_hinge(k, "pipes", Vector3(0, 0.76, 0.05))
	k["@notes"] = Vector3(0.0, 1.44, 0.05)


# ---------------------------------------------------------------- percussion

# A drumstick from its butt to its tip.
static func _stick(st: SurfaceTool, butt: Vector3, tip: Vector3, r := 0.0075) -> void:
	var l := butt.distance_to(tip)
	_turn(st, [[0.0, 0.0, MAPLE.darkened(0.1)], [r, 0.004, MAPLE], [r * 1.03, l * 0.35], [r * 0.58, l - 0.034], [r * 0.45, l - 0.018], [r * 0.72, l - 0.009], [0.0, l]], butt, tip - butt, 8)


# A mallet: a thin shaft and a wound head.
static func _mallet(k: Dictionary, part: String, butt: Vector3, head: Vector3, r: float, col: Color) -> void:
	_pipe(_s(k, part + "|varnish"), [butt, head], 0.0042, MAPLE, 6)
	_ball(_s(k, part + "|matte"), head, r, col, 10, 6)
	_hinge(k, part, butt)


static func g_xylophone(k: Dictionary) -> void:
	var bars := _s(k, "varnish")
	var dark := _s(k, "paint")
	var tubes := _s(k, "silver")
	var iron := _s(k, "iron")
	for i in 13:
		var x := (i - 6) * 0.064
		var l := 0.38 - 0.016 * i
		P.sb(bars, Vector3(x, 0.79, 0), Vector3(0.052, 0.02, l), 0.006, ROSE.lightened(0.05 * (i % 2)), Basis(), 2)
		for sz: float in [-1.0, 1.0]:
			_turn(dark, [[0.0042, 0.0005, EBONY], [0.0, 0.0006]], Vector3(x, 0.8, sz * l * 0.28), Y, 6)
		var tl := 0.36 - 0.02 * i   # its resonator, hung under it
		P.lathe(tubes, [[0.0, 0.0, CHROME.darkened(0.12)], [0.021, 0.0, CHROME], [0.021, tl, CHROME.darkened(0.1)], [0.0175, tl, Color(0.1, 0.1, 0.11)], [0.0175, tl - 0.03], [0.0, tl - 0.03]], Vector3(x, 0.755 - tl, 0), 12)
	for sz: float in [-1.0, 1.0]:   # the two rails the bars lie on, and the rail the tubes hang from
		_board(dark, Vector3(-0.43, 0.768, sz * 0.38 * 0.28), Vector2(0.011, 0.012), Vector3(0.43, 0.768, sz * 0.188 * 0.28), Vector2(0.011, 0.012), EBONY.lightened(0.05), Z)
	for sx: float in [-1.0, 1.0]:
		var half := 0.21 if sx < 0.0 else 0.12
		P.hbox(dark, Vector3(sx * 0.445, 0.765, 0), Vector3(0.022, 0.05, half * 2.0), EBONY.lightened(0.05))
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * 0.46, 0.03, sz * 0.22)
			_pipe(iron, [Vector3(sx * 0.445, 0.75, sz * (half - 0.02)), foot], 0.011, IRON, 8)
			_ball(iron, foot + Vector3(0, -0.006, 0), 0.024, EBONY.lightened(0.04), 10, 5)
		var bz := lerpf(half - 0.02, 0.22, 0.667)
		_pipe(iron, [Vector3(sx * 0.455, 0.27, -bz), Vector3(sx * 0.455, 0.27, bz)], 0.008, IRON, 8)
	_pipe(iron, [Vector3(-0.455, 0.27, 0), Vector3(0.455, 0.27, 0)], 0.008, IRON, 8)
	_mallet(k, "stick1", Vector3(-0.2, 0.868, 0.31), Vector3(-0.17, 0.822, 0.0), 0.018, RED)
	_mallet(k, "stick2", Vector3(0.16, 0.868, 0.31), Vector3(0.13, 0.822, 0.0), 0.018, RED)
	k["@notes"] = Vector3(0.0, 0.86, 0.0)


# A drum shell lying along `dir` from `at`: r across, d deep, hoops, heads and tension rods.
static func _drum(k: Dictionary, at: Vector3, dir: Vector3, r: float, d: float, col: Color, hoop: Color, hoop_bucket: String, lugs: int) -> void:
	var paint := _s(k, "paint")
	var metal := _s(k, "silver")
	var xf := _aim(dir, at)
	var n := P.sides(r)
	var hw := 0.012 if hoop_bucket == "silver" else 0.03
	P.into(paint, xf, func(t: SurfaceTool): P.lathe(t, [[r - 0.003, hw * 0.5, col], [r, hw], [r, d - hw], [r - 0.003, d - hw * 0.5]], Vector3.ZERO, n))
	var hs := _s(k, hoop_bucket)
	P.into(hs, xf, func(t: SurfaceTool): P.lathe(t, [[r - 0.003, -0.002, hoop], [r + 0.008, -0.004], [r + 0.011, hw * 0.3], [r + 0.01, hw], [r - 0.003, hw]], Vector3.ZERO, n))
	P.into(hs, xf, func(t: SurfaceTool): P.lathe(t, [[r - 0.003, d - hw, hoop], [r + 0.01, d - hw], [r + 0.011, d - hw * 0.3], [r + 0.008, d + 0.004], [r - 0.003, d + 0.002]], Vector3.ZERO, n))
	var skin := _s(k, "matte")
	P.into(skin, xf, func(t: SurfaceTool): P.lathe(t, [[0.0, -0.001, HEAD.darkened(0.1)], [r + 0.001, -0.001]], Vector3.ZERO, n))
	P.into(skin, xf, func(t: SurfaceTool): P.lathe(t, [[r + 0.001, d + 0.001, HEAD], [0.0, d + 0.001]], Vector3.ZERO, n))
	for j in lugs:
		var a := TAU * (j + 0.5) / lugs
		var out := xf.basis * Vector3(cos(a), 0.0, sin(a))
		var p0 := at + out * (r + 0.014)
		_rod(metal, p0 + xf.basis.y * -0.004, p0 + xf.basis.y * (d + 0.004), 0.003, CHROME, 6)
		P.sb(metal, at + out * (r + 0.006) + xf.basis.y * d * 0.5, Vector3(0.018, minf(0.05, d * 0.4), 0.018), 0.005, CHROME, Basis(xf.basis.y.cross(out), xf.basis.y, out), 2)
		for e: float in [0.0, 1.0]:
			P.hbox(metal, at + out * (r + 0.012) + xf.basis.y * (d * e + (0.004 if e > 0.5 else -0.004)), Vector3(0.012, 0.006, 0.014), CHROME, Basis(xf.basis.y.cross(out), xf.basis.y, out))


# A snare drum on its stand, two sticks ready over it.
static func g_snare(k: Dictionary) -> void:
	var metal := _s(k, "silver")
	var y0 := 0.53
	var y1 := 0.67
	for j in 3:
		var a := TAU * j / 3.0 + PI * 0.5
		var out := Vector3(cos(a), 0.0, sin(a))
		_pipe(metal, [Vector3(0, 0.27, 0) + out * 0.014, Vector3(0, 0.014, 0) + out * 0.21], 0.008, CHROME, 8)
		_pipe(metal, [Vector3(0, 0.1, 0) + out * 0.012, Vector3(0, 0.12, 0) + out * 0.11], 0.004, CHROME, 6)
		_ball(_s(k, "matte"), Vector3(0, 0.012, 0) + out * 0.21, 0.014, EBONY, 8, 4)
		_pipe(metal, [Vector3(0, 0.46, 0) + out * 0.012, Vector3(0, y0 - 0.02, 0) + out * 0.165, Vector3(0, y0 + 0.015, 0) + out * 0.195], 0.006, CHROME, 8)
		_ball(_s(k, "matte"), Vector3(0, y0 + 0.02, 0) + out * 0.196, 0.011, EBONY, 8, 4)
	_rod(metal, Vector3(0, 0.09, 0), Vector3(0, 0.42, 0), 0.013, CHROME, 12)
	_rod(metal, Vector3(0, 0.4, 0), Vector3(0, 0.48, 0), 0.0095, CHROME.lightened(0.1), 10)
	_rod(_s(k, "matte"), Vector3(0, 0.25, 0), Vector3(0, 0.29, 0), 0.019, EBONY, 12)
	_drum(k, Vector3(0, y0, 0), Y, 0.178, y1 - y0, RED, CHROME, "silver", 8)
	P.sb(metal, Vector3(0.186, (y0 + y1) * 0.5, 0), Vector3(0.016, 0.06, 0.04), 0.004, CHROME, Basis(), 2)   # the strainer
	var s1 := _s(k, "stick1|varnish")
	_stick(s1, Vector3(0.11, y1 + 0.055, 0.325), Vector3(0.03, y1 + 0.011, -0.03))
	_hinge(k, "stick1", Vector3(0.11, y1 + 0.055, 0.325))
	var s2 := _s(k, "stick2|varnish")
	_stick(s2, Vector3(-0.11, y1 + 0.055, 0.325), Vector3(-0.03, y1 + 0.011, -0.03))
	_hinge(k, "stick2", Vector3(-0.11, y1 + 0.055, 0.325))
	k["@notes"] = Vector3(0.0, y1 + 0.05, 0.0)


# A marching band's bass drum on its side, a cymbal bolted on top and a pedal's beater at its front head.
static func g_bassdrum(k: Dictionary) -> void:
	var R := 0.34
	var cy := R + 0.03
	var zf := 0.18
	var paint := _s(k, "paint")
	var metal := _s(k, "silver")
	var iron := _s(k, "iron")
	_drum(k, Vector3(0, cy, -zf), Z, R, zf * 2.0, RED, Color(0.2, 0.05, 0.05), "paint", 8)
	# the band's badge on the front head: a ring, two horns and a halo
	_turn(_s(k, "matte"), [[0.25, 0.0012, RED], [0.215, 0.0012]], Vector3(0, cy, zf + 0.001), Z, 36)
	var badge := _s(k, "matte")
	P.grp(badge)
	for sx: float in [-1.0, 1.0]:
		var base := Vector3(0, cy - 0.03, zf + 0.0028)
		CP._tri(badge, base + Vector3(sx * 0.02, -0.03, 0), base + Vector3(sx * 0.085, -0.035, 0), base + Vector3(sx * 0.1, 0.05, 0), RED, Z)
		CP._tri(badge, base + Vector3(sx * 0.02, -0.03, 0), base + Vector3(sx * 0.1, 0.05, 0), base + Vector3(sx * 0.055, 0.03, 0), RED, Z)
		CP._tri(badge, base + Vector3(sx * 0.055, 0.03, 0), base + Vector3(sx * 0.1, 0.05, 0), base + Vector3(sx * 0.07, 0.115, 0), RED, Z)
	P.grp0(badge)
	P.into(_s(k, "brass"), Transform3D(Basis(X, PI * 0.5).scaled(Vector3(1.0, 0.42, 1.0)), Vector3(0, cy + 0.125, zf + 0.004)), func(t: SurfaceTool): CP._ring(t, Vector3.ZERO, 0.062, 0.007, BRASS, 20, 6))
	# spurs to stop it rolling
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_pipe(iron, [Vector3(sx * 0.25, cy - 0.245, sz * 0.1), Vector3(sx * 0.345, 0.012, sz * 0.2)], 0.009, CHROME, 8)
			_ball(_s(k, "matte"), Vector3(sx * 0.345, 0.012, sz * 0.2), 0.014, EBONY, 8, 4)
	# the cymbal on its post
	P.sb(metal, Vector3(0, cy + R + 0.012, 0), Vector3(0.05, 0.026, 0.07), 0.006, CHROME, Basis(), 2)
	_rod(metal, Vector3(0, cy + R + 0.02, 0), Vector3(0, 0.93, 0), 0.0075, CHROME, 8)
	var cym := _s(k, "cymbal|brass")
	P.lathe(cym, [[0.0, 0.03, BRASS_D], [0.036, 0.027], [0.05, 0.016], [0.172, -0.004], [0.173, -0.002, BRASS], [0.05, 0.02], [0.036, 0.032, BRASS.lightened(0.1)], [0.0, 0.037]], Vector3(0, 0.9, 0), 26)
	_rod(metal, Vector3(0, 0.936, 0), Vector3(0, 0.955, 0), 0.012, CHROME, 8)
	_hinge(k, "cymbal", Vector3(0, 0.93, 0))
	# the pedal: a plate, two posts, the footboard, and the beater (its own part: it swings from the axle)
	P.hbox(iron, Vector3(0, 0.006, 0.39), Vector3(0.11, 0.012, 0.3), IRON)
	for sx: float in [-1.0, 1.0]:
		_rod(iron, Vector3(sx * 0.05, 0.01, 0.255), Vector3(sx * 0.05, 0.15, 0.255), 0.007, CHROME, 8)
	_rod(iron, Vector3(-0.058, 0.14, 0.255), Vector3(0.058, 0.14, 0.255), 0.005, CHROME, 8)
	_board(iron, Vector3(0, 0.02, 0.53), Vector2(0.036, 0.004), Vector3(0, 0.1, 0.29), Vector2(0.03, 0.004), CHROME.darkened(0.2))
	var beater := _s(k, "stick1|silver")
	_rod(beater, Vector3(0, 0.14, 0.255), Vector3(0, cy - 0.01, 0.208), 0.004, CHROME, 6)
	_rod(_s(k, "stick1|matte"), Vector3(0, cy - 0.01, zf + 0.005), Vector3(0, cy - 0.01, zf + 0.052), 0.032, CREAM, 14)
	_hinge(k, "stick1", Vector3(0, 0.14, 0.255))
	k["@notes"] = Vector3(0.0, 0.98, 0.0)


# A tambourine lying skin up: seven pairs of jingles in its hoop.
static func g_tambourine(k: Dictionary) -> void:
	var wood := _s(k, "shake|varnish")
	var r := 0.13
	P.lathe(wood, [[r - 0.008, 0.0, MAPLE.darkened(0.2)], [r, 0.0, MAPLE], [r, 0.054, MAPLE.darkened(0.08)], [r - 0.008, 0.054], [r - 0.008, 0.0]], Vector3.ZERO, 30)
	P.lathe(_s(k, "shake|matte"), [[r - 0.001, 0.0545, HEAD], [0.0, 0.0555]], Vector3.ZERO, 30)
	P.lathe(_s(k, "shake|matte"), [[0.0, 0.05, HEAD.darkened(0.2)], [r - 0.008, 0.05]], Vector3.ZERO, 30)
	var brass := _s(k, "shake|brass")
	var dark := _s(k, "shake|paint")
	for j in 7:
		var a := TAU * j / 7.0
		var out := Vector3(cos(a), 0.0, sin(a))
		var c := out * (r + 0.002)
		P.hbox(dark, out * (r - 0.0035) + Vector3(0, 0.026, 0), Vector3(0.05, 0.03, 0.009), EBONY.lightened(0.05), Basis(out.cross(Y), Y, out))
		_rod(_s(k, "shake|silver"), c + Vector3(0, 0.008, 0), c + Vector3(0, 0.044, 0), 0.0016, CHROME, 5)
		for y: float in [0.017, 0.03]:
			P.lathe(brass, [[0.0, 0.0, BRASS_D], [0.012, 0.0005], [0.023, -0.0015], [0.0235, 0.0, BRASS], [0.012, 0.003], [0.0, 0.0035]], c + Vector3(0, y, 0), 12)
	_hinge(k, "shake", Vector3(0, 0.0, 0))
	k["@notes"] = Vector3(0.0, 0.08, 0.0)


# ---------------------------------------------------------------- putting them together

static func _compose(k: Dictionary, id: String) -> void:
	match id:
		"band_bass":
			g_viol(k, 2.85, true, BASSWOOD)
		"band_guitar":
			var g := {}
			g_guitar(g)
			_place(k, g, Transform3D(Basis(X, -0.2), Vector3(0, 0.066, 0.02)))
			g_guitar_stand(k)
		"band_violin":
			var s := 1.15
			var v := {}
			g_viol(v, s, false, VARNISH)
			_place(k, v, LAY)
			var b := {}
			g_bow(b, s)
			# the bow lies across the strings between the bridge and the end of the fingerboard
			var cross := LAY * Vector3(0.0, 0.2035 * s, (0.034 + 0.011 + 0.031) * s)
			var turn := Basis(Y, BOW_TURN)
			_place(k, b, Transform3D(turn, cross - turn * Vector3(0.74 * s * 0.45, 0.0, 0.0)))
			_hinge(k, "bow", cross)
		"band_trumpet":
			var t := {}
			g_trumpet(t)
			_place(k, t, Transform3D(Basis(X, PI * 0.5).scaled(Vector3.ONE * 1.1), Vector3.ZERO))
		"band_tuba": g_tuba(k)
		"band_accordion": g_accordion(k)
		"band_organ": g_organ(k)
		"band_xylophone": g_xylophone(k)
		"band_snare": g_snare(k)
		"band_bassdrum": g_bassdrum(k)
		"band_tambourine": g_tambourine(k)
		"band_synth": load("res://scripts/band_synth.gd").g_synth(k)
		"band_bagpipes": load("res://scripts/band_early.gd").g_bagpipes(k)
		"band_lute":
			var early: GDScript = load("res://scripts/band_early.gd")
			var l := {}
			early.g_lute(l)
			# (lying along x with its neck to the right, its belly turned up and to the front, the neck a little raised)
			var lie := Basis(Z, 0.1) * Basis(X, 0.55) * LAY.basis
			_place(k, l, Transform3D(lie, Vector3(-0.24, 0.215, 0.02)))
			early.g_cushion(k, Vector3(0.235, 0.055, 0.17), Vector3(-0.04, 0.075, -0.03), 0.16)
		"band_harpsichord": load("res://scripts/band_early.gd").g_harpsichord(k)
