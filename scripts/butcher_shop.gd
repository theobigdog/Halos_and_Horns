# The hellish butcher shop (hollow_buildings.gd kind "butcher_shop"; Ted, Dec 16: "a hellish butcher shop, with blood
# stains and all kinds of fun stuff... basically like the Bakery, but a hell-version and a Butcher"). Cartoon-gory, not
# grim: the blood is bright, glossy and splashy, the jokes are on the signs. 12 x 11 m, two rooms like the bakery's:
# the shop out front, the cutting room behind a tiled partition (an open doorway, and the butcher's pass-through hatch:
# demons only, see below). Flat-roofed behind a parapet; on it a giant cleaver sunk in a chopping block, horns at the
# corners, iron spikes, the smokehouse chimney smoking. Out front: a striped awning, two shop windows (sealed window
# displays: hams and sausage strings on hooks), a glazed door (DoorKit, propped open outward), the name board in solid
# capitals (Snap ITC, baked into butcher_lettering.gd). Back: a steel door (propped open)
# and the delivery chute. Inside: butcher_shop_inside.gd.
# Demon-only gaps (Ted, Dec 16: demons are 1.10x now; a crouched one is 0.70 m tall and 0.462 m wide, an angel 0.70 wide
# and 1.05 tall crouched): two narrow casements thrown wide (clear 0.57 m wide), the delivery chute in the back wall
# (0.56 x 0.85 m above the floor), and the pass-through hatch in the partition (0.83 m tall over its ledge). An angel
# fits through none of them; tests/test_props.gd tries both bodies in every one.
#   look 0  "Prime Evil": soot-black brick, blood-red trim, ember letters;
#   look 1  "The Devil's Cut": oxblood render, bone trim, a bone board with red letters;
#   look 2  "Cleaver & Brimstone": charcoal stone, ember orange, glowing orange letters;
#   look 3  "Meat Your Maker": flesh-pink render, maroon trim.
# Bld materials: only other kinds' (MusicStore 300+, HouseKit 400+, the HollowBuildings set). Dressing materials: the
# house kit's (K.dmat), the bakery's (its kitchen kit's metals, "wood", and "food": the blood is a food color with GLAZE
# in its alpha, a wet sheen), the halo café's "hc_glow" / "hc_steam" (the letters' and embers' steady glow, the
# chimney's slow smoke) and fine_kit.gd's "x_" substances (the meat: butcher_meat.gd). One shader of its own: the
# display glass (SHOW_GLASS).
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const IN = preload("res://scripts/butcher_shop_inside.gd")
const FK = preload("res://scripts/fine_kit.gd")
const B9 = preload("res://scripts/finish2_b9.gd")   # (upper walls, ceiling, cornice, lamps: Dec 24)
const LET = preload("res://scripts/butcher_lettering.gd")

const W := 12.0
const D := 11.0
const H := 4.0          # the walls' height to the roof
const PAR := 0.85       # the parapet over it
const T := 0.25
const FLOOR := 0.15
const CEIL := 3.7       # the ceiling's underside
const HW := W * 0.5
const HD := D * 0.5
const TOP := H + PAR + 0.1   # the coping's top
# [side, u, width, sill, head, 0 shut / 1 thrown wide open] (house_kit's window list)
const FRONT_WIN := ["front", -3.35, 4.1, 0.65, 2.75, 0]   # the big shop window left of the door
const FRONT_WIN2 := ["front", 4.15, 2.1, 0.65, 2.75, 0]   # the small one right of it
const SHOPFRONTS := [FRONT_WIN, FRONT_WIN2]
# The two narrow casements, thrown wide: a demon's way out (clear 0.57 wide, 0.95 tall), never an angel's.
const SLITS := [["right", 2.6, 0.72, 0.8, 1.9, 1], ["left", -2.3, 0.72, 0.8, 1.9, 1]]
const DOOR := [1.3, 1.1, 2.65]                           # u, width, head
const BACK := [-3.9, 1.0, 2.3]                           # the back door: u, width, head
const CHUTE := [0.9, 0.56, 1.0]                          # the delivery chute: u, width, head (open to the ground)
const SIGN := [-5.3, 5.3, 3.05, 3.85]                    # the name board: x from, to, y from, to
const AWN_HI := 2.95    # the awning's top edge on the wall...
const AWN_LO := 2.5     # ...and its front edge,
const AWN_OUT := 1.0    # this far out
const CREST := Vector3(0.0, TOP, HD - 0.2)              # the chopping block's foot on the front coping
const CHIMNEY := Vector3(-5.25, 0.0, -4.2)               # the smokehouse's stack (x, z), 0.7 square
const CH_TOP := TOP + 0.9
const BLOOD := Color(0.8, 0.05, 0.07, 0.875)             # cartoon blood (a food colour: GLAZE)
const BLOOD_DK := Color(0.6, 0.03, 0.05, 0.875)
const NAMES := ["PRIME EVIL", "THE DEVIL'S CUT", "CLEAVER & BRIMSTONE", "MEAT YOUR MAKER"]
const GLASS_WORDS := ["QUALITY MEATS  -  SINFUL PRICES", "BUTCHERS TO THE DAMNED SINCE FOREVER", "FRESH CUTS  -  HOT COALS  -  NO REFUNDS",
		"HAND-CUT IN THE NINTH CIRCLE"]
const SIDE_WORDS := ["TODAY: HELLFIRE BANGERS", "TODAY: DEVILLED HAM", "TODAY: BRIMSTONE BRISKET", "TODAY: SINNER'S SAUSAGE"]
const BACK_PLATE := "STAFF ONLY. YES, THAT'S BLOOD."
const CHUTE_PLATE := "DELIVERIES  -  IMP-SIZED ONLY"


