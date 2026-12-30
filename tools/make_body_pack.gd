# Builds every stock set's pieces (and the horns on the Horn Mill) once and puts them in assets/bodies/, where a release
# carries them (piece_cache.gd SHIPPED), so a new player's PC doesn't have to build them. Not in git (about 100 MB): the release workflow runs this
# before it exports, and anyone may run it here. Only the pieces that are missing are built, so after one skin changed it
# is quick; files nothing asks for any more are deleted.
#   <godot console exe> --headless -s res://tools/make_body_pack.gd                (builds what is missing)
#   <godot console exe> --headless -s res://tools/make_body_pack.gd -- --jobs=3    (that many Godots at once; else by the cores)
#   <godot console exe> --headless -s res://tools/make_body_pack.gd -- --check     (builds nothing; exit code 1 if any is missing)
# Run tools/make_piece_hashes.gd first after changing a skin: a release finds the pieces by the hashes in that table, so
# this refuses to work with a stale one.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
const BodyPack = preload("res://scripts/body_pack.gd")
const MakeHashes = preload("res://tools/make_piece_hashes.gd")
const WORK := "user://body_pack/"
const TIGHT := WORK + "tight/"
const LEVEL := 19   # (zstd: 55% of the size Godot saves them at; higher gains nothing worth its time)

var _workers := []
var _jobs := 1
var _packing := false
var _t0 := 0


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	Characters.check_tall()
	if "--worker" in args:
		_work()
		_leave(0)
		return
	var stale: Array = MakeHashes.stale_paths(MakeHashes.hashes())
	if not stale.is_empty():
		print("[body_pack] scripts/piece_hashes.gd is stale: run tools/make_piece_hashes.gd first (%s)" % ", ".join(stale.slice(0, 6)))
		_leave(1)
		return
	if "--check" in args:
		_leave(BodyPack.check())
		return
	BodyPack.wipe(WORK)
	DirAccess.make_dir_recursive_absolute(WORK + "claims")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PieceCache.SHIPPED))
	_jobs = clampi(OS.get_processor_count() / 2, 1, 8)
	for a in args:
		if a.begins_with("--jobs="):
			_jobs = maxi(1, int(a.trim_prefix("--jobs=")))
	print("[body_pack] %d sets, %d at once" % [BodyPack.looks().size(), _jobs])
	for i in _jobs:
		_workers.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
				"--log-file", ProjectSettings.globalize_path(WORK + "worker%d.log" % i), "-s", "res://tools/make_body_pack.gd", "--", "--worker"]))


func _process(_delta: float) -> bool:
	if _workers.is_empty() or _workers.any(func(p): return OS.is_process_running(p)):
		OS.delay_msec(50)
		return false
	_workers.clear()
	if not _packing:
		_packing = true
		_pack()
	else:
		_gather()
	return false


# The builders are done: their files packed tighter (tools/squeeze_bodies.gd, in a project of its own).
func _pack() -> void:
	var own := ProjectSettings.globalize_path(WORK + "packer")
	DirAccess.make_dir_recursive_absolute(own)
	DirAccess.make_dir_recursive_absolute(TIGHT)
	DirAccess.copy_absolute("res://tools/squeeze_bodies.gd", own + "/squeeze_bodies.gd")
	var f := FileAccess.open(own + "/project.godot", FileAccess.WRITE)
	f.store_string("config_version=5\n\n[application]\n\nconfig/name=\"body packer\"\n\n[compression]\n\nformats/zstd/compression_level=%d\nformats/zstd/long_distance_matching=true\n" % LEVEL)
	f.close()
	for i in _jobs:
		_workers.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", own, "-s", "res://squeeze_bodies.gd", "--",
				"--in=" + ProjectSettings.globalize_path(WORK), "--out=" + ProjectSettings.globalize_path(TIGHT), "--part=%d/%d" % [i, _jobs]]))


func _leave(code: int) -> void:
	Characters.release()
	quit(code)


