# Your place in somebody else's game, kept on disk so a crash doesn't lose it (Dec 22). The host gives each player a
# secret of their own (net_game.gd s_place); the game that comes back with it is them again: name, team, health and so on.
#
# One little file per running game, in user://places: which game it is for, and the secret. Written straight over, not
# through safe_file.gd: it is worth nothing tomorrow, and half a one is only a wrong secret, which is an ordinary join.
# Two copies of the game on one PC share this folder, and the second must not come in as the first. So each file is named
# after a port its game keeps open on this computer (nothing is ever sent through it): while that can't be had, its owner
# is still running, however long it stands still over a big map, and its secret is left alone. A crash lets go of it.
extends RefCounted

const DIR := "user://places"
const MOST := 4                  # secrets told to the host at most (several copies of the game can crash together)
const KEEP_FOR := 12 * 3600      # s: older than that, no game is still going

var game := ""                   # the game we're in or joining: its room code, or its address and port
var _port: PacketPeerUDP


# The host gave us a new secret (for `used`, if we came back with that one: it's no good any more).
func keep(secret: String, used := "") -> void:
	if secret.length() > 64 or not secret.is_valid_hex_number():
		return
	if _port == null:
		_port = PacketPeerUDP.new()
		if _port.bind(0, "127.0.0.1") != OK:
			_port = null
			return
	for f in _files():
		if used != "" and _read(f)[1] == used:
			DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.make_dir_recursive_absolute(DIR)
	var out := FileAccess.open(_mine(), FileAccess.WRITE)
	if out != null:
		out.store_string(game + "\n" + secret)


# Every secret left behind by a game of ours that was in this one, newest first.
func left_behind() -> Array:
	var found := []
	for f in _files():
		var age := Time.get_unix_time_from_system() - FileAccess.get_modified_time(DIR.path_join(f))
		if age > KEEP_FOR:
			DirAccess.remove_absolute(DIR.path_join(f))
			continue
		var said := _read(f)
		if said[0] == game and said[1] != "" and not _running(f):
			found.append([age, said[1]])
	found.sort_custom(func(a, b): return a[0] < b[0])
	return found.slice(0, MOST).map(func(x): return x[1])


# We left, or were put out: there's no place to come back to.
func forget() -> void:
	if _port != null and FileAccess.file_exists(_mine()):
		DirAccess.remove_absolute(_mine())
	let_go()


# The line was lost: the place stays, for whichever of our games asks for it next.
func let_go() -> void:
	if _port != null:
		_port.close()
	_port = null


func _mine() -> String:
	return DIR.path_join("%d.txt" % _port.get_local_port())


static func _files() -> PackedStringArray:
	return DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray()


static func _read(f: String) -> PackedStringArray:
	var said := FileAccess.get_file_as_string(DIR.path_join(f)).split("\n")
	return said if said.size() == 2 else PackedStringArray(["", ""])


static func _running(f: String) -> bool:
	var p := PacketPeerUDP.new()
	var free := p.bind(int(f.get_basename()), "127.0.0.1") == OK
	p.close()
	return not free
