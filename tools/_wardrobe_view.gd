# Scratch tool: the wardrobe on its own, drawn off screen, every tab in turn (tools/previews/_s_wr<tab>.png, or
# <out><team>_<tab>.png with --out=; --team=both draws each team's).
#   tools/render_hidden.ps1 -s res://tools/_wardrobe_view.gd '--' --team=demon --tabs=0,1,6 [--out=_ag_x_]   (--counts: as if you had 1 to 3 of some pieces)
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
	if args.has("counts"):   # (in memory: a tool's run never touches anybody's progress)
		var U = load("res://scripts/unlocks.gd")
		var P = load("res://scripts/progress.gd")
		P.reset_memory()
		var i := 0
		for it in U.every_item():
			i += 1
			if i % 3 != 0:
				U.grant([it["id"]], false)
				P.data()["copies"][it["id"]] = 1 + (i % 7) / 3
	var w = load("res://scripts/wardrobe.gd").new()
	w.position = Vector2(60, 60)
	vp.add_child(w)
	var teams: Array = ["angel", "demon"] if args.get("team", "demon") == "both" else [args.get("team", "demon")]
	for team in teams:
		var presets := [{"name": "Look 1", "team": team, "outfit": C.default_outfit(team)}]
		w.team = team
		w.open({"angel": C.default_outfit("angel"), "demon": C.default_outfit("demon")}, presets)
		for t in str(args.get("tabs", "0,1,6")).split(","):
			w._tabs.current_tab = int(t)
			for f in 150:
				await process_frame
			if args.has("wait"):   # (live cards, the blessings: real seconds, not frames)
				await create_timer(float(args["wait"])).timeout
			var out := "res://tools/previews/_s_wr%s.png" % t
			if args.has("out"):
				out = "res://tools/previews/%s%s_%s.png" % [args["out"], team, t]
			vp.get_texture().get_image().save_png(out)
	if args.has("standin"):   # (a stock look clicked before its body is built: its picture stands in the preview)
		load("res://scripts/body_builder.gd").sync = false
		w._tabs.current_tab = 6
		for f in 10:
			await process_frame
		for c in w._grids["looks"].get_children():
			if c is Button and str(c.tooltip_text).ends_with(str(args["standin"])):
				c.pressed.emit()
				break
		for f in 5:
			await process_frame
		vp.get_texture().get_image().save_png("res://tools/previews/%sstandin.png" % args.get("out", "_s_wr"))
		load("res://scripts/body_builder.gd").stop()
	quit()
