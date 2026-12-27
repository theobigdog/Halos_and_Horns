# The Players window (Dec 25): from the lobby and from Esc. Everybody can mute somebody (on their own screen only) or report
# them; the host can also silence, kick or ban them, shut the room, and let a banned player back in. moderation.gd does the
# keeping, net_game.gd the doing. Nothing here says more about a round than the Tab roster does.
extends RefCounted

const Moderation = preload("res://scripts/moderation.gd")

var main
var panel: PanelContainer
var _box: VBoxContainer
var _rows: VBoxContainer
var _host_box: VBoxContainer
var _bans_box: VBoxContainer
var _lock: CheckBox
var _auto: CheckBox
var _build: CheckBox
var _why: LineEdit
var _note: Label
var _shown := ""          # what the rows were last made from
var _hid: Control         # the menu it was opened from, out of sight meanwhile
var _armed := ""          # a ban takes two clicks: whose the first was, and on which button
var _away: Label          # a guest's: the host is away, so there may be a vote (kick_vote.gd)


func setup(m) -> void:
	main = m
	var parts: Array = main._panel(620)
	panel = parts[0]
	_box = parts[1]
	var title := Label.new()
	title.text = "Players"
	title.add_theme_font_size_override("font_size", 26)
	_box.add_child(title)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	_box.add_child(_rows)
	_away = Label.new()
	_away.text = "The host seems to be away: the players can vote to kick somebody."
	_box.add_child(_away)
	_why = LineEdit.new()
	_why.placeholder_text = "Why? (goes with a report or a ban; you can leave it empty)"
	_why.max_length = 120
	_box.add_child(_why)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = 600
	_note.add_theme_color_override("font_color", Color(1.0, 0.85, 0.66))
	_box.add_child(_note)
	_host_box = VBoxContainer.new()
	_box.add_child(_host_box)
	_lock = _check("Room locked: nobody new can join", "Somebody whose game crashed can still come back to their place.",
			func(on): if main.net: main.net.set_locked(on))
	_auto = _check("Kick cheaters automatically", "Somebody whose moves the host has to refuse again and again is kicked, and the second time can't come back to this room.",
			func(on):
				if main.net:
					main.net.auto_kick = on
				main._settings.set_value("host", "auto_kick", on)
				if main._settings_loaded:
					main._save_settings())
	_build = _check("Everybody who joins may build (Build together)", "Off: they can look around, and change nothing until you click \"View only\" beside their name in Creative.",
			func(on):
				if main.net:
					main.net.set_guests_build(on)
				main._settings.set_value("host", "guests_build", on)
				if main._settings_loaded:
					main._save_settings())
	_bans_box = VBoxContainer.new()
	_host_box.add_child(_bans_box)
	main._button(_box, "Close", close)
	panel.visible = false


func _check(text: String, tip: String, act: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.tooltip_text = tip
	c.toggled.connect(act)
	_host_box.add_child(c)
	return c


func open() -> void:
	if main.net == null:
		return
	_note.text = ""
	_armed = ""
	_shown = ""
	_lock.set_pressed_no_signal(main.net.locked)
	_auto.set_pressed_no_signal(main.net.auto_kick)
	_build.set_pressed_no_signal(main.net.guests_build)
	panel.theme = main.menu_panel.theme
	_hid = main.lobby_panel if main.lobby_panel.visible else (main.pause_panel if main.pause_panel.visible else null)
	if _hid != null:
		_hid.visible = false
	panel.visible = true
	panel.move_to_front()
	refresh()
	main._refresh_mouse()


func close() -> void:
	panel.visible = false
	if _hid != null and main.net != null and main._still_wanted(_hid):
		_hid.visible = true
	elif main.net != null and main._still_wanted(main.lobby_panel):   # (opened from Esc, and the round ended: online_lobby kept it for us)
		main.lobby_panel.visible = true
	_hid = null
	main._refresh_mouse()


# The roster comes once a second: rows are made again only when who is here (or muted) has changed, so a button isn't swapped
# out from under a click.
func refresh() -> void:
	if not panel.visible:
		return
	if main.net == null:
		close()
		return
	var hosting: bool = main.net.is_host
	var people := []   # [name, us, the host, the host's own: the connection's number, whether the next kick is a ban]
	if hosting:
		for id in main.net.peers:
			if not main.net.peers[id].has("kicked"):
				people.append([main.net.peers[id]["name"], id == 1, id == 1, id, main.net.next_kick_bans(id)])
	else:
		for row in main.scoreboard_rows:
			people.append([row[0], row[5], row[6], 0, false])
	var votes: bool = not hosting and main.net.kick_vote.can
	_away.visible = votes
	var now_is := str([people, main.muted.keys(), hosting, votes, main.net.silenced_names(), Moderation.bans().size(), _armed])
	if now_is == _shown:
		return
	_shown = now_is
	for c in _rows.get_children():
		c.queue_free()
	for p in people:
		var who: String = p[0]
		var line := HBoxContainer.new()
		var l := Label.new()
		l.text = who + ("  (you)" if p[1] else "") + ("  (host)" if p[2] else "")
		l.custom_minimum_size.x = 200
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(l)
		if not p[1]:
			_small(line, "Unmute" if main.muted.has(who) else "Mute", "You stop seeing their chat, and hearing their taunts when they are on your team. Only you.", func():
				main.set_muted(who, not main.muted.has(who))
				refresh())
			_small(line, "Report", "Writes a report with the last chat lines, and tells the host.", _report.bind(who))
			if hosting:
				var quiet: bool = who in main.net.silenced_names()
				_small(line, "Unsilence" if quiet else "Silence", "Nobody hears their chat.", func():
					main.net.silence_by_name(who, not quiet)
					refresh())
				var id: int = p[3]
				if p[4]:
					_small(line, "Sure?" if _armed == "kick %d" % id else "Kick (ban)", "Their second kick: out, and not let back into any game you host. (You can let them back in below.)", func():
						if _sure("kick %d" % id):
							_note.text = main.net.kick_clicked(id)
							refresh())
				else:
					_small(line, "Kick (30 s)", "Out for 30 seconds. Then they can come back, if they have the room code and the room isn't locked. A second kick is a ban.", func():
						_note.text = main.net.kick_clicked(id)
						refresh())
				_small(line, "Sure?" if _armed == "ban %d" % id else "Ban", "Out, and not let back into any game you host.", _ban.bind(id))
			elif votes and not p[2]:
				_small(line, "Vote to kick", "While the host is away: more than half of the others have to say yes. Out for 30 seconds, the second time for good.", func():
					main.net.kick_vote.want(who))
		_rows.add_child(line)
	_host_box.visible = hosting
	for c in _bans_box.get_children():
		c.queue_free()
	if hosting and not Moderation.bans().is_empty():
		var head := Label.new()
		head.text = "Banned"
		_bans_box.add_child(head)
		for i in range(Moderation.bans().size() - 1, maxi(Moderation.bans().size() - 31, -1), -1):   # (the newest 30: the rest by /unban)
			var b: Dictionary = Moderation.bans()[i]
			var line := HBoxContainer.new()
			var l := Label.new()
			l.text = "%s   %s   %s" % [b["name"], str(b["at"]).substr(0, 10), b["why"]]
			l.clip_text = true
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(l)
			_small(line, "Let back in", "", func():
				Moderation.unban(Moderation.bans().find(b))
				refresh())
			_bans_box.add_child(line)


func _small(line: HBoxContainer, text: String, tip: String, act: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(act)
	line.add_child(b)


func _report(who: String) -> void:
	_note.text = main.report_player(who, _why.text)
	_why.text = ""


# What the host answered (a vote asked for).
func say(text: String) -> void:
	_note.text = text


# The second click?
func _sure(what: String) -> bool:
	if _armed != what:
		_armed = what
		refresh()
		return false
	_armed = ""
	return true


func _ban(id: int) -> void:
	if not _sure("ban %d" % id):
		return
	_note.text = main.net.ban(id, _why.text)
	_why.text = ""
	refresh()
