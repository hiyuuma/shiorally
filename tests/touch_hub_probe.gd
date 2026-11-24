extends SceneTree
## 新規ゲーム開始からハブ到達、メニュー開閉後の再操作までタッチだけで確認する。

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

func _center(c: Control) -> Vector2:
	var p: Vector2 = c.get_global_transform_with_canvas() * (c.size * 0.5)
	var canvas: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	if canvas.x > 0.0 and canvas.y > 0.0:
		p *= window / canvas
	return p

func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n as Button
	for c in n.get_children():
		var r := _find_button(c, text)
		if r != null:
			return r
	return null

func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS ", label)
	else:
		failures.append(label)
		print("FAIL ", label)

func _screen_path() -> String:
	var s: Control = main.current_screen
	if s == null or s.get_script() == null:
		return ""
	return s.get_script().resource_path

func _run() -> void:
	await _wait(1.0)
	main.save.set_setting("text_speed", 3.0)
	main.save.set_setting("auto_wait", 0.2)
	await main.new_game()
	await _wait(0.8)

	var reached := false
	for i in 180:
		var path := _screen_path()
		if path.ends_with("hub_screen.gd"):
			reached = true
			print("HUB reached at tap ", i)
			break
		if path.ends_with("story_screen.gd"):
			var s: Control = main.current_screen
			var btns: Array = s.get("_choice_buttons")
			if btns.size() > 0:
				await _wait(0.25)
				await _touch(_center(btns[0]))
				await _wait(0.4)
				continue
		await _touch(Vector2(195, 700))
		await _wait(0.12)
	_check(reached, "touch reaches hub")

	if not reached:
		print("TOUCH HUB FAILED")
		quit(1)
		return

	# 設定を開いて閉じる
	var settings_btn := _find_button(main.current_screen, "設定")
	_check(settings_btn != null, "settings button found")
	if settings_btn != null:
		print("HUB children=", main.current_screen.get_child_count(), " overlay=", main.overlay_layer.get_child_count(), " overlay_filter=", main.overlay_layer.mouse_filter)
		for c in main.current_screen.get_children():
			print("  HUBCHILD ", c.name, " ", c.get_class(), " filter=", c.mouse_filter, " visible=", c.is_visible_in_tree(), " rect=", c.get_global_rect())
		print("SETTINGS rect=", settings_btn.get_global_rect(), " center=", _center(settings_btn), " visible=", settings_btn.is_visible_in_tree(), " disabled=", settings_btn.disabled)
		var m := InputEventMouseMotion.new()
		m.position = _center(settings_btn)
		m.global_position = m.position
		root.push_input(m)
		await process_frame
		var hov: Control = root.gui_get_hovered_control()
		print("SETTINGS hover=", hov, " filter=", hov.mouse_filter if hov else "-")
		await _touch(_center(settings_btn))
		await _wait(0.6)
		_check(main.overlay_layer.get_child_count() == 1, "settings opened")
		var overlay: Control = main.overlay_layer.get_child(0)
		var close_btn := _find_button(overlay, "閉じる")
		_check(close_btn != null, "settings close found")
		if close_btn != null:
			await _touch(_center(close_btn))
			await _wait(0.6)
		_check(main.overlay_layer.get_child_count() == 0, "settings closed")
		_check(main.overlay_layer.mouse_filter == Control.MOUSE_FILTER_IGNORE, "overlay layer released input")

	# 閉じた後、別のメニューがタッチで開けるか
	var roster_btn := _find_button(main.current_screen, "部員")
	_check(roster_btn != null, "roster button found after close")
	if roster_btn != null:
		await _touch(_center(roster_btn))
		await _wait(0.6)
		_check(main.overlay_layer.get_child_count() == 1, "roster opened after close")
		if main.overlay_layer.get_child_count() == 1:
			var overlay2: Control = main.overlay_layer.get_child(0)
			var close2 := _find_button(overlay2, "閉じる")
			if close2 != null:
				await _touch(_center(close2))
				await _wait(0.6)
		_check(main.overlay_layer.get_child_count() == 0, "roster closed")
		_check(main.overlay_layer.mouse_filter == Control.MOUSE_FILTER_IGNORE, "overlay layer released input again")

	if failures.is_empty():
		print("TOUCH HUB OK")
		quit(0)
	else:
		print("TOUCH HUB FAILURES: ", failures)
		quit(1)
