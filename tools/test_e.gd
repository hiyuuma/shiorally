extends SceneTree
## ②-E 雨宮結衣の解放条件・ルート・D1・TRUE END分岐のヘッドレステスト。
const Cal = preload("res://scripts/data/calendar.gd")
var fails: Array[String] = []

func _check(label: String, got: String, want: String) -> void:
	if got == want:
		print("PASS ", label, " -> ", got)
	else:
		fails.append("%s: got=%s want=%s" % [label, got, want])
		print("FAIL ", label, " -> got=", got, " want=", want)

func _reset() -> Node:
	var g: Node = root.get_node("/root/Game")
	g.new_game(201)
	return g

func _at(g: Node, m: int, d: int, b: float = 0.0, t: float = 0.0) -> void:
	g.day = Cal.day_of(m, d)
	g.heroines.yui.bond = b
	g.heroines.yui.trust = t
	g.heroines.yui.last_day = g.day - 10

func _common_cases() -> void:
	var g := _reset()
	_at(g, 4, 19)
	_check("yui before 4/20", g.next_event("yui"), "")
	_at(g, 4, 20)
	_check("yui c1", g.next_event("yui"), "yui_c1")
	g.seen["yui_c1"] = g.day
	_at(g, 4, 25, 12.0, 12.0)
	_check("yui c2", g.next_event("yui"), "yui_c2")
	g.seen["yui_c2"] = g.day
	_at(g, 5, 2, 19.0, 19.0)
	_check("yui c3", g.next_event("yui"), "yui_c3")
	g.seen["yui_c3"] = g.day
	_at(g, 5, 21, 26.0, 26.0)
	_check("yui c4", g.next_event("yui"), "yui_c4")
	g.seen["yui_c4"] = g.day
	_at(g, 6, 16, 40.0, 35.0)
	_check("yui s1", g.next_event("yui"), "yui_s1")
	g.seen["yui_s1"] = g.day
	_at(g, 7, 2, 55.0, 48.0)
	_check("yui s2", g.next_event("yui"), "yui_s2")
	g.seen["yui_s2"] = g.day
	_at(g, 9, 4, 60.0, 55.0)
	_check("yui c5", g.next_event("yui"), "yui_c5")
	g.seen["yui_c5"] = g.day
	_at(g, 10, 2, 90.0, 0.0)
	_check("yui c6 waits for fall tournament", g.next_event("yui"), "")
	_at(g, 11, 16, 90.0, 0.0)
	_check("yui c6", g.next_event("yui"), "yui_c6")

func _romance_cases() -> void:
	var g := _reset()
	g.route = "yui_r"
	g.set_flag("route_yui_r")
	_at(g, 7, 2, 50.0, 40.0)
	_check("yui r1", g._route_event("yui", 50.0, 40.0), "yui_r1")
	g.seen["yui_r1"] = g.day
	_at(g, 9, 21, 48.0, 45.0)
	_check("yui r2", g._route_event("yui", 48.0, 45.0), "yui_r2")
	g.seen["yui_r2"] = g.day
	g.day = Cal.day_of(11, 2)
	_check("yui confession available", str(g.confession_available("yui")), "true")
	g.set_flag("confess_ok", true)
	g.seen["yui_r3"] = g.day
	g.set_flag("dating", true)
	_at(g, 1, 11, 78.0, 60.0)
	_check("yui r4", g._route_event("yui", 78.0, 60.0), "yui_r4")
	g.seen["yui_r4"] = g.day
	g.set_flag("couple_yui", true)
	_at(g, 2, 25, 88.0, 84.0)
	_check("yui D1 romance", g._route_event("yui", 88.0, 84.0), "yui_d1")
	g.seen["yui_d1"] = g.day
	g.results["T"] = "t2"
	_check("yui TRUE romance", g.ending_event(), "yui_end_true")
	g.seen.erase("yui_d1")
	_check("yui no D1 falls back", g.ending_event(), "yui_end_r")

func _friendship_cases() -> void:
	var g := _reset()
	g.route = "yui_f"
	g.set_flag("route_yui_f")
	_at(g, 7, 2, 40.0, 50.0)
	_check("yui f1", g._route_event("yui", 40.0, 50.0), "yui_f1")
	g.seen["yui_f1"] = g.day
	_at(g, 9, 21, 40.0, 48.0)
	_check("yui f2", g._route_event("yui", 40.0, 48.0), "yui_f2")
	g.seen["yui_f2"] = g.day
	_at(g, 11, 2, 40.0, 62.0)
	_check("yui f3", g._route_event("yui", 40.0, 62.0), "yui_f3")
	g.seen["yui_f3"] = g.day
	_at(g, 1, 11, 40.0, 76.0)
	_check("yui f4", g._route_event("yui", 40.0, 76.0), "yui_f4")
	g.seen["yui_f4"] = g.day
	g.set_flag("friend_pact", true)
	_at(g, 2, 25, 88.0, 84.0)
	_check("yui D1 friendship", g._route_event("yui", 88.0, 84.0), "yui_d1")
	g.seen["yui_d1"] = g.day
	g.results["T"] = "t3"
	_check("yui TRUE friendship", g.ending_event(), "yui_end_true")
	g.results["T"] = "t1"
	_check("yui low result falls back", g.ending_event(), "yui_end_f")

func _revise_case() -> void:
	var g := _reset()
	g.route = "yui_r"
	g.set_flag("route_yui_r")
	g.set_flag("confession_failed", true)
	g.seen["yui_r1"] = 100
	g.seen["yui_r2"] = 120
	g.seen["yui_r3"] = 150
	_at(g, 12, 1, 70.0, 60.0)
	_check("yui revise", g._route_event("yui", 70.0, 60.0), "yui_revise")
	g.day = Cal.day_of(1, 5)
	_check("yui revise expired", g._route_event("yui", 70.0, 60.0), "")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	await process_frame
	_common_cases()
	_romance_cases()
	_friendship_cases()
	_revise_case()
	if fails.is_empty():
		print("E TEST OK")
		quit(0)
	else:
		print("E TEST FAILED: ", fails)
		quit(1)
