# Paintings to hang on walls (Ted 3, Dec 21: "one placement option from the list of props in the menu, that then opens up
# subwindows... painting size, frame style, and the painting itself. Having a good handful of options for each, especially
# the paintings"). ONE prop in the palette, "painting"; a placed one carries three optional map keys, each an index into a
# list here: "canvas" (SIZES), "frame" (FRAMES) and "picture" (PICTURES). Missing keys are the defaults (DEF_*); map_data.gd
# clamps them. Creative's chooser for them is the style box (editor.gd `_style_parts`: tick one of each).
#
# A painting that isn't all defaults is its own prop type, "painting=<canvas>-<frame>-<picture>" (PropLib.of_piece),
# registered when the map loads, on every screen, as a potion's colour is: a demon who copies or possesses one is the same
# painting everywhere, and nothing extra is sent. type_names() leaves those out (the palette, thumbnails and solids know only
# "painting"); prop_settle.gd gives them their plain box, which is all a flat frame is.
#
# Hanging: "hangs" in its type (PropLib.hangs), as a wall torch or a ring of keys is: a round leaves it where it was put
# until something knocks it (then it falls like anything else). No hook needed.
#
# The pictures are our own: made for this on the local GPU (SDXL base 1.0, prompts in the commit that added them; corners
# trimmed off, so no signature scrawl), scaled to 512 px, JPEG, in assets/textures/paintings/. Half are classic subjects,
# half angels and demons; none copies a
# real painting. Frames are built here, profile swept round the canvas and mitred at the corners, in fine_kit.gd's
# substances (gold, waxed wood, enamel, forged iron, bone).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")

const PROP := "painting"
const MARK := "="      # "painting=2-0-17" (never one of PropLib's own marks: ! ^ # @ ~)
const DIR := "res://assets/textures/paintings/"

# [name, the canvas (m, the picture inside the frame)]
const SIZES := [
	["Small", Vector2(0.36, 0.45)],
	["Medium, portrait", Vector2(0.5, 0.66)],
	["Medium, landscape", Vector2(0.72, 0.54)],
	["Square", Vector2(0.62, 0.62)],
	["Large, landscape", Vector2(1.2, 0.9)],
	["Large, portrait", Vector2(0.9, 1.2)],
	["Grand", Vector2(1.8, 1.2)],
]
const FRAMES := ["Gilded, ornate", "Plain wood", "Dark ebony", "Simple modern", "Heavenly white and gold", "Hellish iron and bone"]
# [file in DIR (.jpg), name]: classic ones first, then the heavenly and hellish ones
const PICTURES := [
	["hills", "Hills at golden hour"], ["fruit", "Pears and grapes"], ["fisherman", "The old fisherman"],
	["ship", "Ship in a storm"], ["cabin", "Snowy cabin"], ["peonies", "Peonies"], ["lady", "Lady in green"],
	["lighthouse", "Lighthouse at sunset"], ["autumn", "Autumn path"], ["bread", "Bread and cheese"],
	["hound", "His Lordship the hound"], ["harbour", "Harbour at dawn"], ["cows", "Meadow and windmill"],
	["heaven", "The golden kingdom"], ["angel", "Angel with a halo"], ["gates", "The pearly gates"],
	["cherub", "Sleeping cherub"], ["nap", "An angel's nap"], ["battle", "The archangel"],
	["demonlord", "The demon lord"], ["imp", "Portrait of an imp"], ["lava", "River of fire"],
	["vanitas", "Skull and candles"], ["hellcat", "The hell cat"], ["impcards", "Imps at cards"], ["fishing", "Fishing on the lava lake"],
]
const DEF_CANVAS := 2
const DEF_FRAME := 0
const DEF_PICTURE := 0

# Per frame: [width (m, at the Medium sizes), depth (m), extra height on top (crest, halo, horns) as a share of the width,
# how far its carving stands proud of the moulding (m)]
const FRAME_SPEC := [[0.085, 0.06, 0.85, 0.02], [0.055, 0.035, 0.0, 0.0], [0.07, 0.05, 0.0, 0.0], [0.022, 0.035, 0.0, 0.0], [0.075, 0.05, 1.7, 0.02],
		[0.07, 0.05, 2.05, 0.005]]
