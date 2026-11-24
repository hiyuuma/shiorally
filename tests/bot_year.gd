extends Node
## 通し検証：指定した相手・ルートで一年を自動プレイし、破綻がないか確認する。

const FlowScript = preload("res://scripts/flow/flow.gd")
const Cal = preload("res://scripts/data/calendar.gd")
const Tour = preload("res://scripts/sim/tournament.gd")

class Bot extends RefCounted:
	var target := "sakura"
	var mode := "r"
	func choose(game: Node, slot: String) -> Dictionary:
		if slot == "night":
			if game.next_message(target) != "":
				return {"kind": "message", "arg": target}
			if target == "fuko" and int(game.fuko_work.pending) > 0:
				return {"kind": "analysis", "arg": "verify"}
			return {"kind": "selfstudy"}
		if game.can_choose_route(target):
			return {"kind": "route", "arg": "%s:%s" % [target, mode]}
		if game.confession_available(target):
			return {"kind": "confess", "arg": target}
		if bool(game.availability(target).ok):
			return {"kind": "talk", "arg": target}
		if target == "fuko":
			return {"kind": "analysis", "arg": "collect"}
		if target == "akane":
			return {"kind": "coach", "arg": "sakura"}
		return {"kind": "talk", "arg": "team"}
	func pick(_game: Node, _eid: String, opts: Array) -> int:
		var best := 0
		var best_score := -999.0
		for i in opts.size():
			var o: Dictionary = opts[i]
			var sc := 0.0
			for fx: Array in o.get("fx", []):
				match str(fx[0]):
					"bond":
						sc += 3.0 * float(fx[2]) if str(fx[1]) == target else 0.2
					"trust":
						sc += 3.0 * float(fx[2]) if str(fx[1]) == target else 0.2
					"flag":
						sc += 2.0
					"stat", "team":
						sc += 0.5
			sc += randf() * 0.01
			if sc > best_score:
				best_score = sc
				best = i
		return best
	func lineup(_game: Node) -> Dictionary:
		return {}
	func withdraw(_game: Node) -> bool:
		return false

var game: Node
var summary: Array = []

func _ready() -> void:
	game = get_node("/root/Game")
	_run.call_deferred()

func _run() -> void:
	var configs := [
		{"target": "sakura", "mode": "f", "seed": 42345},
		{"target": "sakura", "mode": "r", "seed": 12345},
		{"target": "akane", "mode": "r", "seed": 22345},
		{"target": "akane", "mode": "f", "seed": 22346},
		{"target": "fuko", "mode": "f", "seed": 32345},
		{"target": "fuko", "mode": "r", "seed": 32346},
		{"target": "yui", "mode": "r", "seed": 52345},
		{"target": "yui", "mode": "f", "seed": 62345},
		{"target": "mio", "mode": "r", "seed": 72345},
		{"target": "mio", "mode": "f", "seed": 72346},
		{"target": "megumi", "mode": "r", "seed": 82345},
		{"target": "megumi", "mode": "f", "seed": 82346},
		{"target": "kotoko", "mode": "r", "seed": 92345},
		{"target": "kotoko", "mode": "f", "seed": 92346},
		{"target": "honoka", "mode": "r", "seed": 102345},
		{"target": "honoka", "mode": "f", "seed": 102346},
{"target": "tsumugi", "mode": "r", "seed": 112345},
{"target": "tsumugi", "mode": "f", "seed": 112346},
{"target": "rio", "mode": "r", "seed": 122345},
{"target": "rio", "mode": "f", "seed": 122346},
{"target": "hiyori", "mode": "r", "seed": 132345},
{"target": "hiyori", "mode": "f", "seed": 132346},
{"target": "chikane", "mode": "r", "seed": 142345},
{"target": "chikane", "mode": "f", "seed": 142346},
	{"target": "suzu", "mode": "r", "seed": 152345},
	{"target": "suzu", "mode": "f", "seed": 152346},
	{"target": "koharu", "mode": "r", "seed": 162345},
	{"target": "koharu", "mode": "f", "seed": 162346},
	{"target": "hinata", "mode": "r", "seed": 172345},
	{"target": "hinata", "mode": "f", "seed": 172346},
	{"target": "nagisa", "mode": "r", "seed": 182345},
	{"target": "nagisa", "mode": "f", "seed": 182346},
	]
	for c: Dictionary in configs:
		await _one(c)
	print("SUMMARY ", JSON.stringify(summary))
	get_tree().quit()

func _one(c: Dictionary) -> void:
	game.new_game(int(c.seed))
	var flow: Node = FlowScript.new()
	flow.name = "TestFlow"
	add_child(flow)
	var bot := Bot.new()
	bot.target = str(c.target)
	bot.mode = str(c.mode)
	flow.agent = bot
	flow.main = null
	var got: Array = []
	flow.year_finished.connect(func(r: Dictionary) -> void: got.append(r))
	flow.start()
	var guard := 0
	while got.is_empty() and guard < 200000:
		await get_tree().process_frame
		guard += 1
		if guard % 5000 == 0:
			print("  ...day %d slot %s" % [game.day, game.slot])
	var row := {"target": c.target, "mode": c.mode, "day": game.day, "ending": "", "rank": "", "T": str(game.results.get("T", "")),
		"score": int(game.final_rank()["score"]), "team": int(game.team), "r_sakura": snappedf(Tour.rating(game, "sakura"), 0.1),
		"bond": int(game.bond(str(c.target))), "trust": int(game.trust(str(c.target))), "route": game.route,
		"seen": game.seen.size(), "events": game.seen.keys(), "couple": game.flag("couple_" + str(c.target)),
		"friend": game.flag("friend_pact"), "pref": game.results.get("pref_team", {}), "nat": game.results.get("nat_team", {}),
		"indiv": game.results.get("pref_indiv", {}), "fuko": game.fuko_work, "guard": guard}
	if not got.is_empty():
		row.ending = str(got[0].get("ending", ""))
		row.rank = str(got[0].get("rank", ""))
	summary.append(row)
	print("RESULT ", JSON.stringify(row))
	flow.queue_free()
	await get_tree().process_frame
