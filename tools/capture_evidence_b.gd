extends SceneTree
## 段階②-B の視覚証跡用。1280x720 で4枚撮影する。

var main: Control
var screen: Control
var step := 0
var t := 0.0
var out_dir := "/tmp/evidence_b"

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

func _hide_all() -> void:
	if screen == null:
		return
	for id: String in screen.sprites.keys():
		screen._hide_sprite(id)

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
				main.play_event("sakura_c1")
				screen = main.current_screen
				step = 1
				t = 0.0
		1:
			if t > 4.2 and screen != null:
				_hide_all()
				screen._show_sprite("akane", "smile", "center")
				screen._say("akane", "smile", "「あなたのサーブ、昨日より曲がってた」")
				step = 2
				t = 0.0
		2:
			if t > 1.0:
				_shot("akane")
				_hide_all()
				screen._show_sprite("fuko", "smile", "center")
				screen._say("fuko", "smile", "「二人とも、練習メニューは決まった？」")
				step = 3
				t = 0.0
		3:
			if t > 1.0:
				_shot("fuko")
				_hide_all()
				screen._show_cg("cg_sakura_r")
				screen._say("sakura", "smile", "「今日は、少し遠回りして帰ろう」")
				step = 4
				t = 0.0
		4:
			if t > 1.4:
				_shot("cg")
				quit(0)
	return false
