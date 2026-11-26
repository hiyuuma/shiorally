extends SceneTree
## v1.2 デート＋回収＋PWA仕上げの視覚確認用スクリーンショット。
const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")
var main: Control
var out_dir := "/tmp/shots_v12"
var prefix := "v12"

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
	var day: int = Cal.day_of(5, 2)
	g.day = day
	g.slot = "main1"
	g.seen["com_01"] = day - 20
	g.seen["com_02"] = day - 20
	for hid: String in Cast.HEROINES:
		g.heroines[hid].bond = 22.0
		g.heroines[hid].trust = 20.0
		g.heroines[hid].last_day = day - 8
	g.heroines.sakura.bond = 48.0
	g.heroines.sakura.trust = 44.0
	g.heroines.akane.bond = 42.0
	g.heroines.akane.trust = 38.0
	g.heroines.yui.bond = 36.0
	g.heroines.yui.trust = 32.0
	g.heroines.mio.bond = 30.0
	g.route = "sakura_r"
	g.seen["sakura_d1"] = day - 30
	g.results["T"] = "t2"
	g.heroines.sakura.bond = 76.0
	g.heroines.sakura.trust = 70.0
	for i in 8:
		var hid: String = Cast.HEROINES[i]
		for suffix: String in ["r", "f", "d"]:
			main.save.unlock_cg("cg_%s_%s" % [hid, suffix])
	for i in 12:
		var hid2: String = Cast.HEROINES[i]
		var suffix2: String = ["true", "r", "f", "open"][i % 4]
		main.save.record_ending("%s_end_%s" % [hid2, suffix2], "A" if i % 3 == 0 else "B")
	main.save.record_ending("end_normal", "C")
	for i in 6:
		var hid3: String = Cast.HEROINES[i]
		for spot: Dictionary in g.date_spots():
			g.record_date(hid3, str(spot.get("id", "")))
	for i in 4:
		g.record_date(Cast.HEROINES[6 + i], "cafe")
	g.meta["last_date_day"] = -1
	main.autosave()
	await _wait(0.3)

	# ハブ（休日デート導線）
	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.9)
	await _shot("hub_date")
	hub._show_date_menu()
	await _wait(0.7)
	await _shot("date_partners")
	hub._show_date_spots("sakura")
	await _wait(0.7)
	await _shot("date_spots")

	# デートイベントの選択肢
	var eid: String = g.date_event("sakura", "cafe")
	var story: Control = load("res://scripts/ui/story_screen.gd").new()
	story.setup(main, eid, false)
	main.set_screen(story)
	await _wait(1.0)
	for i in 20:
		if story == null or not is_instance_valid(story):
			break
		if story._typing:
			story._finish_typing()
		elif story._waiting:
			story._trigger_advance()
		await _wait(0.28)
	await _wait(0.4)
	await _shot("date_choice")
	if story != null and is_instance_valid(story):
		story.queue_free()
	await _wait(0.4)

	# 物語ガイド（学校・学年フィルタ、TRUE END条件）
	var sg: Control = main.open_screen("res://scripts/ui/story_guide_screen.gd", {})
	await _wait(0.6)
	sg._tab = 1
	sg._school = "shiokaze"
	sg._grade = 2
	sg.refresh_content()
	await _wait(0.8)
	await _shot("story_guide_filtered")
	if sg != null and is_instance_valid(sg):
		sg.close_screen()
	await _wait(0.4)

	# ギャラリー回収レポート
	var gal: Control = main.open_screen("res://scripts/ui/gallery_screen.gd", {"tab": 4})
	await _wait(0.9)
	await _shot("gallery_collection")
	if gal != null and is_instance_valid(gal):
		gal.close_screen()
	await _wait(0.4)

	# ギャラリーデート思い出
	var gd: Control = main.open_screen("res://scripts/ui/gallery_screen.gd", {"tab": 2})
	await _wait(0.9)
	await _shot("gallery_dates")
	if gd != null and is_instance_valid(gd):
		gd.close_screen()
	await _wait(0.4)

	# 結果画面（回収レポート導線）
	var res: Control = main.open_screen("res://scripts/ui/result_screen.gd", {"rank": "A", "score": 812, "ending": "sakura_end_true", "T": "t2"})
	await _wait(1.0)
	await _shot("result")
	if res != null and is_instance_valid(res):
		res.queue_free()
	await _wait(0.4)

	print("V12 CAPTURE DONE")
	quit(0)
