# Nothing a player owns is lost to a save cut short (audit, Dec 22; scripts/safe_file.gd): the earned progress and its key,
# the settings, their maps. A file cut anywhere, or full of zeros as a power cut leaves it, loads from its kept copy; at
# every step of a save there is something whole to load; a save that can't be written says so and costs nothing; an edited
# progress file is still refused, and the kept copy doesn't bring back a spent voucher.
#   godot --headless -s res://tests/test_saves.gd
extends SceneTree

const SafeFile = preload("res://scripts/safe_file.gd")
const Progress = preload("res://scripts/progress.gd")
const MapData = preload("res://scripts/map_data.gd")
const Characters = preload("res://scripts/characters.gd")
const DIR := "user://test_saves"

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	_wipe(DIR)
	DirAccess.make_dir_recursive_absolute(DIR)
	Progress.kept_dir = DIR + "/kept"
	_plain()
	_steps()
	_progress()
	_key()
	_undo()
	_new_id()
	_old_file()
	_put_aside()
	_own_set()
	_maps()
	_shared()
	await _settings()
	_wipe(DIR)
	print("test_saves: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


func _wipe(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d in DirAccess.get_directories_at(dir):
		_wipe(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path)


func _put(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


# The ways a file is found after a crash or a power cut.
func _broken(b: PackedByteArray) -> Dictionary:
	var zeros := PackedByteArray()
	zeros.resize(b.size())
	var half_zeros := b.slice(0, b.size() / 2)
	half_zeros.append_array(zeros.slice(b.size() / 2))
	return {"empty": PackedByteArray(), "cut in half": b.slice(0, b.size() / 2), "a few bytes short": b.slice(0, b.size() - 3),
			"all zeros": zeros, "zeros from the middle on": half_zeros}


static func _said_ok(b: PackedByteArray) -> bool:
	return b.get_string_from_utf8().ends_with(" end")


func _plain() -> void:
	var p := DIR + "/plain.txt"
	check(SafeFile.write(p, "one end".to_utf8_buffer(), _said_ok) and SafeFile.read(p, _said_ok).get_string_from_utf8() == "one end", "a file is written and read back")
	check(SafeFile.write(p, "two end".to_utf8_buffer(), _said_ok) and _bytes(p + ".bak").get_string_from_utf8() == "one end", "the one before it is kept")
	SafeFile.write(p, "three end".to_utf8_buffer(), _said_ok)
	check(_bytes(p + ".bak").get_string_from_utf8() == "one end", "saved again within %d s: the kept copy stays the one that has had time to reach the disk" % int(SafeFile.SETTLED))
	SafeFile.write(p, "four end".to_utf8_buffer(), _said_ok, 0.0)
	check(_bytes(p + ".bak").get_string_from_utf8() == "three end", "...and once it has settled it is the last one")
	_put(p, "fo".to_utf8_buffer())
	SafeFile.write(p, "five end".to_utf8_buffer(), _said_ok, 0.0)
	check(_bytes(p + ".bak").get_string_from_utf8() == "three end" and _bytes(p).get_string_from_utf8() == "five end", "a damaged file never becomes the kept copy")
	check(not FileAccess.file_exists(p + ".new"), "nothing half done is left lying about")
	DirAccess.remove_absolute(p)
	check(SafeFile.read(p, _said_ok).is_empty(), "a file somebody deleted stays gone (its copy doesn't bring it back)")
	# it can't be written: the name is taken by a folder
	DirAccess.make_dir_absolute(DIR + "/stuck.txt.new")
	_put(DIR + "/stuck.txt", "old end".to_utf8_buffer())
	check(not SafeFile.write(DIR + "/stuck.txt", "new end".to_utf8_buffer(), _said_ok) and _bytes(DIR + "/stuck.txt").get_string_from_utf8() == "old end",
			"a save that can't be written says so, and the file is as it was")


# The files as they are between any two steps of a save, each loaded as the next start of the game would.
func _steps() -> void:
	var p := DIR + "/steps.txt"
	for settled in [0.0, 999.0]:
		SafeFile.forget(p)
		SafeFile.write(p, "a end".to_utf8_buffer(), _said_ok)
		SafeFile.write(p, "b end".to_utf8_buffer(), _said_ok, 0.0)
		var found := []
		SafeFile.between = func(): found.append(SafeFile.read(p, _said_ok).get_string_from_utf8())
		SafeFile.write(p, "c end".to_utf8_buffer(), _said_ok, settled)
		SafeFile.between = Callable()
		check(found.size() >= 1 and found.all(func(s): return s in ["b end", "c end"]), "stopped after any step of a save (%s): the old or the new one loads (%s)" % [
				"the old one kept" if settled == 0.0 else "the old one too fresh to keep", ", ".join(found)])
	# Windows takes the old file away and then renames the new one: stopped between those two
	DirAccess.remove_absolute(p)
	_put(p + ".new", "d end".to_utf8_buffer())
	check(SafeFile.read(p, _said_ok).get_string_from_utf8() == "d end", "stopped with the old file gone and the new one not yet named: the new one loads")
	SafeFile.write(p, "e end".to_utf8_buffer(), _said_ok, 0.0)
	check(_bytes(p).get_string_from_utf8() == "e end" and _bytes(p + ".bak").get_string_from_utf8() == "d end", "...and the next save finishes what that one began")
	DirAccess.remove_absolute(p)
	_put(p + ".new", "f".to_utf8_buffer())
	check(SafeFile.read(p, _said_ok).get_string_from_utf8() == "d end", "stopped there and the new one spoiled too: the kept copy loads")


func _load_progress() -> Dictionary:
	Progress._loaded = false
	return Progress.data()


func _progress() -> void:
	var p := DIR + "/progress.dat"
	var secret := Crypto.new().generate_random_bytes(32)
	Progress.path_override = p
	Progress.secret_override = secret
	_load_progress()
	Progress.data()["level"] = 30
	Progress.data()["owned"] = ["angel:crown:halo", "demon:crown:horns", "angel:head:Harpist"]
	Progress.save()
	Progress.save()
	var whole := _bytes(p)
	var bad := _broken(whole)
	for how in bad:
		_put(p, bad[how])
		var d := _load_progress()
		check(int(d["level"]) == 30 and d["owned"].size() == 3, "progress, the file %s: level %d and %d owned come back" % [how, int(d["level"]), d["owned"].size()])
		check(int(Progress.unseal(_bytes(p), secret).get("level", 0)) == 30, "...and the file is whole again")
	# an edited file, and another PC's
	var edited := whole.duplicate()
	edited[60] = edited[60] ^ 1
	_put(p, edited)
	check(int(_load_progress()["level"]) == 30 and Progress.unseal(edited, secret).is_empty(), "an edited file is refused: the kept copy is used, not what was edited")
	var foreign := Progress.fresh()
	foreign["level"] = 99
	_put(p, Progress.seal(foreign, Crypto.new().generate_random_bytes(32)))
	check(int(_load_progress()["level"]) == 30, "another PC's file is refused")
	_put(p + ".bak", edited)
	check(int(_load_progress()["level"]) == 30, "an edited kept copy changes nothing")
	_put(p, edited)
	_put(p + ".bak", edited)
	check(int(_load_progress()["level"]) == 0 and _load_progress()["owned"].is_empty(), "both edited: a fresh start")
	SafeFile.forget(p)
	check(int(_load_progress()["level"]) == 0, "no file at all: a fresh start")
	Progress.path_override = ""
	Progress.secret_override = PackedByteArray()


# The key made and kept beside the progress: damaged, it cost everything as well.
func _key() -> void:
	var p := DIR + "/progress2.dat"
	Progress.path_override = p
	var was := Progress.secret_file
	Progress.secret_file = DIR + "/progress.key"
	var kf := Progress.secret_file
	_load_progress()
	Progress.data()["level"] = 12
	Progress.save()
	var whole := _bytes(kf)
	var bad := _broken(whole)
	for how in bad:
		_put(kf, bad[how])
		check(int(_load_progress()["level"]) == 12 and _bytes(kf) == whole, "the key file %s: the progress still opens, and the key is put right" % how)
	DirAccess.remove_absolute(kf)
	check(int(_load_progress()["level"]) == 12, "the key file gone: its copy opens the progress")
	SafeFile.forget(kf)
	check(int(_load_progress()["level"]) == 0, "the key and its copy gone: a fresh start, as before")
	SafeFile.forget(p)
	SafeFile.forget(kf)
	Progress.secret_file = was
	Progress.path_override = ""


# Spending a voucher can't be undone by spoiling the file afterwards.
func _undo() -> void:
	var p := DIR + "/progress3.dat"
	Progress.path_override = p
	Progress.secret_override = Crypto.new().generate_random_bytes(32)
	_load_progress()
	Progress.data()["vouchers"] = 1
	Progress.save()
	Progress.save()
	Progress.data()["vouchers"] = 0
	Progress.data()["owned"] = ["angel:crown:halo"]
	Progress.save()
	Progress.same_copy()   # (22 s later, or the game closes)
	_put(p, PackedByteArray([1, 2, 3]))
	var d := _load_progress()
	check(int(d["vouchers"]) == 0 and d["owned"].size() == 1, "a voucher spent, then the file spoiled: it stays spent")
	Progress.data()["vouchers"] = 5
	Progress.save()
	_load_progress()   # (the game was ended before the copy caught up, and started again)
	_put(p, PackedByteArray([1, 2, 3]))
	check(int(_load_progress()["vouchers"]) == 5, "the next start brings the copy up to date as well")
	SafeFile.forget(p)
	Progress.path_override = ""
	Progress.secret_override = PackedByteArray()
	Progress.reset_memory()


# ---- a big Windows upgrade gave a PC a new id, and everything earned was gone (Dec 29) ----

# This PC as the tests want it: an id, a name. (Neither: as it really is.)
func _pc(id := "", pc_name := "") -> void:
	Progress.pc_id = id
	Progress.pc_name = pc_name


func _earned(p: String, level: int) -> void:
	Progress.path_override = p
	_load_progress()
	Progress.data()["level"] = level
	Progress.data()["owned"] = ["angel:crown:halo"]
	Progress.save()
	Progress.same_copy()


# As v0.22.0 and older wrote it: the PC's id is in the key, nothing inside says whose it is.
func _sealed_as_before(d: Dictionary, secret: PackedByteArray) -> PackedByteArray:
	var keys := Progress._keys(secret, true)
	var plain := JSON.stringify(d).to_utf8_buffer()
	var pad := 16 - plain.size() % 16
	for i in pad:
		plain.append(pad)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, keys[0], iv)
	var out := "HHP1".to_ascii_buffer()
	out.append_array(iv)
	out.append_array(aes.update(plain))
	aes.finish()
	out.append_array(Crypto.new().hmac_digest(HashingContext.HASH_SHA256, keys[1], out))
	return out


func _kept() -> PackedStringArray:
	return DirAccess.get_files_at(Progress.kept_dir) if DirAccess.dir_exists_absolute(Progress.kept_dir) else PackedStringArray()


func _new_id() -> void:
	var p := DIR + "/progress4.dat"
	var secret := Crypto.new().generate_random_bytes(32)
	Progress.secret_override = secret
	_pc("{before}", "HOME|me")
	_earned(p, 21)
	_pc("{after}", "HOME|me")
	check(int(_load_progress()["level"]) == 21 and not Progress.trouble, "the PC has a new id after a Windows upgrade: the progress still opens")
	for more in ["", ".bak"]:
		check(Progress._marks_in(_bytes(p + more), secret) == Progress.marks(), "...and progress%s goes by the new id from then on" % more)
	_pc("{after}", "HOME2|me")
	check(int(_load_progress()["level"]) == 21, "the PC gets another name later: it opens")
	_pc("{again}", "HOME2|me")
	check(int(_load_progress()["level"]) == 21, "...and another upgrade after that: it opens")
	_pc("{elsewhere}", "OTHER|you")
	check(Progress.unseal(_bytes(p), secret).is_empty(), "taken to another PC, key and all: refused")
	_pc("{elsewhere}", "")
	check(Progress.marks()["id"] != Progress.marks()["name"], "the two marks are never alike")
	_pc()
	var here := Progress.marks()
	check(str(here["id"]).length() == 64 and not JSON.stringify(here).contains(OS.get_unique_id()), "only hashes of what this PC is called")
	SafeFile.forget(p)
	Progress.path_override = ""
	Progress.secret_override = PackedByteArray()


# The first start after the update: what v0.22.0 kept is taken over, and its file is left as it is.
func _old_file() -> void:
	var p := DIR + "/progress5.dat"
	var old := DIR + "/progress_old.dat"
	var secret := Crypto.new().generate_random_bytes(32)
	Progress.path_override = p
	Progress.old_override = old
	Progress.secret_override = secret
	var d := Progress.fresh()
	d.erase("own_set")
	d["level"] = 17
	d["vouchers"] = 2
	d["all_items"] = true
	_pc("{before}", "HOME|me")
	var b := _sealed_as_before(d, secret)
	_put(old, b)
	_put(old + ".bak", b)
	var got := _load_progress()
	check(int(got["level"]) == 17 and int(got["vouchers"]) == 2 and got["all_items"] == true and not Progress.trouble, "the progress of v0.22.0 comes along")
	check(int(Progress.unseal(_bytes(p), secret).get("level", 0)) == 17 and int(Progress.unseal(_bytes(p + ".bak"), secret).get("level", 0)) == 17, "...into the new file and its copy, at once")
	Progress.data()["vouchers"] = 0
	Progress.save()
	Progress.same_copy()
	check(int(_load_progress()["vouchers"]) == 0, "from then on the new file counts, not the old one")
	check(_bytes(old) == b and _bytes(old + ".bak") == b, "the old file is as it was: an older game finds it")
	_pc("{after}", "HOME|me")
	check(int(_load_progress()["level"]) == 17, "...and the upgrade that comes after the update costs nothing")
	# an upgrade that came before the update: the old file can't be opened by anybody
	SafeFile.forget(p)
	check(int(_load_progress()["level"]) == 0 and Progress.trouble, "an old file with another id in its key: a fresh start, and the player is told")
	Progress.data()["level"] = 1
	Progress.save()
	Progress.same_copy()
	check(_bytes(old) == b and _bytes(old + ".bak") == b, "...and it is never written over")
	check(int(_load_progress()["level"]) == 1 and not Progress.trouble, "...told once")
	SafeFile.forget(old)
	SafeFile.forget(p)
	check(int(_load_progress()["level"]) == 0 and not Progress.trouble, "a new player: nothing to tell")
	_pc()
	Progress.old_override = ""
	Progress.path_override = ""
	Progress.secret_override = PackedByteArray()


# A save that can't be opened is put aside before anything is written.
func _put_aside() -> void:
	_wipe(Progress.kept_dir)
	var p := DIR + "/progress6.dat"
	var was := Progress.secret_file
	Progress.secret_file = DIR + "/progress6.key"
	_pc("{before}", "HOME|me")
	_earned(p, 44)
	var b := _bytes(p)
	var key := _bytes(Progress.secret_file)
	_pc("{elsewhere}", "OTHER|you")
	check(int(_load_progress()["level"]) == 0 and Progress.trouble, "neither mark fits: a fresh start, and the player is told")
	Progress.data()["level"] = 2
	Progress.save()
	Progress.same_copy()
	var kept := Array(_kept()).filter(func(f): return f.ends_with(".dat"))
	check(kept.any(func(f): return _bytes(Progress.kept_dir + "/" + f) == b), "...with the old save kept, byte for byte (%d kept)" % kept.size())
	check(not kept.is_empty() and kept.all(func(f): return _bytes(Progress.kept_dir + "/" + f.replace(".dat", ".key")) == key), "...each with its key")
	check(int(_load_progress()["level"]) == 2 and not Progress.trouble, "...and the new one goes on from there")
	_pc("{before}", "HOME|me")
	check(kept.any(func(f): return int(Progress.unseal(_bytes(Progress.kept_dir + "/" + f), _bytes(Progress.kept_dir + "/" + f.replace(".dat", ".key"))).get("level", 0)) == 44), "what was kept opens again on the PC it belongs to")
	# nowhere to put it: then nothing is saved at all
	_pc("{before}", "HOME|me")
	SafeFile.forget(p)
	_earned(p, 45)
	b = _bytes(p)
	_pc("{elsewhere}", "OTHER|you")
	var dir := Progress.kept_dir
	_put(DIR + "/a_file", PackedByteArray([1]))
	Progress.kept_dir = DIR + "/a_file"   # (a file: nothing can be put into it)
	_load_progress()
	Progress.data()["level"] = 3
	Progress.save()
	Progress.same_copy()
	check(_bytes(p) == b and Progress._hands_off, "it can't be put aside: the save stays untouched, nothing is saved in this run")
	Progress.kept_dir = dir
	_pc("{before}", "HOME|me")
	check(int(_load_progress()["level"]) == 45 and not Progress._hands_off, "...and the PC it belongs to opens it as if nothing had been")
	_pc()
	SafeFile.forget(p)
	SafeFile.forget(Progress.secret_file)
	Progress.secret_file = was
	Progress.path_override = ""


# The owner-only set stays its owner's when the PC's id changes.
func _own_set() -> void:
	var SaraSet = Characters.SaraSet
	var p := DIR + "/progress7.dat"
	Progress.path_override = p
	Progress.secret_override = Crypto.new().generate_random_bytes(32)
	_pc("{somebody}", "HOME|me")
	_load_progress()
	SaraSet._owned = null
	check(not SaraSet.owned() and not Progress.data()["own_set"], "somebody else: the owner-only set isn't theirs")
	Progress.keep_own_set()
	Progress.same_copy()
	_pc("{after}", "HOME|me")
	_load_progress()
	SaraSet._owned = null
	check(SaraSet.owned(), "its owner, once noted: still theirs with a new id")
	_pc("{elsewhere}", "OTHER|you")
	_load_progress()
	SaraSet._owned = null
	check(not SaraSet.owned(), "...and not on another PC that has the owner's files")
	_pc()
	SaraSet._owned = null
	SafeFile.forget(p)
	Progress.path_override = ""
	Progress.secret_override = PackedByteArray()
	Progress.reset_memory()


func _maps() -> void:
	var was := MapData.USER_DIR
	MapData.USER_DIR = DIR + "/maps"
	var m := MapData.empty_map("Saves test")
	for i in 40:
		m["pieces"].append({"type": "block", "pos": [i, 0.5, 0], "size": [1, 1, 1], "rot": [0, 0, 0], "color": "#888888"})
	var path := MapData.user_path_for(m["name"])
	check(MapData.save_file(m, path) and MapData.load_file(path)["pieces"].size() == 42, "a map is saved")
	m["pieces"].append({"type": "block", "pos": [0, 5, 0], "size": [1, 1, 1], "rot": [0, 0, 0], "color": "#888888"})
	check(MapData.save_file(m, path) and MapData.load_file(path)["pieces"].size() == 43, "...and again")
	var bad := _broken(_bytes(path))
	for how in bad:
		_put(path, bad[how])
		check(MapData.load_file(path).get("pieces", []).size() == 42, "a map file %s: the one before it loads" % how)
	check(MapData.list_maps().filter(func(e): return e["path"] == path).size() == 1, "...and it is still in the lists")
	_put(path, '{"name": "By hand", "pieces": [{"type": "angel_spawn", "pos": [0, 0, 0]}]}'.to_utf8_buffer())
	check(MapData.load_file(path).get("name", "") == "By hand", "a map somebody wrote by hand still loads")
	MapData.save_file(m, path)
	DirAccess.rename_absolute(path, path + ".new")   # (stopped at the last step)
	check(MapData.list_maps().filter(func(e): return e["path"] == path).size() == 1 and MapData.load_file(path)["pieces"].size() == 43, "a save stopped at its last step: the map is in the lists, and it is the new one")
	DirAccess.remove_absolute(path)
	check(MapData.load_file(path).is_empty() and MapData.list_maps().filter(func(e): return e["path"] == path).is_empty(), "a deleted map stays deleted")
	# can't be written
	DirAccess.make_dir_absolute(path)
	check(not MapData.save_file(m, path), "a map that can't be written: save_file says so")
	_put(DIR + "/afile", PackedByteArray([1]))
	check(not MapData.save_file(m, DIR + "/afile/map.json"), "...nor into a folder that isn't there")
	MapData.USER_DIR = was


# A shared folder (Google Drive): written in place, so the file stays the same file there.
func _shared() -> void:
	var was := MapData.USER_DIR
	MapData.USER_DIR = DIR + "/maps"
	MapData.shared_dir = ProjectSettings.globalize_path(DIR + "/drive")
	DirAccess.make_dir_recursive_absolute(MapData.shared_dir)
	var m := MapData.empty_map("Shared test")
	var path := MapData.user_path_for(m["name"], true)
	check(MapData.is_shared(path) and MapData.save_file(m, path) and MapData.save_file(m, path), "a map is saved into the shared folder")
	check(Array(DirAccess.get_files_at(MapData.shared_dir)) == ["shared_test.json"], "...with nothing else left there for the others to get (%s)" % ", ".join(DirAccess.get_files_at(MapData.shared_dir)))
	m["pieces"].append({"type": "block", "pos": [0, 5, 0], "size": [1, 1, 1], "rot": [0, 0, 0], "color": "#888888"})
	var cut := []
	SafeFile.between = func():   # (stopped as it is being written in place)
		var whole := _bytes(path)
		_put(path, whole.slice(0, 50))
		cut.append(MapData.load_file(path).get("pieces", []).size())
		_put(path, whole)
	check(MapData.save_file(m, path) and cut == [3], "stopped half way through writing it: the new one is loaded from this PC (%s pieces)" % ", ".join(cut.map(str)))
	SafeFile.between = Callable()
	_put(path, _bytes(path).slice(0, 50))
	check(MapData.load_file(path).is_empty(), "a file somebody else's PC cut short is not replaced by an old one of ours")
	MapData.shared_dir = ""
	MapData.USER_DIR = was


# The real settings, through main.gd: rules, saved looks and all.
func _settings() -> void:
	var cfg := ConfigFile.new()
	for s in ["player", "rules", "wardrobe"]:
		cfg.set_value(s, "text", "line one\nline two \"quoted\" ; not a comment")
		cfg.set_value(s, "looks", [{"name": "A", "team": "angel", "outfit": {"head": "x"}}])
	var p := DIR + "/settings.cfg"
	cfg.save(p)   # (as every version before this one did)
	var old := ConfigFile.new()
	check(SafeFile.load_config(old, p) and old.encode_to_text() == cfg.encode_to_text(), "settings an older version saved are read")
	SafeFile.save_config(cfg, p)
	var plain := ConfigFile.new()
	check(plain.load(p) == OK and plain.encode_to_text() == cfg.encode_to_text(), "...and an older version can read ours")

	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main._settings_loaded:
		await process_frame
	for i in 5:
		await process_frame
	p = main.SETTINGS_PATH
	main.my_name = "Theo"
	main.rules_custom["fly_drain"] = main.rules_custom.get("fly_drain", 1.0)
	main.wardrobe_presets = [{"name": "Kept", "team": "angel", "outfit": {"head": "anything"}}]
	main.auto_secs = 35
	main._save_settings()
	main._remember_map("res://maps/playground.json")
	var bad := _broken(_bytes(p))
	for how in bad:
		_put(p, bad[how])
		main._settings = ConfigFile.new()
		main._load_settings()
		check(main.my_name == "Theo" and main.wardrobe_presets.size() == 1 and main.auto_secs == 35,
				"the settings file %s: name, saved looks and host settings come back" % how)
		main._save_settings()
	var direct := []
	for f in ["main.gd", "editor.gd"]:
		var lines := FileAccess.get_file_as_string("res://scripts/" + f).split("\n")
		for i in lines.size():
			if ("_settings.save(" in lines[i] or "ConfigFile).save(" in lines[i] or "_settings.load(" in lines[i]) and not lines[i].strip_edges().begins_with("#"):
				direct.append("%s:%d" % [f, i + 1])
	check(direct.is_empty(), "the settings are never written or read in place%s" % ("" if direct.is_empty() else ": " + ", ".join(direct)))
	main.queue_free()
	await process_frame
