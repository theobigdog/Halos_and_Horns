# The Players page (Dec 25; in the new menus since Dec 28): from the lobby and from Esc. Everybody can mute somebody (on their own screen
# only) or report them; the host can also silence, kick or ban them, shut the room, and let a banned player back in. While the host is
# away the others can vote. moderation.gd does the keeping, net_game.gd the doing. Nothing here says more about a round than the Tab
# roster does: no word of who is an angel or a demon.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const Moderation = preload("res://scripts/moderation.gd")

var m           # menu_frame.gd
var main
var _rows: VBoxContainer
var _shown := ""          # what the rows were last made from


func setup(frame) -> void:
	m = frame
	main = frame.main
	m.pages["players"] = {"title": "Players", "crumb": "Players", "bg": [0, 3, 1.5, 0.8, 0.8], "make": _make, "out": _out,
			"esc": func(): return "Back to building" if m.base == "players" else "Back"}


# (over Creative it is the first page: main.open_players_from_editor)
func _out(_i: int) -> void:
	if m.base == "players":
		main.close_players()
	else:
		m.stack.pop_back()
		m.redraw()


func open() -> void:
	if main.net != null and not m.at("players"):
		m.go("players")


# What the host answered (a vote asked for).
func say(text: String) -> void:
	main.notice(text, 5.0)


# The roster came (once a second), or somebody was muted, kicked...
func refresh() -> void:
	if m.at("players"):
		m.refresh()


func _make(ui: Control, _arg) -> void:
	var all := Kit.col(18)
	_rows = Kit.col(8)
	_shown = ""
	var list := Kit.panel(Kit.scroll(_rows, "players", 14.0), "panel", Vector2(30, 8))
	all.add_child(Kit.tall(list))
	m.live.append(_fill)
	if main.net != null and main.net.is_host:
		all.add_child(_host_strip())
	m.body(ui, all, 200.0, 80.0)


func _host_strip() -> Control:
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", roundi(Kit.r(30)))
	line.add_theme_constant_override("v_separation", roundi(Kit.r(12)))
	var switches := [["Lock the room", "Nobody new can join. Somebody whose game crashed can still come back to their place.", main.net.locked, func(on): main.net.set_locked(on)],
			["Kick cheaters by itself", "Somebody whose moves the host has to refuse again and again is kicked, and the second time can't come back to this room.", main.net.auto_kick, func(on):
				main.net.auto_kick = on
				main._settings.set_value("host", "auto_kick", on)
				main._save_settings()]]
	if main.building_online:
		switches.append(["Everybody may build", "Off: they look around until you let them, one by one.", main.net.guests_build, func(on):
				main.net.set_guests_build(on)
				main.guests_build = on
				main._save_settings()])
	for s in switches:
		var pair := Kit.row(14)
		pair.tooltip_text = s[1]
		var l := Kit.label(s[0], 26.0, Kit.CREAM, false, true)
		pair.add_child(l)
		var x := Kit.switch(s[2], s[3])
		x.name = str(s[0]).validate_node_name().replace(" ", "")
		x.tooltip_text = s[1]
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pair.add_child(x)
		line.add_child(pair)
	var bans := Kit.btn("", _banned)
	bans.name = "Banned"
	line.add_child(bans)
	m.live.append(func():
		bans.text = "Banned (%d)" % Moderation.bans().size()
		bans.disabled = Moderation.bans().is_empty())
	return Kit.panel(line, "panel", Vector2(30, 14))


# [name, us, the host, ping; the host's own: the connection's number, whether the next kick is a ban]
func people() -> Array:
	var out := []
	if main.net == null:
		return out
	var pings := {}
	for row in main.scoreboard_rows:
		pings[row[0]] = row[2]
	if main.net.is_host:
		for id in main.net.peers:
			if not main.net.peers[id].has("kicked"):
				var n: String = main.net.peers[id]["name"]
				out.append([n, id == 1, id == 1, pings.get(n, -1), id, main.net.next_kick_bans(id)])
	else:
		for row in main.scoreboard_rows:
			out.append([row[0], row[5], row[6], row[2], 0, false])
	return out


# Rows are made again only when who is here (or muted) has changed, so a button isn't swapped out from under a click.
func _fill() -> void:
	if main.net == null:
		return
	var hosting: bool = main.net.is_host
	var votes: bool = not hosting and main.net.kick_vote.can
	var all := people()
	var now_is := str([all.map(func(p): return [p[0], p[1], p[2], p[4], p[5]]), main.muted.keys(), hosting, votes, main.net.silenced_names()])
	if now_is != _shown:
		_shown = now_is
		for c in _rows.get_children():
			_rows.remove_child(c)
			c.queue_free()
		if votes:
			_rows.add_child(Kit.label("The host seems to be away: the players can vote to kick somebody.", 26.0, Kit.GOLD, true))
		for p in all:
			_rows.add_child(_line(p, hosting, votes))
	for i in all.size():
		var l: Label = _rows.find_child("Ping%d" % i, true, false)
		if l != null:
			l.text = "You" if all[i][1] else "Host" if all[i][2] and all[i][3] < 0 else ("Host, %d ms" if all[i][2] else "%d ms") % all[i][3] if all[i][3] >= 0 else ""


