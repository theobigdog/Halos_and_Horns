# Decorative lights for heaven and hell (Ted, Dec 13: "Can you add a few lighting options with a demon theme, and then
# some matching ones with an angel theme? We have candles, and lights, and lamps, and street lights and lanterns, but
# nothing with a hellish, nor heavenish look. These are intended to be more decorative, than used as light sources for
# the game, but they should still produce light.").
#
# Five matched pairs, "building" kinds (HollowBuildings.HOLY_LIGHTS): scenery placed, turned, raised and resized in
# Creative like the hooks and fountains, never a disguise. Front +z, origin the bottom middle.
#   street lamp   heaven: a fluted white marble column, a gilded capital with a pair of golden wings, a frosted globe
#                 framed by a golden halo, a star on top. hell: a twisted forged-iron post with a horned skull for a
#                 collar, a horn-shaped iron crook carrying a horned cage lantern of ember glass.
#   wall sconce   (its back flat at z = 0, for a wall, like the hooks) heaven: golden wings spread from a gold-rimmed
#                 marble plaque, a flame-shaped frosted glass on a gilded arm, a halo behind it, a star above.
#                 hell: a horned skull with glowing eyes on a riveted iron plate, under it an iron arm holding a spiked
#                 cup of coals that burns.
#   chandelier    (it hangs: its top is the ceiling mount) heaven: a golden halo ring of six candles in marble cups,
#                 three little wings and a golden star below. hell: a spiked iron wheel of red candles on three chains,
#                 three horns rising from its rim, a horned skull hanging under it.
#   standing      heaven: a candelabra (marble foot, gilded stem with wings, five candles joined by a halo ring).
#                 hell: a brazier (a clawed iron tripod, a bowl of glowing coals and flames between two great horns,
#                 a skull on its front).
#   path light    heaven: a fluted marble bollard, a glowing orb in a halo ring with little wings. hell: a twisted
#                 iron post, a bone ribcage round an ember, a small horned skull on top.
# All fit a medieval map and a modern one (the lamps stand where street lights would).
#
# Light: each has ONE small OmniLight (no shadows, no specular glint, no fog haze: main.make_lamp's rules after Ted's
# "orbs", Nov 29) in a Lamp (lamp.gd, steady, never flickering). The street lamps and path lights follow the daylight
# (on from dusk, like the street lights and lantern posts); the sconces, chandeliers, candelabra and brazier always
# burn (like candles and torches). The fixture's own meshes are on a render layer its light skips (FIXTURE_LAYER), so
# the light never blows its own gold and marble out a few centimetres away (and glow never catches them); it lights
# the ground, walls and everything else round it. A second, soft "Fill" light (a child of the first, on and off with
# it) lights only the fixture, flat (no fall-off), at 0.45 / 0.7: the flames' glow on their own metal and bone, never
# brighter than the glow threshold. The sun and other lights still light the fixture.
#
# Flicker safety (Ted: the bus exhaust "will warrant an epilepsy warning"): every glowing part stays under the glow
# threshold (graphics.gd: 0.95; the brightest here is 0.78 linear), flames sway and breathe slowly (0.3 to 0.45 times
# a second, brightness +-8%), coals glow in a slow wave (0.25 a second, +-18%), the lights themselves never change.
# No particles; feathers in a wing are each tilted a few degrees from the next, so no two lie in one plane.
#
# Built once per kind with playground.gd's Kit (lathe, tube, torus, blob) and the fountains' horned skull and tapers
# (fountains.gd, its marble / gold / iron / bone materials), shared by every copy.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const FT = preload("res://scripts/fountains.gd")
const F16 = preload("res://scripts/finish2_b16.gd")   # (Dec 24: horns that bend smoothly)
const Lamp = preload("res://scripts/lamp.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const WallSconces = preload("res://scripts/wall_sconces.gd")   # (Dec 20)
const CeilingLamps = preload("res://scripts/ceiling_lamps.gd")   # (Dec 29: medieval and contemporary)
const StreetLamps = preload("res://scripts/street_lamps.gd")   # (Dec 22: cast-iron lamp posts; the only kinds here with looks)

const KINDS := {
	"holy_street_lamp": "Heavenly street lamp (marble, haloed globe)",
	"hell_street_lamp": "Hellish street lamp (iron, skull, ember cage)",
	"holy_sconce": "Heavenly wall sconce (golden wings)",
	"hell_sconce": "Hellish wall sconce (horned skull, coals)",
	"holy_chandelier": "Heavenly chandelier (golden halo of candles)",
	"hell_chandelier": "Hellish chandelier (iron wheel, horns, skull)",
	"holy_candelabra": "Heavenly candelabra (standing, gold and marble)",
	"hell_brazier": "Hellish brazier (clawed tripod, coals)",
	"holy_path_light": "Heavenly path light (orb in a halo)",
	"hell_path_light": "Hellish path light (ribcage ember)",
	# (Ted, Dec 20: contemporary and medieval wall sconces, wall_sconces.gd)
	"sconce_modern_updown": "Contemporary wall sconce (up-and-down light)",
	"sconce_modern_globes": "Contemporary wall sconce (two glass globes)",
	"sconce_modern_shade": "Contemporary wall sconce (swing arm, linen shade)",
	"sconce_medieval_torch": "Medieval wall sconce (torch in an iron cage)",
	"sconce_medieval_candles": "Medieval wall sconce (three candles, wrought iron)",
	"sconce_medieval_mirror": "Medieval wall sconce (candle and tin reflector)",
	# (Dec 22: cast-iron lamp posts, street_lamps.gd)
	"lamp_post_1": "Cast-iron lamp post (one lantern)",
	"lamp_post_2": "Cast-iron lamp post (two lanterns)",
	"lamp_post_3": "Cast-iron lamp post (three lanterns)",
	"lamp_post_5": "Cast-iron lamp post (five lanterns)",
	# (Dec 29: ceiling_lamps.gd)
	"chandelier_wheel": "Medieval chandelier (wagon wheel, candles)",
	"ceiling_enamel": "Contemporary ceiling lamp (enamel shade)",
	"ceiling_globes": "Contemporary ceiling lamp (glass globes)",
}
# Against a wall (their back at z = 0, standing out toward +z).
const WALL := ["holy_sconce", "hell_sconce", "sconce_modern_updown", "sconce_modern_globes", "sconce_modern_shade",
		"sconce_medieval_torch", "sconce_medieval_candles", "sconce_medieval_mirror"]

# (render layer 19: only these fixtures use it; cameras and the sun see every layer, the fixture's own light skips it)
const FIXTURE_LAYER := 1 << 18

# Vertex colours, as seen
const MARBLE := Color(0.97, 0.96, 0.94)
const GOLD := Color(0.96, 0.77, 0.36)
const IRON := Color(0.2, 0.19, 0.2)
const BONE := Color(0.86, 0.8, 0.66)
const HORN := Color(0.2, 0.16, 0.14)
const WAX_W := Color(0.96, 0.93, 0.85)
const WAX_R := Color(0.45, 0.06, 0.05)
const COAL := Color(0.1, 0.08, 0.07)
const EYE := Color(1.0, 0.3, 0.06)
const GLASS := Color(1.0, 0.5, 0.5)
# The lights' colours
const HOLY_LIGHT := Color(1.0, 0.9, 0.74)
const CANDLE_LIGHT := Color(1.0, 0.85, 0.62)
const HELL_LIGHT := Color(1.0, 0.36, 0.14)

# bucket -> how it is drawn (the fountains' stone shader for marble, gold, iron and bone; this file's own for the rest)
const FT_MODES := {"marble": 1, "gold": 3, "iron": 4, "bone": 7}
const GLOW_MODES := {"flame_holy": 0, "flame_hell": 1, "glass_holy": 2, "glass_ember": 3, "glow": 4}   # ("glow": a skull's eyes)
const SOLID_MODES := {"wax_white": 0, "wax_red": 0, "coals": 1}

static var _built := {}
static var _mats := {}
static var _shaders := {}


static func size(kind: String) -> Vector3:
	return _data(kind)["size"]


static func make(kind: String, look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "holy_street_lamp"
	var b := _data(kind, look)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	root.set_meta("holy_lights", kind)
	for e: Array in b["parts"]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.material_override = material(e[0])
		mi.layers = FIXTURE_LAYER
		if GLOW_MODES.has(e[0]) or e[0] in ["coals", "opal", "linen"] or e[0] in StreetLamps.GLOWS:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_grime", true)
		if str(e[0]).begins_with("flame_"):
			FlameFX.dress(mi)
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in b["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var spec: Dictionary = b["light"]
	var l := OmniLight3D.new()
	l.name = "Light"
	l.light_color = spec["color"]
	l.light_energy = spec["energy"]
	l.omni_range = spec["range"]
	l.shadow_enabled = false
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.light_cull_mask = 0xFFFFF & ~FIXTURE_LAYER
	# ...and a soft, flat light over the fixture alone (the flames' glow on its own gold, iron and bone): no fall-off
	# with distance (attenuation 0), so nothing near it is lit more than its energy (under the glow threshold
	# whatever the colour); a child of the main light, so it goes on and off with it.
	var fl := OmniLight3D.new()
	fl.name = "Fill"
	fl.light_color = spec["color"]
	fl.light_energy = 0.7 if kind.begins_with("hell") else 0.45
	fl.omni_range = spec["fill"]
	fl.omni_attenuation = 0.0
	fl.shadow_enabled = false
	fl.light_specular = 0.0
	fl.light_volumetric_fog_energy = 0.0
	fl.light_cull_mask = FIXTURE_LAYER
	l.add_child(fl)
	var lamp := Lamp.new()
	lamp.name = "Lamp"
	lamp.position = spec["at"]
	lamp.setup(l, spec["sensor"], 0.0)
	root.add_child(lamp)
	return root


# Every material these use (fx_warmup.gd compiles them before a round).
static func materials() -> Array:
	var out := []
	for bk in FT_MODES.keys() + GLOW_MODES.keys() + SOLID_MODES.keys() + WallSconces.BUCKETS + StreetLamps.BUCKETS + CeilingLamps.BUCKETS:
		out.append(material(bk))
	return out


static func material(bucket: String) -> Material:
	if FT_MODES.has(bucket):
		return FT.mat(FT_MODES[bucket])
	if bucket in WallSconces.BUCKETS:
		return WallSconces.material(bucket)
	if bucket in CeilingLamps.BUCKETS:
		return CeilingLamps.material(bucket)
	if bucket in StreetLamps.BUCKETS:
		return StreetLamps.material(bucket)
	if bucket == "flame_holy" or bucket == "flame_hell":   # (Dec 14: the shared flame, flame_fx.gd)
		return FlameFX.material("holy" if bucket == "flame_holy" else "hell")
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		if SOLID_MODES.has(bucket):
			m.shader = _sh("solid", SOLID_SHADER)
			m.set_shader_parameter("mode", SOLID_MODES[bucket])
		else:
			m.shader = _sh("glow", GLOW_SHADER)
			m.set_shader_parameter("mode", GLOW_MODES.get(bucket, 4))
		_mats[bucket] = m
	return _mats[bucket]


static func _sh(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = s
	return _shaders[key]


static func _data(kind: String, look := 0) -> Dictionary:
	if not KINDS.has(kind):
		kind = "holy_street_lamp"
	var key := kind if look == 0 or not StreetLamps.has(kind) else "%s#%d" % [kind, look]
	if not _built.has(key):
		_built[key] = _build(kind, look)
	return _built[key]


static func _build(kind: String, look := 0) -> Dictionary:
	var k := PG.Kit.new()
	var lt := {}
	match kind:
		"holy_street_lamp": _holy_street(k, lt)
		"hell_street_lamp": _hell_street(k, lt)
		"holy_sconce": _holy_sconce(k, lt)
		"hell_sconce": _hell_sconce(k, lt)
		"holy_chandelier": _holy_chandelier(k, lt)
		"hell_chandelier": _hell_chandelier(k, lt)
		"holy_candelabra": _holy_candelabra(k, lt)
		"hell_brazier": _hell_brazier(k, lt)
		"holy_path_light": _holy_path(k, lt)
		"hell_path_light": _hell_path(k, lt)
		_:
			var s: Array = StreetLamps.build(kind, look, k) if StreetLamps.has(kind) else CeilingLamps.build(kind, k) if CeilingLamps.has(kind) else WallSconces.build(kind, k)
			_light(lt, s[0], s[1], s[2], s[3], StreetLamps.has(kind), s[4])
	var d: Dictionary = k.done()
	var box := AABB()
	var first := true
	for e: Array in d["parts"]:
		var bb: AABB = (e[1] as ArrayMesh).get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	var hx := maxf(absf(box.position.x), absf(box.end.x))
	var hz := maxf(absf(box.position.z), absf(box.end.z))
	var sz := Vector3(hx * 2.0, box.end.y, box.end.z if kind in WALL else hz * 2.0)
	return {"parts": d["parts"], "shapes": d["shapes"], "light": lt, "size": sz}


# `fill`: how far the fixture's own soft light reaches over the fixture itself (see make()).
static func _light(lt: Dictionary, at: Vector3, col: Color, energy: float, rng: float, sensor: bool, fill: float) -> void:
	lt["at"] = at
	lt["color"] = col
	lt["energy"] = energy
	lt["range"] = rng
	lt["sensor"] = sensor
	lt["fill"] = fill


# ---------------------------------------------------------------- pieces

# A flame standing at `base`, h tall, r at its widest: the shared flame (flame_fx.gd; Ted, Dec 14: the brazier's
# solid teardrop tongues read as "a flat cartoon tulip"). `phase` is its own clock. (`sides` and `lean` were the old
# mesh tongue's: the shared flame leans and licks by itself.)
static func _flame(k, bucket: String, base: Vector3, h: float, r: float, phase: float, _sides := 10, _lean := Vector3.ZERO) -> void:
	FlameFX.add(k.st(bucket), base, h, r, {"seed": phase})


# A fire over a bed of coals (the brazier, the sconce's cup): the shared flame's bed of tongues.
static func _fire(k, bucket: String, centre: Vector3, rad: float, h: float, phase: float, embers := 0.6) -> void:
	FlameFX.bed(k.st(bucket), centre, rad, rad, h, phase, {"embers": embers})


# One triangle with a colour per corner, wound to face `out` (as Kit.tri does).
static func _vtri(st: SurfaceTool, p: Array, c: Array, out: Vector3) -> void:
	var order := [0, 1, 2]
	if ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3)).dot(out) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		st.set_color(c[i])
		st.set_uv(Vector2.ZERO)
		st.add_vertex(p[i])


# A candle standing at `at` (its foot), r round, h tall, a slightly dished top; `drips` runs of wax down its side;
# its flame on top. Returns the flame's middle.
static func _candle(k, at: Vector3, r: float, h: float, wax: String, flame: String, phase: float, drips := 0) -> Vector3:
	var col := WAX_W if wax == "wax_white" else WAX_R
	var s: SurfaceTool = k.st(wax)
	k.lathe(s, [[0.0, 0.0, col], [r, 0.0, null, true], [r, h - r * 0.4], [r * 0.82, h, null, true], [r * 0.3, h - r * 0.15], [0.0, h - r * 0.2]], 12, at)
	for i in drips:
		var a := TAU * (float(i) / maxf(drips, 1) + phase)
		var ln := r * (1.2 + 0.9 * fposmod(phase * 7.0 + i * 0.37, 1.0))
		k.blob(s, at + Vector3(cos(a) * r * 0.97, h - r * 0.4 - ln * 0.5, sin(a) * r * 0.97), Vector3(r * 0.32, ln * 0.5 + r * 0.2, r * 0.32), col, 4, 8)
	var fh := r * 3.8
	_flame(k, flame, at + Vector3(0.0, h - r * 0.12, 0.0), fh, r * 0.78, phase)
	return at + Vector3(0.0, h + fh * 0.35, 0.0)


# A spike from a to b, round, r at its base.
static func _spike(k, s: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 8) -> void:
	FT._taper(k, s, [a, a.lerp(b, 0.5), b], [r, r * 0.55, 0.0], col, n)


# A feather (a leaf with some thickness) from root along dir, its flat facing nrm turned `tilt` about its length.
static func _feather(k, s: SurfaceTool, root: Vector3, dir: Vector3, nrm: Vector3, length: float, width: float, col: Color, thick: float, tilt: float) -> void:
	k.grp(s)
	dir = dir.normalized()
	nrm = nrm.rotated(dir, tilt)
	var across := dir.cross(nrm).normalized()
	var n := across.cross(dir).normalized()
	var ws := [0.32, 0.86, 1.0, 0.78, 0.0]
	var top := []
	var bot := []
	for i in ws.size():
		var t := float(i) / (ws.size() - 1)
		var c := root + dir * length * t + n * sin(t * PI) * length * 0.05
		var hw: float = width * 0.5 * float(ws[i])
		var th := thick * 0.5 * (1.0 - t * 0.7)
		top.append([c - across * hw + n * th, c + across * hw + n * th])
		bot.append([c - across * hw - n * th, c + across * hw - n * th])
	for i in ws.size() - 1:
		k.quad(s, top[i][0], top[i][1], top[i + 1][1], top[i + 1][0], col, n)
		k.quad(s, bot[i][0], bot[i][1], bot[i + 1][1], bot[i + 1][0], col, -n)
		k.quad(s, top[i][0], bot[i][0], bot[i + 1][0], top[i + 1][0], col, -across)
		k.quad(s, top[i][1], bot[i][1], bot[i + 1][1], top[i + 1][1], col, across)
	k.quad(s, top[0][0], top[0][1], bot[0][1], bot[0][0], col, -dir)


# A wing of feathers from the shoulder sh (after the fountains' angel): `ax` out along the wing, `upv` up its plane.
# Primaries fan up from the wrist, secondaries hang along the arm, coverts lie over them. Each feather is tilted 4
# degrees from its neighbours (primaries on whole steps, secondaries on half steps) and the coverts sit well proud,
# so no two feathers share a plane (they would flicker where they overlap).
static func _wing(k, s: SurfaceTool, sh: Vector3, ax: Vector3, upv: Vector3, size: float, col: Color) -> void:
	ax = ax.normalized()
	upv = (upv - ax * upv.dot(ax)).normalized()
	var nrm := ax.cross(upv).normalized()
	var wrist := sh + ax * 0.34 * size + upv * 0.2 * size
	var elbow := sh + ax * 0.17 * size + upv * 0.06 * size
	k.blob(s, sh, Vector3.ONE * 0.05 * size, col, 5, 8)
	FT._taper(k, s, [sh, elbow, wrist], [0.045 * size, 0.04 * size, 0.03 * size], col, 7)
	var step := deg_to_rad(4.0)
	for i in 7:   # primaries
		var ang := deg_to_rad(18.0 + i * 11.0)
		var d := ax * cos(ang) + upv * sin(ang)
		_feather(k, s, wrist - d * 0.04 * size, d, nrm, (0.62 - absf(i - 2.5) * 0.04) * size, 0.13 * size, col, 0.016 * size, (i - 3) * step)
	for i in 6:   # secondaries
		var f := float(i) / 5.0
		var root := sh.lerp(wrist, 0.25 + f * 0.7) - nrm * 0.012 * size
		var ang := deg_to_rad(-78.0 + f * 80.0)
		var d := ax * cos(ang) + upv * sin(ang)
		_feather(k, s, root, d, nrm, (0.44 + f * 0.08) * size, 0.12 * size, col, 0.016 * size, (i - 2.5) * step)
	for i in 6:   # coverts
		var f := float(i) / 5.0
		var root := sh.lerp(wrist, 0.15 + f * 0.8) + nrm * 0.026 * size
		var ang := deg_to_rad(-55.0 + f * 95.0)
		var d := ax * cos(ang) + upv * sin(ang)
		_feather(k, s, root, d, nrm, 0.24 * size, 0.1 * size, col, 0.014 * size, (i - 2.5) * step)


# A flat star (8 rays, long and short by turns) in the plane of u and v, round in section.
static func _star(k, s: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, size: float, col: Color) -> void:
	k.blob(s, c, Vector3.ONE * size * 0.2, col, 5, 10)
	for i in 8:
		var a := TAU * i / 8.0
		var d := u * cos(a) + v * sin(a)
		var ln := size * (1.0 if i % 2 == 0 else 0.55)
		FT._taper(k, s, [c, c + d * ln * 0.5, c + d * ln], [size * 0.13, size * 0.07, 0.0], col, 6)


# A starburst seen the same from every side: six long rays on the axes, eight short ones between.
static func _star3(k, s: SurfaceTool, c: Vector3, size: float, col: Color) -> void:
	k.blob(s, c, Vector3.ONE * size * 0.22, col, 6, 10)
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		FT._taper(k, s, [c, c + d * size * 0.5, c + d * size], [size * 0.13, size * 0.07, 0.0], col, 6)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var d := Vector3(sx, sy, sz).normalized()
				FT._taper(k, s, [c, c + d * size * 0.28, c + d * size * 0.55], [size * 0.1, size * 0.05, 0.0], col, 5)


# A heap of coals (lumps in a mound round c, the middle ones hottest: vertex alpha = heat), from its own fixed seed.
static func _coals(k, c: Vector3, rad: float, count: int, size: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var s: SurfaceTool = k.st("coals")
	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(float(i) / count) * rad if i > 0 else 0.0
		var p := c + Vector3(cos(a) * d, (1.0 - d / rad) * size * 0.7 + rng.randf() * size * 0.25, sin(a) * d)
		var r := size * (0.6 + rng.randf() * 0.45)
		var heat := clampf(0.3 + 0.7 * (1.0 - d / rad) * (0.6 + 0.4 * rng.randf()), 0.0, 1.0)
		k.blob(s, p, Vector3(r, r * 0.72, r * 0.9), Color(COAL.r, COAL.g, COAL.b, heat), 5, 8, 0.22)


# A chain of round links from a to b (each link at right angles to the last).
static func _chain(k, s: SurfaceTool, a: Vector3, b: Vector3, link: float, bar: float, col: Color) -> void:
	var d := b - a
	var n := maxi(int(round(d.length() / (link * 1.45))), 1)
	var dir := d.normalized()
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var side2 := dir.cross(side).normalized()
	for i in n + 1:
		k.torus(s, a + d * (float(i) / n), side if i % 2 == 0 else side2, link, bar, col, 12, 5)


# A forged iron collar round a post at height y.
static func _collar(k, s: SurfaceTool, y: float, r: float, h: float) -> void:
	k.lathe(s, [[0.0, y, IRON], [r * 0.9, y, null, true], [r, y + h * 0.25], [r, y + h * 0.75], [r * 0.9, y + h, null, true], [0.0, y + h]], 20)


# Three bars twisted round a post (forged ironwork) from y0 to y1.
static func _twist(k, s: SurfaceTool, y0: float, y1: float, rad: float, bar: float, turns: float, segs: int) -> void:
	for t in 3:
		var pts := []
		for q in segs + 1:
			var f := float(q) / segs
			var a := TAU * t / 3.0 + f * turns * TAU
			pts.append(Vector3(cos(a) * rad, lerpf(y0, y1, f), sin(a) * rad))
		k.tube(s, pts, bar, IRON, 8)


static func _flute(a: float) -> float:
	return absf(sin(a * 6.0)) - 1.0


# ---------------------------------------------------------------- the street lamps

static func _holy_street(k, lt: Dictionary) -> void:
	var m: SurfaceTool = k.st("marble")
	var g: SurfaceTool = k.st("gold")
	k.lathe(m, [[0.0, 0.0, MARBLE], [0.32, 0.0, null, true], [0.32, 0.1], [0.29, 0.13, null, true], [0.29, 0.2], [0.25, 0.24, null, true],
			[0.2, 0.3], [0.16, 0.36], [0.13, 0.42, null, true], [0.0, 0.42]], 40)
	k.lathe(m, [[0.0, 0.4, MARBLE], [0.085, 0.4, null, true, 0.07], [0.07, 2.52, null, false, 0.07], [0.0, 2.52]], 48, Vector3.ZERO, _flute)
	k.torus(g, Vector3(0, 0.445, 0), Vector3.UP, 0.088, 0.016, GOLD, 32, 8)
	k.lathe(g, [[0.0, 2.49, GOLD], [0.078, 2.49, null, true], [0.078, 2.55], [0.095, 2.575, null, true], [0.13, 2.65], [0.16, 2.69, null, true],
			[0.16, 2.72], [0.0, 2.72]], 32)
	k.lathe(g, [[0.0, 2.715, GOLD], [0.05, 2.715, null, true], [0.06, 2.76], [0.1, 2.82], [0.13, 2.87, null, true], [0.118, 2.885], [0.0, 2.86]], 32)
	k.blob(k.st("glass_holy"), Vector3(0, 3.04, 0), Vector3(0.2, 0.21, 0.2), GLASS, 14, 28)
	k.torus(g, Vector3(0, 3.04, 0), Vector3.BACK, 0.235, 0.014, GOLD, 56, 8)
	k.lathe(g, [[0.0, 3.2, GOLD], [0.09, 3.2, null, true], [0.085, 3.23], [0.06, 3.26], [0.03, 3.285], [0.014, 3.3, null, true], [0.012, 3.33], [0.0, 3.34]], 24)
	_star(k, g, Vector3(0, 3.42, 0), Vector3.RIGHT, Vector3.UP, 0.09, GOLD)
	for sx: float in [-1.0, 1.0]:
		_wing(k, g, Vector3(0.09 * sx, 2.64, -0.03), Vector3(sx, 0.12, -0.25), Vector3.UP, 0.6, GOLD)
	k.cyl_shape(Vector3(0, 0.21, 0), 0.32, 0.42)
	k.cyl_shape(Vector3(0, 1.57, 0), 0.09, 2.3)
	k.cyl_shape(Vector3(0, 3.0, 0), 0.25, 0.7)
	_light(lt, Vector3(0, 3.04, 0), HOLY_LIGHT, 1.6, 9.0, true, 1.4)


static func _hell_street(k, lt: Dictionary) -> void:
	var i: SurfaceTool = k.st("iron")
	var b: SurfaceTool = k.st("bone")
	k.lathe(i, [[0.0, 0.0, IRON], [0.3, 0.0, null, true], [0.3, 0.07], [0.27, 0.1, null, true], [0.22, 0.14], [0.2, 0.2, null, true],
			[0.14, 0.26], [0.1, 0.34, null, true], [0.0, 0.34]], 40)
	for j in 6:
		var a := TAU * j / 6.0 + PI / 6.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_spike(k, i, d * 0.24 + Vector3(0, 0.13, 0), d * 0.38 + Vector3(0, 0.32, 0), 0.03, IRON)
	k.tube(i, [Vector3(0, 0.3, 0), Vector3(0, 2.6, 0)], 0.042, IRON, 14)
	_twist(k, i, 0.42, 2.42, 0.048, 0.018, 3.5, 56)
	_collar(k, i, 0.38, 0.085, 0.08)
	_collar(k, i, 2.4, 0.085, 0.08)
	# (Dec 24: the skull is held to the front of the post, not stuck through by it: a riveted band, a stem under its occiput and two claws)
	FT._skull(k, Transform3D(Basis(), Vector3(0, 1.85, 0.185)), EYE, 0.42)
	k.lathe(i, [[0.06, 1.775, IRON], [0.074, 1.775, null, true], [0.079, 1.783], [0.074, 1.792, null, true], [0.074, 1.868], [0.079, 1.877], [0.074, 1.885, null, true], [0.06, 1.885]], 28)
	for j in 5:
		var a := PI + PI * (j + 0.5) / 5.0
		k.blob(i, Vector3(cos(a) * 0.074, 1.83, sin(a) * 0.074), Vector3(0.0105, 0.0105, 0.0105), IRON.lightened(0.12), 4, 8)
	FT._taper(k, i, F16.curve([Vector3(0, 1.8, 0.055), Vector3(0, 1.775, 0.1), Vector3(0, 1.782, 0.15), Vector3(0, 1.815, 0.19)], 4), [0.024, 0.023, 0.022, 0.021, 0.021, 0.02, 0.02, 0.019, 0.018, 0.018, 0.017, 0.016, 0.015], IRON, 8)
	for sx: float in [-1.0, 1.0]:
		var claw := F16.curve([Vector3(0.05 * sx, 1.835, 0.045), Vector3(0.095 * sx, 1.842, 0.075), Vector3(0.106 * sx, 1.852, 0.14), Vector3(0.098 * sx, 1.862, 0.195), Vector3(0.086 * sx, 1.866, 0.222)], 4)
		FT._taper(k, i, claw, range(claw.size()).map(func(q: int) -> float: return 0.0135 * (1.0 - pow(float(q) / (claw.size() - 1), 2.5))), IRON, 7)
	# the crook: a horn of forged iron curling forward, the lantern hung from its crown
	FT._taper(k, i, [Vector3(0, 2.5, 0), Vector3(0, 2.85, 0), Vector3(0, 3.1, 0.06), Vector3(0, 3.28, 0.2), Vector3(0, 3.34, 0.38),
			Vector3(0, 3.3, 0.56), Vector3(0, 3.2, 0.68), Vector3(0, 3.1, 0.72), Vector3(0, 3.03, 0.69)],
			[0.045, 0.043, 0.04, 0.036, 0.032, 0.028, 0.022, 0.014, 0.0], IRON, 12)
	k.torus(i, Vector3(0, 3.325, 0.45), Vector3.BACK, 0.04, 0.009, IRON, 14, 6)
	k.tube(i, [Vector3(0, 3.295, 0.45), Vector3(0, 3.15, 0.45)], 0.011, IRON, 8)
	var L := Vector3(0, 0, 0.45)
	k.lathe(i, [[0.0, 2.995, IRON], [0.135, 2.995, null, true], [0.135, 3.015], [0.07, 3.07], [0.03, 3.11], [0.016, 3.14, null, true], [0.0, 3.16]], 28, L)
	for sx: float in [-1.0, 1.0]:
		FT._taper(k, b, [L + Vector3(0.07 * sx, 3.04, 0), L + Vector3(0.14 * sx, 3.08, 0), L + Vector3(0.19 * sx, 3.15, 0), L + Vector3(0.2 * sx, 3.24, 0)],
				[0.024, 0.018, 0.01, 0.0], HORN, 9)
	k.lathe(k.st("glass_ember"), [[0.0, 2.66, GLASS], [0.07, 2.66], [0.1, 2.72], [0.108, 2.84], [0.1, 2.94], [0.08, 2.985], [0.0, 2.985]], 24, L)
	k.lathe(i, [[0.0, 2.6, IRON], [0.05, 2.6, null, true], [0.1, 2.64], [0.125, 2.675, null, true], [0.125, 2.695], [0.0, 2.695]], 28, L)
	FT._taper(k, i, [L + Vector3(0, 2.61, 0), L + Vector3(0, 2.55, 0), L + Vector3(0, 2.49, 0)], [0.025, 0.014, 0.0], IRON, 8)
	for j in 6:
		var a := TAU * j / 6.0
		var d := Vector3(cos(a), 0.0, sin(a))
		k.tube(i, [L + d * 0.118 + Vector3(0, 2.69, 0), L + d * 0.128 + Vector3(0, 2.78, 0), L + d * 0.13 + Vector3(0, 2.86, 0),
				L + d * 0.124 + Vector3(0, 2.94, 0), L + d * 0.118 + Vector3(0, 3.0, 0)], 0.011, IRON, 6)
	k.cyl_shape(Vector3(0, 0.17, 0), 0.3, 0.34)
	k.cyl_shape(Vector3(0, 1.48, 0), 0.08, 2.3)
	k.box_shape(Vector3(0, 2.92, 0.36), Vector3(0.3, 0.86, 0.75))
	_light(lt, L + Vector3(0, 2.83, 0), HELL_LIGHT, 1.6, 8.5, true, 1.4)


# ---------------------------------------------------------------- the wall sconces (back at z = 0)

static func _holy_sconce(k, lt: Dictionary) -> void:
	var m: SurfaceTool = k.st("marble")
	var g: SurfaceTool = k.st("gold")
	# an oval plaque standing out from the wall (turned so its axis is +z), rimmed in gold
	var bas := Basis.from_scale(Vector3(0.72, 1.0, 1.0)) * Basis(Vector3.RIGHT, PI / 2.0)
	var pc := Vector3(0, 0.34, 0)
	k.lathe(m, [[0.0, 0.0, MARBLE], [0.17, 0.0, null, true], [0.17, 0.012], [0.155, 0.03, null, true], [0.12, 0.042], [0.0, 0.048]], 40, pc, Callable(), bas)
	k.lathe(g, [[0.16, 0.002, GOLD], [0.18, 0.006], [0.184, 0.02], [0.165, 0.036], [0.13, 0.03]], 40, pc, Callable(), bas)
	for sx: float in [-1.0, 1.0]:
		_wing(k, g, Vector3(0.1 * sx, 0.38, 0.03), Vector3(sx, 0.3, 0), Vector3.UP, 0.4, GOLD)
	k.torus(g, Vector3(0, 0.36, 0.046), Vector3.BACK, 0.085, 0.008, GOLD, 40, 6)
	_star(k, g, Vector3(0, 0.53, 0.025), Vector3.RIGHT, Vector3.UP, 0.05, GOLD)
	k.tube(g, [Vector3(0, 0.2, 0.03), Vector3(0, 0.19, 0.09), Vector3(0, 0.205, 0.15), Vector3(0, 0.245, 0.19)], 0.012, GOLD, 10)
	var c := Vector3(0, 0, 0.2)
	k.lathe(g, [[0.0, 0.235, GOLD], [0.022, 0.235, null, true], [0.03, 0.25], [0.058, 0.268], [0.064, 0.28, null, true], [0.05, 0.282], [0.0, 0.276]], 24, c)
	k.lathe(k.st("glass_holy"), [[0.0, 0.27, GLASS], [0.034, 0.27], [0.052, 0.3], [0.058, 0.34], [0.05, 0.385], [0.03, 0.42], [0.0, 0.435]], 24, c)
	k.box_shape(Vector3(0, 0.38, 0.06), Vector3(0.5, 0.5, 0.12))
	k.box_shape(Vector3(0, 0.33, 0.18), Vector3(0.14, 0.22, 0.12))
	_light(lt, Vector3(0, 0.35, 0.2), HOLY_LIGHT, 0.75, 4.5, false, 0.7)


static func _hell_sconce(k, lt: Dictionary) -> void:
	var i: SurfaceTool = k.st("iron")
	k.cbox(i, Vector3(0, 0.42, 0.012), Vector3(0.28, 0.46, 0.024), 0.006, IRON)
	for sx: float in [-1.0, 1.0]:
		_spike(k, i, Vector3(0.115 * sx, 0.63, 0.02), Vector3(0.17 * sx, 0.73, 0.02), 0.014, IRON)
		for sy: float in [-1.0, 1.0]:
			k.blob(i, Vector3(0.1 * sx, 0.42 + 0.18 * sy, 0.026), Vector3(0.012, 0.012, 0.007), IRON, 4, 8)
	_spike(k, i, Vector3(0, 0.2, 0.02), Vector3(0, 0.13, 0.02), 0.016, IRON)
	FT._skull(k, Transform3D(Basis(), Vector3(0, 0.5, 0.135)), EYE, 0.42)
	k.tube(i, [Vector3(0, 0.3, 0.015), Vector3(0, 0.24, 0.08), Vector3(0, 0.2, 0.17), Vector3(0, 0.2, 0.27)], 0.014, IRON, 10)
	var c := Vector3(0, 0.13, 0.29)
	k.lathe(i, [[0.0, 0.0, IRON], [0.03, 0.0, null, true], [0.05, 0.02], [0.072, 0.065], [0.082, 0.095, null, true], [0.075, 0.1],
			[0.066, 0.08, null, true], [0.0, 0.065]], 24, c)
	FT._taper(k, i, [c + Vector3(0, 0.005, 0), c + Vector3(0, -0.05, 0), c + Vector3(0, -0.1, 0)], [0.025, 0.012, 0.0], IRON, 8)
	for j in 6:
		var a := TAU * j / 6.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_spike(k, i, c + d * 0.078 + Vector3(0, 0.09, 0), c + d * 0.11 + Vector3(0, 0.15, 0), 0.01, IRON, 6)
	_coals(k, c + Vector3(0, 0.07, 0), 0.06, 7, 0.022, 11)
	_fire(k, "flame_hell", c + Vector3(0, 0.08, 0), 0.045, 0.17, 0.1, 0.3)
	k.box_shape(Vector3(0, 0.45, 0.07), Vector3(0.3, 0.6, 0.14))
	k.box_shape(Vector3(0, 0.2, 0.23), Vector3(0.18, 0.2, 0.16))
	_light(lt, c + Vector3(0, 0.17, 0), HELL_LIGHT, 0.8, 4.5, false, 0.75)


# ---------------------------------------------------------------- the chandeliers (their top meets the ceiling)

static func _holy_chandelier(k, lt: Dictionary) -> void:
	var m: SurfaceTool = k.st("marble")
	var g: SurfaceTool = k.st("gold")
	k.lathe(g, [[0.0, 1.145, GOLD], [0.03, 1.15], [0.09, 1.165], [0.12, 1.185, null, true], [0.12, 1.2], [0.0, 1.2]], 32)
	k.tube(g, [Vector3(0, 1.16, 0), Vector3(0, 0.6, 0)], 0.012, GOLD, 10)
	for y: float in [1.0, 0.82]:
		k.blob(g, Vector3(0, y, 0), Vector3(0.026, 0.03, 0.026), GOLD, 6, 12)
	k.lathe(g, [[0.0, 0.4, GOLD], [0.035, 0.41], [0.06, 0.45], [0.068, 0.5], [0.05, 0.56], [0.026, 0.6], [0.016, 0.625], [0.0, 0.632]], 24)
	k.torus(g, Vector3(0, 0.5, 0), Vector3.UP, 0.42, 0.02, GOLD, 64, 8)
	for j in 6:
		var a := TAU * j / 6.0
		var d := Vector3(cos(a), 0.0, sin(a))
		k.tube(g, [d * 0.05 + Vector3(0, 0.5, 0), d * 0.18 + Vector3(0, 0.46, 0), d * 0.3 + Vector3(0, 0.47, 0), d * 0.4 + Vector3(0, 0.5, 0)], 0.01, GOLD, 8)
		var p := d * 0.42
		k.lathe(m, [[0.0, 0.49, MARBLE], [0.022, 0.49, null, true], [0.03, 0.51], [0.05, 0.535], [0.056, 0.55, null, true], [0.046, 0.553], [0.0, 0.548]], 20, p)
		_candle(k, p + Vector3(0, 0.545, 0), 0.018, 0.13, "wax_white", "flame_holy", j / 6.0)
	for j in 3:
		var a := TAU * j / 3.0 + TAU / 12.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_wing(k, g, Vector3(0, 0.56, 0) + d * 0.05, d + Vector3(0, 0.35, 0), Vector3.UP, 0.34, GOLD)
	k.tube(g, [Vector3(0, 0.42, 0), Vector3(0, 0.17, 0)], 0.008, GOLD, 8)
	_star3(k, g, Vector3(0, 0.1, 0), 0.09, GOLD)
	k.cyl_shape(Vector3(0, 0.56, 0), 0.45, 0.32)
	k.cyl_shape(Vector3(0, 0.95, 0), 0.04, 0.5)
	k.cyl_shape(Vector3(0, 0.22, 0), 0.08, 0.4)
	_light(lt, Vector3(0, 0.66, 0), CANDLE_LIGHT, 1.3, 6.5, false, 0.9)


static func _hell_chandelier(k, lt: Dictionary) -> void:
	var i: SurfaceTool = k.st("iron")
	var b: SurfaceTool = k.st("bone")
	k.lathe(i, [[0.0, 1.17, IRON], [0.05, 1.175], [0.12, 1.19, null, true], [0.13, 1.2], [0.13, 1.215], [0.0, 1.215]], 28)
	for j in 4:
		var a := TAU * j / 4.0 + PI / 4.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_spike(k, i, d * 0.11 + Vector3(0, 1.188, 0), d * 0.15 + Vector3(0, 1.1, 0), 0.014, IRON, 6)
	k.torus(i, Vector3(0, 1.14, 0), Vector3.RIGHT, 0.03, 0.008, IRON, 12, 6)
	k.torus(i, Vector3(0, 0.6, 0), Vector3.UP, 0.44, 0.028, IRON, 64, 8)
	k.lathe(i, [[0.0, 0.42, IRON], [0.03, 0.45], [0.06, 0.53], [0.07, 0.6], [0.06, 0.66], [0.03, 0.7], [0.0, 0.72]], 20)
	_spike(k, i, Vector3(0, 0.7, 0), Vector3(0, 0.84, 0), 0.02, IRON)
	k.tube(i, [Vector3(0, 0.45, 0), Vector3(0, 0.27, 0)], 0.012, IRON, 8)
	FT._skull(k, Transform3D(Basis(), Vector3(0, 0.17, 0)), EYE, 0.48)
	k.lathe(i, [[0.0, 0.262, IRON], [0.036, 0.262, null, true], [0.04, 0.274], [0.034, 0.288, null, true], [0.022, 0.294], [0.017, 0.308, null, true], [0.0, 0.312]], 20)   # (a cap where the rod goes in)
	for j in 12:
		var a := TAU * (j + 0.5) / 12.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_spike(k, i, d * 0.45 + Vector3(0, 0.6, 0), d * 0.6 + Vector3(0, 0.62, 0), 0.016, IRON)
	var hs := [0.15, 0.11, 0.13, 0.09, 0.14, 0.12]
	for j in 6:
		var a := TAU * j / 6.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var p := d * 0.44
		k.lathe(i, [[0.0, 0.585, IRON], [0.02, 0.585, null, true], [0.035, 0.61], [0.04, 0.64, null, true], [0.032, 0.643], [0.0, 0.632]], 16, p)
		_candle(k, p + Vector3(0, 0.635, 0), 0.022, hs[j], "wax_red", "flame_hell", 0.13 + j * 0.29, 3)
		var a2 := a + TAU / 12.0   # (between the candles: spokes all round, horns and chains by turns)
		var d2 := Vector3(cos(a2), 0.0, sin(a2))
		k.tube(i, [d2 * 0.06 + Vector3(0, 0.6, 0), d2 * 0.43 + Vector3(0, 0.6, 0)], 0.013, IRON, 8)
		if j % 2 == 0:
			F16.horn(k, b, [d2 * 0.44 + Vector3(0, 0.62, 0), d2 * 0.47 + Vector3(0, 0.72, 0), d2 * 0.53 + Vector3(0, 0.82, 0), d2 * 0.53 + Vector3(0, 0.94, 0),
					d2 * 0.47 + Vector3(0, 1.02, 0), d2 * 0.4 + Vector3(0, 1.05, 0)], 0.036, 4, 12)
			k.lathe(i, [[0.0, 0.0, IRON], [0.044, 0.0, null, true], [0.047, 0.01], [0.041, 0.024, null, true], [0.03, 0.028], [0.0, 0.028]], 16, d2 * 0.4405 + Vector3(0, 0.619, 0))   # (its socket)
		else:
			_chain(k, i, d2 * 0.03 + Vector3(0, 1.11, 0), d2 * 0.44 + Vector3(0, 0.64, 0), 0.028, 0.007, IRON)
	k.cyl_shape(Vector3(0, 0.62, 0), 0.47, 0.22)
	k.cyl_shape(Vector3(0, 0.2, 0), 0.2, 0.36)
	k.cyl_shape(Vector3(0, 1.0, 0), 0.1, 0.4)
	_light(lt, Vector3(0, 0.78, 0), HELL_LIGHT, 1.3, 6.5, false, 1.0)


# ---------------------------------------------------------------- standing

static func _holy_candelabra(k, lt: Dictionary) -> void:
	var m: SurfaceTool = k.st("marble")
	var g: SurfaceTool = k.st("gold")
	k.lathe(m, [[0.0, 0.0, MARBLE], [0.2, 0.0, null, true], [0.2, 0.045], [0.175, 0.07, null, true], [0.15, 0.11], [0.1, 0.15], [0.07, 0.19, null, true], [0.0, 0.19]], 40)
	k.torus(g, Vector3(0, 0.046, 0), Vector3.UP, 0.2, 0.01, GOLD, 64, 6)
	k.lathe(g, [[0.0, 0.18, GOLD], [0.045, 0.18, null, true], [0.04, 0.24], [0.026, 0.3], [0.024, 0.6], [0.045, 0.66], [0.052, 0.7], [0.045, 0.74],
			[0.024, 0.8], [0.02, 1.16], [0.04, 1.2], [0.046, 1.235], [0.03, 1.27], [0.0, 1.28]], 20)
	for sx: float in [-1.0, 1.0]:
		_wing(k, g, Vector3(0.03 * sx, 0.72, -0.01), Vector3(sx, 0.4, -0.2), Vector3.UP, 0.42, GOLD)
	for j in 4:
		var a := TAU * j / 4.0 + PI / 4.0
		var d := Vector3(cos(a), 0.0, sin(a))
		k.tube(g, [d * 0.02 + Vector3(0, 1.22, 0), d * 0.12 + Vector3(0, 1.18, 0), d * 0.22 + Vector3(0, 1.22, 0), d * 0.27 + Vector3(0, 1.3, 0),
				d * 0.28 + Vector3(0, 1.34, 0)], 0.011, GOLD, 8)
		var q := d * 0.28
		k.lathe(g, [[0.0, 1.33, GOLD], [0.02, 1.33, null, true], [0.028, 1.345], [0.048, 1.365], [0.052, 1.378, null, true], [0.04, 1.38], [0.0, 1.375]], 20, q)
		_candle(k, q + Vector3(0, 1.372, 0), 0.018, 0.15, "wax_white", "flame_holy", 0.1 + j * 0.23)
		var a2 := a + PI / 4.0   # (little stars on the halo between the candles)
		var d2 := Vector3(cos(a2), 0.0, sin(a2))
		_star(k, g, d2 * 0.28 + Vector3(0, 1.36, 0), d2.cross(Vector3.UP), Vector3.UP, 0.045, GOLD)
	k.lathe(g, [[0.0, 1.27, GOLD], [0.03, 1.275], [0.05, 1.3], [0.056, 1.315, null, true], [0.044, 1.318], [0.0, 1.313]], 20)
	_candle(k, Vector3(0, 1.31, 0), 0.02, 0.2, "wax_white", "flame_holy", 0.62)
	k.torus(g, Vector3(0, 1.36, 0), Vector3.UP, 0.28, 0.009, GOLD, 56, 6)
	k.cyl_shape(Vector3(0, 0.1, 0), 0.2, 0.2)
	k.cyl_shape(Vector3(0, 0.7, 0), 0.05, 1.0)
	k.box_shape(Vector3(0, 1.42, 0), Vector3(0.5, 0.3, 0.5))
	_light(lt, Vector3(0, 1.62, 0), CANDLE_LIGHT, 1.1, 6.0, false, 1.1)


static func _hell_brazier(k, lt: Dictionary) -> void:
	var i: SurfaceTool = k.st("iron")
	var b: SurfaceTool = k.st("bone")
	k.lathe(i, [[0.0, 0.7, IRON], [0.08, 0.7, null, true], [0.2, 0.735], [0.3, 0.81], [0.36, 0.9], [0.38, 0.95, null, true], [0.365, 0.965],
			[0.335, 0.93, null, true], [0.0, 0.875]], 40)
	for j in 3:   # three clawed legs, one behind
		var a := -PI / 2.0 + TAU * j / 3.0
		var d := Vector3(cos(a), 0.0, sin(a))
		FT._taper(k, i, [d * 0.12 + Vector3(0, 0.76, 0), d * 0.24 + Vector3(0, 0.62, 0), d * 0.33 + Vector3(0, 0.38, 0), d * 0.37 + Vector3(0, 0.16, 0),
				d * 0.37 + Vector3(0, 0.075, 0)], [0.032, 0.03, 0.028, 0.026, 0.03], IRON, 10)
		var foot := d * 0.37 + Vector3(0, 0.07, 0)
		k.blob(i, foot, Vector3(0.045, 0.04, 0.045), IRON, 6, 10)
		for t in 3:
			var dd := d.rotated(Vector3.UP, (t - 1) * 0.6)
			FT._taper(k, b, [foot + dd * 0.03 + Vector3(0, -0.005, 0), foot + dd * 0.08 + Vector3(0, -0.025, 0), foot + dd * 0.12 + Vector3(0, -0.058, 0)],
					[0.016, 0.011, 0.0], HORN, 7)
	k.torus(i, Vector3(0, 0.3, 0), Vector3.UP, 0.345, 0.012, IRON, 48, 6)
	_coals(k, Vector3(0, 0.9, 0), 0.28, 16, 0.055, 7)
	# the fire: a bed of tongues over the coals, tallest in the middle, a few embers rising off it
	_fire(k, "flame_hell", Vector3(0, 0.91, 0), 0.23, 0.58, 0.2, 0.8)
	for sx: float in [-1.0, 1.0]:
		F16.horn(k, b, [Vector3(0.36 * sx, 0.9, 0), Vector3(0.45 * sx, 0.98, 0), Vector3(0.51 * sx, 1.1, -0.02), Vector3(0.5 * sx, 1.24, -0.04),
				Vector3(0.44 * sx, 1.35, -0.03), Vector3(0.36 * sx, 1.41, 0.0)], 0.057, 4, 14)
	FT._skull(k, Transform3D(Basis(), Vector3(0, 0.82, 0.3)), EYE, 0.3)
	for j in 12:
		var a := TAU * j / 12.0
		var d := Vector3(cos(a), 0.0, sin(a))
		if absf(d.x) > 0.9 or d.z > 0.8:
			continue   # (the horns and the skull)
		_spike(k, i, d * 0.37 + Vector3(0, 0.95, 0), d * 0.43 + Vector3(0, 1.05, 0), 0.016, IRON)
	k.cyl_shape(Vector3(0, 0.83, 0), 0.38, 0.28)
	k.cyl_shape(Vector3(0, 0.35, 0), 0.32, 0.7)
	_light(lt, Vector3(0, 1.15, 0), HELL_LIGHT, 1.5, 7.0, false, 1.0)


# ---------------------------------------------------------------- path lights

static func _holy_path(k, lt: Dictionary) -> void:
	var m: SurfaceTool = k.st("marble")
	var g: SurfaceTool = k.st("gold")
	k.lathe(m, [[0.0, 0.0, MARBLE], [0.13, 0.0, null, true], [0.13, 0.05], [0.112, 0.068, null, true], [0.1, 0.1], [0.086, 0.14, null, false, 0.06],
			[0.076, 0.5, null, false, 0.06], [0.086, 0.525, null, true], [0.094, 0.55], [0.0, 0.55]], 48, Vector3.ZERO, _flute)
	k.torus(g, Vector3(0, 0.12, 0), Vector3.UP, 0.095, 0.01, GOLD, 32, 6)
	k.lathe(g, [[0.0, 0.545, GOLD], [0.06, 0.545, null, true], [0.074, 0.565], [0.07, 0.585, null, true], [0.056, 0.587], [0.0, 0.582]], 32)
	k.blob(k.st("glass_holy"), Vector3(0, 0.665, 0), Vector3(0.085, 0.088, 0.085), GLASS, 10, 22)
	k.torus(g, Vector3(0, 0.665, 0), Vector3.BACK, 0.112, 0.009, GOLD, 40, 6)
	for sx: float in [-1.0, 1.0]:
		_wing(k, g, Vector3(0.06 * sx, 0.575, 0), Vector3(sx, 0.2, 0), Vector3.UP, 0.24, GOLD)
	k.cyl_shape(Vector3(0, 0.39, 0), 0.13, 0.78)
	_light(lt, Vector3(0, 0.665, 0), HOLY_LIGHT, 0.65, 4.0, true, 0.6)


static func _hell_path(k, lt: Dictionary) -> void:
	var i: SurfaceTool = k.st("iron")
	var b: SurfaceTool = k.st("bone")
	k.lathe(i, [[0.0, 0.0, IRON], [0.12, 0.0, null, true], [0.12, 0.035], [0.095, 0.06, null, true], [0.065, 0.1], [0.045, 0.13, null, true], [0.0, 0.13]], 32)
	k.tube(i, [Vector3(0, 0.1, 0), Vector3(0, 0.508, 0)], 0.03, IRON, 12)   # (its cap inside the collar: flush, they flickered)
	_twist(k, i, 0.15, 0.47, 0.033, 0.012, 1.5, 16)
	_collar(k, i, 0.125, 0.056, 0.05)
	_collar(k, i, 0.47, 0.056, 0.05)
	for j in 4:
		var a := TAU * j / 4.0 + PI / 4.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_spike(k, i, d * 0.05 + Vector3(0, 0.5, 0), d * 0.1 + Vector3(0, 0.535, 0), 0.01, IRON, 6)
	k.tube(i, [Vector3(0, 0.51, 0), Vector3(0, 0.61, 0)], 0.008, IRON, 6)
	k.blob(k.st("glass_ember"), Vector3(0, 0.655, 0), Vector3(0.048, 0.05, 0.048), GLASS, 8, 16)
	# a ribcage round the ember: a spine up the back, four pairs of ribs arching round and down to a breastbone in front
	# (the spine goes on as a neck, up into the skull)
	FT._taper(k, b, [Vector3(0, 0.49, -0.035), Vector3(0, 0.58, -0.07), Vector3(0, 0.68, -0.075), Vector3(0, 0.78, -0.05), Vector3(0, 0.815, -0.038), Vector3(0, 0.855, -0.022)],
			[0.016, 0.015, 0.014, 0.012, 0.011, 0.01], BONE, 8)
	FT._taper(k, b, [Vector3(0, 0.735, 0.07), Vector3(0, 0.66, 0.078), Vector3(0, 0.575, 0.072), Vector3(0, 0.55, 0.066)], [0.012, 0.014, 0.012, 0.0], BONE, 8)
	var radii := [0.066, 0.078, 0.08, 0.072]
	for ri in 4:
		var y := 0.6 + ri * 0.05
		var rr: float = radii[ri]
		for sx: float in [-1.0, 1.0]:
			var pts := []
			var rad := []
			for q in 9:
				var f := float(q) / 8.0
				var ph := PI * f
				var bulge := 1.0 + 0.12 * sin(ph)   # (wider at the sides than front to back)
				pts.append(Vector3(sin(ph) * sx * rr * bulge, y - 0.04 * f * f, -cos(ph) * rr))
				rad.append(lerpf(0.0105, 0.0075, f))
			FT._taper(k, b, pts, rad, BONE, 6)
	FT._skull(k, Transform3D(Basis(), Vector3(0, 0.86, 0)), EYE, 0.22)
	k.cyl_shape(Vector3(0, 0.5, 0), 0.12, 1.0)
	_light(lt, Vector3(0, 0.655, 0), HELL_LIGHT, 0.65, 4.0, true, 0.6)


# ---------------------------------------------------------------- shaders

# What glows: flames, glass, a skull's eyes. Unshaded (nothing lights them), and every colour stays under the glow
# threshold (0.95): the brightest is 0.78 linear. Flames lean and stretch on two slow clocks (0.45 and 0.31 a
# second), a ripple runs up them (0.46-0.54 a second), and they breathe +-8% (0.35 a second), each flame on its own
# phase (its vertex colour's green); the ember glass
# and eyes breathe the same. The holy glass is steady.
const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform int mode = 0;   // 0 holy flame, 1 hell flame, 2 holy glass, 3 ember glass, 4 eyes
varying float ft;
varying float fseed;
void vertex() {
	ft = COLOR.r;
	fseed = COLOR.g;
	if (mode <= 1) {
		float h = COLOR.b;
		float w = ft * ft;
		float a = TIME * 2.83 + fseed * 6.283;
		float b = TIME * 1.95 + fseed * 4.1;
		VERTEX.x += sin(a) * 0.06 * h * w;
		VERTEX.z += sin(b) * 0.045 * h * w;
		VERTEX.y += sin(a * 0.7 + 1.3) * 0.04 * h * ft;
		// a slow ripple running up the tongue (about half a wave a second at any one point)
		VERTEX.x += sin(ft * 9.0 - TIME * 3.4 + fseed * 6.283) * 0.03 * h * ft;
		VERTEX.z += cos(ft * 7.0 - TIME * 2.9 + fseed * 3.1) * 0.03 * h * ft;
	}
}
void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float breath = 0.92 + 0.08 * sin(TIME * 2.2 + fseed * 6.283);
	vec3 c;
	if (mode == 0) {
		c = mix(vec3(0.62, 0.72, 1.0), vec3(1.0, 0.95, 0.8), smoothstep(0.02, 0.22, ft));
		c = mix(c, vec3(1.0, 0.8, 0.45), smoothstep(0.5, 1.0, ft));
		c = pow(max(c, vec3(0.0)), vec3(2.2)) * (0.55 + 0.45 * facing) * breath;
	} else if (mode == 1) {
		c = mix(vec3(0.75, 0.1, 0.04), vec3(1.0, 0.55, 0.16), smoothstep(0.02, 0.25, ft));
		c = mix(c, vec3(0.95, 0.22, 0.06), smoothstep(0.45, 1.0, ft));
		c = pow(max(c, vec3(0.0)), vec3(2.2)) * (0.55 + 0.45 * facing) * breath;
	} else if (mode == 2) {
		c = pow(vec3(1.0, 0.96, 0.86), vec3(2.2)) * (0.6 + 0.4 * facing);
	} else if (mode == 3) {
		c = mix(pow(vec3(0.7, 0.1, 0.04), vec3(2.2)), pow(vec3(1.0, 0.5, 0.2), vec3(2.2)), facing) * breath;
	} else {
		c = pow(vec3(1.0, 0.3, 0.06), vec3(2.2)) * breath;
	}
	ALBEDO = c * 0.78;
}
"""

# Wax (lit, a little warmth of its own) and coals (dark lumps whose cracks and hot middles glow in a slow wave,
# 0.25 a second, under the glow threshold). Whole-number hash noise (no sin hash).
const SOLID_SHADER := """
shader_type spatial;
uniform int mode = 0;   // 0 wax, 1 coals
varying vec3 lp;
void vertex() {
	lp = VERTEX;
}
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	if (mode == 0) {
		ALBEDO = base * (0.94 + 0.08 * n3(lp * 60.0));
		ROUGHNESS = 0.55;
		SPECULAR = 0.35;
		EMISSION = base * 0.04;
	} else {
		float n = n3(lp * 22.0) * 0.6 + n3(lp * 47.0 + 7.0) * 0.4;
		float crack = 1.0 - smoothstep(0.0, 0.09, abs(n - 0.5));
		float heat = clamp(COLOR.a, 0.0, 1.0);
		float wave = 0.82 + 0.18 * sin(TIME * 1.57 + lp.x * 9.0 + lp.z * 7.0);
		ALBEDO = base * (0.7 + 0.5 * n) * (1.0 - 0.6 * crack);
		ROUGHNESS = 0.9;
		EMISSION = pow(vec3(1.0, 0.32, 0.07), vec3(2.2)) * clamp(heat * (0.2 + 0.6 * crack), 0.0, 1.0) * wave * 0.78;
	}
}
"""
