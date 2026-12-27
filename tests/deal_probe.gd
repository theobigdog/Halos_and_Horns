# Testing only (tests/test_deal_net.sh, --deal-probe=<a file all the games can read>): do all screens lay a dealt map out alike (map_deal.gd)?
# Nobody plays: the host writes down once a second what his round lays out and where each thing lies now, by its number, and pushes one of the
# dealt things over. A guest who was there from the start and one who comes in after that hold their own against it, and print how far off they are.
extends RefCounted

const MapDeal = preload("res://scripts/map_deal.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const SETTLED := 7.0         # s after a round starts everything lies where it stays (main.gd: three looks, the last after 5 s)
const PUSH := 8.0
const RESTS := 5.0           # s after the push

var main
var file := ""
var _since := -1.0
var _wrote := 0.0
var _pushed := -1
var _said := false
var _left := false


func step(p) -> void:
	p.test_input = {}
	var now := Time.get_ticks_msec() / 1000.0
	if not main.state in [main.State.HIDING, main.State.HUNTING] or main._laid_out.is_empty() or main.props.size() < main._laid_out.size():
		_since = -1.0
		return
	if _since < 0.0:
		_since = now
	var t := now - _since
	if main.net.is_host:
		_host(t, now)
	elif not _said and t > SETTLED + 1.0 and FileAccess.file_exists(file):
		_compare(now)
	elif _said and not _left and _done("Late"):
		_left = true
		main.get_tree().create_timer(3.0).timeout.connect(main.get_tree().quit)


func _done(who: String) -> bool:
	return FileAccess.file_exists(file + "." + who)


func _host(t: float, now: float) -> void:
	if t > PUSH and _pushed < 0:
		for i in main._laid_out.size():
			var kind := str(main._laid_out[i][0])
			if main._laid_out[i].size() > MapDeal.AT and not PropLib.is_fixed(kind):
				_pushed = i
				main.knock_prop(i, Vector3(1.6, 0.6, 0.9) * PropLib.shove_mass(kind))
				print("deal-probe: pushed %d (%s)" % [i, kind])
				break
	# (nothing is written while the pushed one is on its way)
	if t > PUSH + RESTS and now > _wrote + 1.0:
		if _wrote == 0.0:
			print("deal-probe: written")
		_wrote = now
		var f := FileAccess.open(file + ".new", FileAccess.WRITE)
		f.store_var({"laid": main._laid_out.map(func(e: Array) -> Array: return e.slice(0, 3)), "lies": _lies(), "pushed": _pushed})
		f.close()
		DirAccess.rename_absolute(file + ".new", file)
	if not _left and _done("Ben") and _done("Late"):
		_left = true
		main.get_tree().create_timer(1.0).timeout.connect(main.get_tree().quit)


# Every thing on the map by its number: [what it is, where it is], or [] when it is gone.
func _lies() -> Array:
	return main.props.map(func(b) -> Array: return [str(b.get_meta("prop_type", "")), b.global_transform] if is_instance_valid(b) and b.is_in_group("prop") else [])


func _compare(now: float) -> void:
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return   # (he is just writing it)
	var his = f.get_var()
	if typeof(his) != TYPE_DICTIONARY:
		return
	_said = true
	var laid: Array = main._laid_out
	var lies := _lies()
	var kinds := absi(laid.size() - his["laid"].size())
	var worst := 0.0
	var turned := 0.0
	var dealt := 0
	var swapped := 0
	for i in mini(laid.size(), his["laid"].size()):
		var h: Array = his["laid"][i]
		kinds += int(h[0] != laid[i][0])
		worst = maxf(worst, (h[1] as Vector3).distance_to(laid[i][1]))
		turned = maxf(turned, (h[2] as Vector3).distance_to(laid[i][2]))
		dealt += int(main.PLACED_PROPS[i].size() > MapDeal.AT)
		swapped += int(main.PLACED_PROPS[i][0] != laid[i][0])
	print("deal-probe laid: %d things, %d of another kind than the host has, worst %.4f m and %.4f rad off; %d are dealt, %d are another kind than in the file" % [laid.size(), kinds, worst, turned, dealt, swapped])
	var other := absi(lies.size() - his["lies"].size())
	var off := 0.0
	var which := -1
	for i in mini(lies.size(), his["lies"].size()):
		var a: Array = lies[i]
		var h: Array = his["lies"][i]
		if a.is_empty() != h.is_empty() or not a.is_empty() and a[0] != h[0]:
			other += 1
		elif not a.is_empty():
			var d := (a[1] as Transform3D).origin.distance_to((h[1] as Transform3D).origin)
			if d > off:
				off = d
				which = i
	print("deal-probe lies: %d things, %d of another kind or gone, worst %.3f m off (number %d, %s)" % [lies.size(), other, off, which, lies[which][0] if which >= 0 and not lies[which].is_empty() else "-"])
	var n: int = his["pushed"]
	if n >= 0 and n < lies.size() and not lies[n].is_empty() and not his["lies"][n].is_empty():
		print("deal-probe pushed: number %d went %.2f m, and lies %.3f m from where the host has it" % [n, (his["lies"][n][1] as Transform3D).origin.distance_to(his["laid"][n][1]),
				(lies[n][1] as Transform3D).origin.distance_to((his["lies"][n][1] as Transform3D).origin)])
	FileAccess.open(file + "." + main.name_edit.text, FileAccess.WRITE).store_string("done")
