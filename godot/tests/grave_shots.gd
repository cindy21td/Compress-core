## Score-screen captures with grave marks (design check and AX pre-flight; not
## in the export). Seeds nine earlier run ends, plays a short run, dies, and
## saves the score screen per style and locale.
##   Godot --path . --resolution 1280x591 res://tests/grave_shots.tscn -- <dir> [seed] [tag]
## (1280x591 is a 19.5:9 phone, 1280x720 a 16:9 one.)
extends Node

var main: Node2D
var dir := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0] if args.size() > 0 else OS.get_user_data_dir()
	seed(int(args[1]) if args.size() > 1 else 1205)
	Assets.set_graves([[120, "wizard"], [80, "knight"], [210, "wizard"], [95, "wizard"], [300, "pig"],
		[150, "wizard"], [64, "knight"], [410, "devourer"], [133, "wizard"]])
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	main._start_run()
	main.coach.jump_taught = true
	main.coach.double_taught = true
	main.coach.summoner_taught = true
	main.coach.fire_taught = true
	var w: GameWorld = main.world
	var t := 0.0
	while not w.is_game_over() and t < 120.0:
		if t < 14.0:
			for e in w.scroller.enemies:
				if e.is_visible and e.alive and e.position.x > 32 and e.position.x < 58 and not w.hero.jumped:
					main._touch_down(Vector2(-1, -1))
					main._touch_up(Vector2(-1, -1))
		await _wait(0.05)
		t += 0.05
	await _wait(2.2)
	print("died at %d m, graves %s, line '%s'" % [w.get_distance(), str(main.graves), main._grave_line()])
	var tag: String = args[2] if args.size() > 2 else ""
	print("grave card %s (frame %s)" % [str(main.grave_card_rect), str(get_viewport().get_visible_rect().size)])
	for loc in ["en", "de", "fr", "ja"]:
		TranslationServer.set_locale(loc)
		main._layout_game_over()
		await _wait(0.1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("grave_%s%s.png" % [tag, loc]))
	TranslationServer.set_locale("en")
	get_tree().quit()


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout
