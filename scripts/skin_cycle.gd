# Skins whose colour moves (Ted, Dec 15, note 2: "could her skin color be a cycling rainbow pattern? ... her whole body is
# the same color and shifts all at once from color to color, one fading into the next ... if we can use that skin on
# others too, that would be great"; note 5: a demon skin "that glows or something").
#
# HOW IT WORKS (no skin script knows about it): a moving skin is an ordinary Skin card (Characters.SKINS) whose hex is
# KEY, a near-white no skin paints with. Every piece is built in that colour by its own script, as for any colour, and
# kept by the piece cache under it. Then `dress()` (called by Characters._build) looks over the built body for materials
# holding KEY: every tall skin hands its colour to its shader as a uniform (`skin_col`, as given or made sRGB), so
# those uniforms are the skin, wherever it shows. Each such material is copied for this body (nothing cached or shared
# changes) and a SkinCycle node on the body sets the uniform every frame to the moment's colour, in the form it was
# handed KEY, from the wall clock: the same colour on every body and every screen at once, the skin shaded exactly as
# that skin shades any colour. A surface with KEY in its vertex colours (a demon tail) gets a multiplying pass instead
# (TINT_SHADER). Heads whose scripts ignore the skin or tint fur of their own with it are listed in STILL and are built
# in their own colour (`fit`); tools/skin_cycle_check.gd builds every head in KEY and says whether STILL is right
# (re-run it after adding a skin). Copy materials with `_copy`, never Material.duplicate() (see there).
# Gentle by design (no flashing): the rainbow goes round once in PERIOD seconds at one lightness (OkHSL: no brightness
# swing), the ember breathes once in EMBER_PERIOD seconds. Both first guesses.
# A disguised demon's body is hidden: the node only touches its own body's copies, does nothing while the body is
# hidden, adds no lights or effects and sends nothing, so it can't show or give away anything.
extends Node

const KEY := "#faf7fb"            # the colour a moving skin is built in (no skin paints with it)
const PERIOD := 24.0              # seconds for the rainbow to go all the way round (first guess: Ted said 20-30 s)
const EMBER_PERIOD := 5.0         # seconds for one slow breath of the ember skin (first guess)
const CYCLES := ["rainbow", "ember"]

static var _frame := -1
static var _now := {}            # cycle id -> its colour this frame (as seen)

var cycle := "rainbow"
var drive := []                  # [material, parameter, form]: form "raw" / "lin" / "srgb" (how it held KEY), "albedo"


static func is_cycle(skin: String) -> bool:
	return skin in CYCLES


# The colour a moving skin shows at time t (seconds of the wall clock), as seen (sRGB). The ember: deep coal red to
# molten orange and back.
static func colour(id: String, t: float) -> Color:
	if id == "ember":
		var b := 0.5 - 0.5 * cos(TAU * fposmod(t, EMBER_PERIOD) / EMBER_PERIOD)
		return Color("#9e1c0a").lerp(Color("#ff7a1e"), b)
	# (Dec 15, night, Ted: "a less saturated, slightly more subtle color transition. The rate of transition is good":
	# saturation 0.95 -> 0.55, a touch lighter. Both first guesses.)
	return Color.from_ok_hsl(fposmod(t, PERIOD) / PERIOD, 0.55, 0.66)


# Seconds of today by the wall clock (PERIOD and EMBER_PERIOD divide a day, so midnight is seamless).
static func clock() -> float:
	return fmod(Time.get_unix_time_from_system(), 86400.0)


# A moving skin's card: the colours it goes through, round a disc (as the Skin tab's plain swatches are drawn).
static var _cards := {}


static func card(id: String) -> Texture2D:
	if _cards.has(id):
		return _cards[id]
	var n := 160
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := (Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)) * 1.3
			var r := p.length() * 2.0
			var a := clampf((1.0 - r) * 18.0, 0.0, 1.0)
			var f := fposmod(atan2(p.y, p.x) / TAU, 1.0)
			var c := colour(id, f * (PERIOD if id == "rainbow" else EMBER_PERIOD * 0.5))
			if id == "ember":
				c = colour(id, (1.0 - r) * EMBER_PERIOD * 0.5).lerp(Color(1, 0.9, 0.6), clampf(0.45 - r, 0.0, 1.0))
			var shine := clampf(1.0 - (p - Vector2(-0.14, -0.14)).length() * 4.0, 0.0, 1.0)
			c = c.darkened(0.2 * r).lerp(Color.WHITE, shine * 0.3)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	_cards[id] = ImageTexture.create_from_image(img)
	return _cards[id]


# After a body is built in KEY: find where the skin colour went and make it move. Returns the body.
static func dress(rig: Node3D, skin: String) -> Node3D:
	if rig == null or not is_cycle(skin):
		return rig
	var node = load("res://scripts/skin_cycle.gd").new()
	node.name = "SkinCycle"
	node.cycle = skin
	var copies := {}   # material id -> this body's copy (a material shared by several surfaces stays shared)
	for gi in rig.find_children("*", "GeometryInstance3D", true, false):
		_take(gi as GeometryInstance3D, node.drive, copies)
	if node.drive.is_empty():
		node.free()   # (a STILL head, built in its own colour: nothing moves)
		return rig
	# (Dec 16: a jaw's glow, mouth_rig.gd's `mouth_open`, goes to the material the head was built with: point it at this
	# body's copy, or the mouth stops glowing brighter as it opens)
	for sk in rig.find_children("*", "Skeleton3D", true, false):
		for p in (sk.get_meta("mouth", []) as Array):
			if p[0] != "mat":
				continue
			var id: int = (p[1] as Object).get_instance_id()
			for kd in [false, true]:
				if copies.get("%d|%s" % [id, kd]) != null:
					p[1] = copies["%d|%s" % [id, kd]]
					break
	rig.add_child(node)
	node.apply(clock())
	return rig


# Heads whose skin can't move: their scripts ignore the skin colour (helms, stone, fire, bandages, fur of their own) or
# tint fur and scales of their own with it, so in KEY they would come out pale grey. With a moving skin picked they are
# built in their own colour instead (`fit`, from Characters._build). tools/skin_cycle_check.gd says if this list is right.
const STILL := [
	"GuardianPaladin", "VeiledWarden", "SquirrelAngel",
	"Krampus", "MagmaGolem", "Gargoyle", "FallenPaladin", "ImpBandleader", "Hellhound", "ElementalFire",
	"ElementalWater", "ElementalEarth", "ElementalAir", "PrismaticFiend", "ZombieDemon", "MummyDemon", "FrostDemon",
	"VenomDemon", "BogBrute", "SkunkDemon", "FerretWitch",
	"CamoStoneMan", "CamoStoneWoman", "CamoWoodMan", "CamoWoodWoman", "CamoMossMan",
	"CamoMossWoman", "CamoBrickMan", "CamoBrickWoman", "CamoSootMan", "CamoSootWoman",
	"CamoSandMan", "CamoSandWoman", "CamoPlasterMan", "CamoPlasterWoman",
]
static var ignore_still := false   # (the check tool: build every head in KEY)


# The outfit a body is built from: a moving skin on a STILL head is built as that head's own colour.
static func fit(outfit: Dictionary) -> Dictionary:
	if ignore_still or not is_cycle(str(outfit.get("skin", ""))) or not str(outfit.get("head", "")) in STILL:
		return outfit
	var o := outfit.duplicate()
	o["skin"] = "natural"
	return o


static func _take(gi: GeometryInstance3D, drive: Array, copies: Dictionary) -> void:
	var mi := gi as MeshInstance3D
	if gi.material_override != null:
		var keyed := false
		if mi != null and mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				keyed = keyed or _has_key(mi.mesh, s)
		var m := _own(gi.material_override, keyed, drive, copies)
		if m != null:
			gi.material_override = m
		return
	if mi != null and mi.mesh != null:
		for s in mi.mesh.get_surface_count():
			var src: Material = mi.get_surface_override_material(s)
			if src == null:
				src = mi.mesh.surface_get_material(s)
			var m := _own(src, _has_key(mi.mesh, s), drive, copies)
			if m != null:
				mi.set_surface_override_material(s, m)
	elif gi is MultiMeshInstance3D:
		var mm := (gi as MultiMeshInstance3D).multimesh
		if mm != null and mm.mesh != null and mm.mesh.get_surface_count() == 1:
			var m := _own(mm.mesh.surface_get_material(0), _has_key(mm.mesh, 0), drive, copies)
			if m != null:
				gi.material_override = m


