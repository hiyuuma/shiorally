extends SceneTree
## ②-D TRUE END結果とギャラリーのエンディング一覧を390×763で確認する。
var main: Control
var out_dir := "/tmp/shots_d_result"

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

func _run() -> void:
	await _wait(1.2)
	var g: Node = main.game
	g.new_game(4242)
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
	var rank: Dictionary = g.final_rank()
	var res := {"ending": eid, "rank": rank.rank, "score": rank.score, "T": "t2", "route": g.route}
	var rs: Control = load("res://scripts/ui/result_screen.gd").new()
	rs.setup(main, res)
	main.set_screen(rs)
	await _wait(0.8)
	await _shot("d_true_result_763")

	for id: String in ["cg_sakura_r", "cg_sakura_f", "cg_sakura_d", "cg_akane_r", "cg_akane_f", "cg_akane_d", "cg_fuko_r", "cg_fuko_f", "cg_fuko_d"]:
		main.save.unlock_cg(id)
	var gal: Control = main.open_screen("res://scripts/ui/gallery_screen.gd", {})
	await _wait(0.8)
	gal.tab = 1
	gal.refresh_content()
	await _wait(0.6)
	await _shot("d_gallery_endings_763")
	quit(0)
