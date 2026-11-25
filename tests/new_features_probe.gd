extends SceneTree
## 初回3日ガイド、物語ガイド、セーブコードタブを実画面で検証する。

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

func _find_textedit(n: Node) -> TextEdit:
	if n == null:
		return null
	if n is TextEdit:
		return n as TextEdit
	for c in n.get_children():
		var r := _find_textedit(c)
		if r != null:
			return r
	return null

func _run() -> void:
	await _wait(0.9)
	await main.new_game()
	await _wait(0.5)
	var guide: Dictionary = main.game.meta.get("guide", {})
	_check(bool(guide.get("active", false)), "new game starts guide")
	_check(int(guide.get("step", -1)) == 0, "guide starts at step 0")

	# プロローグは自動で始まるため、ガイド検証ではフローを止めてハブを直接表示する。
	main.flow.stop()
	await _wait(0.2)
	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.5)
	_check(hub.has_method("_guide_active"), "hub is current screen")
	if hub != null:
		_check(bool(hub._guide_active()), "guide card is active on hub")
		var step: Dictionary = hub._guide_step()
		_check(str(step.get("target", "")) == "plan", "first guide target is plan")
		hub._guide_open()
		await _wait(0.7)
		var plan_overlay: Control = main.overlay_layer.get_child(0) if main.overlay_layer.get_child_count() > 0 else null
		_check(plan_overlay != null and plan_overlay.get_script().resource_path.ends_with("plan_screen.gd"), "guide opens plan screen")
		if plan_overlay != null:
			plan_overlay.close_screen()
		await _wait(0.5)
		_check(int(main.game.meta.guide.get("step", -1)) == 1, "plan completes guide step 1")
		hub._guide_complete("talk")
		await _wait(0.15)
		_check(int(main.game.meta.guide.get("step", -1)) == 2, "talk completes guide step 2")
		hub._guide_complete("calendar")
		await _wait(0.15)
		_check(not bool(main.game.meta.guide.get("active", true)), "calendar finishes guide")

	# 4/30 に進め、桜井の共通イベントを ready にする
	main.game.day = 29
	main.game.seen["com_01"] = 0
	var hint: Dictionary = main.game.story_hint("sakura")
	print("HINT ", hint)
	_check(bool(hint.get("ready", false)), "sakura story is ready on 4/30")

	var sg: Control = main.open_screen("res://scripts/ui/story_guide_screen.gd", {})
	await _wait(0.5)
	_check(sg != null and is_instance_valid(sg), "story guide opens")
	var talk_btn := _find_button(sg, "会う")
	_check(talk_btn != null, "story guide has talk button")
	var got: Array[String] = []
	sg.talk_requested.connect(func(hid: String) -> void: got.append(hid))
	if talk_btn != null:
		talk_btn.pressed.emit()
	await _wait(0.3)
	_check(got.size() == 1 and got[0] == "sakura", "talk button requests sakura")
	_check(not is_instance_valid(sg), "story guide closes after talk request")

	# ハブの「物語ガイド」ボタンから開き、交流アクションまで通す。
	var acts: Array = []
	hub.action_chosen.connect(func(a: Dictionary) -> void: acts.append(a))
	var guide_btn := _find_button(hub, "物語ガイド")
	_check(guide_btn != null, "hub has story guide button")
	if guide_btn != null:
		guide_btn.pressed.emit()
	await _wait(0.5)
	var overlay: Control = main.overlay_layer.get_child(0) if main.overlay_layer.get_child_count() > 0 else null
	_check(overlay != null and overlay.get_script().resource_path.ends_with("story_guide_screen.gd"), "hub opens story guide")
	var hub_talk := _find_button(overlay, "会う")
	_check(hub_talk != null, "hub story guide has talk button")
	if hub_talk != null:
		hub_talk.pressed.emit()
	await _wait(0.4)
	_check(acts.size() == 1 and str(acts[0].get("kind", "")) == "talk" and str(acts[0].get("arg", "")) == "sakura", "story guide emits talk action")

	var sv: Control = main.open_screen("res://scripts/ui/save_screen.gd", {"mode": "save"})
	await _wait(0.5)
	_check(sv != null and is_instance_valid(sv), "save screen opens")
	var code_tab := _find_button(sv, "セーブコード")
	_check(code_tab != null, "save code tab exists")
	if code_tab != null:
		code_tab.pressed.emit()
	await _wait(0.3)
	var export_btn := _find_button(sv, "セーブコードを発行")
	_check(export_btn != null, "export button exists")
	if export_btn != null:
		export_btn.pressed.emit()
	await _wait(0.3)
	var te := _find_textedit(sv)
	_check(te != null and te.text.begins_with("SMG1:"), "exported code appears in text box")
	_check(te != null and te.text.length() > 100, "exported code is non-trivial")
	if sv != null and is_instance_valid(sv):
		sv.close_screen()
	await _wait(0.3)

	if failures.is_empty():
		print("NEW FEATURES PROBE OK")
		quit(0)
	else:
		print("NEW FEATURES PROBE FAILED: ", failures)
		quit(1)
