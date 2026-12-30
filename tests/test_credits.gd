# The Credits (menu_credits.gd), and the way there.
#   godot --headless -s res://tests/test_credits.gd
# Whoever asks to be named is named, with title, license and where it came from; the list is the one in CREDITS.md; the engine's own
# notices are all there; and what is said about AI is the same in the game as in CREDITS.md.
extends SceneTree

const MakeCredits = preload("res://tools/make_credits.gd")
const List = preload("res://scripts/credits_list.gd")
const Credits = preload("res://scripts/menu_credits.gd")

var main
var m
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		root.push_input(e)
	await frames(2)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	while not main.booted:
		await process_frame
	m = main.menus
	_reading()
	_list()
	await _page()
	await _ways()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


static func link(title: String, n: int) -> String:
	return "[\"%s\"](https://freesound.org/people/x/sounds/%d/)" % [title, n]


# How tools/make_credits.gd reads: every way a license stands in CREDITS.md.
func _reading() -> void:
	var by4 := "[**CC BY 4.0**](https://creativecommons.org/licenses/by/4.0/)"
	var by3 := "**[CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)**"
	for t in [["a license ahead counts for all that follow", "Under %s: %s by Ann, %s by Bob.\nAll **CC0 1.0** (public domain): %s by Cid." % [by4, link("a", 1), link("b", 2), link("c", 3)],
				[["a", "Ann", "CC BY 4.0", 1], ["b", "Bob", "CC BY 4.0", 2], ["c", "Cid", "CC0 1.0", 3]], 0],
			["a license behind counts for what stands before it", "The leap is %s by **Ann**\n(%s), the swing %s by **Bob**, %s. The rest are **CC0 1.0** (public domain): %s by Cid." % [link("a", 1), by4, link("b", 2), by3, link("c", 3)],
				[["a", "Ann", "CC BY 4.0", 1], ["b", "Bob", "CC BY 3.0", 2], ["c", "Cid", "CC0 1.0", 3]], 0],
			["\"both\" and one author for two", "It is %s and %s by Ann, both **CC0 1.0** (public domain)." % [link("a", 1), link("b", 2)], [["a", "Ann", "CC0 1.0", 1], ["b", "Ann", "CC0 1.0", 2]], 0],
			["a title over two lines, and one that is named twice", "Under %s: %s by Ann, %s by Ann." % [by4, link("a\nb", 1), link("a b", 1)], [["a b", "Ann", "CC BY 4.0", 1]], 0],
			["no license: it says so", "With %s by Ann.\n\nUnder %s: %s by Bob." % [link("a", 1), by4, link("b", 2)], null, 1],
			["no author: it says so", "Under %s: %s." % [by4, link("a", 1)], null, 1],
			["two licenses for one recording: it says so", "Under %s: %s by Ann.\n\nAll **CC0 1.0** (public domain): %s by Ann." % [by4, link("a", 1), link("a", 1)], null, 1]]:
		var trouble := []
		var got: Array = MakeCredits.read(t[1], trouble)
		check(trouble.size() == t[3] and (t[2] == null or got == t[2]), "read: %s (%s %s)" % [t[0], got, trouble])


func _list() -> void:
	var text := FileAccess.get_file_as_string("res://CREDITS.md")
	var trouble := []
	var all: Array = MakeCredits.read(text, trouble)
	check(trouble.is_empty() and all.size() > 80, "every recording in CREDITS.md has its author and its license (%d) %s" % [all.size(), trouble])
	check(all == List.RECORDINGS, "the game's list is the one in CREDITS.md (else: tools/make_credits.gd)")
	var numbers := {}
	for r in RegEx.create_from_string("https://freesound\\.org/[^)\\s]*?(\\d+)/?\\)").search_all(text):
		numbers[r.get_string(1).to_int()] = true
	var listed := {}
	for r in List.RECORDINGS:
		listed[r[3]] = true
	check(numbers.size() == listed.size() and numbers.has_all(listed.keys()), "...and none of its links to freesound.org was passed over (%d of %d)" % [listed.size(), numbers.size()])
	# What asks to be named in the list of sounds has to be there as well.
	var missing := []
	for r in RegEx.create_from_string("freesound\\.org (\\d+), \"[^\"]+\" by \\S+, CC BY ").search_all(FileAccess.get_file_as_string("res://assets/sfx/README.txt")):
		if not List.RECORDINGS.any(func(x): return x[3] == r.get_string(1).to_int() and x[2].begins_with("CC BY")):
			missing.append(r.get_string(0))
	check(missing.is_empty(), "everybody assets/sfx/README.txt says must be named is in it %s" % [missing])


