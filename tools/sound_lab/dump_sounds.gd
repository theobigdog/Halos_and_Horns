# Every sound the game makes in code, written to WAV files so it can be measured and heard outside the game.
# Nothing is played.
#   godot --headless --path . -s res://tools/sound_lab/dump_sounds.gd -- <out folder>
# Writes <out>/<group>__<name>.wav and <out>/sounds.json: [{id, group, name, seconds, rate, loop, made}].
extends SceneTree

const Sfx = preload("res://scripts/sfx.gd")

var _out := ""
var _list := []


func _init() -> void:
	seed(20261224)   # (sfx.gd's tone() and voice() draw their noise from the shared generator)
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	for n in Sfx.GAME:
		_put("round", n, Sfx.make(n), "sfx.gd")
	for role in ["angel", "demon"]:
		var T: GDScript = load("res://scripts/%s_taunts.gd" % role)
		for k in T.TAUNTS:
			_put("taunt_" + role, k, T.make(k), role + "_taunts.gd")
		_put("taunt_" + role, "signature", T.make("signature"), role + "_taunts.gd")
	var F := load("res://scripts/fire_sounds.gd")
	_put("skill", "fire_whoosh", F.whoosh(), "fire_sounds.gd")
	_put("skill", "fire_ignite", F.ignite(), "fire_sounds.gd")
	_put("skill", "fire_burn", F.burn(), "fire_sounds.gd")
	var St := load("res://scripts/stomp_sounds.gd")
	for level in St.LEVELS:
		_put("skill", "stomp_%d" % level, St.landing(float(level) / (St.LEVELS - 1)), "stomp_sounds.gd")
	var V := load("res://scripts/vacuum_sounds.gd")
	_put("skill", "vacuum_open", V.open(), "vacuum_sounds.gd")
	_put("skill", "vacuum_suck", V.suck_loop(), "vacuum_sounds.gd")
	_put("skill", "vacuum_caught", V.caught_loop(), "vacuum_sounds.gd")
	_put("skill", "vacuum_close", V.close(), "vacuum_sounds.gd")
	var Fly: Array = load("res://scripts/fly_sound.gd").streams()
	_put("skill", "fly_loop", Fly[0], "fly_sound.gd")
	_put("skill", "fly_burst", Fly[1], "fly_sound.gd")
	_put("skill", "word", load("res://scripts/skill_fx.gd")._make_word(), "skill_fx.gd")
	_put("skill", "smite", load("res://scripts/fx_warmup.gd")._make_smite_bell(), "fx_warmup.gd")
	var N := load("res://scripts/neutralize_fx.gd")
	_put("skill", "neutralize_cast", N._make_cast(), "neutralize_fx.gd")
	_put("skill", "neutralize_quench", N._make_quench(), "neutralize_fx.gd")
	# (cherub.gd makes these two as it stands up)
	_put("skill", "cherub_alarm", Sfx.voice([[784, 784, 0.09, 1.0, 0.02], [988, 988, 0.09, 1.0, 0.02], [1175, 1175, 0.22, 1.0, 0.0]], 0.24, 0.0, 0.03, 0.03), "cherub.gd")
	_put("skill", "cherub_toot", Sfx.voice([[587, 587, 0.1, 0.7, 0.05], [784, 784, 0.16, 0.7, 0.0]], 0.13, 0.0, 0.02, 0.025), "cherub.gd")
	var B := load("res://scripts/blessing_sounds.gd")
	for k in load("res://scripts/blessings.gd").names() + ["sara_pixie", "book", "vacuum"]:
		var g := "skill" if k in ["book", "vacuum"] else "blessing"
		_put(g, "throw_" + k, B.throw(k), "blessing_sounds.gd")
		_put(g, "impact_" + k, B.impact(k), "blessing_sounds.gd")
	var P := load("res://scripts/prop_anim_sounds.gd")
	var src := FileAccess.get_file_as_string("res://scripts/prop_anim_sounds.gd")
	var names := []
	var re := RegEx.create_from_string("\"([a-z][a-z0-9_]*)\"(?=[^\\n]*: ?\\n?\\s*buf =)|\"(t_[a-z]+)\"")
	for m in re.search_all(src):
		var nm := m.get_string(1) if m.get_string(1) != "" else m.get_string(2)
		if not nm in names:
			names.append(nm)
	for nm in load("res://scripts/pool_sounds.gd").ALL:
		if not nm in names:
			names.append(nm)
	for nm in names:
		_put("prop", nm, P.get_sound(nm), "pool_sounds.gd" if nm.begins_with("p_") else "prop_anim_sounds.gd")
	var D := load("res://scripts/door_leaf.gd")
	for k in ["wood", "iron"]:
		_put("world", "door_%s_open" % k, D._make_sound(k, true), "door_leaf.gd")
		_put("world", "door_%s_shut" % k, D._make_sound(k, false), "door_leaf.gd")
	var T2 := load("res://scripts/power_triggers.gd")
	for nm in T2.SOUNDS:
		_put("world", "switch_" + nm, T2._make_sound(nm), "power_triggers.gd")
	_put("world", "portal", load("res://scripts/portal.gd").sound(), "portal.gd")
	_put("world", "window_breaks", load("res://scripts/main.gd").glass_sound(), "main.gd")
	_put("world", "chapel_bell", load("res://scripts/chapel_bell.gd").make_sound(), "chapel_bell.gd")
	_put("world", "leaves", load("res://scripts/brush.gd").rustle_sound(), "brush.gd")
	_put("world", "waterfall", load("res://scripts/waterfall.gd")._rush(false), "waterfall.gd")
	_put("world", "lavafall", load("res://scripts/waterfall.gd")._rush(true), "waterfall.gd")
	_put("world", "prop_knock", Sfx.voice([[120, 70, 0.07, 1.0, 0.0]], 0.35, 0.6, 0.02, 0.0), "knock.gd")
	_put("world", "shrine_chime", Sfx.voice([[1047, 1047, 0.25, 0.8, 0.0], [1319, 1319, 0.25, 0.7, 0.0], [1568, 1568, 0.6, 0.6, 0.0]], 0.18, 0.0, 0.01, 0.01), "shrine.gd")
	_put("world", "school_twang", Sfx.tone([[392.0, 0.5], [784.0, 0.15]], 0.3, 0.07, 0.004, 3.0, 0.35, 0.92), "angel_school_fliers.gd")
	_put("world", "school_toot", Sfx.tone([[523.0, 0.45], [1046.0, 0.2], [1569.0, 0.08]], 0.32, 0.06, 0.03, 6.0, 0.15, 1.04), "angel_school_fliers.gd")
	_put("world", "school_ting", Sfx.tone([[1318.0, 0.45], [1975.0, 0.2]], 0.45, 0.05, 0.006, 4.0), "angel_school_fliers.gd")
	_put("world", "school_zap", load("res://scripts/angel_school_fliers.gd")._make_zap(), "angel_school_fliers.gd")
	_put("world", "school_swarm", load("res://scripts/demon_school_swarm.gd")._make_whoosh(), "demon_school_swarm.gd")
	var W: Node = load("res://scripts/waiting_game.gd").new()
	W._make_sounds()
	for nm in W._sounds:
		_put("minigame", nm, W._sounds[nm], "waiting_game.gd")
	W.free()
	var f := FileAccess.open(_out + "/sounds.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_list, " "))
	f.close()
	print("%d sounds" % _list.size())
	quit()


func _put(group: String, nm: String, wav: AudioStreamWAV, made: String) -> void:
	var id := "%s__%s" % [group, nm]
	if wav == null or wav.data.size() < 4:
		print("EMPTY ", id)
		return
	wav.save_to_wav("%s/%s.wav" % [_out, id])
	_list.append({"id": id, "group": group, "name": nm, "seconds": snappedf(wav.get_length(), 0.001), "rate": wav.mix_rate,
			"loop": wav.loop_mode != AudioStreamWAV.LOOP_DISABLED, "made": made})
