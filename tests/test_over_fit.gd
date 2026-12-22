# Over-garments over other sets' lowers (Dec 17, Ted's RL note: Friskers' apron "clips into a few dresses, such as the
# Rainbow Keeper's, Sun Priestess' and Tree-topper's"; scripts/tall/over_fit.gd): Friskers' upper over every women's
# lower she can be worn with leaves nothing of the lower poking through her apron once the body is in the tree; over
# her own lower the apron is exactly as built; the fit is quick and kept per look.
#   godot --headless -s res://tests/test_over_fit.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const OverFit = preload("res://scripts/tall/over_fit.gd")
const Friskers = preload("res://scripts/tall/friskers.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _body(lower: String) -> Node3D:
	return Bodies.make_now("angel", {"head": "Friskers", "upper": "Friskers", "lower": lower, "skin": "natural",
			"crown": "pawprint_halo", "trail": ""})


# How far (m) the other pieces still reach past the apron's inside, and in how many bins.
func _poke(b: Node3D) -> Dictionary:
	var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	var ms := OverFit._meshes(sk, PackedStringArray(Friskers.APRON_MESHES), "Friskers_")
	if ms[1].is_empty():
		return {"need": 0.0, "bins": 0}
	OverFit._push(ms[0], OverFit._under_reach(ms[1]), Friskers.APRON_HANG, 0.0)
	return OverFit.last.duplicate()


func _apron(b: Node3D) -> Array:
	var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	return Friskers.APRON_MESHES.map(func(n): return (sk.get_node(n) as MeshInstance3D).mesh)


func _run() -> void:
	var lowers := Characters.listed_pieces("angel").map(func(e): return str(e[0])).filter(
			func(p): return Characters.piece_fits(Characters.body_kind(p), "woman") and p != "Friskers")
	check(lowers.size() >= 10, "women's lowers to wear her apron over (%d)" % lowers.size())
	var bad := []
	var slow := 0
	for l: String in lowers:
		var b := _body(l)
		var built := _apron(b)
		var t0 := Time.get_ticks_usec()
		get_root().add_child(b)
		var us := Time.get_ticks_usec() - t0
		slow = maxi(slow, us)
		var p := _poke(b)
		if float(p["need"]) > 0.0005 or _apron(b) == built:
			bad.append("%s (%.1f mm in %d bins)" % [l, float(p["need"]) * 1000.0, int(p["bins"])])
		b.free()
	check(bad.is_empty(), "over every one the apron is fitted and nothing pokes through it%s" % (
			"" if bad.is_empty() else ": " + ", ".join(bad)))
	check(slow < 400000, "the slowest fit, the body going into the tree, took %d ms (under 400)" % (slow / 1000))
	# again: kept per look
	var b2 := _body("Treetopper")
	var t1 := Time.get_ticks_usec()
	get_root().add_child(b2)
	var again := Time.get_ticks_usec() - t1
	check(again < 30000, "the same look again comes from the kept fit (%d ms)" % (again / 1000))
	b2.free()
	# her own lower: as built
	var own := _body("Friskers")
	var built := _apron(own)
	get_root().add_child(own)
	check(_apron(own) == built, "over her own trousers the apron is exactly as built")
	own.free()
	# the Snow Angel's long coat (and the scarf on it), the same way
	var through := []
	for l: String in Characters.listed_pieces("angel").map(func(e): return str(e[0])).filter(
			func(p): return Characters.piece_fits(Characters.body_kind(p), "woman") and p != "SnowAngel"):
		var c := Bodies.make_now("angel", {"head": "SnowAngel", "upper": "SnowAngel", "lower": l, "skin": "natural",
				"crown": "snowflake_halo", "trail": ""})
		get_root().add_child(c)
		var sk: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]
		var ms := OverFit._meshes(sk, PackedStringArray(["Snow_Coat", "Snow_Scarf"]), "Snow_")
		if not ms[1].is_empty():
			OverFit._push(ms[0], OverFit._under_reach(ms[1]), 1.3, 0.0)
			if float(OverFit.last["need"]) > 0.0005:
				through.append("%s (%.1f mm)" % [l, float(OverFit.last["need"]) * 1000.0])
		c.free()
	check(through.is_empty(), "nothing pokes through the Snow Angel's coat either%s" % (
			"" if through.is_empty() else ": " + ", ".join(through)))
	print("%d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
