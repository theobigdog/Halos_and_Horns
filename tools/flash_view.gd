# What flashes, as it is and with "Softer flashes" on, in the real game, hidden and silent: pictures side by side (upper row as it is), and
# in numbers how bright the picture gets and how much it jumps from one frame to the next.
#   $env:APPDATA = <an empty folder>
#   tools\render_hidden.ps1 --resolution 1280x720 -s res://tools/flash_view.gd '--' ['--only=blind,blast,keg,powder,burst,hellfire,orb,rocket,smite,neon'] [--out=res://tools/previews/flashes]
#   blind   a blinded angel's screen: also whether more of the world shows through the gray than through the white (fair play)
#   neon    the map Last Call, 15 seconds of two of its signs that flicker, two and a half times as fast
extends SceneTree

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:
		player.input_enabled = false   # (all desktops share one mouse: a tool never asks for it)
	func _save_settings() -> void: pass

const MapData = preload("res://scripts/map_data.gd")
const Skills = preload("res://scripts/skills.gd")
const SoftFlashes = preload("res://scripts/soft_flashes.gd")
const BlindPowder = preload("res://scripts/blind_powder.gd")
const SkillFx = preload("res://scripts/skill_fx.gd")
const Vortex = preload("res://scripts/vortex.gd")
const Fire = preload("res://scripts/fire.gd")

const SLOW := 0.25                                  # (the game's clock while something goes off: pictures close together)
const AT := [0.02, 0.08, 0.16, 0.3, 0.6]            # when the pictures are taken, in its seconds
const SMALL := Vector2i(640, 360)

var main: Node
var eye: Camera3D
var out := "res://tools/previews/flashes"
var _args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	out = str(_args.get("out", out))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	AudioServer.set_bus_mute(0, true)
	main = load("res://main.tscn").instantiate()
	main.set_script(Main)
	root.add_child(main)
	_go.call_deferred()


func _secs(s: float) -> void:
	var till := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < till:
		await process_frame


func _shot(size := Vector2i.ZERO) -> Image:
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	if size != Vector2i.ZERO:
		i.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return i


func _go() -> void:
	if not main.booted:
		await main.boot_done
	await _secs(0.5)
	var only := str(_args.get("only", "blind,blast,keg,powder,burst,hellfire,orb,rocket,smite,neon")).split(",")
	if only.size() > 1 or only[0] != "neon":
		await _play("res://maps/playground.json")
		if "blind" in only:
			await _blind()
		await _place_eye()
		for what in only:
			if not what in ["blind", "neon"]:
				await _goes_off(what)
	if "neon" in only:
		await _neon()
	SoftFlashes.put(false)
	OS.kill(OS.get_process_id())


func _play(map: String) -> void:
	main.load_map(MapData.load_file(map))
	main.role = "angel"
	main.start_practice()
	await _secs(3.0)
	main._start_hunting()
	main.time_left = 600.0
	await _secs(3.0)


# ---------------------------------------------------------------- blinded

func _blind() -> void:
	var fade: float = Skills.blind_fade()
	var rows := [[], []]
	for left: float in [fade, fade * 0.75, fade * 0.5, fade * 0.25]:
		var two := []
		for on in [false, true]:
			SoftFlashes.put(on)
			main.player.blind_fade = fade
			main.player.blinded = left
			main.player.set_physics_process(false)
			main.player.set_process(false)
			await process_frame
			main.player.blinded = left
			await process_frame
			two.append(await _shot())
		var sight := Skills.blind_look(left, fade)
		var by := 1.0 - sight.x * (1.0 - SoftFlashes.GRAY)
		print("blind, %.2f s to go: white %.2f, how bright on the whole %.3f and softened %.3f (times %.3f); a dot is off that number by %.4f, one step of the screen being 0.0039" % [left, sight.x, _mean(two[0]), _mean(two[1]), by, _differ(two[0], two[1], by)])
		for r in 2:
			two[r].resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
			rows[r].append(two[r])
	main.player.blinded = 0.0
	main.player.set_physics_process(true)
	main.player.set_process(true)
	_save(rows, "blind")


func _mean(i: Image) -> float:
	var s: Image = i.duplicate()
	s.resize(64, 36, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	for y in 36:
		for x in 64:
			sum += s.get_pixel(x, y).srgb_to_linear().get_luminance()
	return sum / (64.0 * 36.0)


# How far the softened picture is from the white one times a number, dot by dot (nothing shows through that didn't before).
func _differ(white: Image, soft: Image, by: float) -> float:
	var sum := 0.0
	var n := 0
	for y in range(white.get_height() / 4, white.get_height() * 3 / 4, 3):
		for x in range(white.get_width() / 8, white.get_width() * 3 / 8, 3):   # (no gauges and no crosshair there)
			sum += absf(white.get_pixel(x, y).get_luminance() * by - soft.get_pixel(x, y).get_luminance())
			n += 1
	return sum / n


# ---------------------------------------------------------------- what goes off

var _spot := Vector3.ZERO

func _place_eye() -> void:
	var p: Vector3 = main.player.global_position
	var space: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	var best := -1.0
	for i in 24:   # (the way that is open furthest)
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.UP * 1.2 + d * 14.0, 1))
		var far: float = 14.0 if hit.is_empty() else p.distance_to(hit["position"])
		if far > best:
			best = far
			_spot = p + d * minf(6.0, far - 1.0)
	eye = Camera3D.new()
	eye.fov = 70.0
	main.add_child(eye)
	eye.global_position = p + Vector3.UP * 1.6
	eye.look_at(_spot + Vector3.UP * 1.1)
	main.player.visible = false