const MAT := 0.12   # the modern frame's white mount, a share of the canvas's shorter side (first guess)

static var _pic_mats := {}
static var _shader: Shader


static func has(t: String) -> bool:
	return t == PROP or t.begins_with(PROP + MARK)


# [canvas, frame, picture] of a painting's type name (the defaults for plain "painting"; out of range: clamped).
static func parse(t: String) -> Array:
	var out := [DEF_CANVAS, DEF_FRAME, DEF_PICTURE]
	if MARK in t:
		var bits := t.get_slice(MARK, 1).get_slice("@", 0).get_slice("!", 0).get_slice("#", 0).get_slice("^", 0).split("-")
		for i in mini(bits.size(), 3):
			out[i] = int(bits[i])
	return [clampi(out[0], 0, SIZES.size() - 1), clampi(out[1], 0, FRAMES.size() - 1), clampi(out[2], 0, PICTURES.size() - 1)]


# A map piece's three choices (its keys, or the defaults).
static func choices(p: Dictionary) -> Array:
	return parse("%s%s%d-%d-%d" % [PROP, MARK, int(p.get("canvas", DEF_CANVAS)), int(p.get("frame", DEF_FRAME)), int(p.get("picture", DEF_PICTURE))])


# The type a placed painting is: "painting" for the defaults, else "painting=c-f-p".
static func type_of(c: Array) -> String:
	if c[0] == DEF_CANVAS and c[1] == DEF_FRAME and c[2] == DEF_PICTURE:
		return PROP
	return "%s%s%d-%d-%d" % [PROP, MARK, c[0], c[1], c[2]]


# The frame's width (m) for this canvas: wider on bigger pictures.
static func frame_width(canvas: int, frame: int) -> float:
	var c: Vector2 = SIZES[canvas][1]
	return float(FRAME_SPEC[frame][0]) * clampf(sqrt(c.x * c.y) / 0.6, 0.75, 1.6)


# How big it is, frame and all: across, up (crest included) and deep.
static func outer(canvas: int, frame: int) -> Vector3:
	var c: Vector2 = SIZES[canvas][1]
	var fw := frame_width(canvas, frame)
	return Vector3(c.x + fw * 2.0, c.y + fw * 2.0 + fw * float(FRAME_SPEC[frame][2]), float(FRAME_SPEC[frame][1]) + float(FRAME_SPEC[frame][3]))


