extends SceneTree
## F0: 24人共通基盤（キャストAPI・初期化・旧セーブ移行・ライバル判定）のヘッドレステスト。

const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")

var fails: Array[String] = []

func _check(label: String, got: Variant, want: Variant) -> void:
	if str(got) == str(want):
		print("PASS ", label, " -> ", got)
	else:
		fails.append("%s: got=%s want=%s" % [label, str(got), str(want)])
		print("FAIL ", label, " -> got=", got, " want=", want)

func _reset() -> Node:
	var g: Node = root.get_node("/root/Game")
	g.new_game(2401)
	return g

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	await process_frame
	_cast_cases()
	_init_cases()
	_migration_cases()
	_event_cases()
	_relationship_cases()
	if fails.is_empty():
		print("F0 TEST OK")
		quit(0)
	else:
		print("F0 TEST FAILED: ", fails)
		quit(1)

func _cast_cases() -> void:
	_check("all targets", Cast.ALL_TARGETS.size(), 24)
	_check("rival targets", Cast.RIVAL_TARGETS.size(), 10)
	_check("implemented", Cast.HEROINES.size(), 16)
	_check("schools", Cast.SCHOOL_ORDER.size(), 6)
	_check("sakura cid", Cast.cid_of("sakura"), "C05")
	_check("id for C02", Cast.id_for_cid("C02"), "mio")
	_check("school of akane", Cast.school_id_of("akane"), "yunagi")
	_check("school label of kuyo", Cast.school_label_of("kuyo"), "花篝")
	_check("grade of mio", Cast.grade_of("mio"), 3)
	_check("wave of honoka", Cast.wave_of("honoka"), 1)
	_check("rival akane", Cast.is_rival("akane"), true)
	_check("rival mio", Cast.is_rival("mio"), false)
	_check("target kuyo", Cast.is_target("kuyo"), true)
	_check("implemented kuyo", Cast.is_implemented("kuyo"), false)
	_check("initial sakura bond", Cast.initial_bond("sakura"), 15.0)
	_check("initial yui trust", Cast.initial_trust("yui"), 6.0)
	_check("shiokaze targets", Cast.targets_for_school("shiokaze", true).size(), 14)
	_check("yunagi targets", Cast.targets_for_school("yunagi", true).size(), 2)
	_check("all shiokaze targets", Cast.targets_for_school("shiokaze", false).size(), 14)
	for id: String in Cast.ALL_TARGETS:
		_check("name " + id, Cast.display_name(id) != "", true)
		_check("full name " + id, Cast.full_name(id) != "", true)
		_check("reading " + id, Cast.reading(id) != "", true)
		_check("profile " + id, Cast.profile(id) != "", true)
		_check("role " + id, Cast.role_label(id) != "", true)
		_check("skill " + id, Cast.skill_name(id) != "", true)
		_check("skill desc " + id, Cast.skill_desc(id) != "", true)
		_check("chat " + id, Cast.chat_lines(id).size() >= 8, true)
	_check("support makoto", Cast.support("makoto").get("name", ""), "真琴")

func _init_cases() -> void:
	var g := _reset()
	_check("new heroines", g.heroines.size(), 16)
	_check("new rivals", g.rivals.size(), 10)
	_check("new sakura bond", g.bond("sakura"), 15.0)
	_check("new sakura trust", g.trust("sakura"), 8.0)
	_check("new yui bond", g.bond("yui"), 4.0)
	_check("new yui trust", g.trust("yui"), 6.0)
	_check("new akane rival", g.rivals.has("akane"), true)
	_check("new kuyo rival", g.rivals.has("kuyo"), true)
	_check("save v2", g.to_dict().get("v", 0), 2)
	var d: Dictionary = g.to_dict()
	var g2: Node = root.get_node("/root/Game")
	g2.from_dict(d)
	_check("roundtrip heroines", g2.heroines.size(), 16)
	_check("roundtrip rivals", g2.rivals.size(), 10)
	_check("roundtrip bond", g2.bond("sakura"), 15.0)

func _migration_cases() -> void:
	var g := _reset()
	var old := {
		"v": 1, "seed": 7, "day": Cal.day_of(5, 10), "slot": "main1",
		"players": g.players.duplicate(true),
		"rivals": {"akane": 1.5},
		"heroines": {
			"sakura": {"bond": 30.0, "trust": 20.0, "last_day": 40, "chat_i": 2},
			"akane": {"bond": 12.0, "trust": 9.0, "last_day": 30, "chat_i": 1},
			"fuko": {"bond": 18.0, "trust": 24.0, "last_day": 35, "chat_i": 0},
		},
		"flags": {"summer_fixed": true}, "seen": {"sakura_c1": 2}, "route": "sakura_r",
		"coach_skill": 3.0, "team": 48.0, "scout": 10.0,
		"plan": {"main": "TR_BASIC", "sub": "TR_SERVE", "intensity": "normal", "rest": [], "doubles": ["sakura", "tsumugi"]},
		"lineup": {}, "results": {}, "fuko_work": {"progress": 0, "reports": 0, "verified": 0, "pending": 0, "explained": []},
		"log": [], "playtime": 12.0, "meta": {},
	}
	g.from_dict(old)
	_check("migration adds yui", g.heroines.has("yui"), true)
	_check("migration yui bond", g.bond("yui"), 4.0)
	_check("migration adds mio", g.heroines.has("mio"), true)
	_check("migration mio bond", g.bond("mio"), 10.0)
	_check("migration preserves sakura", g.bond("sakura"), 30.0)
	_check("migration preserves akane", g.bond("akane"), 12.0)
	_check("migration preserves fuko trust", g.trust("fuko"), 24.0)
	_check("migration adds rivals", g.rivals.size(), 10)
	_check("migration preserves rival", g.rivals.get("akane", -1.0), 1.5)
	_check("migration adds kuyo", g.rivals.has("kuyo"), true)
	_check("migration route", g.route, "sakura_r")
	_check("migration v2 on save", g.to_dict().get("v", 0), 2)

func _event_cases() -> void:
	var g := _reset()
	g.day = Cal.day_of(4, 1)
	_check("akane before start", g.next_event("akane"), "")
	_check("mio before start", g.next_event("mio"), "")
	g.day = Cal.day_of(4, 20)
	_check("akane c1", g.next_event("akane"), "akane_c1")
	_check("mio c1", g.next_event("mio"), "mio_c1")
	g.day = Cal.day_of(5, 11)
	_check("rival weekday unavailable", g.availability("akane").ok, false)
	_check("home weekday available", g.availability("mio").ok, true)
	g.day = Cal.day_of(4, 19)
	g.seen["com_02"] = g.day
	g.seen["com_01"] = g.day
	_check("rival met by joint", g.has_met("kuyo"), true)
	_check("home met by prologue", g.has_met("mio"), true)
	var g2 := _reset()
	_check("rival not met without com_02", g2.has_met("kuyo"), false)
	_check("home not met without com_01", g2.has_met("mio"), false)
	g2.seen["com_02"] = 10
	g2.seen["com_01"] = 10
	_check("rival met after com_02", g2.has_met("kuyo"), true)
	_check("home met after com_01", g2.has_met("mio"), true)

func _relationship_cases() -> void:
	_check("sakura relationships", Cast.relationships_for("sakura").size() >= 2, true)
	_check("kuyo relationships", Cast.relationships_for("kuyo").size() >= 2, true)
	var r: Dictionary = Cast.relationships_for("sakura")[0]
	_check("relationship fields", r.has("category") and r.has("current") and r.has("development"), true)
	_check("53 relationships loaded", Cast.relationships_for("you").size() >= 10, true)