func _line(p: Array, hosting: bool, votes: bool) -> Control:
	var who: String = p[0]
	var line := Kit.row(12)
	var words := Kit.col(0)
	words.add_child(Kit.label(who, 28.0, Kit.GOLD if p[1] else Kit.CREAM, false, true))
	var ping := Kit.label("", 23.0, Kit.DIM)
	ping.name = "Ping%d" % _rows.get_children().filter(func(c): return c is VBoxContainer).size()
	words.add_child(ping)
	for l: Label in words.get_children():
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(Kit.fill(words))
	if not p[1]:
		var quiet: bool = who in main.net.silenced_names()
		var id: int = p[4]
		var of := [["Unmute" if main.muted.has(who) else "Mute", "You stop seeing their chat, and hearing their taunts when they are on your team. Only you.", func():
				main.set_muted(who, not main.muted.has(who))
				refresh(), main.muted.has(who)],
				["Report", "Writes a report with the last chat lines, and tells the host.", _report.bind(who), false]]
		if hosting:
			of += [["Unsilence" if quiet else "Silence", "Nobody hears their chat.", func():
				main.net.silence_by_name(who, not quiet)
				refresh(), quiet],
				["Kick", "Out for 30 seconds. A second kick is a ban." if not p[5] else "Their second kick: out, and not let back in.", _kick.bind(who, id), false],
				["Ban", "Out, and not let back into any game you host.", _ban.bind(who, id), false]]
		elif votes and not p[2]:
			of.append(["Vote out", "While the host is away: more than half of the others have to say yes.", _vote_out.bind(who), false])
		for b in of:
			var x := Kit.btn(b[0], b[2], "hl" if b[0] in ["Kick", "Ban", "Vote out"] else "mix", false, b[1])
			x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(x)
	var all := Kit.col(8)
	all.add_child(line)
	all.add_child(Kit.line())
	return all


# ---------- the questions ----------

# A question with a line to type in: what was typed goes to `then`.
func _asking(title: String, says: String, hint: String, yes: String, look: String, then: Callable) -> void:
	m.window(title, func(box: VBoxContainer):
		var l := Kit.label(says, 28.0, Kit.CREAM, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		var why := Kit.field("", hint)
		why.name = "Why"
		why.max_length = 120
		box.add_child(why)
		box.add_child(m.answers([[yes, func(): then.call(why.text), look], ["Never mind"]])), 940.0)


func _report(who: String) -> void:
	_asking("Report " + who, "Why? You can leave it empty. The last lines of the chat go with it.", "What happened", "Send the report", "go", func(why): m.say(main.report_player(who, why)))


func _kick(who: String, id: int) -> void:
	var bans: bool = main.net.next_kick_bans(id)
	m.ask("Kick %s?" % who, "Their second kick: out, and not let back into any game you host. (You can let them back in here.)" if bans else "They are out for 30 seconds. The second time it is a ban.",
			[["Kick" if not bans else "Kick and ban", func():
				m.say(main.net.kick_clicked(id))
				refresh(), "hl"], ["Never mind"]])


func _ban(who: String, id: int) -> void:
	_asking("Ban %s?" % who, "They can't come back into any game you host until you let them.", "Why? You can leave it empty", "Ban", "hl", func(why):
		m.say(main.net.ban(id, why))
		refresh())


func _vote_out(who: String) -> void:
	m.ask("Vote %s out?" % who, "More than half of the others have to say yes. Everybody gets the question on the screen. Out for 30 seconds, the second time for good.",
			[["Start the vote", func(): main.net.kick_vote.want(who), "hl"], ["Never mind"]])


func _banned() -> void:
	m.window("Banned", func(box: VBoxContainer):
		var all: Array = Moderation.bans()
		for i in range(all.size() - 1, maxi(all.size() - 31, -1), -1):   # (the newest 30: the rest by /unban)
			var b: Dictionary = all[i]
			box.add_child(Kit.setting(b["name"], "%s%s" % [str(b["at"]).substr(0, 10), ", " + b["why"] if str(b["why"]) != "" else ""], Kit.btn("Let back in", func():
				Moderation.unban(Moderation.bans().find(b))
				if Moderation.bans().is_empty():
					m.shut()
				else:
					m.again()
				refresh())))
		box.add_child(m.answers([["Done"]])), 1100.0)