# This body's own copy of `src` moving with the skin (null: KEY isn't in it, leave it be). `keyed`: the surface has KEY
# in its vertex colours (a demon tail's): those pixels are multiplied by the moment's colour in a pass of their own.
static func _own(src: Material, keyed: bool, drive: Array, copies: Dictionary) -> Material:
	if src == null:
		return null
	var ck := "%d|%s" % [src.get_instance_id(), keyed]
	if copies.has(ck):
		return copies[ck]
	var hits := []
	if src is ShaderMaterial and (src as ShaderMaterial).shader != null:
		for u in (src as ShaderMaterial).shader.get_shader_uniform_list():
			var pname := str(u["name"])
			var form := _form((src as ShaderMaterial).get_shader_parameter(pname))
			if form != "":
				hits.append([pname, form])
	elif src is BaseMaterial3D and _form((src as BaseMaterial3D).albedo_color) == "raw":
		hits.append(["albedo_color", "albedo"])
	var m: Material = null
	if keyed or not hits.is_empty():
		m = _copy(src)
		for h in hits:
			drive.append([m, h[0], h[1]])
	if keyed:
		var tint := ShaderMaterial.new()
		tint.shader = _tint_shader()
		tint.set_shader_parameter("key", _key3())
		tint.render_priority = src.render_priority
		tint.next_pass = src.next_pass   # (what came after it still comes after)
		m.next_pass = tint
		drive.append([tint, "tint", "tint"])
	copies[ck] = m
	return m


# A copy of a material for one body. NOT Material.duplicate(): on a ShaderMaterial that drops every Color given to a vec3
# uniform from the copy AND the original (the same Godot quirk as the scene saver's, piece_cache.gd `_stamp`), which
# blanked the shared, cached materials of every body built after it. Values are copied one by one instead.
static func _copy(src: Material) -> Material:
	if not src is ShaderMaterial:
		return src.duplicate()
	var s := src as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = s.shader
	if s.shader != null:
		for u in s.shader.get_shader_uniform_list():
			var v = s.get_shader_parameter(u["name"])
			if v != null:
				m.set_shader_parameter(u["name"], v)
	m.render_priority = s.render_priority
	m.next_pass = s.next_pass
	return m


