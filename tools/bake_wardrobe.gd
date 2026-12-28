# Bakes the Wardrobe's pictures (wardrobe_pieces.gd) into assets/wardrobe_thumbs/ and its manifest. Run it through
# tools/bake_wardrobe.ps1 (one command: it runs this hidden until everything is baked, then imports the pictures):
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/bake_wardrobe.ps1          (the missing and stale ones)
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/bake_wardrobe.ps1 -All     (every one again)
# Options of this script: --all (forget every hash first), --only=id,id, --seconds=N (stop after about N seconds and
# print "MORE <n>": render_hidden.ps1 gives a run 5 minutes), --list (print what is stale and stop), --skins (the skin
# colors' cards alone, those that need it).
# Pictures nothing lists any more are deleted. The owner-only set is never baked (wardrobe_pieces.gd `jobs`).
extends SceneTree

const Pieces = preload("res://scripts/wardrobe_pieces.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	DirAccess.make_dir_recursive_absolute(Pieces.DIR)
	var every: Array = Pieces.jobs()
	var have: Dictionary = Pieces.manifest().duplicate()
	if args.has("all"):
		have.clear()
		Pieces.save_manifest(have)
	var todo: Array = Pieces.stale(every)
	if args.has("only"):
		var only: PackedStringArray = str(args["only"]).split(",")
		todo = every.map(func(j): return j["id"]).filter(func(i): return i in only)
	if args.has("skins"):
		todo = todo.filter(func(i): return str(i).get_slice("-", 1).begins_with("skin"))
	if args.has("list"):
		print("STALE %d of %d: %s" % [todo.size(), every.size(), ", ".join(todo)])
		quit()
		return
	# the pictures nothing lists any more
	var gone: Array = Pieces.orphans(every)
	for id in gone:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Pieces.path(id)))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Pieces.path(id) + ".import"))
		have.erase(id)
	for id in have.keys():
		if not every.any(func(j): return j["id"] == id):
			have.erase(id)
	# one build for every picture of the same outfit (its pieces alone, and whole)
	var groups := {}
	for j in every:
		if j["id"] in todo:
			var gk: String = j["role"] + var_to_str(j["outfit"])
			if not groups.has(gk):
				groups[gk] = []
			groups[gk].append(j)
	var thumbs = load("res://scripts/outfit_thumbs.gd").new()
	thumbs.use_disk = false
	get_root().add_child(thumbs)
	await process_frame
	var t0 := Time.get_ticks_msec()
	var limit := float(args.get("seconds", "230")) * 1000.0
	var made := 0
	var left := todo.size()
	for gk in groups:
		if Time.get_ticks_msec() - t0 > limit:
			break
		var js: Array = groups[gk]
		var model: Node3D = Pieces.build(js[0]["role"], js[0]["outfit"], "all")
		for j in js:
			Pieces.show_only(model, j["show"])
			var img: Image = await thumbs.shoot_card(model, j["show"], j["outfit"])
			if img == null or img.is_empty():
				print("FAILED %s" % j["id"])
				continue
			img.save_png(ProjectSettings.globalize_path(Pieces.path(j["id"])))
			have[j["id"]] = Pieces.source_hash(j)
			made += 1
			left -= 1
		Pieces.save_manifest(have)
	Pieces.save_manifest(have)
	print("BAKED %d in %d s, removed %d (%s)" % [made, (Time.get_ticks_msec() - t0) / 1000, gone.size(), ", ".join(gone)])
	if left > 0:
		print("MORE %d" % left)
	else:
		print("DONE %d pictures" % every.size())
	quit()
