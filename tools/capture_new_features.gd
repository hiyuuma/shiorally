extends SceneTree
## 初回ガイド・物語ガイド・セーブコードの視覚確認用スクリーンショット。
const Cal = preload("res://scripts/data/calendar.gd")

var main: Control
var out_dir := "/tmp/shots_new_features"
var prefix := "new"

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
	g.meta["guide"] = {"active": true, "step": 0, "done": []}
	g.day = Cal.day_of(4, 30)
	g.slot = "main1"
	g.seen["com_01"] = 0
	g.seen["com_02"] = Cal.day_of(4, 19)
	g.seen["yui_c1"] = Cal.day_of(4, 24)
	g.heroines.sakura.bond = 48.0
	g.heroines.sakura.trust = 44.0
	g.heroines.akane.bond = 42.0
	g.heroines.yui.bond = 34.0
	g.heroines.yui.trust = 30.0
	main.autosave()

	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.8)
	await _shot("hub_guide")

	var sg: Control = main.open_screen("res://scripts/ui/story_guide_screen.gd", {})
	await _wait(0.8)
	await _shot("story_guide")
	if sg != null and is_instance_valid(sg):
		sg.close_screen()
	await _wait(0.3)

	var sv: Control = main.open_screen("res://scripts/ui/save_screen.gd", {"mode": "save"})
	await _wait(0.8)
	await _shot("save_slots")
	if sv != null and is_instance_valid(sv):
		sv.tab = 1
		sv.refresh_content()
		await _wait(0.6)
		await _shot("save_code")
		sv._make_code()
		await _wait(0.4)
		await _shot("save_code_filled")
		sv.close_screen()
	await _wait(0.3)
	print("NEW FEATURES CAPTURE DONE")
	quit(0)
