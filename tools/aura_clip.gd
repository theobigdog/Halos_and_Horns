# A full set's aura moving (set_auras.gd): frames for a GIF of it standing, running and in the air, by day and by night,
# seen from beside and by the player's own camera, with the body really going (its own trail laid behind it, its own legs).
#   tools\render_hidden.ps1 --fixed-fps 60 -s res://tools/aura_clip.gd '--' --sets=LanternGuide --out=E:/somewhere
#   --sets    the characters, comma separated; --names what to call each in the file names (default: theirs)
#   --modes   stand,run,fly,up (default stand,run). fly: a run, up, along, down and on again (a demon on its wings, an
#             angel in two leaps); up: straight up and down on the spot
#   --lights  day,night; --cams beside,player,front,three (default beside,player)
#   --secs    how long a clip (default 3; fly and up take as long as they take); --every save every n-th frame (default
#             4: 15 a second); --size=420x480; --low 1: Low graphics; --none 1: no aura at all (to compare)
#   --flicker 1: no pictures; prints the biggest and the mean step of the whole picture's brightness between two frames,
#             and saves the frames on both sides of a jump
# Writes <out>/<name>_<mode>_<light>_<cam>_<nnn>.png
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SetAuras = preload("res://scripts/set_auras.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Effects = preload("res://scripts/effects.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")

var _sm: ProceduralSkyMaterial
var _e: Environment
var _sun: DirectionalLight3D


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return def


func _light(l: String) -> void:
	if l == "night":
		_sm.sky_top_color = Color(0.02, 0.025, 0.05); _sm.sky_horizon_color = Color(0.05, 0.05, 0.08)
		_sm.ground_horizon_color = Color(0.04, 0.04, 0.05); _sm.ground_bottom_color = Color(0.02, 0.02, 0.02)
		_e.ambient_light_energy = 2.2; _sun.light_energy = 0.16
	else:
		_sm.sky_top_color = Color(0.36, 0.5, 0.72); _sm.sky_horizon_color = Color(0.72, 0.76, 0.82)
		_sm.ground_horizon_color = Color(0.6, 0.6, 0.6); _sm.ground_bottom_color = Color(0.3, 0.3, 0.32)
		_e.ambient_light_energy = 0.8; _sun.light_energy = 1.1


func _go() -> void:
	load("res://scripts/sara/sara_set.gd").force_owned = true
	PieceCache.dir = "user://body_cache_%s/" % _arg("cache", "clip")   # (never the game's own)
	PieceCache.use_shipped = false
	SetAuras.preview = true
	var sz := _arg("size", "420x480").split("x")
	var world := Node3D.new()
	get_root().add_child(world)
	var we := WorldEnvironment.new()
	_e = Environment.new()
	_sm = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sm
	_e.background_mode = Environment.BG_SKY
	_e.sky = sky
	_e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_e.glow_enabled = true
	_e.glow_intensity = 0.4
	we.environment = _e
	world.add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-40, 160, 0)
	_sun.shadow_enabled = true
	world.add_child(_sun)
	# (a mown field in bands, so it can be seen going by)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 400)
	ground.mesh = pm
	var gsh := Shader.new()
	gsh.code = """shader_type spatial;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float k = n(wp.xz * 1.3) * 0.6 + n(wp.xz * 5.0) * 0.4;
	float band = smoothstep(-0.15, 0.15, sin(wp.z * 1.57));
	ALBEDO = mix(vec3(0.1, 0.17, 0.08), vec3(0.17, 0.25, 0.12), k * 0.7 + band * 0.3);
	ROUGHNESS = 1.0;
}"""
	var gm := ShaderMaterial.new()
	gm.shader = gsh
	ground.material_override = gm
	ground.position.z = -150.0
	world.add_child(ground)
	var cams := _arg("cams", "beside,player").split(",")
	var vps := []
	for c in cams:
		var vp := SubViewport.new()
		vp.size = Vector2i(int(sz[0]), int(sz[1]))
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_4X
		get_root().add_child(vp)
		var cam := Camera3D.new()
		vp.add_child(cam)
		vps.append([c, vp, cam])
	var out := _arg("out", "res://tools/previews")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var every := int(_arg("every", "4"))
	var secs := float(_arg("secs", "3"))
	var flick := _arg("flicker", "") != ""
	if _arg("low", "") != "":
		Effects.quality = 0
	var whos := _arg("sets", "LanternGuide").split(",")
	var names := _arg("names", _arg("sets", "LanternGuide").to_lower()).split(",")
	for f in whos.size():
		var role := ""
		var outfit := {}
		for r in ["angel", "demon"]:
			for e in Characters.matching_sets(r):
				if role == "" and Characters.body_piece(str(e[1]["head"])) == whos[f]:
					role = r
					outfit = (e[1] as Dictionary).duplicate()
		print("set: ", role, " ", outfit, " aura: ", SetAuras.aura_of(outfit, role))
		var k := Bodies.scale_for(role)
		var mover := Node3D.new()
		world.add_child(mover)
		var body: Node3D = Characters._build(role, outfit, Bodies.BODY_HEIGHT)
		body.scale = Vector3.ONE * k
		mover.add_child(body)
		Characters.finish(body)
		if _arg("none", "") != "":
			body.get_node("SetAura").free()
		for light in _arg("lights", "day,night").split(","):
			_light(light)
			for mode in _arg("modes", "stand,run").split(","):
				var v := 0.0 if mode == "stand" else (6.0 if role == "angel" else 6.5)
				var way := _way(mode, role, v)
				var air := not way.is_empty()
				mover.position = Vector3(0, 0, 12)
				body.set("flying", false)
				var lead := 2.0 if air else (5.0 if v > 0.0 else 2.5)
				var long := way.size() / 60.0 if air else secs
				var fr := 0
				var was := {}
				var worst := {}
				var at := {}
				var prev := {}
				var total := {}
				var frames := int((lead + long) * 60.0)
				for i in frames:
					var j0 := i - int(lead * 60.0)
					if air and j0 >= 0:
						mover.position += (way[j0][0] as Vector3) / 60.0
						mover.position.y = maxf(mover.position.y, 0.0)
						body.set("flying", way[j0][1])
					elif not air or mode == "fly":
						mover.position.z -= v / 60.0
					for c in vps:
						var cam: Camera3D = c[2]
						match c[0]:
							"player":
								# (player.gd's third person: 3.5 m back, a little over the head, fov 75)
								var piv := mover.position + Vector3(0, 1.8 * k + 0.45, 0)
								cam.position = piv + Vector3(0, sin(0.14), cos(0.14)) * 3.5
								cam.look_at(piv)
								cam.fov = 75
							"front":
								cam.position = mover.position + Vector3(1.3, 1.55, -4.1) * k
								cam.look_at(mover.position + Vector3(0, 0.98 * k, 0))
								cam.fov = 38
							"three":
								cam.position = mover.position + Vector3(2.9, 1.9, -3.2) * k
								cam.look_at(mover.position + Vector3(-0.25, 0.85 * k, 0.75))
								cam.fov = 44
							_:
								if air:      # (further off, the ground in the picture too)
									cam.position = Vector3(0, 0, mover.position.z) + Vector3(6.0, 1.7 + mover.position.y * 0.7, 0.6)
									cam.look_at(Vector3(0, 0.8 + mover.position.y * 0.72, mover.position.z + (0.9 if mode == "fly" else 0.0)))
									cam.fov = 46
								else:
									cam.position = mover.position + Vector3(4.7, 1.7, 0.2) * k
									cam.look_at(mover.position + Vector3(0, 0.95, 0.9 if v > 0.0 else 0.0) * k)
									cam.fov = 40
					await process_frame
					if j0 < 0:
						continue
					if flick:
						for c in vps:
							var im: Image = (c[1] as SubViewport).get_texture().get_image()
							im.convert(Image.FORMAT_L8)
							var d := im.get_data()
							var s := 0
							for j in range(0, d.size(), 3):
								s += d[j]
							var m := s * 3.0 / d.size() / 255.0
							if was.has(c[0]):
								var st := absf(m - float(was[c[0]]))
								if st > float(worst.get(c[0], 0.0)):
									worst[c[0]] = st
									at[c[0]] = j0
								total[c[0]] = float(total.get(c[0], 0.0)) + st
								if st > 0.004:      # (a jump: the frame before it and the one it is in)
									(prev[c[0]] as Image).save_png("%s/jump_%s_%s_%s_%s_%03d_a.png" % [out, names[f], mode, light, c[0], j0])
									(c[1] as SubViewport).get_texture().get_image().save_png("%s/jump_%s_%s_%s_%s_%03d_b.png" % [out, names[f], mode, light, c[0], j0])
							was[c[0]] = m
							prev[c[0]] = (c[1] as SubViewport).get_texture().get_image()
					elif j0 % every == 0:
						for c in vps:
							var im: Image = (c[1] as SubViewport).get_texture().get_image()
							im.save_png("%s/%s_%s_%s_%s_%03d.png" % [out, names[f], mode, light, c[0], fr])
						fr += 1
				if flick:
					for c in vps:
						print("step %s %s %s %s: biggest %.5f (frame %d) mean %.5f" % [names[f], mode, light, c[0], worst[c[0]], at[c[0]], total[c[0]] / (frames - lead * 60.0)])
				else:
					print("saved %s %s %s %d frames, at %.1f s" % [names[f], mode, light, fr, Time.get_ticks_msec() / 1000.0])
		mover.free()
	OS.kill(OS.get_process_id())


