# A glow that adds its light says how much there is of it (Jan 1). The Wardrobe shows a body with nothing behind it: a glow that only adds
# wrote "all of me is here" over its whole triangle there, and the triangle came out black (horns with a haze round them, between rounds and
# in the Wardrobe alike). So every material that adds light, on everything there is to wear, has an ALPHA of its own, and not a plain 1.
#   godot --headless -s res://tests/test_glows.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")

var failures := 0
var codes := {}   # shader code -> who wears it first


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _look(n: Node, who: String) -> void:
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		var all := [g.material_override, g.material_overlay]
		if g is MeshInstance3D and g.mesh != null:
			for i in g.mesh.get_surface_count():
				all.append(g.get_active_material(i))
		for m in all:
			while m != null:
				if m is ShaderMaterial and m.shader != null and not codes.has(m.shader.code):
					codes[m.shader.code] = who + " " + str(g.name)
				elif m is BaseMaterial3D and m.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					codes["blend_add " + str(m)] = who + " " + str(g.name)
				m = m.next_pass


func _initialize() -> void:
	SaraSet.force_owned = true
	_run.call_deferred()


func _run() -> void:
	var bodies := 0
	var crowns := 0
	for role: String in ["angel", "demon"]:
		var outfits := [SaraSet.outfit(role)]
		for o: Array in Characters.options("head", role):
			if Characters.is_tall(o[0]):
				var whole := {"head": o[0], "upper": o[0], "lower": o[0]}
				if Characters.set_crown(o[0]) != "":
					whole["crown"] = Characters.set_crown(o[0])
				outfits.append(whole)
		for o: Dictionary in outfits:
			var b: Node3D = Characters.build(role, o, 1.7)
			_look(b, role + " " + str(o["head"]))
			b.free()
			bodies += 1
		var hull: PackedVector3Array = Characters.crown_hull("", role, Characters.tall_script(Characters.DEFAULT_TALL[role]))
		for o: Array in Characters.options("crown", role):
			var c: Node3D = Characters._crown_for(o[0], role, false, hull)
			if c != null:
				_look(c, role + " " + str(o[0]))
				c.free()
				crowns += 1
		await process_frame
	var adds := 0
	var black := []
	for code: String in codes:
		if "blend_add" in code:
			adds += 1
			if not ("ALPHA" in code) or "ALPHA = 1.0;" in code:
				black.append(codes[code])
	check(bodies > 50 and crowns > 60 and adds >= 8, "looked at %d whole looks and %d crowns: %d materials, %d of them add light" % [bodies, crowns, codes.size(), adds])
	check(black.is_empty(), "every one that adds light says how much, so nothing stands black where there is nothing behind it (not: %s)" % [black])
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)
