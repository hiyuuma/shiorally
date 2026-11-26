extends SceneTree
## v1.2: 休日デート、回収レポート、物語ガイドの学校・学年フィルタとTRUE END条件を検証する。

const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")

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

func _find_cmd_button(n: Node, title: String) -> Button:
	if n == null:
		return null
	if n is Button and str(n.get_meta("title", "")) == title:
		return n as Button
	for c in n.get_children():
		var r := _find_cmd_button(c, title)
		if r != null:
			return r
	return null

func _find_label(n: Node, needle: String) -> Label:
	if n == null:
		return null
	if n is Label and (n as Label).text.contains(needle):
		return n as Label
	for c in n.get_children():
		var r := _find_label(c, needle)
		if r != null:
			return r
	return null

func _holiday() -> int:
	for d: int in range(Cal.day_of(4, 20), Cal.day_of(8, 31)):
		if Cal.is_holiday(d) and not Cal.is_exam(d) and Cal.tournament(d).is_empty():
			return d
	return Cal.day_of(5, 3)

func _run() -> void:
	await _wait(0.9)
	await main.new_game()
	await _wait(0.5)
	main.flow.stop()
	await _wait(0.2)
	var g: Node = main.game
	g.seen["com_01"] = 0
	g.heroines["sakura"].bond = 24.0
	g.heroines["sakura"].trust = 20.0
	g.day = _holiday()
	g.slot = "main1"

	_check(g.date_spots().size() == 3, "3 date spots")
	_check(g.date_spot("cafe").has("bg"), "date spot has background")
	_check(g.date_available("sakura"), "sakura can date on a holiday")
	_check(not g.date_available("akane"), "unmet heroine cannot date")
	var eid: String = g.date_event("sakura", "cafe")
	_check(eid != "" and g.story.has(eid), "date event is generated")
	var ev: Dictionary = g.story.get(eid, {})
	var has_title := false
	var has_choice := false
	for op: Array in ev.get("ops", []):
		if str(op[0]) == "title":
			has_title = true
		if str(op[0]) == "choice":
			has_choice = true
			var opts: Array = op[1]
			_check(opts.size() == 2, "date has two choices")
			_check((opts[0] as Dictionary).has("fx") and (opts[0] as Dictionary).has("goto"), "date choice has fx and goto")
	_check(has_title and has_choice, "date event has title and choice")
	_check(ev.get("labels", {}).has("JOIN"), "date event has JOIN label")
	for h: String in Cast.HEROINES:
		for s: Dictionary in g.date_spots():
			var de: String = g.date_event(h, str(s.get("id", "")))
			if de == "" or not g.story.has(de):
				_check(false, "date event for %s/%s" % [h, str(s.get("id", ""))])
	_check(true, "all 16 heroines have 3 date events")

	var hub: Control = load("res://scripts/ui/hub_screen.gd").new()
	hub.setup(main, {})
	main.set_screen(hub)
	await _wait(0.4)
	hub._show_commands()
	var date_btn := _find_cmd_button(hub, "デートする")
	_check(date_btn != null and not date_btn.disabled, "hub shows enabled date button on holiday")
	if date_btn != null:
		date_btn.pressed.emit()
	await _wait(0.2)
	var partner_btn := _find_cmd_button(hub, Cast.full_name("sakura"))
	_check(partner_btn != null, "date partner list shows sakura")
	if partner_btn != null:
		partner_btn.pressed.emit()
	await _wait(0.2)
	var spot_btn := _find_cmd_button(hub, "汐見の遊歩道")
	_check(spot_btn != null, "date spot list shows seaside")
	var acts: Array = []
	hub.action_chosen.connect(func(a: Dictionary) -> void: acts.append(a))
	if spot_btn != null:
		spot_btn.pressed.emit()
	await _wait(0.3)
	_check(acts.size() == 1 and str(acts[0].get("kind", "")) == "date", "date action is emitted")
	if acts.size() == 1:
		var payload: Dictionary = acts[0].get("arg", {})
		_check(str(payload.get("heroine", "")) == "sakura", "date action heroine")
		_check(str(payload.get("spot", "")) == "seaside", "date action spot")

	var info: Dictionary = g.record_date("sakura", "seaside")
	_check(bool(info.get("first", false)), "first date is recorded")
	_check(g.date_memory_unlocked("sakura", "seaside"), "date memory is unlocked")
	_check(g.date_count("sakura") == 1, "date count increments")
	_check(not g.date_available("sakura"), "one date per day")
	var again: Dictionary = g.record_date("sakura", "seaside")
	_check(not bool(again.get("first", true)), "repeat date is not first")
	_check(g.date_count("sakura") == 2, "repeat date increments count")

	var old := {"v": 2, "day": 10, "meta": {}}
	g.from_dict(old)
	_check(g.meta.has("date_memories") and g.meta.has("date_counts") and g.meta.has("last_date_day"), "old save gets date defaults")

	# 物語ガイド: 学校・学年フィルタとTRUE END条件
	var sg: Control = main.open_screen("res://scripts/ui/story_guide_screen.gd", {})
	await _wait(0.5)
	_check(sg != null and is_instance_valid(sg), "story guide opens")
	var all_tab := _find_button(sg, "全員")
	_check(all_tab != null, "story guide has all tab")
	if all_tab != null:
		all_tab.pressed.emit()
	await _wait(0.2)
	var school_btn := _find_button(sg, "汐風")
	_check(school_btn != null, "story guide has school filter")
	if school_btn != null:
		school_btn.pressed.emit()
	await _wait(0.2)
	var ids: Array = sg._ordered_ids()
	var only_shiokaze := true
	for hid: String in ids:
		if Cast.school_id_of(hid) != "shiokaze":
			only_shiokaze = false
	_check(only_shiokaze and ids.size() > 0, "school filter limits rows")
	var grade_btn := _find_button(sg, "1年")
	_check(grade_btn != null, "story guide has grade filter")
	if grade_btn != null:
		grade_btn.pressed.emit()
	await _wait(0.2)
	ids = sg._ordered_ids()
	var only_first := true
	for hid: String in ids:
		if Cast.grade_of(hid) != 1:
			only_first = false
	_check(only_first, "grade filter limits rows")
	_check(_find_label(sg, "TRUE END") != null, "story guide shows TRUE END conditions")
	if is_instance_valid(sg):
		sg.close_screen()
	await _wait(0.3)

	# ギャラリー: 5タブ・デート思い出・回収レポート
	var gal: Control = main.open_screen("res://scripts/ui/gallery_screen.gd", {"tab": 4})
	await _wait(0.5)
	_check(gal != null and is_instance_valid(gal), "gallery opens on collection tab")
	_check(_find_button(gal, "回収") != null, "gallery has collection tab")
	_check(_find_label(gal, "全体回収率") != null, "collection report shows overall rate")
	_check(_find_label(gal, "次に狙う3人") != null, "collection report shows next targets")
	_check(_find_button(gal, "未回収CGを見る") != null, "collection report links to missing CG")
	if is_instance_valid(gal):
		gal.close_screen()
	await _wait(0.3)
	var gal2: Control = main.open_screen("res://scripts/ui/gallery_screen.gd", {"tab": 2})
	await _wait(0.5)
	_check(_find_label(gal2, "思い出") != null, "date memories tab shows summary")
	_check(_find_button(gal2, "すべて") != null, "date tab has school filter")
	if is_instance_valid(gal2):
		gal2.close_screen()
	await _wait(0.3)

	var sv: Control = main.open_screen("res://scripts/ui/save_screen.gd", {"mode": "save"})
	await _wait(0.4)
	_check(sv != null and sv.has_method("_share_code") and sv.has_method("_save_code_file"), "save screen has share/file methods")
	if is_instance_valid(sv):
		sv.close_screen()

	if failures.is_empty():
		print("DATE COLLECTION PROBE OK")
		quit(0)
	else:
		print("DATE COLLECTION PROBE FAILED: ", failures)
		quit(1)