# The way through the air, a frame at a time: [how fast it goes (m/s), whether its wings beat]. Empty on the ground.
func _way(mode: String, role: String, v: float) -> Array:
	var out := []
	var on := Vector3(0, 0, -v) if mode == "fly" else Vector3.ZERO
	if mode != "fly" and mode != "up":
		return out
	var add := func(secs: float, from: float, to: float, wings: bool, go: Vector3) -> void:
		var n := int(secs * 60.0)
		for i in n:
			out.append([go + Vector3(0, lerpf(from, to, (i + 0.5) / n), 0), wings])
	add.call(0.8, 0.0, 0.0, false, on)
	if role == "demon":
		# (player.gd: off the ground with a jump, up to 11 m/s with the key held; here to about 3 m, and level for a while)
		add.call(0.75, 4.0, 4.0, true, on)
		add.call(1.7 if mode == "fly" else 0.7, 0.0, 0.0, true, on)
		add.call(0.69, 0.0, -9.0, false, on)
	else:
		for i in 2 if mode == "fly" else 1:
			if i > 0:
				add.call(0.5, 0.0, 0.0, false, on)
			add.call(1.38, 9.0, -9.0, false, on)
	add.call(0.8, 0.0, 0.0, false, on)
	add.call(1.6, 0.0, 0.0, false, Vector3.ZERO)
	return out
