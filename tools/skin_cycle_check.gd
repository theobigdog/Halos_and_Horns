# Which heads' skin moves with a moving skin (scripts/skin_cycle.gd), and whether SkinCycle.STILL is right: every tall head
# is built whole in the rainbow, with STILL ignored, and its driven uniforms / tinted surfaces counted. A head with none
# belongs in STILL (it is then built in its own colour instead of KEY's near-white); one that moves must not be in it.
# It also says whether wardrobe_pieces.gd's SKIN_LIGHT is right (the heads that show a chosen color as its hex is; the others
# show it deeper), which the Skin tab's cards go by.
#   <godot console exe> --headless -s res://tools/skin_cycle_check.gd            (every head; minutes when nothing is kept)
#   ... -- --only=Krampus,TallKnightAmari
# Exit code 1 if either is wrong.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SkinCycle = preload("res://scripts/skin_cycle.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Characters.check_tall()
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	SkinCycle.ignore_still = true
	var wrong := []
	var light := []
	for role in ["angel", "demon"]:
		for t in Characters.tall_names(role):
			if not only.is_empty() and not t in only:
				continue
			var o := Characters.default_outfit(role)
			for s in ["head", "upper", "lower"]:
				o[s] = t
			o["skin"] = "rainbow"
			var b: Node3D = Characters.build(role, o, 1.0)
			var n := SkinCycle.covers(b)
			var still: bool = t in SkinCycle.STILL
			print("%s %-26s %s%s" % [role, t, ("moves (%d)" % n) if n > 0 else "STILL", "" if (n == 0) == still else "   <- WRONG in SkinCycle.STILL"])
			if (n == 0) != still:
				wrong.append(t)
			if n > 0:   # (what the head's own materials are handed, and what the list says)
				var p: Node3D = Pieces.build(role, o, "all")
				var mine := []
				for g in p.find_children("*", "GeometryInstance3D", true, false):
					if g.get_meta("wslot", "") == "head":
						mine.append(g.material_override)
						for s in (g.mesh.get_surface_count() if g is MeshInstance3D and g.mesh != null else 0):
							mine.append(g.get_active_material(s))
				var as_is: bool = p.get_node("SkinCycle").drive.any(func(d): return d[0] in mine and d[2] == "srgb")
				if as_is != (Pieces.skin_slot(t) == "skinlight"):
					light.append(t)
					print("   <- WRONG in Pieces.SKIN_LIGHT")
				p.free()
			b.free()
	print("[skin_cycle_check] %s" % ("STILL is right" if wrong.is_empty() else "fix SkinCycle.STILL: " + ", ".join(wrong)))
	print("[skin_cycle_check] %s" % ("SKIN_LIGHT is right" if light.is_empty() else "fix wardrobe_pieces.gd SKIN_LIGHT: " + ", ".join(light)))
	quit(0 if wrong.is_empty() and light.is_empty() else 1)
