# The electronics store's stock (Dec 26), ten props: a desk monitor, an old TV set with rabbit ears, a tower, an old computer on its desk
# mat, a laptop, a floor speaker, a boombox, a display telephone, a game console with its controller, an arcade machine. All our own
# make: no real brand, badge or button. Shapes: electronics_shapes.gd and electronics_shapes2.gd; surfaces and lights:
# electronics_look.gd; what the screens show: electronics_shows.gd; sounds: electronics_sounds.gd.
# E: seven are switched on and stay on (TOGGLES), three do their piece and stop. What moves by itself while one is on (fans, lights,
# pictures) runs in the shaders off the clock, so a disguise and the real one next to it are the same picture at the same moment,
# whoever switched them on and however far away. What moves for a moment (cones, reels, the rattle) is a pose of the seconds since E.
extends RefCounted

# (read when first asked for, not before the menu: it is shaders and what the screens show)
static var Look: GDScript:
	get:
		if Look == null:
			Look = load("res://scripts/electronics_look.gd")
		return Look

# id: [label, size, E kind, its palette sections]
const SPECS := {
	"elec_monitor": ["Desk monitor", Vector3(0.62, 0.47, 0.2), "e_monitor", ["Electronics", "Furniture"]],
	"elec_crt_tv": ["Old TV set", Vector3(0.6, 0.72, 0.403), "e_crt", ["Electronics", "Furniture"]],
	"elec_tower": ["Computer tower", Vector3(0.237, 0.511, 0.486), "e_tower", ["Electronics", "Furniture"]],
	"elec_computer": ["Old computer", Vector3(0.6, 0.418, 0.592), "e_computer", ["Electronics", "Furniture"]],
	"elec_laptop": ["Laptop", Vector3(0.404, 0.28, 0.347), "e_laptop", ["Electronics", "Furniture"]],
	"elec_speaker": ["Floor speaker", Vector3(0.24, 1.02, 0.308), "e_speaker", ["Electronics", "Music"]],
	"elec_boombox": ["Boombox", Vector3(0.614, 0.342, 0.175), "e_boombox", ["Electronics", "Music"]],
	"elec_phone": ["Display phone, extra large", Vector3(0.36, 0.889, 0.283), "e_phone", ["Electronics", "Decorations"]],
	"elec_console": ["Game console", Vector3(0.48, 0.207, 0.422), "e_console", ["Electronics", "Playground"]],
	"elec_arcade": ["Arcade machine", Vector3(0.666, 1.72, 0.777), "e_arcade", ["Electronics", "Party"]],
}
const TOGGLES := {"e_monitor": ["off", "on"], "e_crt": ["off", "on"], "e_tower": ["off", "on"], "e_computer": ["off", "on"],
		"e_laptop": ["off", "on"], "e_console": ["off", "on"], "e_arcade": ["off", "on"]}
# seconds from off to on, or how long the piece is
const TIME := {"e_monitor": 0.6, "e_crt": 1.1, "e_tower": 0.9, "e_computer": 1.3, "e_laptop": 0.7, "e_console": 1.5, "e_arcade": 1.2,
		"e_speaker": 5.6, "e_boombox": 6.0, "e_phone": 3.4}
const VERBS := {"e_monitor": "turn it on / off", "e_crt": "turn it on / off", "e_tower": "turn it on / off", "e_computer": "turn it on / off",
		"e_laptop": "wake it / put it to sleep", "e_console": "turn it on / off", "e_arcade": "turn it on / off",
		"e_speaker": "play it", "e_boombox": "play it", "e_phone": "ring it"}
# what a screen throws on the room, straight ahead: [color, how bright, how far (m)]. One steady color: one that changed would need the clock
const GLOW := {
	"elec_monitor": [Color(0.55, 0.48, 1.0), 0.45, 3.0], "elec_crt_tv": [Color(0.78, 0.86, 1.0), 0.5, 3.0], "elec_computer": [Color(1.0, 0.62, 0.22), 0.3, 2.0],
	"elec_laptop": [Color(1.0, 0.80, 0.70), 0.35, 2.0], "elec_arcade": [Color(0.86, 0.50, 1.0), 0.6, 3.5],
}
# What puts each on its own middle and on the ground, whatever sticks out of its back: [bigger by, moved by (m)]
const FIT := {
	"elec_crt_tv": [1.0, Vector3(0, -0.0012, 0.0017)], "elec_tower": [1.0, Vector3(0.0015, 0, 0.0096)], "elec_computer": [1.0, Vector3(0, 0, 0.0061)],
	"elec_laptop": [1.0, Vector3(0, 0, 0.0014)], "elec_speaker": [1.0, Vector3(0, 0, 0.0042)], "elec_phone": [1.0, Vector3(0, 0, 0.0011)],
	"elec_console": [1.08, Vector3(0, 0, 0.0063)], "elec_arcade": [1.0, Vector3(0, 0, 0.0143)],
}
const RINGS := [[0.05, 1.35], [1.85, 3.15]]      # (the telephone: from, to)