# One of the builders: takes the next set nobody has, until there are none.
func _work() -> void:
	PieceCache.dir = WORK
	PieceCache.asked = {}
	var all := BodyPack.looks()
	for i in all.size():
		if DirAccess.make_dir_absolute(WORK + "claims/%d" % i) != OK:
			continue
		var t := Time.get_ticks_msec()
		var before := PieceCache.saved_keys.size()
		var rig: Node3D = Characters.build_unready(all[i][0], all[i][1], 1.0)
		if rig != null:
			rig.free()
		print("[body_pack] %s %s: %d built, %d ms" % [all[i][0], all[i][1]["head"], PieceCache.saved_keys.size() - before, Time.get_ticks_msec() - t])
	if DirAccess.make_dir_absolute(WORK + "claims/mill") == OK:
		var before := PieceCache.saved_keys.size()
		BodyPack.mill_horns()
		print("[body_pack] the Horn Mill's horns: %d built" % (PieceCache.saved_keys.size() - before))
	var note := FileAccess.open(WORK + "asked_%d" % OS.get_process_id(), FileAccess.WRITE)
	note.store_var({"asked": PieceCache.asked, "skeletons": PieceCache.skeletons, "never": PieceCache._never})
	note.store_var("whole")   # (read back last: a builder that died leaves none)


func _gather() -> void:
	var asked := {}
	var skeletons := {}
	var never := {}
	var notes := 0
	for f in DirAccess.get_files_at(WORK):
		if f.begins_with("asked_"):
			var n := FileAccess.open(WORK + f, FileAccess.READ)
			var d: Dictionary = n.get_var()
			if str(n.get_var()) != "whole":
				continue
			notes += 1
			asked.merge(d["asked"])
			skeletons.merge(d["skeletons"])
			never.merge(d["never"])
	var lost := []
	if notes < _jobs:
		lost.append("%d of %d builders died (their logs: %s)" % [_jobs - notes, _jobs, ProjectSettings.globalize_path(WORK)])
	var made := 0
	var keep := {PieceCache.SHIPPED_INDEX: true}
	for k in asked:
		var f: String = asked[k]
		keep[f] = true
		if FileAccess.file_exists(TIGHT + f):
			if DirAccess.copy_absolute(TIGHT + f, PieceCache.SHIPPED + f) != OK:
				lost.append("not copied: " + k.left(120))
			made += 1
		elif f.ends_with(".hull") and FileAccess.file_exists(WORK + f):
			if DirAccess.copy_absolute(WORK + f, PieceCache.SHIPPED + f) != OK:
				lost.append("not copied: " + k.left(120))
			made += 1
		elif not FileAccess.file_exists(PieceCache.SHIPPED + f) and not never.has(k):
			lost.append(k.left(120))
	var gone := 0
	for f in DirAccess.get_files_at(PieceCache.SHIPPED):
		if not keep.has(f):
			DirAccess.remove_absolute(PieceCache.SHIPPED + f)
			gone += 1
	var ix := FileAccess.open(PieceCache.SHIPPED + PieceCache.SHIPPED_INDEX, FileAccess.WRITE)
	ix.store_var({"version": PieceCache.VERSION, "skeletons": skeletons, "keys": asked.keys()})
	ix.close()
	var bytes := 0
	for f in keep:
		bytes += FileAccess.get_size(PieceCache.SHIPPED + f) if FileAccess.file_exists(PieceCache.SHIPPED + f) else 0
	for k in never:
		print("[body_pack] can't be kept: %s (%s)" % [k.left(120), never[k]])
	for k in lost:
		print("[body_pack] LOST: ", k)
	print("[body_pack] %d pieces, %.1f MB in %s: %d built, %d old ones deleted, %.0f s" % [asked.size(), bytes / 1e6, PieceCache.SHIPPED,
			made, gone, (Time.get_ticks_msec() - _t0) / 1000.0])
	if lost.is_empty():
		BodyPack.wipe(WORK)
	_leave(0 if lost.is_empty() and never.is_empty() and not asked.is_empty() else 1)
