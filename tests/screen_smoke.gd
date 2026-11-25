extends SceneTree
## 主要画面を実際に生成し、レイアウト・閉じる・タッチ操作の実行時エラーを確認する。

var main: Control
var failures: Array[String] = []

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	_run.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _touch(pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	ev.position = pos
	root.push_input(ev)
	await process_frame
	var up := InputEventScreenTouch.new()
	up.pressed = false
	up.position = pos
	root.push_input(up)
	await process_frame

func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS ", label)
	else:
		failures.append(label)
		print("FAIL ", label)

func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n as Button
	for c in n.get_children():
		var r := _find_button(c, text)
		if r != null:
			return r
	return null

func _open_and_close(path: String, args: Dictionary, label: String) -> void:
	var s: Control = main.open_screen(path, args)
	await _wait(0.45)
	_check(s != null and is_instance_valid(s), label + " opened")
	if s != null and is_instance_valid(s):
		_check(s.get_child_count() > 0, label + " has content")
		s.close_screen()
		await _wait(0.35)
		_check(not is_instance_valid(s), label + " closed")

func _run() -> void:
	await _wait(0.8)
	main.game.new_game()
	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.8)
	_check(hub.get_child_count() > 0, "hub built")
	_check(main.overlay_layer.get_child_count() == 0, "no overlay at start")

	await _open_and_close("res://scripts/ui/plan_screen.gd", {}, "plan")
	await _open_and_close("res://scripts/ui/roster_screen.gd", {}, "roster")
	await _open_and_close("res://scripts/ui/calendar_screen.gd", {}, "calendar")
	await _open_and_close("res://scripts/ui/profile_screen.gd", {"id": "sakura"}, "profile")
	await _open_and_close("res://scripts/ui/gallery_screen.gd", {}, "gallery")
	await _open_and_close("res://scripts/ui/settings_screen.gd", {}, "settings")
	await _open_and_close("res://scripts/ui/story_guide_screen.gd", {}, "story guide")
	await _open_and_close("res://scripts/ui/save_screen.gd", {"mode": "save"}, "save")
	await _open_and_close("res://scripts/ui/save_screen.gd", {"mode": "load"}, "load")

	# チャット表示直後のタップで閉じられるか（0.3秒待ちの取りこぼし回帰）
	var before := hub.get_child_count()
	hub.show_chat("sakura", "smile", "テストメッセージ", 2.0)
	print("CHAT children before=", before, " after_call=", hub.get_child_count())
	var chat_layer: Control = hub.get_child(hub.get_child_count() - 1) as Control
	print("CHAT layer=", chat_layer, " rect=", chat_layer.get_global_rect() if chat_layer else "null", " filter=", chat_layer.mouse_filter if chat_layer else "-", " visible=", chat_layer.is_visible_in_tree() if chat_layer else "-")
	var close_btn := _find_button(chat_layer, "閉じる")
	print("CHAT close=", close_btn, " rect=", close_btn.get_global_rect() if close_btn else "null")
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(195, 420)
	motion.global_position = motion.position
	root.push_input(motion)
	await process_frame
	var hover: Control = root.gui_get_hovered_control()
	print("CHAT hover=", hover, " filter=", hover.mouse_filter if hover else "-")
	if close_btn:
		var cc: Vector2 = close_btn.get_global_transform_with_canvas() * (close_btn.size * 0.5)
		print("CHAT close center=", cc)
		await _touch(cc)
		await _wait(0.5)
		print("CHAT children after close tap=", hub.get_child_count())
	await _touch(Vector2(195, 420))
	await _wait(0.9)
	print("CHAT children after tap=", hub.get_child_count())
	_check(hub.get_child_count() == before, "chat closes on immediate tap")

	# 日報レイヤーもタップで閉じられるか
	var before2 := hub.get_child_count()
	hub.show_day_transition({})
	await _wait(0.15)
	await _touch(Vector2(195, 420))
	await _wait(0.9)
	_check(hub.get_child_count() == before2, "day report closes on tap")

	if failures.is_empty():
		print("SCREEN SMOKE OK")
		quit(0)
	else:
		print("SCREEN SMOKE FAILURES: ", failures)
		quit(1)
