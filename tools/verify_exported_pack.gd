extends SceneTree

## スマッシュ・ガールズ Web書き出し（PCK）検証
## 実行: godot --headless --path . -s tools/verify_exported_pack.gd（パック内）

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	_check(ProjectSettings.get_setting("application/config/name") == "スマッシュ・ガールズ", "exported identity")
	for path: String in [
		"res://assets/chars/sakura_uniform_normal.webp",
		"res://assets/chars/akane_sport_smile.webp",
		"res://assets/chars/fuko_uniform_focus.webp",
		"res://assets/chars/sakura_face.webp",
		"res://assets/backgrounds/gym_day.webp",
		"res://assets/backgrounds/arena.webp",
		"res://assets/cg/cg_sakura_r.webp",
		"res://assets/cg/cg_sakura_f.webp",
		"res://assets/audio/title.ogg",
		"res://assets/audio/match.ogg",
		"res://assets/audio/se_confirm.ogg",
		"res://assets/fonts/jp_regular.tres",
		"res://assets/fonts/jp_bold.tres",
		"res://assets/fonts/display.tres",
		"res://config/story.json",
		"res://config/roster.json",
		"res://config/tuning.json",
	]:
		_check(ResourceLoader.exists(path), "pack resource: " + path)
	_check(not ResourceLoader.exists("res://test/test_suite.tscn"), "test scene excluded")
	_check(not ResourceLoader.exists("res://tools/capture_screens.gd"), "capture tool excluded")
	var packed := load("res://scenes/main.tscn") as PackedScene
	_check(packed != null, "exported main scene")
	if packed != null:
		var main: Node = packed.instantiate()
		root.add_child(main)
		await process_frame
		await process_frame
		_check(main.get("current_screen") != null, "pack boots to a screen")
		_check(main.get("flow") != null, "flow initialized")
		_check(main.get("fade_rect") != null, "fade layer initialized")
		_check(main.get("screen_layer") != null, "screen layer initialized")
		main.queue_free()
		await process_frame
	if _failures.is_empty():
		print("[exported-pack] PASS: identity, resources, boot")
		quit(0)
	else:
		for failure: String in _failures:
			push_error("[exported-pack] " + failure)
		quit(1)

func _check(condition: bool, context: String) -> void:
	if not condition and context not in _failures:
		_failures.append(context)
