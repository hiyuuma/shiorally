extends SceneTree
## 練習計画画面の主/副メニューカードとメニュー選択をタッチで確認する。

var main: Control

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

func _has_label(n: Node, text: String) -> bool:
	if n is Label and (n as Label).text == text:
		return true
	for c in n.get_children():
		if _has_label(c, text):
			return true
	return false

func _find_control_by_label(n: Node, text: String, type_name: String) -> Control:
	if n.get_class() == type_name and _has_label(n, text):
		return n as Control
	for c in n.get_children():
		var r := _find_control_by_label(c, text, type_name)
		if r != null:
			return r
	return null

func _find_gui_panels(n: Node, out: Array) -> void:
	if n is PanelContainer and not n.get_signal_connection_list("gui_input").is_empty():
		out.append(n)
	for c in n.get_children():
		_find_gui_panels(c, out)

func _run() -> void:
	await _wait(0.8)
	main.game.new_game()
	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.5)
	var plan: Control = main.open_screen("res://scripts/ui/plan_screen.gd", {})
	await _wait(0.7)

	var cards: Array = []
	_find_gui_panels(plan, cards)
	print("PLAN cards=", cards.size(), " picking_before=", plan.get("picking"))
	if cards.size() >= 2:
		await _touch(_center(cards[1]))
		await _wait(0.45)
		print("PLAN picking_after_sub=", plan.get("picking"))
		cards.clear()
		_find_gui_panels(plan, cards)
		if cards.size() >= 1:
			await _touch(_center(cards[0]))
			await _wait(0.45)
			print("PLAN picking_back_main=", plan.get("picking"))

	var before := str(main.game.plan.main)
	var target_key := ""
	var target_label := ""
	for k: String in main.game.MENU_JA:
		if str(k) != before:
			target_key = str(k)
			target_label = str(main.game.MENU_JA[k])
			break
	var btn := _find_control_by_label(plan, target_label, "Button")
	print("PLAN before=", before, " target=", target_key, "/", target_label, " button=", btn)
	if btn != null:
		await _touch(_center(btn))
		await _wait(0.5)
		print("PLAN after=", main.game.plan.main)
		if str(main.game.plan.main) == target_key:
			print("PLAN TOUCH OK")
			quit(0)
		else:
			print("PLAN TOUCH FAILED")
			quit(1)
	else:
		print("PLAN BUTTON NOT FOUND")
		quit(1)
