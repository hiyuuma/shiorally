extends RefCounted
## 1つの大会のトーナメント進行。状態は game.meta["comp_<id>"] に保存できる辞書。

const Tour = preload("res://scripts/sim/tournament.gd")
const MatchSim = preload("res://scripts/sim/match_sim.gd")

var game: Node
var id := ""
var kind := "team"          # team / indiv
var bracket: Array = []      # 残っている参加者（順番が組み合わせ）
var round_idx := 0
var total_rounds := 5
var seed := 1
var match_log: Array = []          # 汐風が関わった試合の記録
var our_wins := 0
var our_alive := true
var champion := ""
var faced: Array = []        # 汐風（桜）が当たった相手
var best: Dictionary = {}    # 個人戦: 選手→勝利数

static func create(g: Node, tid: String) -> RefCounted:
	var c: RefCounted = load("res://scripts/sim/competition.gd").new()
	c.game = g
	c.id = tid
	c.seed = int(g.seed_value) * 31 + tid.hash() % 100000
	match tid:
		"pref_team", "fall_team":
			c.kind = "team"
			c.bracket = Tour.pref_bracket(g, c.seed)
			c.total_rounds = 5
		"nat_team":
			c.kind = "team"
			c.bracket = Tour.national_bracket(g, "shiokaze", c.seed)
			c.total_rounds = 5
		"winter_team":
			c.kind = "team"
			c.bracket = Tour.winter_bracket(g, c.seed)
			c.total_rounds = 3
		"pref_indiv":
			c.kind = "indiv"
			c.bracket = Tour.indiv_field(g, c.seed)
			c.total_rounds = 6
		"nat_indiv":
			c.kind = "indiv"
			c.bracket = _nat_indiv_field(g, c.seed)
			c.total_rounds = 5
	for p: Variant in c.bracket:
		c.best[str(p)] = 0
	return c

