extends SceneTree
## ②-C 試合・ホームUIの視覚確認用。出力: /tmp/shots_c/*.png

const Tour = preload("res://scripts/sim/tournament.gd")
const MatchSim = preload("res://scripts/sim/match_sim.gd")

var main: Control
var step := 0
var t := 0.0
var out_dir := "/tmp/shots_c"
var _match: Control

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
	var wait := 1.2
	match step:
		0: wait = 2.4
		1: wait = 1.8
		2: wait = 1.2
		3: wait = 3.4
		4: wait = 2.2
		5: wait = 0.2
		6: wait = 0.5
		7: wait = 1.6
		8: wait = 0.5
	if t < wait:
		return false
	t = 0.0
	var g: Node = main.game
	match step:
		0:
			g.new_game(777)
			g.day = 47
			g.slot = "main1"
			g.team = 58.0
			g.heroines.sakura.bond = 58.0
			g.heroines.sakura.trust = 52.0
			g.heroines.akane.bond = 34.0
			g.heroines.akane.trust = 30.0
			g.heroines.fuko.bond = 44.0
			g.heroines.fuko.trust = 48.0
			g.seen["akane_c1"] = 40
			g.seen["fuko_c1"] = 20
			g.seen["sakura_c1"] = 1
			g.seen["sakura_c2"] = 30
			var h: Control = load("res://scripts/ui/hub_screen.gd").new()
			h.setup(main, {})
			main.set_screen(h)
		1:
			_shot("c_hub")
			var h: Control = main.current_screen
			if h != null and h.has_method("show_day_transition"):
				h.show_day_transition({
					"label": "5月18日（月）",
					"practiced": true,
					"menu": "サーブ",
					"sub": "フットワーク",
					"intensity": "中",
					"gains": {"sakura": {"serve": 1.2, "foot": 0.8}, "akane": {"smash": 0.9}, "fuko": {"tactics": 1.4}},
					"lines": ["桜と自主練をした。", "楓子が相手の癖をメモしてくれた。", "部の雰囲気が少し上がった。"],
					"team": 58,
					"fatigue": 34,
				})
		2:
			_shot("c_day_report")
		3:
			g.set_flag("skill_sakura")
			var m := MatchSim.new()
			m.setup(Tour.side_for(g, ["sakura"], "shiokaze"), Tour.side_for(g, ["yui"], "yunagi"), 42)
			_match = load("res://scripts/ui/match_screen.gd").new()
			_match.setup(main, {"mode": "single", "sim": m, "title": "練習試合　夕凪高校"})
			main.set_screen(_match)
		4:
			_shot("c_match")
		5:
			if _match != null:
				_match._cutin("sakura", "桜花の先手")
		6:
			_shot("c_cutin")
		7:
			if _match != null and _match.sim != null:
				_match.sim.points = [10, 9]
				_match.sim.games = [2, 1]
				_match._refresh()
		8:
			_shot("c_match_point")
			quit(0)
	step += 1
	return false
