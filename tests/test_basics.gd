# The basics (Dec 22, Ted's note 5: "ease of mixing outfit pieces"): tops and bottoms of no set that go with every body
# of their team. Picking one keeps everything else worn, unless a creature's own body is on; whatever is picked after
# what, the outfit that comes out is one body, stays as it is through clean_outfit (settings, the network), and the piece
# picked is the piece worn. A basic is never a set and never brings an aura.
#   godot --headless -s res://tests/test_basics.gd
# (`-- --role=angel` and `-- --role=demon` run one team each: side by side they take half the time)
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Fit = preload("res://scripts/tall/basics/fit.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func brief(o: Dictionary) -> String:
	return "%s+%s+%s" % [o["head"], o["upper"], o["lower"]]


# Is this outfit all one body?
func one_body(o: Dictionary) -> bool:
	var kind := Characters.worn_body(o)
	if not Characters.head_fits(Characters.body_kind(str(o["head"])), kind):
		return false
	return Characters.piece_fits(Characters.body_kind(str(o["upper"])), kind) \
			and Characters.piece_fits(Characters.body_kind(str(o["lower"])), kind) and Characters.body_of(o) == kind


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for role: String in ["angel", "demon"]:
		if args.has("--role=" + ("demon" if role == "angel" else "angel")):
			continue
		var other := "demon" if role == "angel" else "angel"
		for slot in ["upper", "lower"]:
			var have := Characters.basics(slot, role)
			check(have.size() >= 2, "%s: basic %ss there: %s" % [role, slot, have])
			var ids := Characters.options(slot, role).map(func(e): return e[0])
			check(have.all(func(b): return ids.count(b) == 1), "%s: each is on the %s tab once" % [role, slot])
			var theirs := Characters.options(slot, other).map(func(e): return e[0])
			check(not have.any(func(b): return b in theirs), "%s: none is on the other team's" % role)
		var sets := Characters.matching_sets(role)
		var names := str(sets)
		check(not (Characters.basics("upper", role) + Characters.basics("lower", role)).any(func(b): return names.contains(b)), "%s: no basic is a set" % role)
		# a basic over every set
		var lost := []
		var split := []
		var creatures := 0
		var starts := []
		for h in Characters.options("head", role):
			starts.append(Characters.with_body(Characters.default_outfit(role), "head", str(h[0]), role))
		for o: Dictionary in starts:
			var own := Characters.body_kind(str(o["head"]))
			var creature: bool = own != "skeleton" and own not in Characters.CUT_BODIES
			creatures += int(creature)
			for slot in ["upper", "lower"]:
				for b in Characters.basics(slot, role):
					var n := Characters.with_body(o, slot, b, role)
					var rest := "lower" if slot == "upper" else "upper"
					if n[slot] != b or (not creature and n["head"] != o["head"]) \
							or (not creature and own != "skeleton" and n[rest] != o[rest]):
						lost.append("%s then %s -> %s" % [brief(o), b, brief(n)])
					if not one_body(n) or brief(Characters.clean_outfit(n, role)) != brief(n):
						split.append("%s then %s -> %s, cleaned %s" % [brief(o), b, brief(n), brief(Characters.clean_outfit(n, role))])
		check(lost.is_empty(), "%s: a basic over each of %d heads' outfits (%d creatures) changes only its own slot %s" % [role, starts.size(), creatures, lost.slice(0, 6)])
		check(split.is_empty(), "%s: ...and the outfit is one body, kept by clean_outfit %s" % [role, split.slice(0, 6)])
		# anything after anything
		var rng := RandomNumberGenerator.new()
		rng.seed = 22
		var opts := {}
		for slot in Characters.BODY_SLOTS:
			opts[slot] = Characters.options(slot, role).map(func(e): return str(e[0]))
		var o := Characters.default_outfit(role)
		var bad := []
		var unworn := []
		var changed := []
		for i in 20000:
			var slot: String = Characters.BODY_SLOTS[rng.randi() % 3]
			var v: String = opts[slot][rng.randi() % opts[slot].size()]
			if rng.randf() < 0.4 and slot != "head":
				var bs := Characters.basics(slot, role)
				v = bs[rng.randi() % bs.size()]
			var n := Characters.with_body(o, slot, v, role)
			if n[slot] != v and (slot == "head" or Characters.body_piece(str(n[slot])) != v):   # (a head's second version may stand for the piece)
				unworn.append("%s then %s %s -> %s" % [brief(o), slot, v, brief(n)])
			if not one_body(n):
				bad.append("%s then %s %s -> %s" % [brief(o), slot, v, brief(n)])
			elif brief(Characters.clean_outfit(n, role)) != brief(n):
				changed.append("%s then %s %s -> %s, cleaned %s" % [brief(o), slot, v, brief(n), brief(Characters.clean_outfit(n, role))])
			o = n
		check(unworn.is_empty(), "%s: 20,000 picks: the piece picked is worn (%d not) %s" % [role, unworn.size(), unworn.slice(0, 5)])
		check(bad.is_empty(), "%s: ...always one body (%d not) %s" % [role, bad.size(), bad.slice(0, 5)])
		check(changed.is_empty(), "%s: ...and clean_outfit keeps it (%d not) %s" % [role, changed.size(), changed.slice(0, 5)])
	# A top settles over hair and trousers while the body is built (on the worker, in the game), not as it is shown: that was a
	# freeze of 11 to 16 s for these two (fit.gd, body_table.gd)
	for look: Array in [["angel", "BasicDustAngel", "HoodieAngel"], ["demon", "Jess", "HoodieDemon"]]:
		if args.has("--role=" + ("demon" if look[0] == "angel" else "angel")):
			continue
		var o := Characters.with_body(Characters.with_body(Characters.default_outfit(look[0]), "head", look[1], look[0]), "upper", look[2], look[0])
		var was: float = Fit.took
		var b: Node3D = Bodies.make_now(look[0], o)
		var fitted: float = Fit.took - was
		var t := Time.get_ticks_usec()
		get_root().add_child(b)
		var shown := (Time.get_ticks_usec() - t) / 1000.0
		check(fitted > 0.0 and Fit.took - was - fitted < 1.0, "%s under %s: fitted while it was built" % [look[2], look[1]])
		check(fitted < 1500.0 and shown < 100.0, "...in %.0f ms (under 1500), then shown in %.0f ms (under 100)" % [fitted, shown])
		b.queue_free()
	print("ALL PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(1 if failures > 0 else 0)
