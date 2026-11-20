extends SceneTree
## Xvfb 下で主要画面を撮影する。出力: /tmp/shots/*.png

const Tour = preload("res://scripts/sim/tournament.gd")
const MatchSim = preload("res://scripts/sim/match_sim.gd")
const Comp = preload("res://scripts/sim/competition.gd")

var main: Control
var step := 0
var t := 0.0
var _pending := 0.0
var _plan: Control
var _prof: Control
var out_dir := "/tmp/shots"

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
	var wait := 1.3
	if step == 0:
		wait = 2.4
	if step == 2:
		wait = 1.6
	if step == 3:
		wait = 1.8
	if t < wait:
		return false
	t = 0.0
	var g: Node = main.game
	match step:
		0:
			_shot("01_title")
		1:
			g.new_game(777)
			g.day = 47
			g.slot = "main1"
			g.team = 58.0
			g.heroines.sakura.bond = 44.0
			g.heroines.sakura.trust = 38.0
			g.heroines.akane.bond = 22.0
			g.heroines.fuko.bond = 31.0
			g.heroines.fuko.trust = 26.0
			g.seen["akane_c1"] = 40
			g.seen["fuko_c1"] = 20
			g.seen["sakura_c1"] = 1
			g.seen["sakura_c2"] = 30
			var h: Control = load("res://scripts/ui/hub_screen.gd").new()
			h.setup(main, {})
			main.set_screen(h)
		2:
			_shot("02_hub")
			main.play_event("sakura_c1")
		3:
			_shot("03_story")
			var s: Control = main.current_screen
			if s != null and s.has_method("_on_click"):
				s._on_click()
		4:
			_shot("04_story_text")
			var s2: Control = main.current_screen
			if s2 != null and s2.has_method("_on_click"):
				for i in 6:
					s2._on_click()
		5:
			_shot("05_story_more")
			_plan = main.open_screen("res://scripts/ui/plan_screen.gd", {})
		6:
			_shot("06_plan")
			main.close_overlay(_plan)
			_prof = main.open_screen("res://scripts/ui/profile_screen.gd", {"id": "sakura"})
		7:
			_shot("07_profile")
			main.close_overlay(_prof)
			g.set_flag("skill_sakura")
			var m := MatchSim.new()
			m.setup(Tour.side_for(g, ["sakura"], "shiokaze"), Tour.side_for(g, ["yui"], "yunagi"), 42)
			var scr: Control = load("res://scripts/ui/match_screen.gd").new()
			scr.setup(main, {"mode": "single", "sim": m, "title": "練習試合　夕凪高校"})
			main.set_screen(scr)
		8:
			_shot("08_match")
			var c: RefCounted = Comp.create(g, "pref_team")
			c.play_round(0, {"won": true, "score": "3-1"})
			var b: Control = load("res://scripts/ui/bracket_screen.gd").new()
			b.setup(main, {"comp": c, "t": {"name": "夏季団体 県予選", "day": 2}, "intro": false})
			main.set_screen(b)
		9:
			_shot("09_bracket")
			var ro: Control = load("res://scripts/ui/roster_screen.gd").new()
			ro.setup(main, {})
			main.set_screen(ro)
		10:
			_shot("10_roster")
			var ca: Control = load("res://scripts/ui/calendar_screen.gd").new()
			ca.setup(main, {})
			main.set_screen(ca)
		11:
			_shot("11_calendar")
			g.set_flag("couple_sakura")
			g.route = "sakura_r"
			var rs: Control = load("res://scripts/ui/result_screen.gd").new()
			rs.setup(main, {"rank": "A", "score": 78, "T": "t2"})
			main.set_screen(rs)
		12:
			_shot("12_result")
			var sv: Control = load("res://scripts/ui/save_screen.gd").new()
			sv.setup(main, {"mode": "save"})
			main.set_screen(sv)
		13:
			_shot("13_save")
			var ga: Control = load("res://scripts/ui/gallery_screen.gd").new()
			ga.setup(main, {})
			main.set_screen(ga)
		14:
			_shot("14_gallery")
			var st: Control = load("res://scripts/ui/settings_screen.gd").new()
			st.setup(main, {})
			main.set_screen(st)
		15:
			_shot("15_settings")
			var cd: Control = main.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "告白しますか？", "body": "青木 桜に、自分の気持ちを伝えます。\nこの選択はあとから変えられません。", "options": ["伝える", "やめておく"]})
		16:
			_shot("16_confirm")
			quit(0)
	step += 1
	return false
