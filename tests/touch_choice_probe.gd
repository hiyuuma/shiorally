extends SceneTree
## タッチでストーリーを進め、選択肢を選べるか確認する。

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

func _run() -> void:
	await _wait(0.8)
	main.save.set_setting("text_speed", 3.0)
	var s: Control = load("res://scripts/ui/story_screen.gd").new()
	s.setup(main, "sakura_msg1")
	main.set_screen(s)
	await _wait(1.0)
	for i in 30:
		await _touch(Vector2(195, 700))
		await _wait(0.18)
		print("TAP ", i, " pc=", s.get("pc"), " typing=", s.get("_typing"), " waiting=", s.get("_waiting"), " choices=", (s.get("_choice_buttons") as Array).size())
		if (s.get("_choice_buttons") as Array).size() > 0:
			print("CHOICE READY at ", i)
			break
	var btns: Array = s.get("_choice_buttons")
	print("BUTTONS ", btns.size())
	if btns.size() > 0:
		await _wait(0.6)
		var b: Button = btns[0]
		print("RECT ", b.get_global_rect(), " disabled=", b.disabled, " visible=", b.is_visible_in_tree())
		var c: Vector2 = b.get_global_transform_with_canvas() * (b.size * 0.5)
		print("CANVAS CENTER ", c, " viewport=", root.get_visible_rect().size)
		var motion := InputEventMouseMotion.new()
		motion.position = c
		motion.global_position = c
		root.push_input(motion)
		await process_frame
		var hover: Control = root.gui_get_hovered_control()
		print("HOVER ", hover, " script=", hover.get_script().resource_path if hover != null and hover.get_script() != null else "-", " filter=", hover.mouse_filter if hover != null else "-")
		var walk: Node = hover
		var chain: Array = []
		while walk != null:
			chain.append("%s(%s)" % [walk.name, str(walk.get_class())])
			walk = walk.get_parent()
		print("CHAIN ", " <- ".join(chain))
		print("BTN filter=", b.mouse_filter, " parent=", b.get_parent(), " parent_filter=", b.get_parent().mouse_filter)
		await _touch(c)
		await _wait(0.6)
		print("AFTER CHOICE pc=", s.get("pc"), " waiting=", s.get("_waiting"), " typing=", s.get("_typing"))
		if int(s.get("pc")) == 8:
			print("TOUCH DID NOT SELECT; TRY MOUSE")
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			ev.position = c
			ev.global_position = c
			root.push_input(ev)
			await process_frame
			var up := InputEventMouseButton.new()
			up.button_index = MOUSE_BUTTON_LEFT
			up.pressed = false
			up.position = c
			up.global_position = c
			root.push_input(up)
			await _wait(0.6)
			print("AFTER MOUSE pc=", s.get("pc"), " waiting=", s.get("_waiting"), " typing=", s.get("_typing"))
		await _touch(Vector2(195, 700))
		await _wait(0.5)
		print("AFTER NEXT pc=", s.get("pc"), " waiting=", s.get("_waiting"), " typing=", s.get("_typing"))
	print("TOUCH CHOICE DONE")
	quit(0)
