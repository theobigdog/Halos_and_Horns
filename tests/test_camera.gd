# The instant camera (camera_props.gd, Dec 28): E takes a picture. What comes out is painted, one of five by the number of the press, the same
# for whoever looks and for a real one and a disguise; nothing in it looks at the map; it slides out of its slot, lies on the ground, goes.
# Its size, its budget, that it ends as built, its thumb: tests/test_shop_props.gd. Headless:
#   godot --headless --fixed-fps 60 -s res://tests/test_camera.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Kit = preload("res://scripts/coffee_props_kit.gd")
const Camera = preload("res://scripts/camera_props.gd")
const Shapes = preload("res://scripts/camera_props_shapes.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Sfx = preload("res://scripts/sfx.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in Camera.SPECS:
		_prints(id)
	_way_out()
	_sees_nothing()
	check(Sounds.get_sound("i_snap") == Sfx.file("camera_snap") and Sounds.get_sound("i_motor") == Sfx.file("camera_motor"), "its click and its motor are recordings")
	var motor: float = Sounds.get_sound("i_motor").get_length()
	check(absf(motor - 1.2) < 0.06 and Camera.MOTOR + motor < 2.0, "...the motor as long as the print takes to come out (%.2f s)" % motor)
	check(PropAnims.verb("camera_red") == "take a picture" and not PropAnims.has_state("camera_red"), "E: take a picture, and it is as before when it is over")
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# What it shows t seconds after its nth press, through the animator that every screen uses: [which picture, how far it has come up].
func _shown(v: Node3D, id: String, n: int, t: float) -> Array:
	PropAnims.press(v, id, n)
	var an: Node = v.get_node("PropAnim")
	for tw: Tween in an._tw.values():
		tw.kill()
	an._tool_act_at(t)
	var pr: Node3D = an._p["acts"]["Print"]
	for mi: MeshInstance3D in pr.get_children():
		if "fx_photo" in mi.name:
			var set_to = (mi.material_override as ShaderMaterial).get_shader_parameter("t")   # (null: not begun)
			var x: float = -1.0 if set_to == null else set_to
			return [int(floor(x)), snappedf(x - floor(x), 0.001), pr.is_visible_in_tree(), pr.transform]
	return []


func _prints(id: String) -> void:
	var real: Node3D = PropLib.make_visual(id)     # (one that has been pressed all along)
	var other: Node3D = PropLib.make_visual(id)    # (one first seen at each press: somebody who joined late)
	root.add_child(real)
	root.add_child(other)
	var seen := []
	var alike := true
	for n in range(1, 12):
		var a := _shown(real, id, n, 3.0)
		other.free()
		other = PropLib.make_visual(id)
		root.add_child(other)
		alike = alike and a == _shown(other, id, n, 3.0) and a[2]
		seen.append(a[0])
	check(seen == [0, 1, 2, 3, 4, 0, 1, 2, 3, 4, 0], "%s: another picture each time, five in all (%s)" % [id, seen])
	check(alike, "...the same on every screen, by the number of the press alone")
	check(_shown(real, id, 2, 1.1)[1] == 0.0 and _shown(real, id, 2, 2.2)[1] > 0.2 and _shown(real, id, 2, 3.0)[1] > 0.9, "...blank as it comes out, and it comes up slowly")
	real.free()
	other.free()


# Out of the slot, never through its side; down onto the ground, not into it; and away.
func _way_out() -> void:
	var v: Node3D = PropLib.make_visual("camera_red")
	root.add_child(v)
	var half := Vector3(Shapes.PRINT.x * 0.5, 0.0013, Shapes.PRINT.y * 0.5)
	var lowest := 1.0
	var in_slot := true
	var on_ground := false
	var last := 0.0
	for i in 139:
		var t := i / 30.0
		var s := _shown(v, "camera_red", 1, t)
		if not s[2]:
			continue
		last = t
		var q: Transform3D = s[3]
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var c: Vector3 = q * (half * Vector3(x, 0, z))
				lowest = minf(lowest, c.y - half.y)
				if t < 3.05 and c.z < Shapes.SLOT.z and absf(c.y - Shapes.SLOT.y) > 0.0065:
					in_slot = false
		on_ground = on_ground or (t > 3.4 and t < 4.0 and absf(q.origin.y - Shapes.FLAT) < 0.001 and q.origin.z - half.z > 0.14)
	check(in_slot, "the print comes straight out of the slot")
	check(lowest > 0.0, "...never into the ground (%.4f m over it at the least)" % lowest)
	check(on_ground, "...lies there, clear of the camera")
	check(last > 4.3 and last < float(Camera.TIME["camera_red"]), "...and is gone (%.1f s)" % last)
	v.free()


# A real picture would show a hidden player, and draw the map twice.
func _sees_nothing() -> void:
	var v: Node3D = PropLib.make_visual("camera_red")
	root.add_child(v)
	_shown(v, "camera_red", 1, 1.5)
	check(v.find_children("*", "Viewport", true, false).is_empty() and v.find_children("*", "Camera3D", true, false).is_empty() and v.find_children("*", "Light3D", true, false).is_empty(), "no camera, no light and no screen of its own in it")
	var code: String = load("res://scripts/coffee_props_shaders.gd").PHOTO + load("res://scripts/coffee_props_shaders.gd").FLASH
	check(not "hint_screen_texture" in code and not "hint_depth_texture" in code and not "SCREEN_UV" in code and not "TIME" in code, "...and its shaders read neither the screen nor the clock")
	v.free()