# How loud the two tunes are, 24 times a second, 0 to 9: read off the sounds themselves (electronics_sounds.gd), so the cones go with them.
const GROOVE := "974543324221322348754212321323215654555343245212664453322115633388532524221552224734534221263333786663331116735433454443322755659742100"
const TAPE := "400389876641686543238644432358675421797754227645663376343324896555129887641497667632663344439877653188877642666555458543332277565433877333100000"

static var _built := {}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2]


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": "Furniture", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


# ---------------------------------------------------------------- built

static func _shapes(id: String) -> Dictionary:
	var k := {}
	var A: GDScript = load("res://scripts/electronics_shapes.gd")
	var B: GDScript = load("res://scripts/electronics_shapes2.gd")
	match id:
		"elec_monitor": A.monitor(k)
		"elec_crt_tv": A.crt_tv(k)
		"elec_tower": A.tower(k)
		"elec_computer": A.computer(k)
		"elec_laptop": A.laptop(k)
		"elec_speaker": B.speaker(k)
		"elec_boombox": B.boombox(k)
		"elec_phone": B.telephone(k)
		"elec_console": B.console(k)
		"elec_arcade": B.arcade(k)
	if FIT.has(id):
		var s: float = FIT[id][0]
		var by: Vector3 = FIT[id][1]
		var piv: Dictionary = k.get("@piv", {})
		for p: String in piv:
			piv[p] = Transform3D((piv[p] as Transform3D).basis, (piv[p] as Transform3D).origin * s + by)
		for b: String in k:
			if not b.begins_with("@"):
				var v: PackedVector3Array = k[b].v
				for i in v.size():
					v[i] = v[i] * s + (Vector3.ZERO if piv.has(b.get_slice("|", 0)) else by)
				k[b].v = v
	return k


# One node for all that stays (Act_Body), one for each part that moves or shows a picture. The meshes are made once and shared.
static func make(id: String) -> Node3D:
	if not _built.has(id):
		var k := _shapes(id)
		var got := {"parts": [], "screen": k.get("@screen", [])}
		for b: String in k:
			if not b.begins_with("@"):
				got["parts"].append([b.get_slice("|", 0), b.get_slice("|", 1), k[b].mesh(), k["@piv"].get(b.get_slice("|", 0), Transform3D()) if k.has("@piv") else Transform3D()])
		_built[id] = got
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	root.add_child(body)
	for e: Array in _built[id]["parts"]:
		var mi := MeshInstance3D.new()
		mi.name = ("body_" + str(e[1])) if e[0] == "body" else "Act_" + str(e[0])
		mi.mesh = e[2]
		mi.transform = e[3]
		mi.material_override = _screen(_built[id]["screen"]) if e[1] == "screen" else Look.material(e[1])
		mi.set_meta("mat", e[1])
		Look.dress(mi, e[1])
		body.add_child(mi)
	if GLOW.has(id):   # (forward only, no shadow, out until it is on: as flat_tv.gd's)
		var at := body.get_node("Act_screen") as Node3D
		var l := SpotLight3D.new()
		l.name = "Act_Glow"
		l.transform = at.transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0.03))
		l.light_color = GLOW[id][0]
		l.spot_range = GLOW[id][2]
		l.spot_angle = 80.0
		l.spot_angle_attenuation = 0.7
		l.spot_attenuation = 1.1
		l.light_energy = 0.0
		l.light_specular = 0.0
		l.shadow_enabled = false
		l.visible = false
		body.add_child(l)
	return root


# The dark glass every one of a kind shares until it is first switched on.
static var _glasses := {}
static func _screen(what: Array) -> ShaderMaterial:
	if not _glasses.has(what[1]):
		var m: ShaderMaterial = Look.material("screen").duplicate()
		m.set_shader_parameter("aspect", what[0])
		m.set_shader_parameter("program", what[1])
		_glasses[what[1]] = m
	return _glasses[what[1]]


# Its lights and its screen, materials of its own from the first time it does anything.
static func _lights(acts: Dictionary) -> Array:
	var body: Node3D = acts["Body"]
	if not body.has_meta("own"):
		var lit: ShaderMaterial = Look.material("lit").duplicate()
		var own := [lit]
		for mi: Node in body.get_children():
			if mi is MeshInstance3D and mi.get_meta("mat", "") == "lit":
				(mi as MeshInstance3D).material_override = lit
			elif mi is MeshInstance3D and mi.get_meta("mat", "") == "screen":
				var m: ShaderMaterial = ((mi as MeshInstance3D).material_override as ShaderMaterial).duplicate()
				(mi as MeshInstance3D).material_override = m
				own.append(m)
		body.set_meta("own", own)
	return body.get_meta("own")


# ---------------------------------------------------------------- E

