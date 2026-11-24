extends SceneTree
## F0 UI視覚確認。出力: SHOT_DIR/prefix_*.png
const Cast = preload("res://scripts/data/cast.gd")
const Cal = preload("res://scripts/data/calendar.gd")
var main: Control
var out_dir := "/tmp/shots_f0"
var prefix := "f0"

func _initialize() -> void:
	if OS.get_environment("SHOT_DIR") != "":
		out_dir = OS.get_environment("SHOT_DIR")
	if OS.get_environment("SHOT_PREFIX") != "":
		prefix = OS.get_environment("SHOT_PREFIX")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	_run.call_deferred()

func _shot(id: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [out_dir, prefix, id])
	print("saved ", prefix, "_", id)

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _run() -> void:
	await _wait(1.2)
	var g: Node = main.game
	g.new_game(4242)
	main.save.set_setting("auto_wait", 0.12)
	main.save.set_setting("text_speed", 2.2)
	main.show_title()
	await _wait(1.0)
	await _shot("title")

	g.day = Cal.day_of(4, 25)
	g.slot = "main1"
	g.seen["com_01"] = 0
	g.seen["com_02"] = Cal.day_of(4, 19)
	g.seen["yui_c1"] = Cal.day_of(4, 24)
	g.heroines.yui.bond = 34.0
	g.heroines.yui.trust = 30.0
	g.heroines.sakura.bond = 48.0
	g.heroines.akane.bond = 42.0
	g.heroines.fuko.bond = 38.0

	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub._school_filter = "shiokaze"
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.8)
	await _shot("hub_shiokaze")

	var hub2: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub2._school_filter = "yunagi"
	hub2.setup(main, {})
	main.set_screen(hub2)
	await _wait(0.8)
	await _shot("hub_yunagi")

	main.open_screen("res://scripts/ui/profile_screen.gd", {})
	await _wait(0.8)
	await _shot("profile_directory")
	main.close_all_overlays()
	await _wait(0.2)

	main.open_screen("res://scripts/ui/profile_screen.gd", {"id": "yui"})
	await _wait(0.8)
	await _shot("profile_yui")
	main.close_all_overlays()
	await _wait(0.2)

	main.open_screen("res://scripts/ui/profile_screen.gd", {"id": "suzu"})
	await _wait(0.8)
	await _shot("profile_suzu")
	main.close_all_overlays()
	await _wait(0.2)

	for hid: String in Cast.HEROINES:
		for suf: String in ["r", "f", "d"]:
			main.save.unlock_cg("cg_%s_%s" % [hid, suf])
	main.open_screen("res://scripts/ui/gallery_screen.gd", {})
	await _wait(0.8)
	await _shot("gallery_cg")
	main.close_all_overlays()
	await _wait(0.2)

	main.open_screen("res://scripts/ui/gallery_screen.gd", {})
	await _wait(0.5)
	var gal: Control = main.overlay_layer.get_child(0) if main.overlay_layer.get_child_count() > 0 else null
	if gal != null and gal.has_method("refresh_content"):
		gal.tab = 1
		gal.refresh_content()
	await _wait(0.6)
	await _shot("gallery_endings")
	print("F0 CAPTURE DONE")
	quit(0)
