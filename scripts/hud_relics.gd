# The play screen's gauges and skill icons (Ted, Dec 20: "Some fun graphical way to display them... clearly stand out from
# each other, by location and color... something really cool looking"; Dec 21, from three mock-ups: "A, Relics"). Real things
# you carry, each in its own place:
#   Demon: a horned heart in iron thorns, blood up to its level (health, lower left; gold round it over 100%, cracked when
#   low, flashing when hurt); a tail that lights from root to tip (sprint, bottom middle; limp and red while winded); a
#   ram's horn filling with molten Hatred beside the skills it pays for, an iron band at each chosen skill's price.
#   Angel: a quill feather (sprint) and a winged vial of light with ten marks (Blessing; grey when too little to throw).
#   Both: the two chosen skills' icons with their real keys, and the angels' melee (hud_skill_icon.gd).
# It knows nothing of the game: main.gd (_hud_values) feeds it plain numbers every frame, all of them the player's OWN.
# Numbers are rounded to steps smaller than the eye sees, and nothing is written or redrawn unless a step changed; what is
# drawn is drawn once and kept (hud_picture.gd). `writes` counts, for the tests.
# Sizes are for a screen 1080 high and follow its height, down to SMALLEST; on very wide screens all of it stays within
# WIDEST times the height, so nothing is out at the far edge of your sight.
extends Control