static func sounds(kind: String) -> Array:
	match kind:
		"e_speaker": return [[0.0, "e_groove", -9.0]]
		"e_boombox": return [[0.0, "e_tape", -10.0]]
		"e_phone": return [[0.0, "e_ring", -10.0]]
	return []


static func toggle_sounds(kind: String, opening: bool) -> Array:      # (opening: going back to how it was built, so off)
	return [[0.0, kind + ("_off" if opening else "_on"), -13.0]]


static func ease_of(_kind: String, _opening: bool, x: float) -> float:
	return x


# u: 1 off .. 0 on.
static func toggle(id: String, acts: Dictionary, u: float) -> void:
	var on := 1.0 - u
	if on <= 0.0 and not (acts["Body"] as Node3D).has_meta("own"):
		return   # (one that was never on shares the dark materials)
	for m: ShaderMaterial in _lights(acts):
		m.set_shader_parameter("on", on)
	if acts.has("Glow"):
		var l: SpotLight3D = acts["Glow"]
		l.visible = on > 0.02
		l.light_energy = float(GLOW[id][1]) * smoothstep(0.2, 1.0, on)
	if acts.has("pad"):      # (the console wakes its controller: a short buzz where it lies)
		var pad: Node3D = acts["pad"]
		var x := clampf((on - 0.55) / 0.30, 0.0, 1.0)
		var b := sin(x * PI)
		pad.transform = pad.get_meta("rest") if b <= 0.0001 else (pad.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.UP, 0.020 * b * sin(on * 130.0)), Vector3(0, 0.0008 * b * absf(sin(on * 170.0)), 0))


static func _level(of: String, t: float) -> float:
	var x := clampf(t * 24.0, 0.0, of.length() - 1.001)
	var i := int(x)
	return lerpf(float(of.unicode_at(i) - 48), float(of.unicode_at(mini(i + 1, of.length() - 1)) - 48), x - i) / 9.0


# t: seconds since E, exactly at rest at 0 and at its end.
static func pose(id: String, acts: Dictionary, t: float) -> void:
	var T: float = TIME[act(id)]
	var live := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(T - 0.30, T - 0.02, t))
	if t <= 0.0 and not (acts["Body"] as Node3D).has_meta("own"):
		return
	var own := _lights(acts)
	match id:
		"elec_speaker", "elec_boombox":
			var v := _level(GROOVE if id == "elec_speaker" else TAPE, t) * live
			(own[0] as ShaderMaterial).set_shader_parameter("on", live)
			(own[0] as ShaderMaterial).set_shader_parameter("beat", v)
			for i in 4:
				if acts.has("cone%d" % i):
					var c: Node3D = acts["cone%d" % i]
					var far: float = [0.0004, 0.0016, 0.0042, 0.0042][i] if id == "elec_speaker" else 0.0034
					# (out with the beat, and a fine shiver on top that goes with how loud it is)
					var z := far * (v + 0.22 * v * sin(t * 210.0 + i))
					c.transform = (c.get_meta("rest") as Transform3D) * Transform3D(Basis(), Vector3(0, 0, z)) if live > 0.0 else c.get_meta("rest")
			for i in 2:
				if acts.has("reel%d" % i):
					var r: Node3D = acts["reel%d" % i]
					var x := clampf((t - 0.12) / (T - 0.5), 0.0, 1.0)
					# (whole turns, up to speed quickly and stopped as quickly)
					var g := x + sin(x * TAU) * -0.04
					r.transform = (r.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3(0, 0, 1), -TAU * (3.0 if i == 0 else 4.0) * g), Vector3.ZERO) if x > 0.0 and x < 1.0 else r.get_meta("rest")
		"elec_phone":
			var ring := 0.0
			for r: Array in RINGS:
				ring = maxf(ring, smoothstep(r[0], float(r[0]) + 0.04, t) * (1.0 - smoothstep(float(r[1]) - 0.06, r[1], t)))
			for m: ShaderMaterial in own:
				m.set_shader_parameter("on", live)
			(own[1] as ShaderMaterial).set_shader_parameter("call", 1.0 if live > 0.0 else 0.0)
			var body := Transform3D()
			if ring > 0.0:      # (it shivers on its blade, turning a hair about where it is held)
				var hub := (acts["phone"] as Node3D).get_meta("rest") as Transform3D
				var o := hub.origin + Vector3(0, -0.14, 0)
				var b := Basis(hub.basis.z.normalized(), 0.012 * ring * sin(t * TAU * 21.0)) * Basis(Vector3.UP, 0.010 * ring * sin(t * TAU * 17.0 + 1.0))
				body = Transform3D(b, o - b * o + Vector3(0, 0.0009, 0) * ring * absf(sin(t * TAU * 21.0)))
			for n: String in ["phone", "screen"]:
				var p: Node3D = acts[n]
				p.transform = body * (p.get_meta("rest") as Transform3D) if ring > 0.0 else p.get_meta("rest")
