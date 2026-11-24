extends SceneTree
## ②-E 結衣4人版のUI視覚確認。出力: /tmp/shots_e/*.png
const Cast = preload("res://scripts/data/cast.gd")
const Cal = preload("res://scripts/data/calendar.gd")
var main: Control
var out_dir := "/tmp/shots_e"
var prefix := "e"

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
	# タイトル
	main.show_title()
	await _wait(1.0)
	await _shot("title")
	# 4/19の合同練習後、結衣が既知になった状態のホーム。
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
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.8)
	await _shot("hub")
	# プロフィール（結衣）
	main.open_screen("res://scripts/ui/profile_screen.gd", {"id": "yui"})
	await _wait(0.8)
	await _shot("profile_yui")
	main.close_all_overlays()
	# ルート選択（c4まで見た状態）
	g.seen["yui_c4"] = g.day
	var hub2: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub2.setup(main, {})
	main.set_screen(hub2)
	await _wait(0.5)
	hub2._show_route_menu()
	await _wait(0.5)
	await _shot("route_menu")
	main.close_all_overlays()
	# ギャラリー（12枚解放）
	for id: String in ["cg_sakura_r", "cg_sakura_f", "cg_sakura_d", "cg_akane_r", "cg_akane_f", "cg_akane_d", "cg_fuko_r", "cg_fuko_f", "cg_fuko_d", "cg_yui_r", "cg_yui_f", "cg_yui_d"]:
		main.save.unlock_cg(id)
	main.open_screen("res://scripts/ui/gallery_screen.gd", {})
	await _wait(0.8)
	await _shot("gallery_cg")
	main.close_all_overlays()
	# TRUE END結果画面
	g.route = "yui_r"
	g.set_flag("route_yui_r")
	g.set_flag("couple_yui")
	g.seen["yui_r4"] = Cal.day_of(2, 15)
	g.seen["yui_d1"] = Cal.day_of(3, 5)
	g.heroines.yui.bond = 92.0
	g.heroines.yui.trust = 88.0
	g.results["T"] = "t2"
	g.team = 82.0
	g.coach_skill = 74.0
	g.set_flag("fall_win")
	g.set_flag("winter_win")
	g.day = Cal.day_of(3, 25)
	var eid: String = g.ending_event()
	var rank: Dictionary = g.final_rank()
	var res := {"ending": eid, "rank": rank.rank, "score": rank.score, "T": "t2", "route": g.route}
	var rs: Control = load("res://scripts/ui/result_screen.gd").new()
	rs.setup(main, res)
	main.set_screen(rs)
	await _wait(0.8)
	await _shot("result_true")
	print("ending ", eid)
	quit(0)
