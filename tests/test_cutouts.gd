# The four wooden cutouts (cutout_props.gd, Dec 29): E rocks one on its foot while it says one of the taunts the players had till then. Which one
# goes by the number of the press and by nothing else, so every screen shows and plays the same, of a real one as of a disguise.
# Their size, budget, picture, place in the palette: tests/test_shop_props.gd. One on a lever and a demon beside it: tests/test_power.gd. Headless:
#   godot --headless --fixed-fps 60 -s res://tests/test_cutouts.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Animator = preload("res://scripts/prop_animator.gd")
const Kit = preload("res://scripts/coffee_props_kit.gd")
const Cutouts = preload("res://scripts/cutout_props.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Sfx = preload("res://scripts/sfx.gd")
const DemonTaunts = preload("res://scripts/demon_taunts.gd")

# What they may say, and nothing else. (`giggle_d` and `giggle_f` stay the angels' own.)
const SAYS := {
	"demon": ["laugh", "nyah", "over_here", "signature", "whistle", "wolf_whistle"],
	"angel": ["giggle", "laugh", "signature", "sing_song", "whistle"],
}
const GIGGLES := ["giggle_a", "giggle_b", "giggle_c", "giggle_e", "giggle_g"]
const LOOKS := [0.03, 0.1, 0.4, 0.75, 1.2, 1.9, 2.6, 3.1]   # s after a press

var failures := 0
var heard := []


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	check(Cutouts.SPECS.size() == 4 and Cutouts.SPECS.keys().all(func(id: String) -> bool: return Kit.has(id)), "four cutouts, all in the kit")
	for who: String in SAYS:
		_says(who)
		_files(who)
		_chooses(who)
	Animator.ear = func(_a: Node, what: String, db: float) -> void: heard.append([what, db])
	for id: String in Cutouts.SPECS:
		_screens(id)
		_rocks(id)
	Animator.ear = Callable()
	_knows_nothing()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


static func _sort_of(what: String) -> String:   # (all the tee-hee-hees are one)
	return "giggle" if what.begins_with("giggle") else what


func _says(who: String) -> void:
	var id := "cutout_%s_modern" % who
	var round: int = Cutouts.turns(id)
	var all := range(1, round + 1).map(func(n: int) -> String: return Cutouts.says(id, n))
	var sorts := {}
	for s: String in all:
		sorts[_sort_of(s)] = int(sorts.get(_sort_of(s), 0)) + 1
	var kinds := sorts.keys()
	kinds.sort()
	check(kinds == SAYS[who], "%s: it says the old taunts and nothing else (%s)" % [who, ", ".join(kinds)])
	check(sorts.values().all(func(n: int) -> bool: return n == sorts.values()[0]), "...each as often as the others, %d presses to a round" % round)
	check(range(1, round * 2 + 1).all(func(n: int) -> bool: return _sort_of(Cutouts.says(id, n)) != _sort_of(Cutouts.says(id, n + 1))), "...never the same twice running, round the end either")
	check(Kit.turns(id) == round and Cutouts.says(id, 3 + round * 7) == Cutouts.says(id, 3) and Cutouts.says("cutout_%s_medieval" % who, 5) == Cutouts.says(id, 5), "...and round again, the old one like the new one")
	if who == "angel":
		var g := all.filter(func(s: String) -> bool: return s.begins_with("giggle"))
		g.sort()
		check(g == GIGGLES, "...another tee-hee-hee each time, never the two the angels keep (%s)" % ", ".join(g))


# Fails if somebody takes away a taunt the players no longer have: these four still say it.
func _files(who: String) -> void:
	for what: String in Cutouts.VOICES[who]:
		var file: String = Cutouts.VOICES[who][what][0]
		var w := Sounds.get_sound("cut_%s_%s" % [who, what])
		var there := false
		if file == "":
			there = what == "nyah" and w != null and absf(w.get_length() - DemonTaunts.make("nyah").get_length()) < 0.001 and w.get_length() > 1.5
		else:
			there = file.begins_with("%s_%s" % [who, what]) and ResourceLoader.exists("res://assets/sfx/%s.ogg" % file) and w != null and w == Sfx.file(file)
		check(there, "%s %s: its sound is there (%s)" % [who, what, file if file != "" else "made in code"])
		var last := -1.0
		var good := w != null
		for s: Array in Cutouts.VOICES[who][what][1]:
			good = good and s[0] > last and s[0] < w.get_length() - 0.1 and s[1] > 0.0 and s[1] <= 1.0
			last = s[0]
		var rocks := Cutouts.rocks(who, what)
		check(good and rocks[-1][1] < Cutouts.TIME["cutout_%s_modern" % who], "...its syllables lie inside it, and it has come to rest in time (%.2f s)" % rocks[-1][1])


func _chooses(who: String) -> void:
	var id := "cutout_%s_medieval" % who
	var round: int = Cutouts.turns(id)
	var good := true
	var after := {}
	for n in range(1, round + 1):
		for i in 80:
			var m: int = Kit.another(id, n)
			good = good and m > n and m < n + round and _sort_of(Cutouts.says(id, m)) != _sort_of(Cutouts.says(id, n))
			if n == 1:
				after[_sort_of(Cutouts.says(id, m))] = true
	check(good, "%s: what a press chooses is never what it has just said" % who)
	check(after.size() == SAYS[who].size() - 1, "...any of the others may be next (%s)" % ", ".join(after.keys()))
	seed(20261229)
	var a := randi()
	seed(20261229)
	Kit.another(id, 1)
	check(randi() == a, "...and the maps' own dice are left alone")


# What a game shows and plays after the nth press: where its parts are at LOOKS, what is heard till then.
func _seen(v: Node3D, id: String, n: int) -> Array:
	heard = []
	PropAnims.press(v, id, n)
	var an: Node = v.get_node("PropAnim")
	for tw: Tween in an._tw.values():
		tw.kill()
	var out := []
	for t: float in LOOKS:
		an._tool_act_at(t)
		for part: String in an._p["acts"]:
			out.append([part, (an._p["acts"][part] as Node3D).transform])
	return [out, heard.duplicate(true)]


func _screens(id: String) -> void:
	var who: String = Cutouts.side(id)
	var round: int = Cutouts.turns(id)
	var real: Node3D = PropLib.make_visual(id)   # (one that has been pressed all along)
	root.add_child(real)
	var alike := true
	var right := true
	for n in range(1, round + 1):
		var other: Node3D = PropLib.make_visual(id)   # (one first seen at this press: somebody who joined late)
		root.add_child(other)
		var a := _seen(real, id, n)
		var b := _seen(other, id, n)
		alike = alike and a == b
		var said: Array = a[1].filter(func(h: Array) -> bool: return h[0].begins_with("cut_"))
		right = right and said == [["cut_%s_%s" % [who, Cutouts.says(id, n)], Cutouts.DB]]
		other.free()
	check(alike, "%s: the same on every screen, by the number of the press alone (%d presses)" % [id, round])
	check(right, "...one voice a press, the one its number says")
	real.free()
	# pressed seven times before somebody came in: it stands there, and not a sound
	var late: Node3D = PropLib.make_visual(id)
	root.add_child(late)
	var was := _parts(late)
	heard = []
	PropAnims.set_state(late, id, 7)
	check(heard.is_empty() and _parts(late) == was and not PropAnims.has_state(id), "...a late joiner sees and hears nothing of what is over")
	late.free()


func _parts(v: Node3D) -> Array:
	return v.find_children("Act_*", "Node3D", true, false).map(func(c: Node3D) -> Transform3D: return c.transform)


func _rocks(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	var was := _parts(v)
	PropAnims.press(v, id, 1)
	var an: Node = v.get_node("PropAnim")
	var body: Node3D = an._p["acts"]["Body"]
	var low := {}   # (whatever of it is near the ground, a dot a centimeter)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var q := body.global_transform.affine_inverse() * mi.global_transform
		for p in mi.mesh.get_faces():
			var w := q * p
			if w.y < 0.2:
				var k := w.snapped(Vector3.ONE * 0.01)
				if not low.has(k) or low[k].y > w.y:
					low[k] = w
	var ground := INF
	for p: Vector3 in low.values():
		ground = minf(ground, (body.global_transform * p).y)
	var deepest := 0.0
	var left := 0.0
	var right := 0.0
	var ends := true
	for n in range(1, Cutouts.turns(id) + 1):
		PropAnims.press(v, id, n)
		for tw: Tween in an._tw.values():
			tw.kill()
		for i in 86:
			an._tool_act_at(Cutouts.TIME[id] * i / 85.0)
			var a := body.basis.get_euler().z
			left = maxf(left, a)
			right = minf(right, a)
			if absf(a) > 0.0005:
				for p: Vector3 in low.values():
					deepest = minf(deepest, (body.global_transform * p).y - ground)
		ends = ends and _parts(v) == was
	check(deepest > -0.0008, "%s: it never goes into the ground (%.2f mm)" % [id, deepest * 1000.0])
	check(left > 0.06 and right < -0.06 and maxf(left, -right) < Cutouts.LEAN + 0.001, "...it rocks both ways (%.1f and %.1f degrees)" % [rad_to_deg(left), rad_to_deg(right)])
	check(ends, "...and stands as it was built after every one")
	v.free()


# Nothing in its paint may tell a disguise from the real one: no clock, no place on the map, nobody's eye.
func _knows_nothing() -> void:
	var code: String = load("res://scripts/cutout_props_shaders.gd").code()
	var words := ["TIME", "MODEL_MATRIX", "MODELVIEW", "VIEW_MATRIX", "CAMERA", "INSTANCE", "instance uniform", "SCREEN_UV", "hint_screen_texture", "hint_depth_texture", "NODE_POSITION"].filter(func(w: String) -> bool: return w in code)
	check(words.is_empty(), "its paint and wood know neither the time nor the place nor who looks (%s)" % [words])
