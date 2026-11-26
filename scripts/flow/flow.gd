extends Node
## 年間の進行。UIモードでは main の画面を使い、ボットモード（agent != null）では画面なしで進める。

const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")
const UI = preload("res://scripts/ui/ui_kit.gd")
const Competition = preload("res://scripts/sim/competition.gd")
const Tour = preload("res://scripts/sim/tournament.gd")
const MatchSim = preload("res://scripts/sim/match_sim.gd")
const StoryRunner = preload("res://scripts/flow/story_runner.gd")

signal year_finished(result: Dictionary)

var main: Node            # UIモードのルート（ボット時は null）
var agent: RefCounted     # ボット（choose(game, slot)・pick(eid, opts)・lineup(game)）
var game: Node
var running := false
var hub: Control
var _gen := 0
var day_report: Array = []

func _ready() -> void:
	game = get_node("/root/Game")

func start() -> void:
	_run()

func resume() -> void:
	_run()

func stop() -> void:
	running = false
	_gen += 1

func _ui() -> bool:
	return agent == null and main != null

# ================================================================ メインループ
func _run() -> void:
	_gen += 1
	var gen := _gen
	running = true
	hub = null
	while running and gen == _gen:
		if game.day > Cal.day_of(3, 25):
			break
		if game.slot == "morning":
			if game.day == Cal.day_of(3, 25):
				await _ending()
				return
			if _ui() and game.day > 0:
				main.autosave()
			await _morning()
			if gen != _gen:
				return
			game.slot = "main1"
			continue
		if game.slot == "main1" or game.slot == "main2":
			if _tournament_today().size() > 0:
				game.slot = "night"
				continue
			var act: Dictionary = await _choose(game.slot)
			if gen != _gen:
				return
			if act.is_empty():
				continue
			await _perform(act)
			if gen != _gen:
				return
			if bool(act.get("free", false)):
				continue
			if game.slot == "main1" and Cal.is_holiday(game.day):
				game.slot = "main2"
			else:
				game.slot = "night"
			continue
		if game.slot == "night":
			var act2: Dictionary = await _choose("night")
			if gen != _gen:
				return
			if act2.is_empty():
				continue
			await _perform(act2)
			if gen != _gen:
				return
			if bool(act2.get("free", false)):
				continue
			game.slot = "done"
			continue
		if game.slot == "done":
			_end_day()
			if _ui():
				main.sfx("day")
				await _show_day_report()
			continue

func _tournament_today() -> Dictionary:
	var t := Cal.tournament(game.day)
	if t.is_empty() or str(t.kind) == "joint":
		return {}
	match str(t.id):
		"nat_team":
			if not game.flag("shiokaze_nat"):
				return {}
		"nat_indiv":
			if not game.flag("nat_indiv_sakura"):
				return {}
	return t

# ================================================================ 朝
func _morning() -> void:
	day_report = []
	var d: int = game.day
	if d == Cal.day_of(8, 31):
		game.finalize_summer()
	if d == Cal.day_of(9, 1):
		game.retire_third_years()
		game.lineup = {}
		var names: Array = []
		for pid: String in game.THIRD_YEARS:
			names.append(Cast.display_name(pid))
		_note("3年生（%s）が引退した。新体制のスタート。" % "・".join(names))
	if d == Cal.day_of(10, 1) and game.route == "":
		_note("想いの行き先を決めないまま、季節は秋へ。")
	var fe := Cal.fixed_event(d)
	if fe != "" and not game.seen.has(fe):
		await _play_event(fe)
	var t := Cal.tournament(d)
	if not t.is_empty() and str(t.kind) == "joint":
		await _joint_practice()
	var tt := _tournament_today()
	if not tt.is_empty():
		await _tournament_day(tt)

func _note(text: String) -> void:
	day_report.append(text)
	if _ui():
		main.toast(text, UI.SEA_DEEP)

# ================================================================ 行動
func _choose(slot: String) -> Dictionary:
	if agent != null:
		return agent.choose(game, slot)
	if hub == null or not is_instance_valid(hub) or main.current_screen != hub:
		hub = load("res://scripts/ui/hub_screen.gd").new()
		hub.setup(main, {})
		main.set_screen(hub)
		main.music("daily" if not Cal.is_camp(game.day) else "practice")
	else:
		hub.refresh()
	main.music("daily" if not Cal.is_camp(game.day) else "practice")
	var act: Dictionary = await hub.action_chosen
	return act