# The look's colours and materials. HB: hollow_buildings.gd (passed in: it preloads this script).
static func pal(look: int, HB) -> Dictionary:
	var c := {"base_m": HB.STONE, "in_m": B9.SMOKED, "floor_m": K.TILE, "metal": DK.IRON, "light": Color(1.0, 0.55, 0.4),
		"letter_m": "hc_glow", "steam": Color("#4a4240"), "glass_frame": Color(0.13, 0.12, 0.12), "counter_m": MS.PAINT_CLEAN}
	match look:
		1:
			c.merge({"wall_m": MS.BRICK_CLEAN, "wall": Color("#7a1c1c"), "trim": Color("#e8dcc4"), "coping": Color("#e8dcc4"), "base": Color("#4a3a34"),
				"inner": Color("#efe3cc"), "tile": Color("#f1e8d6"), "rail": Color("#8e1b1b"), "skirt": Color("#5a1414"), "ceil": Color("#e9dcc6"),
				"floor": Color("#efe6d6", 0.3), "roof": Color("#3a3432"), "step": Color("#9a8a7a"), "door": Color("#8e1b1b"), "frame": Color("#e8dcc4"),
				"board": Color("#efe4cf"), "border": Color("#8e1b1b"), "letter_m": "gloss", "letter": Color("#a01818"), "ink": Color("#5a1010"),
				"awn": [Color("#efe4cf"), Color("#8e1b1b")], "counter": Color("#8e1b1b"), "shade": Color("#8e1b1b"), "light": Color(1.0, 0.82, 0.68),
				"brick": Color("#5a1e1a"), "enamel": Color("#efe4cf"), "chalk_bg": Color("#1d1a19"), "chalk": Color("#f3e8d6"), "chalk_frame": Color("#8e1b1b")}, true)
		2:
			c.merge({"wall_m": MS.BRICK_CLEAN, "wall": Color("#4a423d"), "trim": Color("#c4521c"), "coping": Color("#2a2624"), "base": Color("#262220"),
				"inner": Color("#4a4240"), "tile": Color("#2e2a29"), "rail": Color("#c4521c"), "skirt": Color("#1a1716"), "ceil": Color("#2e2928"),
				"floor": Color("#5a524e", 0.35), "roof": Color("#262220"), "step": Color("#4a4441"), "door": Color("#c4521c"), "frame": Color("#2a2523"),
				"board": Color("#1d1a19"), "border": Color("#c4521c"), "letter": Color(1.0, 0.5, 0.16), "ink": Color("#e07a3a"),
				"awn": [Color("#1d1a19"), Color("#c4521c")], "counter": Color("#2a2523"), "shade": Color("#c4521c"), "light": Color(1.0, 0.62, 0.35),
				"brick": Color("#3a2a24"), "enamel": Color("#2a2523"), "chalk_bg": Color("#141212"), "chalk": Color("#f0d6c0"), "chalk_frame": Color("#c4521c")}, true)
		3:
			c.merge({"wall_m": MS.BRICK_CLEAN, "wall": Color("#d27a8a"), "trim": Color("#5a1020"), "coping": Color("#5a1020"), "base": Color("#4a2a30"),
				"inner": Color("#f6dfe2"), "tile": Color("#f4cfd5"), "rail": Color("#5a1020"), "skirt": Color("#5a1020"), "ceil": Color("#f8e8ea"),
				"floor": Color("#f2d2d8", 0.45), "roof": Color("#3a2a2e"), "step": Color("#9a7a80"), "door": Color("#5a1020"), "frame": Color("#f6dfe2"),
				"board": Color("#5a1020"), "border": Color("#f4cfd5"), "letter_m": "gloss", "letter": Color("#f8e8ea"), "ink": Color("#5a1020"),
				"awn": [Color("#f4cfd5"), Color("#a8324a")], "counter": Color("#a8324a"), "shade": Color("#5a1020"), "light": Color(1.0, 0.8, 0.78),
				"brick": Color("#6a3a40"), "enamel": Color("#f6dfe2"), "chalk_bg": Color("#2a1c20"), "chalk": Color("#fbeef0"), "chalk_frame": Color("#5a1020")}, true)
		_:
			c.merge({"wall_m": MS.BRICK_CLEAN, "wall": Color("#2c1a17"), "trim": Color("#8e1b1b"), "coping": Color("#6e1414"), "base": Color("#2e2a28"),
				"inner": Color("#a8483c"), "tile": Color("#ece6dc"), "rail": Color("#8e1b1b"), "skirt": Color("#3a1010"), "ceil": Color("#4a2a26"),
				"floor": Color("#e8e2d8", 0.16), "roof": Color("#2a2624"), "step": Color("#4a4441"), "door": Color("#8e1b1b"), "frame": Color("#2a2523"),
				"board": Color("#1d1a19"), "border": Color("#8e1b1b"), "letter": Color(1.0, 0.3, 0.16), "ink": Color("#d8431f"),
				"awn": [Color("#1d1a19"), Color("#9e1c1c")], "counter": Color("#1d1a19"), "shade": Color("#9e1c1c"),
				"brick": Color("#3a1e1a"), "enamel": Color("#ece6dc"), "chalk_bg": Color("#141212"), "chalk": Color("#f3e8d6"), "chalk_frame": Color("#8e1b1b")}, true)
	return c


