extends SceneTree
## タッチ入力だけでストーリーが進むか確認する。

var main: Control

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	_run.call_deferred()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _state(tag: String) -> void:
	var s: Control = main.current_screen
	print("STATE ", tag, " waiting=", s.get("_waiting"), " typing=", s.get("_typing"), " pc=", s.get("pc"))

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
	main.new_game()
	await _wait(2.0)
	_state("start")
	for i in 10:
		await _touch(Vector2(195, 700))
		await _wait(0.4)
		_state("touch_%d" % i)
	print("TOUCH PROBE DONE")
	quit(0)
