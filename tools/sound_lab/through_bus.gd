# Sounds as the player hears them: played through the game's own effects channels (sfx.gd: the engine's low-pass and room) and recorded.
# Nothing reaches the speakers: headless Godot has no sound device, and every channel is muted after its recorder.
#   godot --headless --path . -s res://tools/sound_lab/through_bus.gd -- <jobs.json>
# jobs.json: [{"in": "a.wav" or ".ogg", "out": "b.wav", "bus": "SFX" / "SFX bright" / "Voice", "seconds": 3.2, "loop": false, "pitch": 1.0}, ...]
# A job with "away" (meters) is heard from that far off, as the game's own 3D players do it: "db", "unit" and "far" are the player's volume_db,
# unit_size and max_distance (the engine dulls what is quiet or far as well).
# Forty at a time, so 400 sounds take about a minute.
extends SceneTree

const Sfx = preload("res://scripts/sfx.gd")
const AT_ONCE := 40

var _jobs: Array = []


func _init() -> void:
	_jobs = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	_jobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["seconds"]) < float(b["seconds"]))
	_run.call_deferred()


func _run() -> void:
	root.audio_listener_enable_3d = true
	var ear := Camera3D.new()   # (3D players are heard only where a camera is)
	root.add_child(ear)
	ear.make_current()
	var base := AudioServer.bus_count
	for i in AT_ONCE:
		AudioServer.add_bus()
		AudioServer.set_bus_name(base + i, "lab %d" % i)
	for from in range(0, _jobs.size(), AT_ONCE):
		var part: Array = _jobs.slice(from, from + AT_ONCE)
		var players := []
		var longest := 0.0
		for i in part.size():
			var j: Dictionary = part[i]
			var idx := base + i
			while AudioServer.get_bus_effect_count(idx) > 0:
				AudioServer.remove_bus_effect(idx, 0)
			if j["bus"] != Sfx.VOICE_BUS:
				Sfx._add_effects(idx)   # (the low-pass and the room...)
				if j["bus"] == Sfx.BRIGHT_BUS:
					AudioServer.remove_bus_effect(idx, 0)   # (...or the room alone)
			var rec := AudioEffectRecord.new()
			AudioServer.add_bus_effect(idx, rec)
			var hush := AudioEffectAmplify.new()
			hush.volume_db = -80.0
			AudioServer.add_bus_effect(idx, hush)
			var p: Node = AudioStreamPlayer3D.new() if j.has("away") else AudioStreamPlayer.new()
			var s: AudioStream
			if String(j["in"]).ends_with(".ogg"):
				s = AudioStreamOggVorbis.load_from_file(j["in"])
				(s as AudioStreamOggVorbis).loop = bool(j.get("loop", false))
			else:
				s = AudioStreamWAV.load_from_file(j["in"])
				if bool(j.get("loop", false)):
					var w := s as AudioStreamWAV
					w.loop_mode = AudioStreamWAV.LOOP_FORWARD
					w.loop_begin = 0
					w.loop_end = roundi(w.get_length() * w.mix_rate)
			p.stream = s
			p.bus = "lab %d" % i
			p.pitch_scale = float(j.get("pitch", 1.0))
			root.add_child(p)
			if j.has("away"):
				(p as AudioStreamPlayer3D).position = Vector3(0, 0, -float(j["away"]))
				p.unit_size = float(j["unit"])
				p.max_distance = float(j["far"])
				p.volume_db = float(j["db"])
			players.append([p, rec, j])
			longest = maxf(longest, float(j["seconds"]))
		await create_timer(0.1).timeout
		for x in players:
			(x[1] as AudioEffectRecord).set_recording_active(true)
		for x in players:
			x[0].play()
		await create_timer(longest + 0.25).timeout
		for x in players:
			(x[1] as AudioEffectRecord).set_recording_active(false)
			var got: AudioStreamWAV = (x[1] as AudioEffectRecord).get_recording()
			if got == null:
				print("NOTHING RECORDED ", x[2]["out"])
			else:
				got.save_to_wav(x[2]["out"])
			x[0].stop()
			x[0].queue_free()
		print("%d of %d" % [mini(from + AT_ONCE, _jobs.size()), _jobs.size()])
	quit()
