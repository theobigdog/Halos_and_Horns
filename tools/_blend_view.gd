# Shaped ground blocks and ragged, blended edges (Ted, Dec 2), to look over. Run it hidden:
#   tools/render_hidden.ps1 -s res://tools/_blend_view.gd '--' --shot=0 --out=blend0
# writes tools/previews/_s_blend0.png.  --low  Low graphics
#   --smooth=1.0: instead, one painted blob of 0.5 m squares three times: as painted, smoothed, and smoothed
#   with a ragged edge (Ted, Dec 4). --shot=0 from above, 1 low down.
extends SceneTree

const GroundBlock = preload("res://scripts/ground_block.gd")
const Graphics = preload("res://scripts/graphics.gd")


static func _look(k: String) -> int:
	return GroundBlock.KINDS.keys().find(k)


func _pieces() -> Array:
	var holes := "111111/100111/100111/111101/111111"   # (6 x 5 squares of 1 m, two holes)
	return [
		{"look": _look("hell_cinders"), "size": [14, 0.3, 10], "pos": [-6, 0, 0]},
		{"look": _look("hell_brimstone"), "size": [8, 0.3, 10], "pos": [3, 0, 0], "edge": 1.2},
		{"look": _look("hell_brimstone"), "size": [4, 0.3, 4], "pos": [-8, 0, 1], "edge": 0.8,
				"cells": "1100/1110/0111/0011", "cell": 1.0},
		{"look": _look("dirt"), "size": [12, 0.3, 8], "pos": [-4, 0, 12]},
		{"look": _look("grass"), "size": [6, 0.3, 5], "pos": [-4, 0.012, 12], "cells": holes, "cell": 1.0},
		{"look": _look("grass"), "size": [6, 0.3, 6], "pos": [5, 0.0, 12], "edge": 1.0, "cells": "111100/111110/111111/011111/001111/000111", "cell": 1.0},
		{"look": _look("cobbles"), "size": [4, 0.1, 4], "pos": [12, 0, 4], "cells": "1111/1001/1001/1111", "cell": 1.0},
	]


# A blob painted in 0.5 m squares, with a bay, a thin arm and a hole: the kind of thing a round brush leaves.
func _blob() -> String:
	var rows := []
	for j in 24:
		var r := ""
		for i in 24:
			var x := (i + 0.5) / 24.0 - 0.5
			var z := (j + 0.5) / 24.0 - 0.5
			var a := atan2(z, x)
			var rad := 0.36 + 0.07 * sin(a * 3.0) + 0.04 * cos(a * 5.0 + 1.0)
			var on := Vector2(x, z).length() < rad
			if Vector2(x - 0.12, z + 0.05).length() < 0.08:
				on = false   # (a hole)
			if absf(z - 0.3) < 0.04 and x > -0.1 and x < 0.48:
				on = true    # (a thin arm)
			if x > 0.05 and absf(z + 0.2) < 0.09:
				on = false   # (a bay)
			r += "1" if on else "0"
		rows.append(r)
	return "/".join(rows)


func _smooth_pieces(sm: float) -> Array:
	var blob := _blob()
	var out := []
	for i in 3:
		var p := {"look": _look("grass"), "size": [12, 0.3, 12], "pos": [-14 + i * 14, 0.012, 0], "cells": blob, "cell": 0.5}
		if i >= 1:
			p["smooth"] = sm
		if i == 2:
			p["edge"] = 0.8
		out.append(p)
		out.append({"look": _look("hell_brimstone"), "size": [12.6, 0.3, 12.6], "pos": [-14 + i * 14, 0, 0]})
	return out


const SMOOTH_SHOTS := [[Vector3(0, 21, 9), Vector3(0, 0, 0.5)], [Vector3(0, 3.2, 10), Vector3(0, 0, 0)]]


const SHOTS := [
	[Vector3(-2, 14, 18), Vector3(-1, 0, 4)],
	[Vector3(-1, 2.2, 5.5), Vector3(1.5, 0.2, 0)],
	[Vector3(-7, 1.8, 18), Vector3(-2, 0.2, 12)],
	[Vector3(-9, 6, 7), Vector3(-7, 0.2, 1)],
]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("low"):
		Graphics.quality = 0
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 140, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.35, 0.33, 0.3)
	floor.material_override = fm
	root.add_child(floor)
	var t0 := Time.get_ticks_msec()
	var pieces := _smooth_pieces(float(args["smooth"])) if args.has("smooth") else _pieces()
	for p in pieces:
		var gb := GroundBlock.from_piece(p)
		gb.position = Vector3(p["pos"][0], p["pos"][1], p["pos"][2])
		root.add_child(gb)
	print("built in %d ms" % (Time.get_ticks_msec() - t0))
	var shots: Array = SMOOTH_SHOTS if args.has("smooth") else SHOTS
	var shot: Array = shots[clampi(int(args.get("shot", "0")), 0, shots.size() - 1)]
	var cam := Camera3D.new()
	cam.fov = 60
	root.add_child(cam)
	cam.current = true
	cam.position = shot[0]
	cam.look_at(shot[1])
	for f in 30:
		await process_frame
	var name := str(args.get("out", "blend"))
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % name)
	print("blend %s" % name)
	quit()