static func _nat_indiv_field(g: Node, s: int) -> Array:
	var f: Array = []
	for pid in ["sakura", "akane"]:
		if g.flag("nat_indiv_" + pid):
			f.append(pid)
	for sid in ["seiho", "hanakagari", "suirei", "chikukai"]:
		for p: String in g.roster.schools[sid].players.slice(0, 2):
			f.append(p)
	var i := 0
	while f.size() < 32:
		var sid2 := "n%02d" % (i % 26)
		f.append(g.roster.schools[sid2].players[i / 26])
		i += 1
	var head: Array = f.slice(0, 1)
	var rest: Array = f.slice(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	for k in range(rest.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var t: Variant = rest[k]
		rest[k] = rest[j]
		rest[j] = t
	head.append_array(rest)
	return head

func to_dict() -> Dictionary:
	return {"id": id, "kind": kind, "bracket": bracket, "round": round_idx, "total": total_rounds, "seed": seed, "log": match_log,
		"our_wins": our_wins, "alive": our_alive, "champion": champion, "faced": faced, "best": best}

static func from_dict(g: Node, d: Dictionary) -> RefCounted:
	var c: RefCounted = load("res://scripts/sim/competition.gd").new()
	c.game = g
	c.id = str(d.id)
	c.kind = str(d.kind)
	c.bracket = d.bracket
	c.round_idx = int(d.round)
	c.total_rounds = int(d.total)
	c.seed = int(d.seed)
	c.match_log = d.log
	c.our_wins = int(d.our_wins)
	c.our_alive = bool(d.alive)
	c.champion = str(d.champion)
	c.faced = d.faced
	c.best = d.best
	return c

func done() -> bool:
	return bracket.size() <= 1

func round_name() -> String:
	var n := bracket.size()
	match n:
		2: return "決勝"
		4: return "準決勝"
		8: return "準々決勝"
	return "%d回戦" % (round_idx + 1)

func our_key() -> String:
	return "shiokaze" if kind == "team" else "sakura"

## 汐風（個人戦は桜）の今ラウンドの相手。いなければ ""
func our_opponent() -> String:
	var k := our_key()
	var i := bracket.find(k)
	if i < 0:
		return ""
	var j := i + 1 if i % 2 == 0 else i - 1
	return str(bracket[j]) if j < bracket.size() else ""

## 1ラウンドを消化。our_result: -1=汐風の試合を自動計算, 0=汐風勝ち, 1=汐風負け
func play_round(our_result: int = -1, our_detail: Dictionary = {}) -> Array:
	var next: Array = []
	var lines: Array = []
	for i in range(0, bracket.size(), 2):
		var a := str(bracket[i])
		var b := str(bracket[i + 1]) if i + 1 < bracket.size() else ""
		if b == "":
			next.append(a)
			continue
		var w := 0
		var detail := {}
		var involves_us := a == our_key() or b == our_key()
		if involves_us and our_result >= 0:
			var we_are_a := a == our_key()
			w = (0 if our_result == 0 else 1) if we_are_a else (1 if our_result == 0 else 0)
			detail = our_detail
		else:
			var r := _sim_pair(a, b, seed + round_idx * 1009 + i)
			w = int(r.winner)
			detail = r
		var winner := a if w == 0 else b
		var loser := b if w == 0 else a
		next.append(winner)
		best[winner] = int(best.get(winner, 0)) + 1
		_note_pair(a, b, winner, loser, detail, involves_us)
		if involves_us:
			lines.append({"opp": loser if winner == our_key() else winner, "won": winner == our_key(), "detail": detail})
	bracket = next
	round_idx += 1
	if done():
		champion = str(bracket[0])
	return lines

func _sim_pair(a: String, b: String, s: int) -> Dictionary:
	if kind == "team":
		var lu: Dictionary = game.lineup if a == "shiokaze" and not game.lineup.is_empty() else {}
		if b == "shiokaze":
			var r := Tour.quick_team(game, b, a, s, game.lineup if not game.lineup.is_empty() else {})
			r.winner = 1 - int(r.winner)
			return r
		return Tour.quick_team(game, a, b, s, lu)
	var m := MatchSim.new()
	m.setup(Tour.side_for(game, [a], Tour.school_of(game, a)), Tour.side_for(game, [b], Tour.school_of(game, b)), s)
	m.auto_cheer = game.players.has(a)
	var w := m.play_out()
	return {"winner": w, "score": m.games_text()}

func _note_pair(a: String, b: String, winner: String, loser: String, detail: Dictionary, involves_us: bool) -> void:
	if involves_us:
		var opp := loser if winner == our_key() else winner
		faced.append(opp)
		if winner == our_key():
			our_wins += 1
		else:
			our_alive = false
		match_log.append({"round": round_name(), "opp": opp, "won": winner == our_key(), "score": str(detail.get("score", ""))})
	# 夏の成績フラグ
	if id == "pref_team" and ((a == "shiokaze" and b == "yunagi") or (a == "yunagi" and b == "shiokaze")):
		game.set_flag("vs_yunagi_summer")
		if winner == "shiokaze":
			game.set_flag("won_vs_yunagi")
	if id == "pref_indiv" and ((a == "sakura" and b == "akane") or (a == "akane" and b == "sakura")):
		game.set_flag("akane_vs_sakura")
		if winner == "sakura":
			game.set_flag("sakura_beat_akane")

## 大会終了時の結果記録
func finalize() -> void:
	var r := {"wins": our_wins, "champion": champion == our_key(), "log": match_log, "champ_name": champion}
	match id:
		"pref_team":
			game.results["pref_team"] = r
			if champion == "shiokaze":
				game.set_flag("shiokaze_nat")
			elif champion == "yunagi":
				game.set_flag("yunagi_nat")
		"nat_team":
			game.results["nat_team"] = r
		"pref_indiv":
			var ind := {}
			for p in ["sakura", "akane"]:
				ind[p] = {"wins": int(best.get(p, 0))}
			game.results["pref_indiv"] = ind
			# 上位2名（決勝進出者）が全国個人へ
			for p in ["sakura", "akane"]:
				if int(best.get(p, 0)) >= 5:
					game.set_flag("nat_indiv_" + p)
		"nat_indiv":
			game.results["nat_indiv"] = r
		"fall_team":
			game.results["fall_team"] = r
			if our_wins >= 3:
				game.set_flag("fall_best4")
			if champion == "shiokaze":
				game.set_flag("fall_win")
		"winter_team":
			game.results["winter_team"] = r
			if champion == "shiokaze":
				game.set_flag("winter_win")

func display_name(key: String) -> String:
	if kind == "team":
		return Tour.school_name(game, key)
	var info: Dictionary = game.roster.players.get(key, {})
	return "%s（%s）" % [str(info.get("name", key)), Tour.school_short(game, Tour.school_of(game, key))]