# Its PropLib entry: a flat box, health, speed and weight on the model props' curve (prop_library.gd _by_size).
static func entry(canvas: int, frame: int) -> Dictionary:
	var s := outer(canvas, frame)
	var k := pow(s.x * s.y * s.z, 1.0 / 3.0)
	return {"shape": "box", "size": s, "label": "Painting", "hangs": true, "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
			"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}


static func types() -> Dictionary:
	return {PROP: entry(DEF_CANVAS, DEF_FRAME)}


# Creative's chooser: [[part's name, [its options]], ...] in the order of the keys.
static func parts() -> Array:
	var sizes := []
	for s: Array in SIZES:
		sizes.append(s[0])
	var pics := []
	for p: Array in PICTURES:
		pics.append(p[1])
	return [["Size", sizes], ["Frame", FRAMES.duplicate()], ["Picture", pics]]


const KEYS := ["canvas", "frame", "picture"]


static func picture_texture(i: int) -> Texture2D:
	return load(DIR + str(PICTURES[clampi(i, 0, PICTURES.size() - 1)][0]) + ".jpg")


# ---------------------------------------------------------------- building one

static func make(t: String) -> Node3D:
	var c := parse(t)
	var root := Node3D.new()
	root.name = "Painting"
	var o := outer(c[0], c[1])
	var at := Node3D.new()   # (built with its back at z = 0: moved so its box's middle is the origin's, as its collision box is)
	at.position = Vector3(0, 0, -o.z * 0.5)
	root.add_child(at)
	FK.build(at, "painting_frame_%d_%d" % [c[0], c[1]], func(k: Dictionary) -> void: _frame(k, c[0], c[1]))
	var pic := MeshInstance3D.new()
	pic.name = "Picture"
	pic.mesh = _canvas_mesh(c[0], c[1])
	pic.material_override = _picture_material(c[2])
	pic.set_meta("no_grime", true)
	at.add_child(pic)
	return root


static var _canvas_meshes := {}


# The picture: one quad, the square picture cropped to the canvas's shape from its middle (the modern frame's mount
# takes a margin off it).
static func _canvas_mesh(canvas: int, frame: int) -> ArrayMesh:
	var key := "%d_%d" % [canvas, frame]
	if _canvas_meshes.has(key):
		return _canvas_meshes[key]
	var c: Vector2 = SIZES[canvas][1]
	var fw := frame_width(canvas, frame)
	var d := float(FRAME_SPEC[frame][1])
	var half := c * 0.5 + Vector2(0.004, 0.004)   # (a few mm under the frame's lip: no gap at its edge)
	if frame == 3:
		half = c * 0.5 - Vector2.ONE * minf(c.x, c.y) * MAT
	var mid := Vector2(0, fw + c.y * 0.5)
	var z := d * 0.42
	var uv := Vector2(1, 1)
	if half.x > half.y:
		uv.y = half.y / half.x
	else:
		uv.x = half.x / half.y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i: int in [0, 2, 1, 0, 3, 2]:
		var p: Vector2 = pts[i]
		st.set_normal(Vector3.BACK)
		st.set_uv(Vector2(0.5 + p.x * uv.x * 0.5, 0.5 - p.y * uv.y * 0.5))
		st.set_uv2(Vector2(p.x * half.x, p.y * half.y))   # (metres across it: the canvas weave)
		st.add_vertex(Vector3(mid.x + p.x * half.x, mid.y + p.y * half.y, z))
	var m := st.commit()
	_canvas_meshes[key] = m
	return m


const CANVAS_SHADER := """
shader_type spatial;
render_mode cull_disabled;   // (a card: its edge is open; from behind the backing board hides it)
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec2 m;
void vertex() { m = UV2; }
void fragment() {
	vec3 c = texture(art, UV).rgb;
	// the canvas's weave and the varnish, faded out with distance (its own metres: UV2)
	float w = fwidth(m.x) * 900.0;
	float wv = (sin(m.x * 2300.0) * 0.5 + 0.5) * (sin(m.y * 2300.0) * 0.5 + 0.5);
	float fade = 1.0 - smoothstep(0.4, 1.2, w);
	ALBEDO = c * (0.94 + 0.08 * wv * fade);
	ROUGHNESS = 0.48 + 0.2 * wv * fade;
	SPECULAR = 0.42;
}
"""


static func _picture_material(i: int) -> Material:
	if _pic_mats.has(i):
		return _pic_mats[i]
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(CANVAS_SHADER)
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	sm.set_shader_parameter("art", picture_texture(i))
	_pic_mats[i] = sm
	return sm


# For fx_warmup.gd: the canvas's shader.
static func materials() -> Array:
	return [_picture_material(DEF_PICTURE)]


# ---------------------------------------------------------------- frames

const GOLD := Color(0.86, 0.66, 0.31, 0.0)
const GOLD_D := Color(0.7, 0.5, 0.2, 0.0)
const OAK := Color(0.58, 0.39, 0.22, 1.0)
const EBONY := Color(0.085, 0.062, 0.052, 1.0)
const BLACK := Color(0.055, 0.055, 0.06, 0.0)
const WHITE := Color(0.93, 0.92, 0.88, 1.0)
const MOUNT := Color(0.95, 0.94, 0.9, 0.0)
const IRON := Color(0.15, 0.145, 0.145, 0.25)   # (alpha: a little rust)
const BONE := Color(0.86, 0.8, 0.66, 1.0)
const BACKING := Color(0.42, 0.3, 0.19, 1.0)

# Moulding profiles, from the sight edge at the back (d 0, z 0) up, across and down the outside (d 1): [d, z, bucket, colour]
# in shares of the frame's width and depth. A segment takes its first point's bucket and colour; "wood" is waxed wood
# with its grain along each rail. A fifth entry true: a crease there.
const PROFILES := [
	[[0.0, 0.0, "x_coin", GOLD, true], [0.0, 0.5], [0.03, 0.6], [0.07, 0.62], [0.11, 0.56, null, null, true], [0.2, 0.5], [0.3, 0.6],
			[0.42, 0.82], [0.55, 0.95], [0.67, 1.0], [0.78, 0.95], [0.86, 0.84, null, null, true], [0.92, 0.8], [0.97, 0.78], [1.0, 0.68, null, null, true], [1.0, 0.0]],
	[[0.0, 0.0, "wood", OAK, true], [0.0, 0.72, null, null, true], [0.08, 0.78], [0.14, 0.8, null, null, true], [0.18, 0.92, null, null, true], [0.8, 1.0], [0.93, 0.96], [1.0, 0.82], [1.0, 0.0, null, null, true]],
	[[0.0, 0.0, "x_coin", GOLD_D, true], [0.0, 0.6], [0.05, 0.66], [0.1, 0.62, "wood", EBONY, true], [0.14, 0.78, null, null, true], [0.36, 0.86, null, null, true],
			[0.4, 1.0, null, null, true], [0.95, 1.0, null, null, true], [1.0, 0.94], [1.0, 0.0, null, null, true]],
	[[0.0, 0.0, "x_enamel", BLACK, true], [0.0, 1.0, null, null, true], [1.0, 1.0, null, null, true], [1.0, 0.0, null, null, true]],
	[[0.0, 0.0, "x_coin", GOLD, true], [0.0, 0.52], [0.05, 0.62], [0.1, 0.56, "x_enamel", WHITE, true], [0.22, 0.6], [0.4, 0.82], [0.58, 0.96], [0.72, 0.98],
			[0.84, 0.88, "x_coin", GOLD, true], [0.9, 0.86], [0.96, 0.8], [1.0, 0.66, "x_enamel", WHITE, true], [1.0, 0.0]],
	[[0.0, 0.0, "x_iron", IRON, true], [0.0, 0.66, null, null, true], [0.12, 0.8, null, null, true], [0.2, 0.84, null, null, true], [0.24, 1.0, null, null, true],
			[0.9, 1.0, null, null, true], [1.0, 0.9, null, null, true], [1.0, 0.0, null, null, true]],
]


static func _frame(k: Dictionary, canvas: int, frame: int) -> void:
	var c: Vector2 = SIZES[canvas][1]
	var fw := frame_width(canvas, frame)
	var d := float(FRAME_SPEC[frame][1])
	var mid := Vector3(0, fw + c.y * 0.5, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (canvas + 1) + 104729 * (frame + 1)
	_moulding(k, mid, c * 0.5, fw, d, PROFILES[frame])
	_back(k, mid, c * 0.5, fw, d)
	match frame:
		0: _ornate(k, mid, c * 0.5, fw, d)
		3: _mount(k, mid, c, fw, d)
		4: _heavenly(k, mid, c * 0.5, fw, d)
		5: _hellish(k, mid, c * 0.5, fw, d, rng)


# The profile swept round the canvas: each side its own rail, mitred at the corners.
static func _moulding(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float, prof: Array) -> void:
	var outs := [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT]
	var corner := func(i: int, off: float, z: float) -> Vector3:
		var sx := -1.0 if i == 0 or i == 3 else 1.0
		var sy := -1.0 if i < 2 else 1.0
		return mid + Vector3(sx * (half.x + off), sy * (half.y + off), z)
	for side in 4:
		var bucket := ""
		var col := Color.WHITE
		var st: SurfaceTool = null
		for i in prof.size() - 1:
			var e: Array = prof[i]
			var fresh: bool = i == 0 or (e.size() > 4 and e[4])
			if e.size() > 2 and e[2] != null:
				bucket = e[2]
				col = e[3]
				fresh = true
			if fresh or st == null:
				var b := bucket
				if b == "wood":
					b = "x_wood" if side % 2 == 1 else "x_plank"   # (the grain runs along each rail)
				st = FK.s(k, b)
				FK.grp(st, 0.13 * side + 0.05 * i)
			var n: Array = prof[i + 1]
			var d0 := float(e[0]) * fw
			var z0 := float(e[1]) * d
			var d1 := float(n[0]) * fw
			var z1 := float(n[1]) * d
			var norm: Vector2 = Vector2(-(z1 - z0), d1 - d0).normalized()
			var out: Vector3 = (outs[side] as Vector3) * norm.x + Vector3.BACK * norm.y
			var a0: Vector3 = corner.call(side, d0, z0)
			var b0: Vector3 = corner.call((side + 1) % 4, d0, z0)
			var a1: Vector3 = corner.call(side, d1, z1)
			var b1: Vector3 = corner.call((side + 1) % 4, d1, z1)
			var u0 := float(i) / (prof.size() - 1)
			var u1 := float(i + 1) / (prof.size() - 1)
			FK.quad(st, [a0, col, Vector2(0, u0)], [b0, col, Vector2(1, u0)], [b1, col, Vector2(1, u1)], [a1, col, Vector2(0, u1)], out)


# Its back: a board over the whole of it.
static func _back(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float) -> void:
	var st := FK.s(k, "x_plank")
	# the rails' backs, flat on the wall
	FK.grp(st, 0.85)
	var ring := func(h: Vector2) -> Array:
		return [mid + Vector3(-h.x, -h.y, 0), mid + Vector3(h.x, -h.y, 0), mid + Vector3(h.x, h.y, 0), mid + Vector3(-h.x, h.y, 0)]
	var ri: Array = ring.call(half)
	var ro: Array = ring.call(half + Vector2(fw, fw))
	var raw := BACKING.darkened(0.25)
	for i in 4:
		var j := (i + 1) % 4
		FK.quad(st, [ri[i], raw, Vector2.ZERO], [ri[j], raw, Vector2.ZERO], [ro[j], raw, Vector2.ONE], [ro[i], raw, Vector2.ONE], Vector3.FORWARD)
	FK.grp(st, 0.9)
	var z := d * 0.42 - 0.002   # (just behind the canvas, as a real one's stretcher is: the wire behind it never comes through the wall)
	FK.chunk(st, mid + Vector3(0, 0, z - 0.0015), Vector3(half.x * 2.0, half.y * 2.0, 0.003), 0.0012, BACKING, Basis(), 0.9, 2)
	# (and a wire across it to hang it by)
	FK.sweep(FK.s(k, "x_steel"), [mid + Vector3(-half.x * 0.6, half.y * 0.45, 0.006), mid + Vector3(0, half.y * 0.62, 0.0025), mid + Vector3(half.x * 0.6, half.y * 0.45, 0.006)],
			[0.0012, 0.0012, 0.0012], Color(0.6, 0.6, 0.62, 0.0), 4)


# Gilded and ornate: a carved leaf cartouche on each corner, a shell crest on top, beads along the sight edge.
static func _ornate(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float) -> void:
	var st := FK.s(k, "x_coin")
	var face := d * 0.98
	for i in 4:
		var sx := -1.0 if i == 0 or i == 3 else 1.0
		var sy := -1.0 if i < 2 else 1.0
		var at := mid + Vector3(sx * (half.x + fw * 0.55), sy * (half.y + fw * 0.55), face)
		_rosette(st, at, fw * 0.42, d * 0.32, 6, 0.1 * i)
		# two acanthus leaves running off the corner along each rail
		for along: Vector3 in [Vector3(-sx, 0, 0), Vector3(0, -sy, 0)]:
			var p := at + along * fw * 0.62
			var q := at + along * fw * 1.25 - Vector3(sx, sy, 0) * fw * 0.06
			FK.sweep(st, [p - along * fw * 0.1, p, (p + q) * 0.5, q], [fw * 0.06, fw * 0.12, fw * 0.08, fw * 0.015], GOLD, 6, 0.3 + i)
	# the crest: a scallop shell standing on the top rail
	var top := mid + Vector3(0, half.y + fw * 0.92, d * 0.6)
	FK.place(k, Transform3D(Basis(), top), func(kk: Dictionary) -> void:
		var s2 := FK.s(kk, "x_coin")
		FK.grp(s2, 0.7)
		var n := 9
		var rr := fw * 0.8
		for j in n:
			var a0 := PI * j / n
			var a1 := PI * (j + 1) / n
			var am := (a0 + a1) * 0.5
			var c0 := [Vector3.ZERO, GOLD, Vector2(0, 0)]
			var e0 := [Vector3(cos(a0) * rr, sin(a0) * rr, 0.0), GOLD_D, Vector2(1, 0)]
			var e1 := [Vector3(cos(a1) * rr, sin(a1) * rr, 0.0), GOLD_D, Vector2(1, 1)]
			var em := [Vector3(cos(am) * rr * 1.02, sin(am) * rr * 1.02, fw * 0.16), GOLD, Vector2(1, 0.5)]
			FK.tri(s2, c0, e0, em, Vector3(cos(am), sin(am), 1.6))
			FK.tri(s2, c0, em, e1, Vector3(cos(am), sin(am), 1.6))
			FK.tri(s2, c0, e0, e1, Vector3.FORWARD)   # (its back, against the wall: closed)
			FK.tri(s2, e0, em, e1, Vector3(cos(am), sin(am), 0.0))   # (and its rim)
		pass)
	# beads along the sight edge
	var per := 2.0 * (half.x + half.y) * 2.0
	var gap := maxf(0.024, per / 110.0)
	for side in 4:
		var horiz := side % 2 == 0
		var len := (half.x if horiz else half.y) * 2.0
		var n := maxi(2, int(len / gap))
		for j in n:
			var f := (j + 0.5) / n - 0.5
			var at := mid + (Vector3(f * len, (half.y + fw * 0.075) * (-1.0 if side == 0 else 1.0), d * 0.62) if horiz \
					else Vector3((half.x + fw * 0.075) * (1.0 if side == 1 else -1.0), f * len, d * 0.62))
			FK.place(k, Transform3D(Basis(), at), func(kk: Dictionary) -> void:
				FK.egg(FK.s(kk, "x_coin"), Vector3(gap * 0.36, gap * 0.36, gap * 0.22), GOLD, 3, 5))


# A carved flower: petals round a raised middle.
static func _rosette(st: SurfaceTool, at: Vector3, r: float, h: float, petals: int, seed: float) -> void:
	FK.grp(st, seed)
	var rings := 3
	var n := petals * 4
	var g := []
	for i in rings + 1:
		var ring := []
		var f := float(i) / rings
		for j in n + 1:
			var a := TAU * (j % n) / n
			var lobe := 0.72 + 0.28 * absf(cos(a * petals * 0.5))
			var rad := r * (1.0 - f) * lobe
			var z := h * sin(f * PI * 0.5) * 0.55 + h * 0.3 * f * f
			ring.append([at + Vector3(cos(a) * rad, sin(a) * rad, z - h * 0.4), GOLD if i > 0 else GOLD_D, Vector2(float(j) / n, f)])
		g.append(ring)
	for i in rings:
		for j in n:
			var a: Array = g[i][j]
			var b: Array = g[i + 1][j]
			var cc: Array = g[i + 1][j + 1]
			var dd: Array = g[i][j + 1]
			var out := (((a[0] as Vector3) + (cc[0] as Vector3)) * 0.5 - at).normalized() + Vector3.BACK
			FK.quad(st, a, b, cc, dd, out)
	var foot := [at - Vector3(0, 0, h * 0.4), GOLD_D, Vector2.ZERO]
	for j in n:   # (its back, closed)
		FK.tri(st, foot, g[0][j], g[0][j + 1], Vector3.FORWARD)
	FK.into(st, Transform3D(Basis(), at + Vector3(0, 0, h * 0.3)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(r * 0.3, r * 0.3, h * 0.35), GOLD, 4, 8, seed))


# The modern frame's white mount: a board with a bevelled window round the picture.
static func _mount(k: Dictionary, mid: Vector3, c: Vector2, fw: float, d: float) -> void:
	var st := FK.s(k, "x_cloth")   # (a linen mount: drawn both sides)
	FK.grp(st, 0.4)
	var m := minf(c.x, c.y) * MAT
	var o := c * 0.5 + Vector2(0.003, 0.003)
	var inn := c * 0.5 - Vector2(m, m)
	var z := d * 0.42 + 0.0035
	var bev := 0.0025
	var ring := func(h: Vector2, zz: float) -> Array:
		return [mid + Vector3(-h.x, -h.y, zz), mid + Vector3(h.x, -h.y, zz), mid + Vector3(h.x, h.y, zz), mid + Vector3(-h.x, h.y, zz)]
	var ro: Array = ring.call(o, z)
	var ri: Array = ring.call(inn + Vector2(bev, bev), z)
	var rb: Array = ring.call(inn, z - 0.0034)
	for i in 4:
		var j := (i + 1) % 4
		FK.quad(st, [ro[i], MOUNT, _xy(ro[i])], [ro[j], MOUNT, _xy(ro[j])], [ri[j], MOUNT, _xy(ri[j])], [ri[i], MOUNT, _xy(ri[i])], Vector3.BACK)
	for i in 4:
		var j := (i + 1) % 4
		FK.grp(st, 0.5 + i * 0.1)
		var inward := -((ri[i] as Vector3) + (ri[j] as Vector3) - mid * 2.0).normalized()
		FK.quad(st, [ri[i], MOUNT.darkened(0.03), _xy(ri[i])], [ri[j], MOUNT.darkened(0.03), _xy(ri[j])], [rb[j], MOUNT.darkened(0.06), _xy(rb[j])],
				[rb[i], MOUNT.darkened(0.06), _xy(rb[i])], (inward + Vector3.BACK).normalized())


static func _xy(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y)


# White and gold: a golden halo over the top rail between two small wings, gold stars on the lower corners.
static func _heavenly(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float) -> void:
	var gold := FK.s(k, "x_coin")
	var top := mid + Vector3(0, half.y + fw, d * 0.5)
	# the halo: a ring standing up, facing out
	var hr := fw * 0.62
	var hc := top + Vector3(0, hr + fw * 0.12, 0)
	var pts := []
	var rad := []
	for j in 21:
		var a := TAU * j / 20.0
		pts.append(hc + Vector3(cos(a) * hr, sin(a) * hr * 0.92, 0))
		rad.append(fw * 0.07)
	FK.sweep(gold, pts, rad, GOLD, 6, 0.2, Vector3.BACK, false)
	# the wings: fans of feathers, from the halo's foot out and up
	var wing := FK.s(k, "x_enamel")
	for sx: float in [-1.0, 1.0]:
		var root := top + Vector3(sx * fw * 0.45, fw * 0.2, 0)
		for f in 5:
			var a := deg_to_rad(8.0 + f * 17.0)
			var dir := Vector3(sx * cos(a), sin(a), 0)
			var length := fw * (1.75 - f * 0.2)
			var tip := root + dir * length
			FK.sweep(wing, [root, root + dir * length * 0.35, root + dir * length * 0.75, tip],
					[Vector2(fw * 0.03, fw * 0.14), Vector2(fw * 0.05, fw * 0.3), Vector2(fw * 0.045, fw * 0.26), Vector2(fw * 0.02, fw * 0.05)],
					WHITE.lightened(0.02 * f), 6, 0.3 + f * 0.1 + sx, Vector3.BACK)
		# gold quills along the wing's top edge
		FK.sweep(gold, [root, root + Vector3(sx * fw * 0.6, fw * 1.05, d * 0.02), root + Vector3(sx * fw * 1.1, fw * 1.25, d * 0.03)],
				[fw * 0.04, fw * 0.035, fw * 0.012], GOLD, 5, 0.8)
	FK.place(k, Transform3D(Basis(), top + Vector3(0, fw * 0.12, 0)), func(kk: Dictionary) -> void:
		FK.egg(FK.s(kk, "x_coin"), Vector3(fw * 0.16, fw * 0.16, fw * 0.1), GOLD, 4, 8, 0.5))
	# small four-pointed stars on all four corners
	for i in 4:
		var sx := -1.0 if i == 0 or i == 3 else 1.0
		var sy := -1.0 if i < 2 else 1.0
		var at := mid + Vector3(sx * (half.x + fw * 0.5), sy * (half.y + fw * 0.5), d * 0.97)
		_star(gold, at, fw * 0.36, d * 0.25, 0.4 + i)


static func _star(st: SurfaceTool, at: Vector3, r: float, h: float, seed: float) -> void:
	FK.grp(st, seed)
	var peak := [at + Vector3(0, 0, h), GOLD, Vector2(0.5, 0.5)]
	var n := 8
	for j in n:
		var p := []
		for jj: int in [j, (j + 1) % n]:
			var a := TAU * jj / n + PI * 0.25
			var rr := r if jj % 2 == 0 else r * 0.3
			p.append([at + Vector3(cos(a) * rr, sin(a) * rr, 0), GOLD_D, Vector2(cos(a), sin(a))])
		var out := ((p[0][0] as Vector3) + (p[1][0] as Vector3) - at * 2.0).normalized() + Vector3.BACK * 1.2
		FK.tri(st, peak, p[0], p[1], out)


# Iron and bone: ram's horns curling up off the top corners, bone knuckles on the lower ones, rivets round the face.
static func _hellish(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float, rng: RandomNumberGenerator) -> void:
	var bone := FK.s(k, "x_bone")
	for sx: float in [-1.0, 1.0]:
		var base := mid + Vector3(sx * (half.x + fw * 0.32), half.y + fw * 0.75, d * 0.55)
		var pts := []
		var rad := []
		var cols := []
		var n := 12
		for j in n + 1:
			var f := float(j) / n
			# (a devil's horn: up off the corner, sweeping outward toward its tip)
			pts.append(base + Vector3(sx * fw * 0.55 * f * f, fw * 1.95 * sin(f * PI * 0.5), 0.0))
			var r := fw * lerpf(0.36, 0.025, pow(f, 0.9))
			rad.append(Vector2(minf(r, d * 0.4), r))   # (flatter toward the wall: it stays in the frame's depth)
			cols.append(BONE.darkened(0.25 * f * f) if j % 2 == 0 else BONE.darkened(0.12 + 0.25 * f * f))   # (ridged)
		FK.sweep(bone, pts, rad, cols, 8, 0.6 + sx, Vector3.BACK)
		# the horn's root: a boss of bone on the corner
		FK.place(k, Transform3D(Basis(), base), func(kk: Dictionary) -> void:
			FK.egg(FK.s(kk, "x_bone"), Vector3(fw * 0.42, fw * 0.4, d * 0.42), BONE.darkened(0.08), 4, 8, 0.2))
		# a bone fang on the lower corner, hanging down
		var low := mid + Vector3(sx * (half.x + fw * 0.5), -half.y - fw * 0.35, d * 0.7)
		FK.sweep(bone, [low + Vector3(0, fw * 0.25, 0), low, low + Vector3(sx * fw * 0.05, -fw * 0.18, 0)], [fw * 0.2, fw * 0.16, fw * 0.02], BONE, 7, 0.9)
	# rivets round the face of the frame
	var iron_r := IRON.lightened(0.08)
	iron_r.a = 0.0   # (rubbed bright)
	var gap := 0.11
	for side in 4:
		var horiz := side % 2 == 0
		var len := (half.x if horiz else half.y) * 2.0 + fw
		var n := maxi(2, int(len / gap))
		for j in n + 1:
			var f := float(j) / n - 0.5
			var at := mid + (Vector3(f * len, (half.y + fw * 0.58) * (-1.0 if side == 0 else 1.0), d) if horiz \
					else Vector3((half.x + fw * 0.58) * (1.0 if side == 1 else -1.0), f * len, d))
			FK.place(k, Transform3D(Basis(), at), func(kk: Dictionary) -> void:
				FK.egg(FK.s(kk, "x_iron"), Vector3(fw * 0.08, fw * 0.08, fw * 0.05), iron_r, 3, 6, rng.randf()))
