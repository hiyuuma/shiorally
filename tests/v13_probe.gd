extends SceneTree
## v1.3: After Story、エンディングシェアカード、周回QoLの実行時検証。

const Cast = preload("res://scripts/data/cast.gd")
const UI = preload("res://scripts/ui/ui_kit.gd")

var main: Control
var failures: Array[String] = []

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	_run.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS ", label)
	else:
		failures.append(label)
		print("FAIL ", label)

func _find_button(n: Node, text: String) -> Button:
	if n == null:
		return null
	if n is Button and (n as Button).text == text:
		return n as Button
	for c in n.get_children():
		var r := _find_button(c, text)
		if r != null:
			return r
	return null

func _find_label(n: Node, needle: String) -> Label:
	if n == null:
		return null
	if n is Label and (n as Label).text.contains(needle):
		return n as Label
	for c in n.get_children():
		var r := _find_label(c, needle)
		if r != null:
			return r
	return null

func _find_line_edit(n: Node) -> LineEdit:
	if n is LineEdit:
		return n as LineEdit
	for c in n.get_children():
		var r := _find_line_edit(c)
		if r != null:
			return r
	return null

func _run() -> void:
	await _wait(0.8)
	main.game.new_game(42)
	await _wait(0.2)
	main.flow.stop()
	await _wait(0.2)
	var g: Node = main.game

	# ---- After Story 16話
	var count := 0
	for hid: String in Cast.HEROINES:
		var data: Dictionary = g.after_story(hid)
		if not data.is_empty() and (data.get("lines", []) as Array).size() >= 7:
			count += 1
	_check(count == 16, "16 after stories")
	var eid: String = g.after_event("sakura")
	_check(eid == "__after_sakura" and g.story.has(eid), "after event generated")
	var ops: Array = (g.story.get(eid, {}) as Dictionary).get("ops", [])
	_check(ops.size() >= 10, "after event ops")
	_check(str(ops[0][0]) == "title" and str(ops[0][1]).contains("After Story"), "after event title")
	var has_show := false
	for op: Array in ops:
		if str(op[0]) == "show":
			has_show = true
	_check(has_show and str(ops[ops.size() - 1][0]) == "hide", "after event uses sprite")

	# ---- ギャラリー回想タブ
	var gal: Control = main.open_screen("res://scripts/ui/gallery_screen.gd", {"tab": 3})
	await _wait(0.6)
	_check(gal != null and is_instance_valid(gal), "gallery opened")
	_check(_find_label(gal, "After Story") != null, "gallery after section")
	_check(_find_label(gal, "TRUE ENDで解放") != null, "gallery after lock hint")
	gal.close_screen()
	await _wait(0.3)

	# ---- 結果画面とシェアカード
	var res := {"ending": "sakura_end_true", "rank": "S", "score": 1234, "T": "t2"}
	var result: Control = load("res://scripts/ui/result_screen.gd").new()
	result.setup(main, res)
	main.set_screen(result)
	await _wait(0.6)
	_check(_find_button(result, "After Storyを読む") != null, "result after button")
	_check(_find_button(result, "シェアカード") != null, "result share button")
	await result._share_card()
	await _wait(0.3)
	var path := "user://smash_girls_ending.png"
	_check(FileAccess.file_exists(path), "share card file saved")
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		_check(img != null and img.get_width() == 1080 and img.get_height() == 1350, "share card 1080x1350")

	# ---- 周回QoL: 期限カウントダウンとルート固定表示
	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.6)
	_check(_find_label(hub, "ルート選択まで、あと") != null, "hub route countdown")
	g.route = "sakura_r"
	hub.rebuild()
	await _wait(0.4)
	_check(_find_label(hub, "ルート固定：桜") != null, "hub route locked label")
	g.route = ""

	# ---- バックログ検索
	var story: Control = load("res://scripts/ui/story_screen.gd").new()
	story.setup(main, "sakura_c1", true)
	main.set_screen(story)
	await _wait(0.8)
	story._history = [
		{"who": "桜", "text": "サーブ、見てて。", "color": Cast.color_of("sakura")},
		{"who": "一毅", "text": "ナイスサーブ。", "color": UI.GOLD},
	]
	story._show_log()
	await _wait(0.4)
	var search := _find_line_edit(story)
	_check(search != null, "backlog search field")
	if search != null:
		search.text = "サーブ"
		search.text_changed.emit("サーブ")
		await _wait(0.2)
		_check(_find_label(story, "2件 / 全2件") != null, "backlog search filters")
	story._close_log()
	await _wait(0.2)

	if failures.is_empty():
		print("V13 PROBE OK")
		quit(0)
	else:
		print("V13 PROBE FAILURES: ", failures)
		quit(1)