func _page() -> void:
	m.open("main")
	m.go("info")
	m.go("credits")
	await frames(2)
	var words: String = m.words()
	var bad := []
	var named := 0
	for r in List.RECORDINGS:
		if r[2].begins_with("CC BY"):
			named += 1
			if not words.contains(r[0]) or not words.contains("by %s \u00b7 %s \u00b7 freesound.org/s/%d" % [r[1], r[2], r[3]]):
				bad.append(r)
			if not words.contains("creativecommons.org/licenses/by/" + r[2].trim_prefix("CC BY ")):
				bad.append("where " + r[2] + " is")
		elif not words.contains(r[1]):
			bad.append(r)
	check(bad.is_empty() and named >= 26, "the page names all %d who ask for it, with title, license and place, and everybody else too %s" % [named, bad])
	for who in ["lonemonk", "tim.kahn", "Kay Lousberg", "Versilian Studios"]:
		check(words.contains(who), "...%s among them" % who)
	var text := FileAccess.get_file_as_string("res://CREDITS.md").replace("\r", "").replace("\n", " ")
	var plain := func(s: String) -> String: return s.replace("\n", " ")
	for f in DirAccess.get_files_at("res://assets/fonts"):
		if f.begins_with("LICENSE-"):
			var font: String = f.trim_prefix("LICENSE-").trim_suffix("-OFL.txt")
			if not plain.call(words).replace(" ", "").contains(font):
				bad.append(font)
	check(bad.is_empty() and words.contains("SIL Open Font License 1.1"), "every font is named %s" % [bad])
	for s in ["Claude, which wrote most of the code and built most of the models, music, sound effects, maps and texts from our ideas, notes and playtests.", "26 paintings", "SDXL", "Qwen3-TTS", "Nothing is made by AI while you play."]:
		check(words.contains(s) and text.contains(s), "about AI, the game and CREDITS.md both say: %s" % s.left(60))
	check(words.contains("Copyright 2026 Broken Top Gaming (github.com/theobigdog/halos_and_horns)") and words.contains("PolyForm Noncommercial 1.0.0") and words.contains("CC BY-NC-SA 4.0"), "the game's own notice")
	var engine := Engine.get_license_text().replace("\r", "").replace("\n", " ").strip_edges()
	check(engine.length() > 1000 and plain.call(words).replace("  ", " ").contains(engine.get_slice("  ", 0)) and Array(engine.split("  ")).all(func(s): return words.contains(s)), "Godot's license, whole")
	check(m.press("What is inside Godot") and m.at("notices"), "a button to what the engine is made of")
	var small: String = m._page.find_child("Notices", true, false).text
	var gone := []
	for c in Engine.get_copyright_info():
		if not small.contains(c["name"]) or not c["parts"].all(func(p): return p["copyright"].all(func(who): return small.contains(who))):
			gone.append(c["name"])
	for k in Engine.get_license_info():
		if not small.contains(Engine.get_license_info()[k].replace("\r", "").strip_edges()):
			gone.append(k)
	check(gone.is_empty(), "...every part of it, whose it is and under which license %s" % [gone])
	await press(KEY_ESCAPE)
	check(m.at("credits"), "Esc: the Credits again")


func _ways() -> void:
	m.open("main")
	m.go("info")
	await frames(2)
	check(m.press("Credits: who made what, and with whose sounds") and m.at("credits"), "the Credits from Information")
	await press(KEY_ESCAPE)
	check(m.at("info"), "...and back")
	main.open_settings("help")
	await frames(2)
	check(m.press("Credits") and m.at("credits"), "the Credits from Settings > Help & version")
	await press(KEY_ESCAPE)
	check(m.at("settings") and main.menu_pages["settings"].page == "help", "...and back")
	main.close_settings()