static func ops(HB) -> Dictionary:
	var out := {"front": [], "back": [], "left": [], "right": []}
	for win: Array in SHOPFRONTS + SLITS:
		(out[win[0]] as Array).append(HB._op(win[1], win[2], win[3], win[4]))
	(out["front"] as Array).append(HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door"))
	(out["back"] as Array).append(HB._op(BACK[0], BACK[1], FLOOR, BACK[2], "door"))
	(out["back"] as Array).append(HB._op(CHUTE[0], CHUTE[1], 0.0, CHUTE[2], "hole"))
	return out


# The doors (DoorKit, the same specs in build() and dress()): a glazed shop door, opening out and propped right back
# against the front; a panelled steel back door, opening out against the back wall.
static func doors(look: int) -> Array:
	var HB = load("res://scripts/hollow_buildings.gd")
	var c := pal(look, HB)
	var fr := DK.on_wall("front", W, D, DOOR[0], FLOOR, T)
	fr.merge({"side": "front", "u": DOOR[0], "w": DOOR[1], "h": float(DOOR[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "glazed", "leaves": 1, "hinge": 1.0, "swing": 1.0, "open": -1.0, "exterior": true, "bars": Vector2i(1, 2), "hardware": "lever",
		"col": c["door"], "frame_col": c["frame"], "casing_col": c["trim"], "metal": c["metal"], "casing_in": [0.085, 0.04],
		"casing_out": [0.085, 0.03], "clear": [0.06, 0.06]}, true)
	var bk := DK.on_wall("back", W, D, BACK[0], FLOOR, T)
	bk.merge({"side": "back", "u": BACK[0], "w": BACK[1], "h": float(BACK[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "panel", "panels": 4, "leaves": 1, "hinge": -1.0, "swing": 1.0, "open": -1.0, "exterior": true, "hardware": "lever",
		"col": Color(c["door"]).darkened(0.25), "frame_col": c["frame"], "casing_col": c["trim"], "metal": c["metal"],
		"casing_in": [0.075, 0.035], "casing_out": [0.075, 0.03], "clear": [0.06, 0.06]}, true)
	return [DK.make(fr), DK.make(bk)]


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var c := pal(look, HB)
	var op := ops(HB)
	var dd := doors(look)
	var trim: Color = c["trim"]
	# the walls, up through the parapet; a footing band; a string course at the roof; a coping on top
	b.shell(c["wall_m"], W, D, 0.0, H + PAR, K.holes(op), c["wall"], trim, null, true, T, true, MS.PAINT_CLEAN)
	b.shell(c["base_m"], W + 0.08, D + 0.08, 0.0, 0.45, K.bands(op, 0.0, dd, 1, DK, 0), c["base"], trim, null, false, 0.24, false)
	b.shell(MS.PAINT, W + 0.05, D + 0.05, H - 0.06, H + 0.05, {}, c["coping"], trim, null, false, 0.2, false)
	b.shell(MS.PAINT, W + 0.06, D + 0.06, H + PAR - 0.02, TOP, {}, Color(c["coping"]).lightened(0.08), trim, null, false, 0.22, false)
	for win: Array in SHOPFRONTS:
		K.shut_window(b, W, D, win)
	for win: Array in SLITS:
		K.window_collide(b, W, D, win)
	for d: Dictionary in dd:
		DK.collide(b, d)
	# the ceiling, the flat roof over it, the floor
	b.ab(B9.SMOKE_BOARDS, Vector3(-HW + T, CEIL, -HD + T), Vector3(HW - T, H, HD - T), c["ceil"])
	b.ab(MS.PAINT, Vector3(-HW + T, H, -HD + T), Vector3(HW - T, H + 0.06, HD - T), c["roof"])
	b.ab(c["floor_m"], Vector3(-HW + T, 0.0, -HD + T), Vector3(HW - T, FLOOR, HD - T), c["floor"])
	# the doorsteps
	HB._step(b, DOOR[0], HD, 1.7, c["step"])
	b.ab(HB.PAVED, Vector3(BACK[0] - 0.75, 0.0, -HD - 0.55), Vector3(BACK[0] + 0.75, 0.1, -HD), c["step"])
	# the name board over the shopfront: a moulded surround, the board in it (the lettering is dress()'s)
	b.ab(MS.PAINT, Vector3(SIGN[0] - 0.1, SIGN[2] - 0.08, HD), Vector3(SIGN[1] + 0.1, SIGN[3] + 0.08, HD + 0.07), c["border"], false)
	b.ab(MS.PAINT_CLEAN, Vector3(SIGN[0], SIGN[2], HD + 0.05), Vector3(SIGN[1], SIGN[3], HD + 0.11), c["board"], false)
	b.solid(Vector3(SIGN[0] - 0.1, SIGN[2] - 0.08, HD), Vector3(SIGN[1] + 0.1, SIGN[3] + 0.08, HD + 0.11))
	# the awning: something to bump into, as drawn
	for aw: Array in awnings():
		var f := _awning_frame(aw)
		var a0: Vector3 = f[0]
		var a1: Vector3 = f[1]
		var along: Vector3 = f[2]
		var dir := (a1 - a0).normalized()
		var bas := Basis(along, along.cross(dir) * -1.0, dir).orthonormalized()
		var mid := (float(aw[1]) + float(aw[2])) * 0.5
		b.cbox((a0 + a1) * 0.5 + along * mid, Vector3(float(aw[2]) - float(aw[1]), 0.05, a0.distance_to(a1)), bas)
	# the crest on the coping: the chopping block and the cleaver in it (dress() draws them)
	b.solid(CREST + Vector3(-0.5, 0.0, -0.5), CREST + Vector3(0.5, 0.62, 0.5))
	b.cbox(CREST + Vector3(-0.05, 0.62 + 0.26, 0.0), Vector3(1.3, 0.62, 0.06), Basis(Vector3.BACK, 0.1))
	# the smokehouse chimney, up from the roof
	b.ab(MS.BRICK_CLEAN, Vector3(CHIMNEY.x - 0.35, H + 0.03, CHIMNEY.z - 0.35), Vector3(CHIMNEY.x + 0.35, CH_TOP, CHIMNEY.z + 0.35), c["brick"])
	_inside_shell(b, HB, look, op, dd)
	IN.build(b, look, HB, c)


# Linings: plaster on every wall, white butcher's tiles to TILE_TOP under a rail, a skirting, a cornice band under the
# ceiling; each runs 2 mm into the doors' casings (house_kit.bands).
const TILE_TOP := 1.5


static func _inside_shell(b, HB, look: int, op: Dictionary, dd: Array) -> void:
	var c := pal(look, HB)
	var iw := W - T * 2.0
	var id := D - T * 2.0
	var tile: Color = c["tile"]
	b.shell(c["in_m"], iw + 0.012, id + 0.012, FLOOR + 0.01, CEIL - 0.004, K.bands(op, 0.06, dd, -1, DK, 1), c["inner"], c["trim"], null, false, 0.012, false)
	b.shell(K.TILE, iw + 0.03, id + 0.03, FLOOR + 0.02, TILE_TOP, K.bands(op, 0.12, dd, -1, DK, 2), Color(tile.r, tile.g, tile.b, 1.0), tile, null, false, 0.033, false)
	b.shell(MS.PAINT_CLEAN, iw + 0.045, id + 0.045, TILE_TOP - 0.035, TILE_TOP + 0.025, K.bands(op, 0.18, dd, -1, DK, 4, 0.14), c["rail"], c["rail"], null, false, 0.0775, false)
	b.shell(MS.PAINT_CLEAN, iw + 0.05, id + 0.05, FLOOR - 0.01, FLOOR + 0.12, K.bands(op, 0.14, dd, -1, DK, 3), c["skirt"], c["skirt"], null, false, 0.065, false)
	# (the cornice under the ceiling is finish2_b9.gd's)


# The awning: [side, from, to] along the wall (u), over the shopfront and the door.
static func awnings() -> Array:
	return [["front", -5.75, 5.75]]


# [the awning's top edge at u = 0, its front edge at u = 0, along the wall, out of it].
static func _awning_frame(aw: Array) -> Array:
	var f := K.wall_frame(aw[0], W, D, 0.0, 0.0)
	var along: Vector3 = f[1]
	var out: Vector3 = f[2]
	var face: Vector3 = (f[0] as Vector3) + out * T * 0.5
	return [face + out * 0.03 + Vector3.UP * AWN_HI, face + out * AWN_OUT + Vector3.UP * AWN_LO, along, out]


# ---------------------------------------------------------------- the dressing

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var HB = load("res://scripts/hollow_buildings.gd")
	var c := pal(look, HB)
	if not _cache.has(look):
		var k := {}
		for d: Dictionary in doors(look):
			DK.draw(k, d)
		for win: Array in SLITS:
			K.window(k, W, D, win, c["trim"], Vector2i(1, 2))
		_glazing(k, FRONT_WIN, c, GLASS_WORDS[look])
		_glazing(k, FRONT_WIN2, c, SIDE_WORDS[look])
		_sign(k, look, c)
		for aw: Array in awnings():
			_awning(k, aw, c)
		_crest(k, c)
		_parapet(k, c)
		_facade_blood(k)
		_chimney(k, c)
		_back(k, c)
		IN.dress(k, look, c)
		_cache[look] = commit(k)
	for part: String in _cache[look]:
		var mi := MeshInstance3D.new()
		mi.name = part
		mi.mesh = _cache[look][part]
		mi.set_meta("no_collide", true)
		if part == "Meat":
			mi.set_meta("clean", true)   # (models.gd _add_grime: no dirt blotches over food)
		elif part == "Glass":
			mi.set_meta("no_grime", true)   # (nor over glass: they were the gray haze in front of the meat: Ted, Dec 23)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	for at: Vector3 in IN.LIGHTS:
		K.light(root, at, c["light"], 0.6, 5.5)


const UV_BUCKETS := ["hc_steam"]


# Buckets into three meshes (dress() says how they differ): "Dressing", the house kit's materials, the bakery's metals and food,
# the halo café's glow and steam; "Meat", fine_kit.gd's substances; "Glass".
static func commit(k: Dictionary) -> Dictionary:
	var out := {}
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var part := "Meat" if FK.owns(m) else ("Glass" if m in ["glass", "show_glass"] else "Dressing")
		if not out.has(part):
			out[part] = ArrayMesh.new()
		var mesh: ArrayMesh = out[part]
		var st: SurfaceTool = k[m]
		if m in UV_BUCKETS:
			st.commit(mesh)   # (normals and UVs set as drawn)
		else:
			st.index()
			st.generate_normals()
			st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(m))
		mesh.surface_set_name(mesh.get_surface_count() - 1, m)   # (so tests/test_faces.gd can say which bucket)
	return out


# The display glass (the case, the two shop windows, the smokehouse door), one sheet a pane: next to nothing straight on, the
# sky and a soft streak on it at a slant. The house kit's glass is a gray sheet at 0.16, and its panes are boxes, so two of them.
const SHOW_GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float face = abs(dot(normalize(NORMAL), VIEW));
	float fres = pow(1.0 - clamp(face, 0.0, 1.0), 4.0);
	float s = fract((lp.x + lp.z * 0.7 + lp.y * 0.55) * 0.42);
	float streak = smoothstep(0.1, 0.16, s) * smoothstep(0.32, 0.26, s) + 0.6 * smoothstep(0.36, 0.38, s) * smoothstep(0.43, 0.41, s);
	ALBEDO = vec3(0.86, 0.92, 0.95);
	ALPHA = clamp(0.016 + 0.025 * streak + 0.26 * fres, 0.0, 0.3);
	ROUGHNESS = 0.04;
	SPECULAR = 0.6;
}
"""


# For fx_warmup.gd.
static func materials() -> Array:
	return [material("show_glass")]


static func CS() -> GDScript:
	return load("res://scripts/computer_shop.gd")


static func HC() -> GDScript:
	return load("res://scripts/halo_cafe.gd")


# A wall's frame: [the wall's middle at u = 0, y = 0; along; out; the basis whose x reads left to right from outside,
# y up, z out].
static func wall_basis(side: String) -> Array:
	var f := K.wall_frame(side, W, D, 0.0, 0.0)
	var out: Vector3 = f[2]
	return [f[0], f[1], out, Basis(Vector3.UP.cross(out), Vector3.UP, out)]


# A shop window: one big pane in a black metal frame, a transom bar with mullions under it; words on the transom light,
# printed in the glass (read the right way from the street, mirrored inside).
static func _glazing(k: Dictionary, win: Array, c: Dictionary, words: String) -> void:
	var wb := wall_basis(win[0])
	var along: Vector3 = wb[1]
	var out: Vector3 = wb[2]
	var bas: Basis = wb[3]
	var base: Vector3 = (wb[0] as Vector3) + out * (T * 0.5 - 0.07)
	var u0: float = float(win[1]) - float(win[2]) * 0.5 + 0.014
	var u1: float = float(win[1]) + float(win[2]) * 0.5 - 0.014
	var y0: float = float(win[3]) + 0.014
	var y1: float = float(win[4]) - 0.014
	var transom := y1 - 0.5
	var at := func(u: float, y: float) -> Vector3:
		return base + along * u + Vector3.UP * y
	var frame: Color = c["glass_frame"]
	var steel := K.s(k, "steel")
	var um := (u0 + u1) * 0.5
	P.hbox(steel, at.call(um, y0 + 0.03), Vector3(u1 - u0, 0.06, 0.09), frame, bas)
	P.hbox(steel, at.call(um, y1 - 0.03), Vector3(u1 - u0, 0.06, 0.088), frame, bas)
	for u: float in [u0 + 0.03, u1 - 0.03]:
		P.hbox(steel, at.call(u, (y0 + y1) * 0.5), Vector3(0.06, y1 - y0 - 0.12, 0.086), frame, bas)
	P.hbox(steel, at.call(um, transom), Vector3(u1 - u0 - 0.12, 0.05, 0.07), frame, bas)
	var n := int(floor((u1 - u0) / 1.3))
	for i in n:
		var u := lerpf(u0, u1, float(i + 1) / (n + 1))
		P.hbox(steel, at.call(u, (y0 + 0.06 + transom - 0.025) * 0.5), Vector3(0.05, transom - 0.025 - y0 - 0.06, 0.07), frame, bas)
	IN._pane(K.s(k, "show_glass"), at.call(um, (y0 + y1) * 0.5), u1 - u0 - 0.1, y1 - y0 - 0.1, along)
	if words == "":
		return
	var ink := Color("#f0e2c8") if c["letter_m"] == "gloss" else Color(c["letter"]).lightened(0.25)
	var st := K.s(k, "gloss")
	var p: Vector3 = at.call(um, (transom + y1) * 0.5 - 0.06)
	CS().text(st, words, Transform3D(bas, p), 0.12, u1 - u0 - 0.4, ink)
	CS().text(st, words, Transform3D(Basis(Vector3.UP, PI) * bas, p), 0.12, u1 - u0 - 0.4, ink)


# The name board's solid capitals (butcher_lettering.gd).
static func _sign(k: Dictionary, look: int, c: Dictionary) -> void:
	var face := HD + 0.114   # (the board is a looks-only box: it grows 4 mm)
	var mid: float = (SIGN[0] + SIGN[1]) * 0.5
	var y: float = (SIGN[2] + SIGN[3]) * 0.5 + 0.06
	var name: String = NAMES[look]
	var h := minf(0.48, (SIGN[1] - SIGN[0] - 0.6) / maxf(LET.width(name), 0.1))
	letters(K.s(k, c["letter_m"]), name, Transform3D(Basis(), Vector3(mid, y, face - 0.002)), h, c["letter"])
	# crossed bones at both ends of the board (dark red ones on a cream board, where bone itself didn't show)
	var pale: bool = Color(c["board"]).get_luminance() > 0.5
	for sx: float in [-1.0, 1.0]:
		var bc := Vector3(mid + sx * 4.83, (SIGN[2] + SIGN[3]) * 0.5, face + 0.04)
		for a: float in [0.62, -0.62]:
			var d := Vector3(cos(a), sin(a), 0.0) * 0.27
			bone(K.s(k, "gloss"), bc - d, bc + d, 0.032, (Color("#8e1b1b") if pale else Color("#efe4cc")) if a > 0.0 else (Color("#7a1616") if pale else Color("#e4d6ba")))
	# a blood-red line under the board
	P.hbox(K.s(k, "hc_glow" if c["letter_m"] == "hc_glow" else "gloss"), Vector3(mid, SIGN[2] - 0.11, HD + 0.075), Vector3(SIGN[1] - SIGN[0] + 0.2, 0.02, 0.02),
			Color(0.9, 0.18, 0.1) if c["letter_m"] == "hc_glow" else Color(c["border"]))


# Solid lettering standing on a board: xf's origin is the middle of the line on the board's face, its +z out of the
# board; h the capitals' height. The faces shade flat, the sides as one smooth run.
static func letters(st: SurfaceTool, text: String, xf: Transform3D, h: float, col: Color) -> void:
	var tris := LET.tris(text)
	P.grp(st)
	var face := P._group
	P.grp(st)
	var side := P._group
	var lift := LET.DEPTH * 0.5
	for i in range(0, tris.size() - 2, 3):
		var a := xf * (Vector3(tris[i].x, tris[i].y, tris[i].z + lift) * h)
		var b := xf * (Vector3(tris[i + 1].x, tris[i + 1].y, tris[i + 1].z + lift) * h)
		var cc := xf * (Vector3(tris[i + 2].x, tris[i + 2].y, tris[i + 2].z + lift) * h)
		var local := (tris[i + 1] - tris[i]).cross(tris[i + 2] - tris[i])
		var g := face if -local.z > local.length() * 0.9 else side
		st.set_smooth_group(g)
		st.set_uv2(Vector2(g, 0))
		CP._tri(st, a, b, cc, col, -(b - a).cross(cc - a))
	P.grp0(st)


# A striped canvas awning on iron arms: the slope in stripes, a scalloped valance along its front, its two cheeks.
static func _awning(k: Dictionary, aw: Array, c: Dictionary) -> void:
	var f := _awning_frame(aw)
	var a0: Vector3 = f[0]
	var a1: Vector3 = f[1]
	var along: Vector3 = f[2]
	var out_dir: Vector3 = f[3]
	var u0: float = aw[1]
	var u1: float = aw[2]
	var cloth := K.s(k, "cloth")
	var stripes: Array = c["awn"]
	var n := int(round((u1 - u0) / 0.42))
	var up := (a1 - a0).cross(along).normalized()
	if up.y < 0.0:
		up = -up
	for i in n:
		var ua := lerpf(u0, u1, float(i) / n)
		var ub := lerpf(u0, u1, float(i + 1) / n)
		var col: Color = stripes[i % 2]
		CP._quad(cloth, a0 + along * ua, a0 + along * ub, a1 + along * ub, a1 + along * ua, col, up)
		var um := (ua + ub) * 0.5
		var drop := Vector3.DOWN * 0.13
		CP._quad(cloth, a1 + along * ua, a1 + along * ub, a1 + along * ub + drop, a1 + along * ua + drop, col, out_dir)
		CP._tri(cloth, a1 + along * ua + drop, a1 + along * ub + drop, a1 + along * um + Vector3.DOWN * 0.2, col, out_dir)
	for u: float in [u0, u1]:
		CP._tri(cloth, a0 + along * u, a1 + along * u, a1 + along * u + Vector3.DOWN * 0.13, stripes[0], along * (1.0 if u > u0 else -1.0))
	var iron := K.s(k, "iron")
	var dark := Color(0.1, 0.09, 0.09)
	for u: float in [u0 + 0.1, -1.0, 2.4, u1 - 0.1]:
		var wall := a0 - out_dir * 0.03 + Vector3.DOWN * 0.62 + along * u
		DK.tube(iron, [wall, a1 + along * u - (a1 - a0).normalized() * 0.03 + Vector3.DOWN * 0.03], 0.014, dark, 6)
		P.hbox(iron, wall + out_dir * 0.012, Vector3(0.08, 0.12, 0.024), dark, Basis(Vector3.UP.cross(out_dir), Vector3.UP, out_dir))


# ---------------------------------------------------------------- the crest, parapet, chimney, back

# The crest on the front coping: a fat round of tree trunk standing on end as a chopping block, a giant cleaver sunk
# in it at a slant, blood down its blade, a splash round it on the block's top.
static func _crest(k: Dictionary, c: Dictionary) -> void:
	var wood := K.s(k, "wood")
	var at := CREST
	var bark := Color("#4a3222")
	var end := Color("#c79a66")
	P.lathe(wood, [[0.0, 0.0, bark], [0.46, 0.0], [0.5, 0.05], [0.5, 0.56], [0.47, 0.6, end], [0.42, 0.62], [0.0, 0.62]], at, 24)
	# its growth rings, a hair over the top
	for r: float in [0.12, 0.22, 0.32]:
		CS().torus(wood, Transform3D(Basis(), at + Vector3(0, 0.621, 0)), r, 0.006, end.darkened(0.25), 24, 4)
	splat(K.s(k, "food"), at + Vector3(0.12, 0.624, 0.08), Vector3.RIGHT, Vector3.BACK, Vector3.UP, 0.13, 31)   # (small enough that its drops land on the block)
	# the cleaver: a steel blade, its edge sunk 12 cm in the block, its heel to the right with the handle
	var tilt := Basis(Vector3.BACK, 0.1)
	var o := at + Vector3(-0.05, 0.62 - 0.12, 0.0)
	var xf := Transform3D(tilt, o)
	var blade := [Vector2(-0.65, 0.0), Vector2(0.62, 0.0), Vector2(0.65, 0.04), Vector2(0.65, 0.66), Vector2(-0.58, 0.66), Vector2(-0.65, 0.58)]
	HC().plate(K.s(k, "steel"), blade, xf, 0.05, Color(0.82, 0.83, 0.85))
	var blood := K.s(k, "food")
	var right := tilt * Vector3.RIGHT
	var upv := tilt * Vector3.UP
	for sg: float in [1.0, -1.0]:
		var n := Vector3.BACK * sg
		# the hanging hole near the spine, a dark disc each side
		_dot(K.s(k, "iron"), xf * Vector3(-0.42, 0.52, sg * 0.0265), right, upv, n, 0.07, Color(0.08, 0.07, 0.07))
		# blood splashed on the blade
		splat(blood, xf * Vector3(-0.1 + 0.2 * sg, 0.3, sg * 0.027), right, upv, n, 0.12, 40 + int(sg))
	# the handle: a steel bolster, a wooden grip with three rivets
	var steel := K.s(k, "steel")
	var h0 := xf * Vector3(0.65, 0.56, 0.0)
	P.tube(steel, [h0, h0 + right * 0.08], 0.05, Color(0.7, 0.71, 0.73), 12)
	P.tube(wood, [h0 + right * 0.08, h0 + right * 0.6], 0.055, Color("#3a2216"), 12)
	for i in 3:
		for sg: float in [1.0, -1.0]:
			_dot(K.s(k, "brass"), h0 + right * (0.18 + i * 0.16) + Vector3.BACK * sg * 0.056, right, upv, Vector3.BACK * sg, 0.012, Color("#c9a24a"))


# The parapet: a horn at each front corner, a row of iron spikes along the front coping.
static func _parapet(k: Dictionary, _c: Dictionary) -> void:
	for sx: float in [-1.0, 1.0]:
		CS().horn(K.s(k, "gloss"), Vector3(sx * (HW - 0.12), TOP - 0.02, HD - 0.18), Vector3(sx * 0.35, 1.0, 0.15), Vector3(-sx, 0.2, 0.0), 1.0, 0.15,
				Color("#d9cdb5"), Color("#2a1a16"))
	for i in 18:
		var x := lerpf(-5.4, 5.4, i / 17.0)
		if absf(x) < 1.0:
			continue
		P.lathe(K.s(k, "iron"), [[0.0, 0.0, Color(0.16, 0.14, 0.13)], [0.045, 0.0], [0.04, 0.02], [0.0, 0.3]], Vector3(x, TOP - 0.01, HD - 0.12), 8)


# The smokehouse chimney's cap and a slow smoke out of it, an ember glow round its mouth.
static func _chimney(k: Dictionary, c: Dictionary) -> void:
	var at := Vector3(CHIMNEY.x, CH_TOP, CHIMNEY.z)
	P.hbox(K.s(k, "paint"), at + Vector3(0, 0.05, 0), Vector3(0.86, 0.1, 0.86), Color(c["coping"]).darkened(0.2))
	P.hbox(K.s(k, "iron"), at + Vector3(0, 0.103, 0), Vector3(0.44, 0.012, 0.44), Color(0.06, 0.05, 0.05))
	P.hbox(K.s(k, "hc_glow"), at + Vector3(0, 0.11, 0), Vector3(0.36, 0.006, 0.36), Color(0.95, 0.35, 0.1))
	_smoke(k, at + Vector3(0, 0.1, 0), 0.7, 1.6, c["steam"], 0.37)


# Two crossed cards of smoke (the halo café's hc_steam), standing on `foot`, w wide and h tall.
static func _smoke(k: Dictionary, foot: Vector3, w: float, h: float, tint: Color, phase: float) -> void:
	var st: SurfaceTool = CS().uv_st(k, "hc_steam")
	for ang: float in [0.6, 0.6 + PI * 0.5]:
		var ax := Vector3(cos(ang), 0.0, sin(ang)) * w * 0.5
		var n := Vector3(-sin(ang), 0.0, cos(ang))
		CS().uv_quad(st, foot - ax, foot + ax, foot + ax + Vector3.UP * h, foot - ax + Vector3.UP * h, n, Vector2(0, 0), Vector2(1, 1),
				Color(tint.r, tint.g, tint.b, phase))


# Out back: a plate by the door, the chute's steel frame and its plate, blood by both (a handprint, a splash and its
# runs down the wall by the chute).
static func _back(k: Dictionary, c: Dictionary) -> void:
	var z := -HD - 0.004
	var bas := Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD)
	var plate_at := Vector3(BACK[0] + 1.0, 1.55, z)
	P.hbox(K.s(k, "paint"), plate_at - Vector3(0, 0, 0.004), Vector3(0.72, 0.16, 0.008), Color("#1d1615"))
	CS().text(K.s(k, "gloss"), BACK_PLATE, Transform3D(bas, plate_at + Vector3(0, -0.02, -0.0085)), 0.04, 0.66, Color("#e2552a"))
	# the chute: a steel angle round its mouth and a plate over it
	var steel := K.s(k, "steel")
	var sc := Color(0.55, 0.56, 0.58)
	var cx: float = CHUTE[0]
	var hw: float = float(CHUTE[1]) * 0.5
	var zo := -HD - 0.02
	for sx: float in [-1.0, 1.0]:
		P.hbox(steel, Vector3(cx + sx * (hw + 0.03), CHUTE[2] * 0.5, zo), Vector3(0.06, CHUTE[2], 0.04), sc)
	P.hbox(steel, Vector3(cx, float(CHUTE[2]) + 0.03, zo), Vector3(CHUTE[1] + 0.12, 0.06, 0.04), sc)
	var cp := Vector3(cx, float(CHUTE[2]) + 0.2, z)
	P.hbox(K.s(k, "paint"), cp - Vector3(0, 0, 0.004), Vector3(0.7, 0.14, 0.008), Color("#d8cbb0"))
	CS().text(K.s(k, "gloss"), CHUTE_PLATE, Transform3D(bas, cp + Vector3(0, -0.018, -0.0085)), 0.036, 0.64, Color("#7a1414"))
	var food := K.s(k, "food")
	var n := Vector3.FORWARD
	var r := Vector3.LEFT
	splat(food, Vector3(cx + 0.62, 0.55, z - 0.002), r, Vector3.UP, n, 0.16, 51)
	handprint(food, Vector3(BACK[0] - 0.75, 1.2, z - 0.002), r, Vector3.UP, n, 1.0, 7)


# A cartoon bone from a to b: a round shaft, two knobs at each end.
static func bone(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var d := (b - a).normalized()
	var side := d.cross(Vector3.BACK).normalized() if absf(d.z) < 0.9 else d.cross(Vector3.UP).normalized()
	P.tube(st, [a + d * r, b - d * r], r, col, 8)
	for e: Array in [[a, -1.0], [b, 1.0]]:
		for sg: float in [-1.0, 1.0]:
			var kc: Vector3 = (e[0] as Vector3) + side * sg * r * 0.95 + d * float(e[1]) * r * 0.3
			P.blob(st, kc - Vector3.UP * r * 1.15, Vector3(r * 1.15, r * 1.15, r * 1.15), col, 0.0, 0.0, Color(-1, 0, 0), 5)


# A splash and a handprint by the shop door. (No blood runs or drips anywhere on this shop: Ted, Dec 19, "Remove all the
# blood drips".)
static func _facade_blood(k: Dictionary) -> void:
	var food := K.s(k, "food")
	var face := HD + 0.006
	handprint(food, Vector3(DOOR[0] + float(DOOR[1]) * 0.5 + 0.42, 1.3, face), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 1.0, 21)
	splat(food, Vector3(DOOR[0] - float(DOOR[1]) * 0.5 - 0.55, 0.62, face), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.17, 22)


# ---------------------------------------------------------------- cartoon blood

# A splash of blood lying flat on a surface: c its middle (lifted a few mm off the surface by the caller), right and up
# along it, n out of it; r about its radius. A wobbly round blot and a few drops flung round it. One-sided.
static func splat(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, n: Vector3, r: float, seed: int, col := BLOOD) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var m := 18
	var ph := rng.randf() * TAU
	var pts := []
	for i in m:
		var a := TAU * i / m
		var kk := 1.0 + 0.16 * sin(a * 3.0 + ph) + 0.1 * sin(a * 5.0 - ph * 1.3) + 0.07 * sin(a * 8.0 + ph * 2.0)
		pts.append(c + (right * cos(a) + up * sin(a)) * r * kk)
	for i in m:
		CP._tri(st, c, pts[i], pts[(i + 1) % m], col, n)
	for j in rng.randi_range(3, 6):
		var a := rng.randf() * TAU
		var d := r * rng.randf_range(1.25, 1.9)
		_dot(st, c + (right * cos(a) + up * sin(a)) * d + n * 0.0005, right, up, n, r * rng.randf_range(0.07, 0.18), col)


# A round drop lying flat (8 sides).
static func _dot(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, n: Vector3, r: float, col: Color) -> void:
	var m := 8 if r < 0.04 else 14
	for i in m:
		var a0 := TAU * i / m
		var a1 := TAU * (i + 1) / m
		CP._tri(st, c, c + (right * cos(a0) + up * sin(a0)) * r, c + (right * cos(a1) + up * sin(a1)) * r, col, n)


# A bloody handprint, flat (s: its size, 1 a big hand): the palm, four fingers and a thumb.
static func handprint(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, n: Vector3, s: float, _seed: int, col := BLOOD) -> void:
	var m := 14
	for i in m:
		var a0 := TAU * i / m
		var a1 := TAU * (i + 1) / m
		CP._tri(st, c, c + (right * cos(a0) * 0.052 + up * sin(a0) * 0.06) * s, c + (right * cos(a1) * 0.052 + up * sin(a1) * 0.06) * s, col, n)
	var lift := n * 0.0004
	for f: Array in [[-0.034, 0.05, 0.05, -0.12], [-0.012, 0.058, 0.064, -0.03], [0.012, 0.058, 0.068, 0.03], [0.034, 0.05, 0.056, 0.12]]:
		var base := c + (right * float(f[0]) + up * float(f[1])) * s + lift
		var dir := (up * cos(float(f[3])) + right * sin(float(f[3]))).normalized()
		_finger(st, base, dir, right, n, float(f[2]) * s, 0.0085 * s, col)
	_finger(st, c + (right * 0.045 - up * 0.01) * s + lift, (right * 0.85 + up * 0.5).normalized(), right, n, 0.05 * s, 0.009 * s, col)


static func _finger(st: SurfaceTool, base: Vector3, dir: Vector3, right: Vector3, n: Vector3, len: float, w: float, col: Color) -> void:
	var side := n.cross(dir).normalized() * w
	CP._quad(st, base - side, base + side, base + dir * len + side, base + dir * len - side, col, n)
	_dot(st, base + dir * len + n * 0.0003, side.normalized(), dir, n, w, col)


# ---------------------------------------------------------------- materials

static var _mats := {}


static func material(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"hc_steam", "hc_glow", "hc_cloud":
			out = HC().material(m)
		"steel", "polished", "chrome", "iron", "china", "wood", "food", "led_blue":
			out = load("res://scripts/bakery.gd")._mat(m)   # (the kitchen kit's metals, its wood and food, as the bakery has them)
		"show_glass":
			out = ShaderMaterial.new()
			out.shader = Shader.new()
			out.shader.code = SHOW_GLASS
		_:
			out = FK.material(m) if FK.owns(m) else K.dmat(m)
	_mats[m] = out
	return out


# Every way out drawn open, for the escape test: [the middle of the clear opening on its sill, out] (building space).
# The two casements and the delivery chute (its foot on the shop's floor level inside).
static func open_windows(_look: int) -> Array:
	var res := K.open_list(W, D, SLITS)
	res.append([Vector3(CHUTE[0], FLOOR, -HD + T * 0.5), Vector3.FORWARD])
	return res
