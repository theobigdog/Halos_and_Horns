# Scratch tool: the wardrobe on its own, drawn off screen, every tab in turn (tools/previews/_s_wr<tab>.png).
#   tools/render_hidden.ps1 -s res://tools/_wardrobe_view.gd '--' --team=demon --tabs=0,1,6
extends SceneTree


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var C = load("res://scripts/characters.gd")
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 1000)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.35, 0.45, 0.6)
	bg.size = Vector2(1600, 1000)
	vp.add_child(bg)
	var w = load("res://scripts/wardrobe.gd").new()
	vp.add_child(w)
	var team: String = args.get("team", "demon")
	var presets := [{"name": "Look 1", "team": team, "outfit": C.default_outfit(team)}]
	w.team = team
	w.open({"angel": C.default_outfit("angel"), "demon": C.default_outfit("demon")}, presets)
	for t in str(args.get("tabs", "0,1,6")).split(","):
		w._tabs.current_tab = int(t)
		for f in 150:
			await process_frame
		if args.has("wait"):   # (live cards, the blessings: real seconds, not frames)
			await create_timer(float(args["wait"])).timeout
		vp.get_texture().get_image().save_png("res://tools/previews/_s_wr%s.png" % t)
	quit()
