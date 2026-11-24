extends SceneTree
## 入力停止の再現調査。390x844 で開始し、ストーリー画面のタップ応答を記録する。

var main: Control
var out_dir := "/tmp/ui_probe"

func _initialize() -> void:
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
	print("SHOT ", id)

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _state(tag: String) -> void:
	var s: Control = main.current_screen
	print("STATE ", tag, " screen=", s.get_script().resource_path if s != null else "null",
		" waiting=", s.get("_waiting") if s != null else "-",
		" typing=", s.get("_typing") if s != null else "-",
		" pc=", s.get("pc") if s != null else "-",
		" ops=", (s.get("ops") as Array).size() if s != null and s.get("ops") != null else "-",
		" overlays=", main.overlay_layer.get_child_count(),
		" modal=", main.overlay_layer.mouse_filter)

func _tap(pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	root.push_input(up)
	await process_frame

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
	await _wait(1.0)
	main.save.set_setting("text_speed", 2.0)
	main.save.set_setting("auto_wait", 0.2)
	main.new_game()
	await _wait(2.0)
	_state("after_new_game")
	await _shot("01_start")
	# 画面中央下のメッセージウィンドウをタップ
	for i in 12:
		await _tap(Vector2(195, 700))
		await _wait(0.25)
		_state("tap_%d" % i)
		if i == 0 or i == 5 or i == 11:
			await _shot("02_tap_%d" % i)
	# 画面中央のタイトル領域をタップ
	for i in 4:
		await _tap(Vector2(195, 420))
		await _wait(0.25)
		_state("center_%d" % i)
	# 選択肢が出るまで進める
	for i in 30:
		await _tap(Vector2(195, 700))
		await _wait(0.15)
		var s: Control = main.current_screen
		if s != null and s.get("_choice_buttons") != null and (s.get("_choice_buttons") as Array).size() > 0:
			print("CHOICE at tap ", i)
			await _shot("03_choice")
			break
	_state("before_choice")
	await _shot("04_before_choice")
	print("PROBE DONE")
	quit(0)