func _perform(act: Dictionary) -> void:
	var k := str(act.kind)
	var arg: Variant = act.get("arg", "")
	match k:
		"date":
			var d: Dictionary = arg if arg is Dictionary else {}
			var h := str(d.get("heroine", ""))
			var spot := str(d.get("spot", ""))
			if not game.date_available(h) or game.date_spot(spot).is_empty():
				_result_text("今日はデートの約束ができなかった。")
				return
			var ev: String = game.date_event(h, spot)
			if ev == "":
				_result_text("デートの行き先が見つからなかった。")
				return
			await _play_event(ev)
			var info: Dictionary = game.record_date(h, spot)
			var s: Dictionary = game.date_spot(spot)
			_result_text("%sと%sへデート。%s（好感・信頼が深まった）" % [
				Cast.display_name(h), str(s.get("short", "街")),
				"初めての思い出を記録した" if bool(info.get("first", false)) else "思い出を重ねた",
			])
		"talk":
			var h := str(arg)
			if h == "team":
				game.team = minf(100.0, game.team + 2.5)
				for pid: String in game.active_players():
					game.players[pid].fatigue = maxf(0.0, float(game.players[pid].fatigue) - 3.0)
				_result_text("部員たちと話した。部の雰囲気が少し良くなった（雰囲気 +2）")
				return
			var ev: String = game.next_event(h)
			if ev != "" and game.story.has(ev):
				await _play_event(ev)
				_after_event(ev)
			else:
				await _chat(h)
		"confess":
			var h2 := str(arg)
			game.set_flag("confess_ok", game.confess_ready(h2))
			await _play_event(h2 + "_r3")
		"route":
			var parts: Array = str(arg).split(":")
			game.choose_route(str(parts[0]), str(parts[1]))
			if _ui():
				main.sfx("notify")
				main.toast("%sとの物語を歩むと決めた（%s）" % [Cast.display_name(str(parts[0])), "恋愛" if str(parts[1]) == "r" else "友情"], Cast.color_of(str(parts[0])))
		"coach":
			var pid := str(arg)
			var g: Dictionary = game.coach_player(pid)
			var parts2: Array = []
			for key: String in g:
				parts2.append("%s +%.1f" % [game.KEY_JA[key], float(g[key])])
			_result_text("%sを個別指導した：%s" % [str(game.roster.players[pid].short), "、".join(parts2)])
		"analysis":
			var p: Array = str(arg).split(":")
			_result_text(game.analysis(str(p[0]), str(p[1]) if p.size() > 1 else ""))
		"study":
			game.coach_skill += 1.0
			game.scout = minf(100.0, game.scout + 2.0)
			_result_text("試合映像とノートで自主研究した（指導力 +1）")
		"rest":
			for pid2: String in game.active_players():
				game.players[pid2].fatigue = maxf(0.0, float(game.players[pid2].fatigue) - 6.0)
			game.team = minf(100.0, game.team + 1.0)
			_result_text("今日は早めに切り上げ、部員を休ませた（疲労 −6）")
		"message":
			var h3 := str(arg)
			var ev2: String = game.next_message(h3)
			if ev2 != "" and game.story.has(ev2):
				await _play_event(ev2)
			else:
				game.add_rel(h3, 1, 1)
				_result_text("%sにメッセージを送った。短い返事が来た。" % Cast.display_name(h3))
		"selfstudy":
			game.coach_skill += 0.6
			_result_text("夜、戦術ノートを整理した（指導力 +0.6）")
		"sleep":
			for pid3: String in game.active_players():
				game.players[pid3].fatigue = maxf(0.0, float(game.players[pid3].fatigue) - 3.0)
			_result_text("早めに休んだ。")

func _result_text(t: String) -> void:
	day_report.append(t)
	if _ui():
		main.toast(t, UI.SEA_DEEP)

func _after_event(ev: String) -> void:
	var h := ev.split("_")[0]
	if ev.ends_with("_revise") and game.flag("revision_accepted"):
		game.switch_to_friendship(h)
		if _ui():
			main.toast("%sとは、友達として歩き直すことにした" % Cast.display_name(h), Cast.color_of(h))

func _chat(h: String) -> void:
	var hs: Dictionary = game.heroines[h]
	var lines: Array = Cast.chat_lines(h)
	if lines.is_empty():
		return
	var i := int(hs.get("chat_i", 0)) % lines.size()
	hs.chat_i = i + 1
	var gain := 2.0 if int(hs.get("chat_day", -9)) != game.day else 0.5
	game.add_rel(h, gain, 1.0)
	hs.chat_day = game.day
	if _ui() and hub != null:
		await hub.show_chat(h, str(lines[i][0]), str(lines[i][1]), gain)