func _set_off(what: String) -> void:
	var at := _spot
	var parent: Node = main._fx_parent()
	match what:
		"blast": main.demon_explosion(at)
		"keg": main.kaboom_fx(at)
		"powder": BlindPowder.flash(parent, at + Vector3.UP)
		"burst": SkillFx.show(main, "fire_burst", [at])
		"smite": SkillFx.show(main, "smite", [at])
		"rocket": main._firework_break(at + Vector3.UP * 3.0, 0, ["ffd27a", "ff7a3a"], 1.0, 3.0)
		"hellfire":
			var f := Fire.new()
			f.from = at + Vector3.UP * 1.5
			f.to = at
			f.flight_time = 0.02
			f.life_time = 3.0
			parent.add_child(f)
		"orb":
			var v := Vortex.new()
			v.caught = true
			parent.add_child(v)
			v.global_position = at
			v.ground_y = at.y
			v._age = Vortex._dur() - 0.4


func _goes_off(what: String) -> void:
	var rows := [[], []]
	var said := []
	for on in [false, true]:
		SoftFlashes.put(on)
		eye.make_current()
		await _secs(0.4)
		var calm := _mean(await _shot())
		Engine.time_scale = SLOW
		_set_off(what)
		var t := 0.0
		var next := 0
		if what == "orb":   # (it is put there full grown, which in the game takes it seconds: that is no flash)
			for i in 3:
				await process_frame
				eye.make_current()
			calm = _mean(await _shot())
		var was := calm
		var most := calm
		var jump := 0.0
		var frames := 0
		while t < 0.7:
			await process_frame
			eye.make_current()
			t += main.get_process_delta_time()
			var i := await _shot()
			var m := _mean(i)
			most = maxf(most, m)
			jump = maxf(jump, absf(m - was))
			was = m
			frames += 1
			if next < AT.size() and t >= AT[next]:
				i.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
				rows[int(on)].append(i)
				next += 1
		Engine.time_scale = 1.0
		said.append("%s: %.3f at rest, %.3f at most, %.3f the biggest jump between two of %d frames" % ["softer" if on else "as it is", calm, most, jump, frames])
		await _secs(1.2)
	print("%-9s %s" % [what, " | ".join(said)])
	_save(rows, what)


# ---------------------------------------------------------------- neon

func _neon() -> void:
	SoftFlashes.put(false)
	await _play("res://maps/last_call.json")
	if eye == null:
		eye = Camera3D.new()
		eye.fov = 60.0
		main.add_child(eye)
	main.player.visible = false
	var signs := []
	for n in main.find_children("Neon", "MeshInstance3D", true, false):
		if n.is_visible_in_tree():
			signs.append(n)
	print("%d signs on the map, %d kinds of them made" % [signs.size(), load(SoftFlashes.SIGNS)._built.size()])
	var flicker := []   # (those with a tube that flickers)
	for n: MeshInstance3D in signs:
		var m := n.get_surface_override_material(1) as ShaderMaterial
		if Array(m.get_shader_parameter("ganim")).any(func(v): return v.x == 2.0):
			flicker.append(n)
	print("%d of them flicker" % flicker.size())
	for k in mini(flicker.size(), 2):
		var n: MeshInstance3D = flicker[k * (flicker.size() - 1)]
		var box: AABB = n.global_transform * n.get_aabb()
		var front: Vector3 = n.global_basis.z.normalized()
		if box.size.y > 2.2 and box.size.y < 2.8:   # (a blade: from its side)
			front = n.global_basis.x.normalized()
		eye.global_position = box.get_center() + front * maxf(box.size.length() * 1.1, 2.5)
		eye.look_at(box.get_center())
		var rows := [[], []]
		for on in [false, true]:
			SoftFlashes.put(on)
			await _secs(0.3)
			var seen := []
			Engine.time_scale = 2.5
			var till := Time.get_ticks_msec() + 6000
			while Time.get_ticks_msec() < till:
				eye.make_current()
				await process_frame
				seen.append(_mean(await _shot()))
				if seen.size() % 40 == 5 and rows[int(on)].size() < 5:
					rows[int(on)].append(await _shot(SMALL))
			Engine.time_scale = 1.0
			var jumps := 0
			for i in range(1, seen.size()):
				if absf(seen[i] - seen[i - 1]) > 0.004:
					jumps += 1
			print("sign %d (%s): %s, %d frames in 15 s, %d of them jump; from %.3f to %.3f" % [k, n.get_parent().name, "softer" if on else "as it is", seen.size(), jumps, seen.min(), seen.max()])
		_save(rows, "neon_%d" % k)


func _save(rows: Array, name: String) -> void:
	var wide: int = maxi(rows[0].size(), rows[1].size())
	var all := Image.create(SMALL.x * wide, SMALL.y * 2, false, Image.FORMAT_RGB8)
	for y in 2:
		for x in rows[y].size():
			all.blit_rect(rows[y][x], Rect2i(Vector2i.ZERO, SMALL), Vector2i(x, y) * SMALL)
	print("  ", name, ": ", error_string(all.save_png("%s/%s.png" % [out, name])))
