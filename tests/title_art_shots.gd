extends SceneTree
## タイトルキービジュアルの確認用スクリーンショット。実レンダラー(xvfb)で実行する。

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

func _run() -> void:
	await _wait(1.0)
	main.flow.stop()
	await _wait(1.2)
	await _size(1280, 720)
	await _wait(1.2)
	await _shot("title_key_art_desktop")
	await _size(390, 844)
	main.show_title()
	await _wait(2.0)
	await _shot("title_key_art_mobile")
	await _size(390, 763)
	main.show_title()
	await _wait(2.0)
	await _shot("title_key_art_mobile_short")
	print("TITLE ART SHOTS DONE")
	quit(0)