func _play_event(eid: String) -> void:
	if agent != null:
		StoryRunner.run(game, eid, func(e: String, opts: Array) -> int: return agent.pick(game, e, opts))
		return
	hub = null
	await main.play_event(eid)

# ================================================================ 日の終わり
func _end_day() -> void:
	var d: int = game.day
	var practiced := false
	if not Cal.is_exam(d) and _tournament_today().is_empty() and str(Cal.tournament(d).get("kind", "")) != "joint":
		var r: Dictionary = game.apply_practice(Cal.is_camp(d))
		practiced = not (r.gains as Dictionary).is_empty()
		if practiced:
			game.meta["last_gains"] = r.gains
	elif Cal.is_exam(d):
		day_report.append("試験期間のため部活は休み。")
	game.overnight()
	game.day += 1
	game.slot = "morning"
	game.meta["practiced"] = practiced
	var gains: Dictionary = {}
	if practiced:
		gains = (game.meta.get("last_gains", {}) as Dictionary).duplicate(true)
	game.meta["pending_report"] = {
		"label": Cal.date_label(d),
		"practiced": practiced,
		"menu": str(game.MENU_JA.get(str(game.plan.main), "")),
		"sub": str(game.MENU_JA.get(str(game.plan.sub), "")),
		"intensity": str(game.INTENSITY[str(game.plan.intensity)].ja),
		"gains": gains,
		"lines": day_report.duplicate(),
		"team": int(game.team),
		"fatigue": _average_fatigue(),
	}

func _average_fatigue() -> int:
	var total := 0.0
	var n := 0
	for pid: String in game.active_players():
		total += float(game.players[pid].fatigue)
		n += 1
	return int(round(total / maxf(1.0, float(n))))

func _show_day_report() -> void:
	if hub != null and is_instance_valid(hub) and main.current_screen == hub:
		var snap: Dictionary = game.meta.get("pending_report", {})
		await hub.show_day_transition(snap)
		game.meta.erase("pending_report")

# ================================================================ 合同練習（4/19）
func _joint_practice() -> void:
	# チュートリアルを兼ねた練習試合（結果は成績に影響しない）
	if agent != null:
		return
	var m := MatchSim.new()
	m.setup(Tour.side_for(game, ["sakura"], "shiokaze"), Tour.side_for(game, ["yui"], "yunagi"), int(game.seed_value) + 419)
	var scr: Control = load("res://scripts/ui/match_screen.gd").new()
	scr.setup(main, {"mode": "single", "sim": m, "title": "練習試合　夕凪高校との合同練習", "practice": true, "tutorial": true})
	hub = null
	main.set_screen(scr)
	await scr.done
	game.add_rel("akane", 2, 2)

# ================================================================ 大会
func _rounds_today(c: RefCounted, t: Dictionary) -> int:
	var n: int = c.bracket.size()
	var dayn := int(t.get("day", 1))
	match str(t.id):
		"pref_team", "fall_team", "nat_team":
			return 3 if dayn == 1 else 2
		"pref_indiv":
			return 3 if dayn == 1 else 3
		"winter_team":
			return 3
		"nat_indiv":
			return 5
	return 1

func _tournament_day(t: Dictionary) -> void:
	var tid := str(t.id)
	var key := "comp_" + tid
	var c: RefCounted
	if game.meta.has(key):
		c = Competition.from_dict(game, game.meta[key])
	else:
		c = Competition.create(game, tid)
		if c.kind == "team":
			if game.lineup.is_empty() or Tour.valid_lineup(game.lineup) != "":
				game.lineup = Tour.auto_lineup(game, "shiokaze")
			if agent != null and agent.has_method("lineup"):
				var lu: Dictionary = agent.lineup(game)
				if not lu.is_empty():
					game.lineup = lu
		else:
			await _indiv_entry(c)
	if _ui():
		main.music("match")
		await _tournament_intro(c, t)
	var n := _rounds_today(c, t)
	for i in n:
		if c.done():
			break
		var opp: String = c.our_opponent()
		if opp == "":
			c.play_round()
			continue
		var res: Dictionary = await _our_match(c, opp, t)
		c.play_round(0 if bool(res.won) else 1, res)
		if tid == "pref_team" and not _lineup_has(game.lineup, "sakura"):
			game.set_flag("sakura_team_bench")
	# 敗退後は残りを即計算
	if not bool(c.our_alive) or c.our_opponent() == "":
		if int(t.get("day", 1)) >= 2 or tid in ["winter_team", "nat_indiv"] or not bool(c.our_alive):
			while not c.done():
				c.play_round()
	if c.done():
		c.finalize()
		game.meta.erase(key)
		if _ui():
			await _tournament_result(c, t)
	else:
		game.meta[key] = c.to_dict()
		if _ui():
			await _tournament_result(c, t)
	# 大会の日は疲労が溜まる
	for pid: String in game.active_players():
		game.players[pid].fatigue = clampf(float(game.players[pid].fatigue) + 8.0, 0, 100)

