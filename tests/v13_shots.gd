extends SceneTree
## v1.3の画面確認用スクリーンショット。実レンダラー(xvfb)で実行する。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cal = preload("res://scripts/data/calendar.gd")

var main: Control
var out_dir := "/home/ubuntu/shiorally/docs/screenshots_v13"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	_run.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(id: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, id])
	print("SHOT ", id, " ", img.get_width(), "x", img.get_height())

func _size(w: int, h: int) -> void:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)
	await process_frame
	await process_frame

func _setup_game() -> void:
	var g: Node = main.game
	g.new_game(7)
	g.day = Cal.day_of(5, 10)
	g.team = 74.0
	g.coach_skill = 68.0
	g.playtime = 12.0 * 3600.0 + 34.0 * 60.0
	g.route = "sakura_r"
	g.flags["couple_sakura"] = true
	g.flags["fall_win"] = true
	g.heroines["sakura"].bond = 92.0
	g.heroines["sakura"].trust = 88.0

func _result() -> Control:
	var res := {"ending": "sakura_end_true", "rank": "S", "score": 1842, "T": "t2"}
	var r: Control = load("res://scripts/ui/result_screen.gd").new()
	r.setup(main, res)
	main.set_screen(r)
	return r

func _run() -> void:
	await _wait(0.9)
	main.flow.stop()
	await _wait(0.2)
	_setup_game()

	# ---- 390x844 結果画面
	await _size(390, 844)
	var r1 := _result()
	await _wait(0.8)
	await _shot("result_mobile_390x844")

	# ---- 390x763 結果画面
	await _size(390, 763)
	var r2 := _result()
	await _wait(0.8)
	await _shot("result_mobile_390x763")

	# ---- 1280x720 結果画面
	await _size(1280, 720)
	var r3 := _result()
	await _wait(0.8)
	await _shot("result_desktop_1280x720")
	await r3._share_card()
	await _wait(0.4)
	var src := ProjectSettings.globalize_path("user://smash_girls_ending.png")
	if FileAccess.file_exists(src):
		var bytes := FileAccess.get_file_as_bytes(src)
		var f := FileAccess.open(out_dir + "/share_card_1080x1350.png", FileAccess.WRITE)
		if f != null:
			f.store_buffer(bytes)
			f.close()
	for c in main.toast_layer.get_children():
		c.queue_free()
	await process_frame

	# ---- ギャラリー After Story（TRUE END済み）
	main.save._data["endings"] = {}
	main.save.record_ending("sakura_end_true", "S")
	await _size(390, 844)
	main.show_title()
	await _wait(0.4)
	var gal: Control = main.open_screen("res://scripts/ui/gallery_screen.gd", {"tab": 3})
	await _wait(0.8)
	await _shot("gallery_after_mobile")
	gal.close_screen()
	await _wait(0.3)

	# ---- ハブ QoL（期限カウントダウン）
	var g: Node = main.game
	g.route = ""
	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.8)
	await _shot("hub_deadline_mobile")

	# ---- ハブ QoL（ルート固定）
	g.route = "sakura_r"
	hub.rebuild()
	await _wait(1.3)
	await _shot("hub_route_locked_mobile")

	# ---- After Story 再生画面
	var story: Control = load("res://scripts/ui/story_screen.gd").new()
	story.setup(main, g.after_event("sakura"), true)
	main.set_screen(story)
	await _wait(4.0)
	await _shot("after_story_mobile")

	# ---- バックログ検索
	story._history = [
		{"who": "桜", "text": "サーブ、見てて。", "color": Color("f08aa0")},
		{"who": "一毅", "text": "ナイスサーブ。", "color": UI.GOLD},
		{"who": "桜", "text": "今日は、自分から言えた。", "color": Color("f08aa0")},
	]
	story._show_log()
	await _wait(0.5)
	var search: LineEdit = null
	var stack: Array[Node] = [story]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is LineEdit:
			search = n as LineEdit
			break
		for c in n.get_children():
			stack.append(c)
	if search != null:
		search.text = "桜"
		search.text_changed.emit("桜")
	await _wait(0.4)
	await _shot("backlog_search_mobile")

	print("V13 SHOTS DONE")
	quit(0)
