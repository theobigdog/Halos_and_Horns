# What the game may be told as it starts (everything after "--" on its command line; main._handle_command_line acts on it).
# Run from source, or as a debug build, it takes every switch the tests and tools use. The released game takes only PLAYERS'.
extends RefCounted

const PLAYERS := [
	"check-bodies",   # the release workflow asks the finished game this (body_pack.gd)
	"check-shaders",  # ...and this (shader_pack.gd)
	"steam",          # rooms over Steam. Only the bare word: an address with it is for two games on one PC
]


static func released() -> bool:
	return OS.has_feature("template") and not OS.is_debug_build()


# name -> what was given with it ("true" for a bare one).
static func read(line: PackedStringArray, players_only := released()) -> Dictionary:
	var args := {}
	for a in line:
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		var what := kv[1] if kv.size() > 1 else "true"
		if not players_only or (a.begins_with("--") and kv[0] in PLAYERS and what == "true"):
			args[kv[0]] = what
	return args