func _lineup_has(lu: Dictionary, pid: String) -> bool:
	for k in ["S1", "S2", "S3", "S4"]:
		if str(lu.get(k, "")) == pid:
			return true
	return (lu.get("D", []) as Array).has(pid)

func _indiv_entry(c: RefCounted) -> void:
	if str(c.id) != "pref_indiv":
		return
	var withdraw := false
	if agent != null:
		withdraw = agent.has_method("withdraw") and bool(agent.withdraw(game))
	else:
		var dlg: Control = main.open_screen("res://scripts/ui/confirm_dialog.gd", {
			"title": "県個人戦のエントリー",
			"body": "桜の疲労は %d。個人戦に出場させますか？\n（棄権すると団体戦と秋に向けて体力を温存します）" % int(game.players.sakura.fatigue),
			"options": ["出場させる", "今回は棄権させる"]})
		var r: int = await dlg.chosen
		withdraw = r == 1
	if withdraw:
		game.set_flag("sakura_indiv_withdrew")
		var i: int = c.bracket.find("sakura")
		if i >= 0:
			c.bracket[i] = "p00_4"
			c.best["p00_4"] = 0

func _our_match(c: RefCounted, opp: String, t: Dictionary) -> Dictionary:
	if agent != null:
		if c.kind == "team":
			var r := Tour.quick_team(game, "shiokaze", opp, int(c.seed) + int(c.round_idx) * 1009)
			return {"won": int(r.winner) == 0, "score": "%d-%d" % [r.wins[0], r.wins[1]]}
		var m := MatchSim.new()
		m.setup(Tour.side_for(game, ["sakura"], "shiokaze"), Tour.side_for(game, [opp], Tour.school_of(game, opp)), int(c.seed) + int(c.round_idx) * 1009)
		m.auto_cheer = true
		var w := m.play_out()
		return {"won": w == 0, "score": m.games_text()}
	hub = null
	var scr: Control = load("res://scripts/ui/match_screen.gd").new()
	var title := "%s　%s" % [str(t.name), c.round_name()]
	if c.kind == "team":
		scr.setup(main, {"mode": "team", "opp": opp, "title": title, "seed": int(c.seed) + int(c.round_idx) * 1009})
	else:
		var m2 := MatchSim.new()
		m2.setup(Tour.side_for(game, ["sakura"], "shiokaze"), Tour.side_for(game, [opp], Tour.school_of(game, opp)), int(c.seed) + int(c.round_idx) * 1009)
		scr.setup(main, {"mode": "single", "sim": m2, "title": title + "　青木 桜"})
	main.set_screen(scr)
	var res: Dictionary = await scr.done
	return res

func _tournament_intro(c: RefCounted, t: Dictionary) -> void:
	var scr: Control = load("res://scripts/ui/bracket_screen.gd").new()
	scr.setup(main, {"comp": c, "t": t, "intro": true})
	hub = null
	main.set_screen(scr)
	await scr.done

func _tournament_result(c: RefCounted, t: Dictionary) -> void:
	var scr: Control = load("res://scripts/ui/bracket_screen.gd").new()
	scr.setup(main, {"comp": c, "t": t, "intro": false})
	hub = null
	main.set_screen(scr)
	await scr.done

# ================================================================ 結末
func _ending() -> void:
	var eid: String = game.ending_event()
	await _play_event(eid)
	var rank: Dictionary = game.final_rank()
	var res := {"ending": eid, "rank": rank.rank, "score": rank.score, "T": str(game.results.get("T", "t0")), "route": game.route}
	game.meta["ended"] = res
	running = false
	if _ui():
		main.save.record_ending(eid, str(rank.rank))
		var scr: Control = load("res://scripts/ui/result_screen.gd").new()
		scr.setup(main, res)
		main.set_screen(scr)
		main.music("title")
	year_finished.emit(res)
