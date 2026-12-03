extends Node

const TourScript = preload("res://scripts/sim/tournament.gd")
const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")

## スマッシュ・ガールズ スモークテスト
## 実行: godot --headless --path . test/test_suite.tscn
## 出力: [game-generic-tests] PASS: N checks

var _ok := 0
var _ng := 0

func _ready() -> void:
	print("[game-generic-tests] start")
	_test_new_game()
	print("[game-generic-tests] new_game ok")
	_test_story()
	print("[game-generic-tests] story ok")
	_test_roster()
	print("[game-generic-tests] roster ok")
	_test_match()
	print("[game-generic-tests] match ok")
	_test_team()
	print("[game-generic-tests] team ok")
	_test_save_roundtrip()
	print("[game-generic-tests] save ok")
	_test_dates()
	print("[game-generic-tests] dates ok")
	_test_events()
	print("[game-generic-tests] events ok")
	_test_after_story()
	print("[game-generic-tests] after story ok")
	print("[game-generic-tests] PASS: %d checks" % _ok)
	if _ng > 0:
		print("[game-generic-tests] FAIL: %d checks" % _ng)
		get_tree().quit(1)
	else:
		get_tree().quit(0)

func _check(cond: bool, label: String) -> void:
	if cond:
		_ok += 1
	else:
		_ng += 1
		print("[game-generic-tests] NG: ", label)

func _test_new_game() -> void:
	var g: Node = get_node("/root/Game")
	g.new_game(7)
	_check(g.day == 0, "day starts at 0")
	_check(g.team > 30.0 and g.team < 80.0, "team rating in range")
	_check(g.players.size() == 12, "12 shiokaze players")
	_check(g.bond("sakura") >= 0.0, "bond starts non-negative")
	_check(not g.has_met("sakura"), "sakura not met at start")

func _test_story() -> void:
	var g: Node = get_node("/root/Game")
	_check(g.story.size() >= 88, "story events loaded")
	_check(g.story.size() >= 88, "88+ story events")
	var missing := 0
	for id: String in g.story:
		var ev: Dictionary = g.story[id]
		if not ev.has("ops") or not (ev["ops"] is Array) or ev["ops"].is_empty():
			missing += 1
	_check(missing == 0, "every event has ops")
	for id: String in ["sakura_c1", "akane_c1", "fuko_c1", "sakura_end_r", "sakura_end_f", "akane_end_r", "fuko_end_f"]:
		_check(g.story.has(id), "event exists: " + id)

func _test_roster() -> void:
	var g: Node = get_node("/root/Game")
	_check(g.roster["schools"].size() >= 32, "32+ schools")
	_check(g.roster["players"].size() >= 300, "300+ players")
	_check(g.roster["players"].has("p00_0"), "p00_0 exists")
	_check(g.roster["players"].has("akane"), "akane exists")
	_check(g.roster["players"].has("sakura"), "sakura exists")

func _test_match() -> void:
	var g: Node = get_node("/root/Game")
	var a: Dictionary = TourScript.side_for(g, ["sakura"], "shiokaze")
	var b: Dictionary = TourScript.side_for(g, ["p00_0"], "p00")
	var m: RefCounted = load("res://scripts/sim/match_sim.gd").new()
	m.setup(a, b, 12345, false)
	var winner: int = m.play_out()
	_check(winner == 0 or winner == 1, "match winner is 0/1")
	_check(m.games[0] >= 3 or m.games[1] >= 3, "match reaches 3 games")
	_check(m.games[0] <= 3 and m.games[1] <= 3, "match games capped at 3")

func _test_team() -> void:
	var g: Node = get_node("/root/Game")
	var r: Dictionary = TourScript.quick_team(g, "shiokaze", "p00", 999)
	_check(r.has("winner") and (r["winner"] == 0 or r["winner"] == 1), "team winner valid")
	_check(r.has("wins") and r["wins"].size() == 2, "team wins present")

func _test_save_roundtrip() -> void:
	var g: Node = get_node("/root/Game")
	g.day = 123
	g.team = 55.5
	var before: float = g.bond("sakura")
	g.add_rel("sakura", 12.0, 9.0)
	var d: Dictionary = g.to_dict()
	g.day = 0
	g.team = 0.0
	g.from_dict(d)
	_check(g.day == 123, "save roundtrip day")
	_check(abs(g.team - 55.5) < 0.01, "save roundtrip team")
	_check(abs(g.bond("sakura") - (before + 12.0)) < 0.01, "save roundtrip bond")

func _test_dates() -> void:
	var g: Node = get_node("/root/Game")
	g.new_game(11)
	g.seen["com_01"] = 0
	g.heroines["sakura"].bond = 24.0
	var holiday := Cal.day_of(5, 3)
	for d: int in range(Cal.day_of(4, 20), Cal.day_of(8, 31)):
		if Cal.is_holiday(d) and not Cal.is_exam(d) and Cal.tournament(d).is_empty():
			holiday = d
			break
	g.day = holiday
	g.slot = "main1"
	_check(g.date_spots().size() == 3, "three date spots")
	_check(g.date_available("sakura"), "date available on holiday")
	var eid: String = g.date_event("sakura", "cafe")
	_check(eid != "" and g.story.has(eid), "date event generated")
	var info: Dictionary = g.record_date("sakura", "cafe")
	_check(bool(info.get("first", false)), "date memory recorded")
	_check(g.date_memory_unlocked("sakura", "cafe"), "date memory unlocked")
	_check(not g.date_available("sakura"), "one date per day")
	var save: Dictionary = g.to_dict()
	g.new_game(12)
	g.from_dict(save)
	_check(g.date_count("sakura") == 1 and g.meta.get("last_date_day", -1) == holiday, "date state roundtrip")

func _test_events() -> void:
	var g: Node = get_node("/root/Game")
	g.new_game(3)
	g.day = 1
	g.set_flag("met_sakura")
	var e: String = g.next_event("sakura")
	_check(e == "" or g.story.has(e), "next_event returns known id")
	_check(g.event_story_exists("sakura_c1"), "event_story_exists works")

func _test_after_story() -> void:
	var g: Node = get_node("/root/Game")
	g.new_game(5)
	var n := 0
	for hid: String in Cast.HEROINES:
		var data: Dictionary = g.after_story(hid)
		if not data.is_empty() and (data.get("lines", []) as Array).size() >= 7:
			n += 1
	_check(n == 16, "16 after stories loaded")
	var eid: String = g.after_event("sakura")
	_check(eid == "__after_sakura" and g.story.has(eid), "after story event generated")
	var ops: Array = (g.story.get(eid, {}) as Dictionary).get("ops", [])
	_check(ops.size() >= 10, "after story has enough ops")
	var has_show := false
	var has_say := false
	var has_hide := false
	for op: Array in ops:
		if str(op[0]) == "show":
			has_show = true
		if str(op[0]) == "say":
			has_say = true
		if str(op[0]) == "hide":
			has_hide = true
	_check(has_show and has_say and has_hide, "after story uses sprite and dialogue")
	_check(g.after_title("sakura").contains("After Story"), "after story title")
