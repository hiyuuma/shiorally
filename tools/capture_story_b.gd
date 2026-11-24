extends SceneTree
## 段階②-B 会話演出の確認用。出力: SHOT_DIR/choice.png など

var main: Control
var screen: Control
var step := 0
var t := 0.0
var out_dir := "/tmp/shots_b_ui"

func _initialize() -> void:
	if OS.get_environment("SHOT_DIR") != "":
		out_dir = OS.get_environment("SHOT_DIR")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)

func _shot(id: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, id])
	print("saved ", id)

func _process(delta: float) -> bool:
	t += delta
	match step:
		0:
			if t > 2.0:
				var g: Node = main.game
				g.new_game(777)
				g.day = 47
				g.slot = "main1"
				g.team = 58.0
				g.heroines.sakura.bond = 44.0
				g.heroines.sakura.trust = 38.0
				main.play_event("sakura_msg1")
				screen = main.current_screen
				step = 1
				t = 0.0
		1:
			if screen == null or not is_instance_valid(screen):
				screen = main.current_screen
			if screen != null and screen.get("_choice_buttons") != null and screen._choice_buttons.size() > 0:
				step = 8
				t = 0.0
			elif t > 0.18:
				if screen != null and screen.has_method("_on_click"):
					screen._on_click()
				t = 0.0
		8:
			if t > 0.7:
				_shot("01_choice")
				step = 2
				t = 0.0
		2:
			if t > 0.9:
				if screen != null and screen._choice_buttons.size() > 0:
					screen._choice_buttons[0].pressed.emit()
				step = 3
				t = 0.0
		3:
			if t > 1.2:
				if screen != null:
					screen._show_cg("cg_sakura_r")
				step = 4
				t = 0.0
		4:
			if t > 1.5:
				_shot("02_cg")
				if screen != null:
					screen._hide_cg()
				step = 5
				t = 0.0
		5:
			if t > 1.0:
				if screen != null:
					screen._show_log()
				step = 6
				t = 0.0
		6:
			if t > 1.0:
				_shot("03_log")
				if screen != null:
					screen._close_log()
					screen._show_title("2月中旬　つなぐ手、別々の目標")
				step = 7
				t = 0.0
		7:
			if t > 1.6:
				_shot("04_title")
				quit(0)
	return false
