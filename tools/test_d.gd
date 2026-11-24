extends SceneTree
## ②-D 卒業前エピローグとTRUE END分岐のヘッドレステスト。
const Cal = preload("res://scripts/data/calendar.gd")
var fails: Array[String] = []

func _check(label: String, got: String, want: String) -> void:
	if got == want:
		print("PASS ", label, " -> ", got)
	else:
		fails.append("%s: got=%s want=%s" % [label, got, want])
		print("FAIL ", label, " -> got=", got, " want=", want)

func _d1_case(h: String, mode: String) -> void:
	var g: Node = root.get_node("/root/Game")
	g.new_game(101)
	g.route = h + "_" + mode
	g.set_flag("route_" + g.route)
	g.day = Cal.day_of(2, 25)
	g.heroines[h].last_day = g.day - 5
	if mode == "r":
		g.seen[h + "_r4"] = g.day - 20
		g.set_flag("couple_" + h)
	else:
		g.seen[h + "_f4"] = g.day - 20
		g.set_flag("friend_pact")
	g.heroines[h].bond = 88.0
	g.heroines[h].trust = 84.0
	_check(h + " D1", g._route_event(h, 88.0, 84.0), h + "_d1")
	g.seen[h + "_d1"] = g.day
	g.results["T"] = "t2"
	_check(h + " TRUE", g.ending_event(), h + "_end_true")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	await process_frame
	for h: String in ["sakura", "akane", "fuko"]:
		_d1_case(h, "r")
	for h: String in ["sakura", "akane", "fuko"]:
		_d1_case(h, "f")

	# TRUE ENDはD1視聴と高関係・高成績が揃った時だけ。
	var g: Node = root.get_node("/root/Game")
	g.new_game(102)
	g.route = "sakura_r"
	g.set_flag("route_sakura_r")
	g.set_flag("couple_sakura")
	g.seen["sakura_r4"] = 200
	g.heroines.sakura.bond = 88.0
	g.heroines.sakura.trust = 84.0
	g.results["T"] = "t2"
	_check("no D1 falls back", g.ending_event(), "sakura_end_r")
	g.seen["sakura_d1"] = 230
	g.heroines.sakura.bond = 70.0
	_check("low bond falls back", g.ending_event(), "sakura_end_r")
	g.heroines.sakura.bond = 88.0
	g.results["T"] = "t0"
	_check("low result falls back", g.ending_event(), "sakura_end_r")

	if fails.is_empty():
		print("D TEST OK")
		quit(0)
	else:
		print("D TEST FAILED: ", fails)
		quit(1)