# Multiplies the pixels whose vertex colour is KEY (within a hair) by `tint`: white times a colour is that colour, so
# whatever the surface's own shader does with its vertex colour (raw or made linear), the skin shows the moment's colour.
const TINT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 key;
uniform vec3 tint;
void fragment() {
	vec3 d = abs(COLOR.rgb - key);
	float k = 1.0 - smoothstep(0.003, 0.008, max(d.r, max(d.g, d.b)));
	ALBEDO = mix(vec3(1.0), tint, k);
}
"""
static var _tint: Shader
static var _keyed := {}          # mesh id:surface -> has KEY in its vertex colours


static func _tint_shader() -> Shader:
	if _tint == null:
		_tint = Shader.new()
		_tint.code = TINT_SHADER
	return _tint


static func _key3() -> Vector3:
	var c := Color(KEY)
	return Vector3(c.r, c.g, c.b)


static func _has_key(mesh: Mesh, s: int) -> bool:
	var k := "%d:%d" % [mesh.get_instance_id(), s]
	if _keyed.has(k):
		return _keyed[k]
	var found := false
	var arr := mesh.surface_get_arrays(s)
	var cols = arr[Mesh.ARRAY_COLOR] if arr.size() > Mesh.ARRAY_COLOR else null
	if cols is PackedColorArray:
		var key := Color(KEY)
		for c in cols:
			if absf(c.r - key.r) < 0.003 and absf(c.g - key.g) < 0.003 and absf(c.b - key.b) < 0.003:
				found = true
				break
	_keyed[k] = found
	return found


# How a value holds KEY: "raw" as given, "lin" made linear, "srgb" the other way; "" not at all.
static func _form(v) -> String:
	var c := Color(KEY)
	var have: Vector3
	if v is Color:
		have = Vector3(v.r, v.g, v.b)
	elif v is Vector3:
		have = v
	elif v is Vector4:
		have = Vector3(v.x, v.y, v.z)
	else:
		return ""
	for e in [["raw", c], ["lin", c.srgb_to_linear()], ["srgb", c.linear_to_srgb()]]:
		var w: Color = e[1]
		if have.distance_to(Vector3(w.r, w.g, w.b)) < 0.002:
			return e[0]
	return ""


# How much of a built body moves with the skin: how many uniforms and tinted surfaces it drives (0: the body's scripts ignore
# the skin colour or tint something of their own with it, so it stays as built). Tools and tests.
static func covers(rig: Node) -> int:
	var n = rig.get_node_or_null("SkinCycle")
	return 0 if n == null else n.drive.size()


func _process(_delta: float) -> void:
	var body := get_parent() as Node3D
	if body == null or not body.is_visible_in_tree():
		return   # (hidden, as a disguised demon's body is: nothing to show)
	apply(clock())


func apply(t: float) -> void:
	var f := Engine.get_process_frames()
	if f != _frame:
		_frame = f
		_now.clear()
	if not _now.has(cycle):
		_now[cycle] = colour(cycle, t)
	var c: Color = _now[cycle]
	for d in drive:
		var m: Material = d[0]
		if d[2] == "albedo":
			(m as BaseMaterial3D).albedo_color = c
			continue
		if d[2] == "tint":
			var lin := c.srgb_to_linear()
			(m as ShaderMaterial).set_shader_parameter("tint", Vector3(lin.r, lin.g, lin.b))
			continue
		var v: Color = c if d[2] == "raw" else (c.srgb_to_linear() if d[2] == "lin" else c.linear_to_srgb())
		var was = (m as ShaderMaterial).get_shader_parameter(str(d[1]))
		if was is Vector3:
			(m as ShaderMaterial).set_shader_parameter(str(d[1]), Vector3(v.r, v.g, v.b))
		elif was is Vector4:
			(m as ShaderMaterial).set_shader_parameter(str(d[1]), Vector4(v.r, v.g, v.b, (was as Vector4).w))
		else:
			(m as ShaderMaterial).set_shader_parameter(str(d[1]), Color(v.r, v.g, v.b, (was as Color).a if was is Color else 1.0))


# CIEDE2000 colour difference of two colours as seen (sRGB): about 2.3 is "just noticeable"; the Skin tab keeps its
# cards at least CARD_GAP apart (Ted, Dec 15: "just a few that actually look different from each other").
const CARD_GAP := 8.0


static func delta_e(a: Color, b: Color) -> float:
	return delta_e_lab(lab(a), lab(b))


static func lab(c: Color) -> Vector3:
	var l := [c.r, c.g, c.b].map(func(v): return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4))
	var x: float = (l[0] * 0.4124 + l[1] * 0.3576 + l[2] * 0.1805) / 0.95047
	var y: float = l[0] * 0.2126 + l[1] * 0.7152 + l[2] * 0.0722
	var z: float = (l[0] * 0.0193 + l[1] * 0.1192 + l[2] * 0.9505) / 1.08883
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	return Vector3(116.0 * f.call(y) - 16.0, 500.0 * (f.call(x) - f.call(y)), 200.0 * (f.call(y) - f.call(z)))


static func delta_e_lab(p: Vector3, q: Vector3) -> float:
	var c1 := Vector2(p.y, p.z).length()
	var c2 := Vector2(q.y, q.z).length()
	var cm := (c1 + c2) / 2.0
	var g := 0.5 * (1.0 - sqrt(pow(cm, 7) / (pow(cm, 7) + pow(25.0, 7))))
	var a1 := p.y * (1.0 + g)
	var a2 := q.y * (1.0 + g)
	var c1p := Vector2(a1, p.z).length()
	var c2p := Vector2(a2, q.z).length()
	var h1 := fposmod(rad_to_deg(atan2(p.z, a1)), 360.0) if c1p > 0.0 else 0.0
	var h2 := fposmod(rad_to_deg(atan2(q.z, a2)), 360.0) if c2p > 0.0 else 0.0
	var dh := 0.0
	if c1p * c2p != 0.0:
		dh = h2 - h1
		if dh > 180.0:
			dh -= 360.0
		elif dh < -180.0:
			dh += 360.0
	var big_dh := 2.0 * sqrt(c1p * c2p) * sin(deg_to_rad(dh / 2.0))
	var lm := (p.x + q.x) / 2.0
	var cmp := (c1p + c2p) / 2.0
	var hm := h1 + h2
	if c1p * c2p != 0.0:
		if absf(h1 - h2) <= 180.0:
			hm = (h1 + h2) / 2.0
		elif h1 + h2 < 360.0:
			hm = (h1 + h2 + 360.0) / 2.0
		else:
			hm = (h1 + h2 - 360.0) / 2.0
	var t := 1.0 - 0.17 * cos(deg_to_rad(hm - 30.0)) + 0.24 * cos(deg_to_rad(2.0 * hm)) \
			+ 0.32 * cos(deg_to_rad(3.0 * hm + 6.0)) - 0.2 * cos(deg_to_rad(4.0 * hm - 63.0))
	var dth := 30.0 * exp(-pow((hm - 275.0) / 25.0, 2))
	var rc := 2.0 * sqrt(pow(cmp, 7) / (pow(cmp, 7) + pow(25.0, 7)))
	var sl := 1.0 + 0.015 * pow(lm - 50.0, 2) / sqrt(20.0 + pow(lm - 50.0, 2))
	var sc := 1.0 + 0.045 * cmp
	var sh := 1.0 + 0.015 * cmp * t
	var rt := -sin(deg_to_rad(2.0 * dth)) * rc
	var dl := (q.x - p.x) / sl
	var dc := (c2p - c1p) / sc
	var dhh := big_dh / sh
	return sqrt(dl * dl + dc * dc + dhh * dhh + rt * dc * dhh)