const Relief = preload("res://scripts/hud_relief.gd")
const SkillIcon = preload("res://scripts/hud_skill_icon.gd")
const HudPicture = preload("res://scripts/hud_picture.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const FONT := preload("res://assets/fonts/Inter-SemiBold.otf")
const WIDEST := 1.95
const SMALLEST := 0.66
const MELEE_ROOM := 84.0
const STEPS := 250.0         # a gauge moves in this many steps
const HURT_TIME := 0.5       # s the heart flashes when health goes
const HP_BIG := 78.0         # the health number's figures, on a screen 1080 high (first guess; it was 21)
const HP_SMALL := 36.0       # ...and those of the full number after it
const HORN := "M196 222 C126 240 52 204 46 130 C42 80 74 44 126 30"
const TEAL := Color(0.25, 0.98, 0.78)
const TEAL2 := Color(0.05, 0.62, 0.6)
const IRON := Color(0.56, 0.52, 0.56)
const IRON2 := Color(0.2, 0.17, 0.2)
const SHADOW := Color(0, 0, 0, 0.5)

signal laid_out              # the size of things changed: `unit()` says how big they are

var writes := 0
var now := {"team": "", "health": -1.0, "hp": "", "sprint": -1.0, "tired": false, "power": -1.0, "low": false, "slots": []}
var _heart: Relief
var _horn: Relief
var _tail: Relief
var _vial: Relief
var _feather: Relief
var _heart_pic: HudPicture
var _horn_pic: HudPicture
var _tail_pic: HudPicture
var _vial_pic: HudPicture
var _feather_pic: HudPicture
var _icons := []             # [SkillIcon, HudPicture] for skill 1, skill 2, melee
var _parts := []             # [team or "", picture, anchor (0..1 of the safe box), offset and size at 1080 high]
var _id := {}
var _costs := []
var _tired := {"demon": false, "angel": false}
var _hurt := 0.0
var _text: Control
var _time := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_tail = Relief.new()
	_tail.view = Rect2(0, 0, 420, 96)
	_tail_pic = _part("demon", _tail, Vector2(0.5, 1), Vector2(-190, -112), Vector2(380, 87))
	_feather = Relief.new()
	_feather.view = Rect2(0, 0, 420, 96)
	_feather_pic = _part("angel", _feather, Vector2(0.5, 1), Vector2(-190, -112), Vector2(380, 87))
	_build_tail(false)
	_build_feather(false)
	_build_heart()
	_build_horn([])
	_build_vial()
	for i in 3:
		var ic: SkillIcon = SkillIcon.new()
		ic.set_skill("melee" if i == 2 else "", "angel")
		var big := 88.0 if i < 2 else 74.0
		_icons.append([ic, _part("angel" if i == 2 else "", ic, Vector2(1, 1), Vector2(-206 + i * 98, -146) if i < 2 else Vector2(-206 - MELEE_ROOM, -132), Vector2(big, big))])
	_text = Control.new()
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_text.draw.connect(_draw_text)
	add_child(_text)
	resized.connect(_layout)
	_layout()


func _part(team: String, p: Relief, anchor: Vector2, offset: Vector2, s: Vector2) -> HudPicture:
	var pic: HudPicture = HudPicture.new()
	pic.show_picture(p)
	_parts.append([team, pic, anchor, offset, s])
	add_child(pic)
	return pic


func unit() -> float:
	return clampf(minf(size.y / 1080.0, size.x / 1500.0), SMALLEST, 4.0)


func safe() -> Rect2:
	var w := minf(size.x, size.y * WIDEST)
	return Rect2((size.x - w) * 0.5, 0, w, size.y)


func _layout() -> void:
	var box := safe()
	for p in _parts:
		p[1].put(box.position + box.size * p[2] + p[3] * unit(), p[4] * unit())
	_text.queue_redraw()
	laid_out.emit()


# ---- the numbers ----

# {team, health (0..1.5 of full; below 0: none shown), hp (its number, as text), sprint 0..1, tired, power 0..1 (Hatred or
#  Blessing), low (too little to throw), slots: [[skill id, SkillIcon state, a, b, key, held], ...], costs: [0..1, ...]}
func show_values(v: Dictionary, delta: float) -> void:
	_time += delta
	var team: String = v["team"]
	if team != now["team"]:
		_note("team", team)
		_hurt = 0.0
		now["health"] = -2.0   # (not known yet: whatever comes is shown, and is no wound)
		now["power"] = -1.0    # (the horn and the vial are two pictures: this one still shows its team's last level)
		for p in _parts:
			p[1].visible = p[0] == "" or p[0] == team
		_text.queue_redraw()
	var demon := team == "demon"
	var sprint: float = roundf(clampf(v["sprint"], 0.0, 1.0) * STEPS) / STEPS
	if v["tired"] != _tired[team]:
		_tired[team] = v["tired"]
		if demon:
			_build_tail(v["tired"])
		else:
			_build_feather(v["tired"])
		_note("tired", v["tired"])
		now["sprint"] = -1.0
	if sprint != now["sprint"]:
		_note("sprint", sprint)
	if demon:
		_tail.set_level(_id["tail"], sprint)
		_tail.set_level(_id["tip"], smoothstep(0.93, 1.0, sprint))
		_demon_values(v, delta)
	else:
		_feather.set_level(_id["vane"], sprint)
		var power := roundf(clampf(v["power"], 0.0, 1.0) * STEPS) / STEPS
		if power != now["power"] or v["low"] != now["low"]:
			_note("power", power)
			_note("low", v["low"])
			_vial.set_level(_id["light"], power)
			_vial.set_level(_id["halo"], 0.0 if v["low"] else 1.0)
			_vial.set_state(0.6 if v["low"] else 0.0, 0.8 if v["low"] else 1.0)
	_slots(v["slots"], team)
	_heart_pic.tick(_time, now["health"] > 0.0)
	_horn_pic.tick(_time, now["power"] > 0.0)
	_vial_pic.tick(_time, now["power"] > 0.0)
	_tail_pic.tick(_time)
	_feather_pic.tick(_time)
	for i in _icons:
		i[1].tick(_time)


func _note(what: String, value) -> void:
	now[what] = value
	writes += 1


func _demon_values(v: Dictionary, delta: float) -> void:
	var health: float = v["health"] if v["health"] < 0.0 else roundf(v["health"] * STEPS) / STEPS
	if health != now["health"]:
		if health < now["health"] and health >= 0.0:
			_hurt = 1.0
		_note("health", health)
		_heart_pic.visible = health >= 0.0
		_heart.set_level(_id["blood"], 0.09 + 0.91 * minf(health, 1.0) if health > 0.0 else 0.0)
		_heart.set_level(_id["over"], 1.0 if health > 1.001 else 0.0)
		_show_hurt()
	elif _hurt > 0.0:
		_hurt = maxf(_hurt - delta / HURT_TIME, 0.0)
		_show_hurt()
	if v["hp"] != now["hp"]:
		_note("hp", v["hp"])
		_text.queue_redraw()
	var costs: Array = v["costs"]
	if costs != _costs:
		_build_horn(costs.duplicate())
		now["power"] = -1.0
	var power := roundf(clampf(v["power"], 0.0, 1.0) * STEPS) / STEPS
	if power != now["power"]:
		_note("power", power)
		_horn.set_level(_id["lava"], _horn_t(power))
		_horn.set_level(_id["fire"], 1.0 if power > 0.995 else 0.0)


func _show_hurt() -> void:
	var k := ceilf(_hurt * 12.0) / 12.0
	_heart.set_level(_id["crack"], maxf(k, 0.75 if now["health"] < 0.26 else 0.0))
	_heart.set_state(0.0, 1.0 + k * 0.5, k * 0.12)


func _slots(slots: Array, team: String) -> void:
	for i in mini(slots.size(), _icons.size()):
		var s: Array = slots[i]
		var ic: SkillIcon = _icons[i][0]
		ic.set_skill(s[0], team)
		ic.show_as(s[1], s[2], s[3])
	var keys := slots.map(func(s): return [s[4], s[5]])
	if keys != now["slots"]:
		_note("slots", keys)
		_text.queue_redraw()


# ---- the words: the health number and the keys ----

func _write(t: String, at: Vector2, px: float, c: Color, align := 0.5, outline := 0.24) -> void:
	var fs := int(px)
	if fs < 1:   # (a window the size of a stamp, as the tests have: nothing to read, and the font errors on it)
		return
	var w := FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at - Vector2(w * align, 0)
	if outline > 0.0:
		_text.draw_string_outline(FONT, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(maxf(3.0, fs * outline)), Color(0.03, 0.02, 0.05, 0.9))
	_text.draw_string(FONT, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


# How much health is left, to be read without looking for it: what you have in big figures (gold over 100%, red when low),
# what a full heart is in smaller ones after it. It stands on the ground line of the gauges, in the free corner between the
# heart's tip and the tail, and is made smaller only if a long one (1000 / 1000) would come near the tail. (On a small window
# with the biggest text there is no such corner: then it is written across the foot of the heart.)
func health_number() -> Array:   # -> [[text, place, px, color], ...]
	var u := unit()
	var said: String = now["hp"]
	var have := said.get_slice("/", 0).strip_edges()
	var full := "/ " + said.get_slice("/", 1).strip_edges()
	var at := Vector2(_heart_pic.position.x + _heart_pic.size.x * 0.83, _text.size.y - 40.0 * u)
	var big := HP_BIG * u
	var small := HP_SMALL * u
	var wide := _wide(have, big) + big * 0.17 + _wide(full, small)
	var end := _tail_pic.position.x - 16.0 * u
	var room := end - at.x
	if room < 100.0 * u:
		at.x = _heart_pic.position.x + 6.0 * u
		room = minf(_heart_pic.position.x + _heart_pic.size.x, end) - at.x
	if wide > room:
		big *= room / wide
		small *= room / wide
	var c := Color(1.0, 0.95, 0.93)
	if now["health"] > 1.001:
		c = Color(1.0, 0.86, 0.36)
	elif now["health"] < 0.26:
		c = Color(1.0, 0.42, 0.34)
	return [[have, at, big, c], [full, at + Vector2(_wide(have, big) + big * 0.17, 0), small, c.lerp(Color(0.86, 0.8, 0.8), 0.45)]]


static func _wide(t: String, px: float) -> float:
	return FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x if px >= 1.0 else 0.0


func _draw_text() -> void:
	var u := unit()
	if now["team"] == "demon" and now["health"] >= 0.0 and now["hp"] != "":
		for w: Array in health_number():
			_write(w[0], w[1], w[2], w[3], 0.0, 0.2)
	var keys: Array = now["slots"]
	for i in keys.size():
		var pic: HudPicture = _icons[i][1]
		if keys[i][0] != "":
			_key(Vector2(pic.position.x + pic.size.x * 0.5, pic.position.y + pic.size.y + 21 * u), keys[i][0], keys[i][1])


# The key under a skill, whatever it is set to: a little key cap, or a mouse with that button lit. `held`: keep it down.
func _key(c: Vector2, code: String, held: bool) -> void:
	var u := unit()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.09, 0.88)
	sb.border_color = Color(1, 1, 1, 0.75)
	sb.set_border_width_all(int(maxf(1, 1.6 * u)))
	var small := maxf(13 * u, 10.0)
	if code in ["mouse:%d" % MOUSE_BUTTON_LEFT, "mouse:%d" % MOUSE_BUTTON_RIGHT, "mouse:%d" % MOUSE_BUTTON_MIDDLE]:
		if held:
			_write("hold", c + Vector2(-14 * u, 5 * u), small, Color(1, 1, 1, 0.9), 1.0)
			c.x += 6 * u
		sb.set_corner_radius_all(int(10 * u))
		_text.draw_style_box(sb, Rect2(c - Vector2(10, 14) * u, Vector2(20, 28) * u))
		var lit := StyleBoxFlat.new()
		lit.bg_color = Color(1.0, 0.86, 0.5)
		var line := Color(1, 1, 1, 0.75)
		if code == "mouse:%d" % MOUSE_BUTTON_MIDDLE:
			lit.set_corner_radius_all(int(2 * u))
			_text.draw_style_box(lit, Rect2(c + Vector2(-2.5, -10) * u, Vector2(5, 8) * u))
			return
		var right := code == "mouse:%d" % MOUSE_BUTTON_RIGHT
		if right:
			lit.corner_radius_top_right = int(8 * u)
		else:
			lit.corner_radius_top_left = int(8 * u)
		_text.draw_style_box(lit, Rect2(c + Vector2(1.0 if right else -8.0, -12) * u, Vector2(7, 10) * u))
		_text.draw_line(c + Vector2(0, -12) * u, c + Vector2(0, -2) * u, line, 1.4 * u, true)
		_text.draw_line(c + Vector2(-9, -2) * u, c + Vector2(9, -2) * u, line, 1.4 * u, true)
		return
	var t: String = ("hold " if held else "") + Keybinds.text_for(code)
	var fs := 17.0 * u if t.length() < 4 else maxf(13.0 * u, 10.0)
	var room := 84.0 * u
	var w := FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	if w > room:
		fs = maxf(fs * room / w, 7.0)
		w = FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	w = maxf(w + 12 * u, 27 * u)
	sb.set_corner_radius_all(int(6 * u))
	sb.border_width_bottom = int(3.4 * u)
	_text.draw_style_box(sb, Rect2(c - Vector2(w * 0.5, 13.5 * u), Vector2(w, 27 * u)))
	_write(t, c + Vector2(0, fs * 0.31), fs, Color.WHITE, 0.5, 0.0)


# How far along a line (0..1) a point lies: [place, direction].
static func on_path(line: PackedVector2Array, t: float) -> Array:
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	var want := total * t
	for i in range(1, line.size()):
		var d := line[i].distance_to(line[i - 1])
		if want <= d or i == line.size() - 1:
			return [line[i - 1].lerp(line[i], clampf(want / maxf(d, 0.001), 0, 1)), (line[i] - line[i - 1]).normalized()]
		want -= d
	return [line[0], Vector2.RIGHT]


# ---- the pictures ----

func _build_heart() -> void:
	_heart = Relief.new()
	_heart.view = Rect2(0, 0, 200, 210)
	_heart_pic = _part("demon", _heart, Vector2(0, 1), Vector2(34, -246), Vector2(190, 199.5))
	var h := _heart
	var shape := "M100 190 C66 160 24 130 24 86 C24 54 48 38 70 40 C86 41 96 52 100 64 C104 52 114 41 130 40 C152 38 176 54 176 86 C176 130 134 160 100 190 Z"
	_id["over"] = h.poly(shape, {"c1": Color(0, 0, 0, 0), "l1": Color(1, 0.8, 0.3, 0), "mat": Relief.FLAT, "fill": Relief.FILL_ALL, "reach": 22.0, "glow": Color(1.0, 0.82, 0.3, 0.95)})
	# horns behind the lobes
	for m in [false, true]:
		h.xf = Transform2D(0, Vector2(-1 if m else 1, 1), 0, Vector2(200 if m else 0, 0))
		h.stroke("M52 58 C34 46 28 28 38 10", [13, 10, 6, 1], {"c1": Color(0.92, 0.82, 0.66), "c2": Color(0.5, 0.34, 0.26), "mat": Relief.BONE, "pat": Relief.RIDGES, "wave": 7.0, "line": 3.0, "reach": 12.0, "glow": SHADOW})
	h.xf = Transform2D.IDENTITY
	h.poly(shape, {"c1": IRON, "c2": IRON2, "mat": Relief.METAL, "bevel": 7.0, "line": 3.0, "reach": 16.0, "glow": SHADOW})
	h.xf = Transform2D(0, Vector2(0.885, 0.885), 0, Vector2(11.5, 13))
	_id["blood"] = h.poly(shape, {"c1": Color(0.2, 0.05, 0.08), "c2": Color(0.1, 0.02, 0.045), "l1": Color(1.0, 0.16, 0.26), "l2": Color(0.62, 0.0, 0.1), "mat": Relief.GLASS, "bevel": 30.0, "fill": Relief.FILL_UP, "wave": 1.7, "line": 2.0})
	h.xf = Transform2D.IDENTITY
	h.stroke("M100 74 C88 92 96 110 80 128 M88 100 C74 98 66 104 56 98 M112 84 C124 98 118 118 134 128 M121 104 C136 104 142 96 152 100", [1.2, 2.6, 0.6], {"c1": Color(0.4, 0.0, 0.06, 0.55), "mat": Relief.FLAT}, 6)
	h.stroke("M48 74 C50 62 60 56 72 57", [1.0, 5.0, 1.5], {"c1": Color(1, 0.92, 0.92, 0.75), "mat": Relief.FLAT})
	_id["crack"] = h.stroke("M118 48 L106 74 L122 92 L98 116 L112 134 L100 158 M106 74 L84 84 L72 78 M98 116 L74 124 L66 138 M122 92 L142 98", [2.6, 0.8], {"c1": Color(0, 0, 0, 0), "l1": Color(1.0, 0.95, 0.8), "mat": Relief.FLAT, "fill": Relief.FILL_ALL, "reach": 9.0, "glow": Color(1.0, 0.3, 0.2, 1.0)}, 1)
	# iron thorns wound round it
	h.stroke("M20 108 C60 96 108 122 172 100", [2, 4.6, 4.6, 2], {"c1": IRON, "c2": IRON2, "mat": Relief.METAL, "line": 2.0})
	h.stroke("M42 146 C74 128 112 158 152 134", [2, 4.2, 4.2, 2], {"c1": IRON, "c2": IRON2, "mat": Relief.METAL, "line": 2.0})
	h.poly("M50 103 L58 88 L62 105 Z M88 109 L94 126 L99 111 Z M126 111 L136 95 L139 110 Z M76 140 L82 126 L88 143 Z M110 147 L120 161 L122 146 Z", {"c1": Color(0.72, 0.68, 0.7), "c2": IRON2, "mat": Relief.METAL, "bevel": 4.0, "line": 1.8}, 1)


# (`costs`: the prices of the chosen skills, 0..1 of a full horn: an iron band at each)
func _build_horn(costs: Array) -> void:
	_costs = costs
	if _horn == null:
		_horn = Relief.new()
		_horn.view = Rect2(0, -14, 260, 292)
		_horn_pic = _part("demon", _horn, Vector2(1, 1), Vector2(-446, -270), Vector2(226, 253.8))
	var h := _horn
	h.clear()
	_id["fire"] = h.poly("M126 34 C114 28 112 16 120 4 C122 12 128 12 131 6 C133 -1 141 -4 148 -6 C144 2 146 8 152 8 C158 14 152 28 142 34 C136 38 131 37 126 34 Z", {"c1": Color(0, 0, 0, 0), "l1": Color(1.0, 0.9, 0.4), "l2": Color(1.0, 0.4, 0.08), "mat": Relief.GLOW, "bevel": 9.0, "fill": Relief.FILL_ALL, "reach": 16.0, "glow": Color(1.0, 0.45, 0.08, 0.9)})
	_id["lava"] = h.stroke(HORN, [38, 37, 34, 30, 25, 19, 12, 3], {"c1": Color(0.36, 0.27, 0.26), "c2": Color(0.17, 0.1, 0.11), "l1": Color(1.0, 0.62, 0.12), "l2": Color(1.0, 0.36, 0.04), "mat": Relief.BONE, "pat": Relief.RIDGES, "wave": 13.0, "fill": Relief.FILL_ALONG, "line": 3.5, "reach": 20.0, "glow": Color(1.0, 0.42, 0.05, 0.75)}, 20)
	var line: PackedVector2Array = Relief.trace(HORN, 20)[0]
	# a band of iron at the price of each chosen skill
	var radii := [38, 37, 34, 30, 25, 19, 12, 3]
	for cost: float in costs:
		if cost > 0.0 and cost < 0.97:
			var t := _horn_t(cost)
			var at := on_path(line, t)
			var f := t * (radii.size() - 1)
			var r: float = lerpf(radii[int(f)], radii[mini(int(f) + 1, 7)], f - int(f)) + 3.0
			var n: Vector2 = at[1].orthogonal()
			var l := PackedVector2Array()
			for i in 9:
				var k := i / 4.0 - 1.0
				l.append(at[0] + n * r * k + at[1] * 6.0 * (1.0 - k * k))
			h.stroke([l], [3.6, 5.0, 3.6], {"c1": Color(0.85, 0.8, 0.82), "c2": IRON2, "mat": Relief.METAL, "line": 2.0})
	# the iron cap
	h.poly("M184 176 L228 172 C240 200 242 238 234 268 L188 266 C178 238 176 206 184 176 Z", {"c1": IRON, "c2": IRON2, "mat": Relief.METAL, "bevel": 9.0, "line": 3.0, "reach": 12.0, "glow": SHADOW}, 8)
	h.poly([Relief.ring(Vector2(210, 221), 13, 19, 24)], {"c1": Color(0.3, 0.05, 0.04), "l1": Color(1.0, 0.7, 0.2), "mat": Relief.GLASS, "bevel": 8.0, "line": 3.0, "fill": Relief.FILL_ALL, "level": 1.0, "reach": 8.0, "glow": Color(1.0, 0.45, 0.05, 0.7)})
	h.poly("M188 178 L196 158 L204 177 Z M208 176 L218 154 L225 175 Z", {"c1": IRON, "c2": IRON2, "mat": Relief.METAL, "bevel": 4.0, "line": 2.0}, 1)


# (the iron cap hides the first bit of the horn: empty is where it comes out)
static func _horn_t(v: float) -> float:
	return 0.115 + 0.885 * v if v > 0.001 else 0.0


func _build_tail(tired: bool) -> void:
	var h := _tail
	h.clear()
	var line := "M22 44 C60 86 104 82 146 54 C196 20 236 22 276 48 C302 66 326 66 352 50" if not tired else "M22 44 C50 80 104 80 156 74 C206 66 250 78 296 76 C318 75 334 74 350 70"
	var cold := {"c1": Color(0.2, 0.3, 0.32), "c2": Color(0.07, 0.12, 0.15)} if not tired else {"c1": Color(0.45, 0.2, 0.2), "c2": Color(0.18, 0.06, 0.08)}
	var hot := {"l1": TEAL, "l2": TEAL2} if not tired else {"l1": Color(0.8, 0.36, 0.3), "l2": Color(0.5, 0.14, 0.14)}
	var glow := Color(0.1, 0.95, 0.75, 0.6) if not tired else Color(0, 0, 0, 0)
	_id["tail"] = h.stroke(line, [15, 12, 9.5, 7.5, 6.2, 5.2], {"mat": Relief.MATTE, "pat": Relief.SCALES, "fill": Relief.FILL_ALONG, "line": 3.0, "reach": 13.0, "glow": glow}.merged(cold).merged(hot), 14)
	var tip: Array = [Vector2(352, 50), -0.42] if not tired else [Vector2(350, 70), 0.16]
	h.xf = Transform2D(tip[1], tip[0])
	_id["tip"] = h.poly("M0 0 C2 -8 0 -16 -8 -23 C14 -22 34 -14 48 0 C34 14 14 22 -8 23 C0 16 2 8 0 0 Z", {"mat": Relief.MATTE, "bevel": 9.0, "fill": Relief.FILL_ALL, "line": 3.0, "reach": 13.0, "glow": glow}.merged(cold).merged(hot))
	h.xf = Transform2D.IDENTITY
	h.poly("M4 24 C16 18 32 20 38 30 C42 46 36 62 24 66 C10 66 0 58 2 44 Z", {"c1": IRON, "c2": IRON2, "mat": Relief.METAL, "bevel": 7.0, "line": 3.0})
	h.poly("M12 21 L18 6 L25 20 Z M31 26 L42 14 L39 32 Z", {"c1": IRON, "c2": IRON2, "mat": Relief.METAL, "bevel": 4.0, "line": 2.0}, 1)


func _build_vial() -> void:
	_vial = Relief.new()
	_vial.view = Rect2(0, 0, 250, 270)
	_vial_pic = _part("angel", _vial, Vector2(1, 1), Vector2(-440 - MELEE_ROOM, -266), Vector2(222, 240))
	var h := _vial
	for m in [false, true]:
		h.xf = Transform2D(0.1 if m else -0.1, Vector2(-1.75 if m else 1.75, 1.75), 0, Vector2(103 if m else 147, 116))
		h.poly(SkillIcon.WING, {"c1": Color(1, 0.99, 0.94), "c2": Color(0.78, 0.74, 0.7), "bevel": 6.0, "line": 3.0, "pat": Relief.BARBS, "reach": 10.0, "glow": Color(0, 0, 0, 0.35)})
	h.xf = Transform2D.IDENTITY
	var bulb := "M110 78 L140 78 L141 100 C176 108 196 138 192 172 C188 212 160 238 125 238 C90 238 62 212 58 172 C54 138 74 108 109 100 Z"
	h.poly(bulb, {"c1": Color(1.0, 0.84, 0.42), "c2": Color(0.72, 0.44, 0.14), "mat": Relief.METAL, "bevel": 5.0, "line": 3.0, "reach": 16.0, "glow": Color(0, 0, 0, 0.45)})
	_id["light"] = h.poly(Relief.ring(Vector2(125, 170), 60.5, 60.5, 48), {"c1": Color(0.22, 0.27, 0.42), "c2": Color(0.1, 0.12, 0.24), "l1": Color(1.0, 0.95, 0.6), "l2": Color(1.0, 0.68, 0.14), "mat": Relief.GLASS, "bevel": 50.0, "pat": Relief.LIGHT, "fill": Relief.FILL_UP, "wave": 1.8, "line": 2.0, "reach": 26.0, "glow": Color(1.0, 0.8, 0.25, 0.5)})
	# ten marks: ten blessings
	var marks := []
	for i in range(1, 10):
		var y := 234.0 - i * 15.4
		var half := sqrt(maxf(0.0, 1.0 - pow((y - 170.0) / 70.0, 2.0))) * 66.0
		if y > 104.0:
			marks.append(PackedVector2Array([Vector2(125 + half - (22 if i == 5 else 14), y), Vector2(125 + half - 5, y)]))
	h.stroke(marks, 1.7, {"c1": Color(0.45, 0.25, 0.08, 0.85), "mat": Relief.FLAT})
	h.stroke("M74 158 C76 138 88 124 104 118", [1.5, 6.0, 2.0], {"c1": Color(1, 1, 1, 0.75), "mat": Relief.FLAT})
	h.poly("M104 84 L146 84 L143 100 L107 100 Z", {"c1": Color(1.0, 0.85, 0.42), "c2": Color(0.75, 0.46, 0.14), "mat": Relief.METAL, "bevel": 4.0, "line": 2.6}, 1)
	h.poly("M112 78 L138 78 L134 60 C134 52 116 52 116 60 Z", {"c1": Color(1.0, 0.88, 0.5), "c2": Color(0.75, 0.46, 0.14), "mat": Relief.METAL, "bevel": 6.0, "line": 2.6})
	_id["halo"] = h.stroke([Relief.ring(Vector2(125, 34), 40, 12, 40, 0.0, TAU - 0.001)], 5.0, {"c1": Color(0.62, 0.52, 0.36), "l1": Color(1.0, 0.9, 0.5), "l2": Color(1.0, 0.78, 0.3), "mat": Relief.METAL, "fill": Relief.FILL_ALL, "line": 2.6, "reach": 16.0, "glow": Color(1.0, 0.85, 0.35, 0.8)})
	h.poly("M88 232 C98 244 152 244 162 232 L170 250 C150 262 100 262 80 250 Z", {"c1": Color(1.0, 0.85, 0.42), "c2": Color(0.7, 0.42, 0.12), "mat": Relief.METAL, "bevel": 6.0, "line": 2.6})


func _build_feather(tired: bool) -> void:
	var h := _feather
	h.clear()
	var cold := {"c1": Color(0.4, 0.46, 0.58), "c2": Color(0.2, 0.24, 0.36)} if not tired else {"c1": Color(0.5, 0.36, 0.36), "c2": Color(0.26, 0.16, 0.2)}
	var hot := {"l1": Color(0.86, 0.97, 1.0), "l2": Color(0.26, 0.66, 1.0)} if not tired else {"l1": Color(0.85, 0.5, 0.44), "l2": Color(0.55, 0.24, 0.24)}
	var glow := Color(0.4, 0.8, 1.0, 0.55) if not tired else Color(0, 0, 0, 0)
	if tired:
		h.xf = Transform2D(0.07, Vector2(1, 0.92), 0.0, Vector2(2, -4))
	var vane := "M96 58 C120 36 150 24 190 18 L186 28 L206 14 C250 6 300 6 338 14 L330 23 L352 17 C380 24 398 32 412 44 C392 54 372 60 350 63 L340 55 L342 65 C300 76 262 80 224 78 L216 68 L212 78 C166 76 126 70 96 58 Z"
	if tired:
		vane = "M96 58 C120 36 150 24 184 20 L178 36 L204 16 C230 8 262 10 280 14 L272 32 L300 14 C320 14 330 18 344 22 L332 36 L356 27 C384 32 398 38 408 50 C392 56 372 62 356 64 L336 50 L342 67 C320 74 300 76 284 76 L270 58 L268 79 C250 80 236 80 222 78 L208 62 L206 78 C166 76 126 70 96 58 Z"
	_id["vane"] = h.poly(vane, {"mat": Relief.MATTE, "pat": Relief.BARBS, "bevel": 15.0, "fill": Relief.FILL_RIGHT, "wave": 0.25, "line": 3.0, "reach": 14.0, "glow": glow}.merged(cold).merged(hot))
	h.stroke("M8 74 C70 62 150 48 220 45 C290 42 350 42 396 44", [2.0, 5.0, 4.0, 3.0, 1.0], {"c1": Color(1.0, 0.95, 0.82), "c2": Color(0.8, 0.66, 0.46), "mat": Relief.BONE, "line": 1.8}, 9)
	h.stroke("M70 54 L78 70 M80 52 L88 68", 3.4, {"c1": Color(1.0, 0.84, 0.4), "c2": Color(0.75, 0.46, 0.14), "mat": Relief.METAL, "line": 2.0}, 1)
	h.xf = Transform2D.IDENTITY
