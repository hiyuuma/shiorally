extends SceneTree
## ②-D 新CG・TRUE END表示の視覚確認用。出力: /tmp/shots_d/*.png
const Cast = preload("res://scripts/data/cast.gd")
var main: Control
var out_dir := "/tmp/shots_d"

func _initialize() -> void:
	if OS.get_environment("SHOT_DIR") != "":
		out_dir = OS.get_environment("SHOT_DIR")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	_run.call_deferred()

func _shot(id: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, id])
	print("saved ", id)

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _play_and_capture(eid: String, shot_id: String) -> void:
	print("start ", eid)
	var s: Control = load("res://scripts/ui/story_screen.gd").new()
	s.setup(main, eid, true)
	main.set_screen(s)
	await process_frame
	await process_frame
	s._on_auto(true)
	var captured := false
	var guard := 0.0
	while is_instance_valid(s) and s._running:
		await process_frame
		guard += 0.016
		if guard > 45.0:
			print("timeout ", eid)
			break
		if not s._choice_buttons.is_empty():
			if not s._choice_buttons[0].disabled:
				s._choice_buttons[0].pressed.emit()
				await _wait(0.4)
				if is_instance_valid(s):
					s._on_auto(true)
			continue
		if not captured and s.cg_rect.texture != null and s.cg_rect.modulate.a > 0.85:
			s._on_auto(false)
			await _wait(0.35)
			await _shot(shot_id)
			captured = true
			s._on_auto(true)
	await _wait(0.4)
	if not captured:
		print("CG not captured: ", eid)
	else:
		print("finished ", eid)

func _run() -> void:
	await _wait(1.2)
	var g: Node = main.game
	g.new_game(4242)
	main.save.set_setting("auto_wait", 0.12)
	main.save.set_setting("text_speed", 2.2)
	await _play_and_capture("sakura_d1", "d_sakura_cg")
	await _play_and_capture("akane_d1", "d_akane_cg")
	await _play_and_capture("fuko_d1", "d_fuko_cg")

	# TRUE END 判定と結果画面の表示を確認する。
	g.route = "sakura_r"
	g.set_flag("route_sakura_r")
	g.set_flag("couple_sakura")
	g.seen["sakura_r4"] = 200
	g.seen["sakura_d1"] = 230
	g.heroines.sakura.bond = 88.0
	g.heroines.sakura.trust = 84.0
	g.results["T"] = "t2"
	g.team = 70.0
	g.coach_skill = 68.0
	g.set_flag("fall_win")
	g.set_flag("winter_win")
	for hid: String in ["sakura", "akane", "fuko"]:
		g.set_flag("skill_" + hid)
	g.day = 340
	var eid: String = g.ending_event()
	print("true-ending-check: ", eid)
	var rank: Dictionary = g.final_rank()
	var res := {"ending": eid, "rank": rank.rank, "score": rank.score, "T": "t2", "route": g.route}
	var rs: Control = load("res://scripts/ui/result_screen.gd").new()
	rs.setup(main, res)
	main.set_screen(rs)
	await _wait(1.0)
	await _shot("d_true_result")

	# ギャラリーの9枚枠を確認する。
	for id: String in ["cg_sakura_r", "cg_sakura_f", "cg_sakura_d", "cg_akane_r", "cg_akane_f", "cg_akane_d", "cg_fuko_r", "cg_fuko_f", "cg_fuko_d"]:
		main.save.unlock_cg(id)
	main.open_screen("res://scripts/ui/gallery_screen.gd", {})
	await _wait(1.0)
	await _shot("d_gallery")
	quit(0)
