extends RefCounted
## 大会の組み合わせ・団体戦（S1 S2 D S3 S4、3勝先取）・個人戦。

const MatchSim = preload("res://scripts/sim/match_sim.gd")
const ORDER: Array[String] = ["S1", "S2", "D", "S3", "S4"]

## game: GameState autoload
static func side_for(game: Node, ids: Array, school: String) -> Dictionary:
	var attrs := {}
	var names: Array = []
	var style := ""
	var hand := "R"
	var skill := ""
	var weights := {}
	for k in game.KEYS:
		attrs[k] = 0.0
	for pid: String in ids:
		var info: Dictionary = game.roster.players[pid]
		names.append(str(info.short))
		if style == "":
			style = str(info.style)
			hand = str(info.hand)
		var w: Dictionary = game.roster.style_weights[str(info.style)]
		for k: String in w:
			weights[k] = float(weights.get(k, 0.0)) + float(w[k]) / ids.size()
		for k in game.KEYS:
			attrs[k] = float(attrs[k]) + _attr(game, pid, k) / ids.size()
		if school == "shiokaze":
			if pid == "sakura" and game.flag("skill_sakura"):
				skill += "sakura,"
		if pid == "akane" and game.day >= game.Cal.day_of(7, 29):
			skill += "akane,"
	if school == "shiokaze" and game.flag("skill_fuko"):
		skill += "fuko,"
	if ids.size() == 2:
		# ダブルスの連携：練習ペアは補正なし、それ以外は少し下がる
		var pair: Array = game.plan.get("doubles", [])
		var trained := school != "shiokaze" or (pair.has(ids[0]) and pair.has(ids[1]))
		var pen := 0.0 if trained else 3.0
		for k in game.KEYS:
			attrs[k] = float(attrs[k]) - pen
	return {"ids": ids, "names": names, "attrs": attrs, "style": style, "hand": hand, "skill": skill, "school": school, "weights": weights}

static func _attr(game: Node, pid: String, k: String) -> float:
	if game.players.has(pid):
		return game.eff_attr(pid, k)
	var base := float(game.roster.players[pid].attrs[k])
	var growth := 0.0
	if pid == "akane" or pid == "yui":
		growth = float(game.rivals.get(pid, 0.0)) * (1.0 if k != "cut" else 0.2)
	else:
		growth = game.day * 0.028 * game.tune("gameplay.rival_growth", 1.0)
	return minf(99.0, base + growth)

static func rating(game: Node, pid: String) -> float:
	var w: Dictionary = game.roster.style_weights[str(game.roster.players[pid].style)]
	var r := 0.0
	for k: String in w:
		r += float(w[k]) * _attr(game, pid, k)
	return r

static func school_name(game: Node, sid: String) -> String:
	return str(game.roster.schools[sid].name)

static func school_short(game: Node, sid: String) -> String:
	return str(game.roster.schools[sid].short)

## 相手校の自動オーダー
static func auto_lineup(game: Node, sid: String) -> Dictionary:
	var ids: Array = (game.roster.schools[sid].players as Array).duplicate()
	if sid == "shiokaze":
		ids = game.active_players()
	ids.sort_custom(func(x: String, y: String) -> bool: return rating(game, x) > rating(game, y))
	while ids.size() < 5:
		ids.append(ids[ids.size() - 1])
	if sid == "shiokaze":
		var pair: Array = game.plan.get("doubles", [])
		var d: Array = []
		for p: String in pair:
			if ids.has(p):
				d.append(p)
		var s_ids: Array = ids.filter(func(x: String) -> bool: return not d.has(x))
		if d.size() < 2:
			d = [ids[2], ids[3]]
			s_ids = [ids[0], ids[1], ids[4], ids[2]]
		while s_ids.size() < 4:
			s_ids.append(d[s_ids.size() % 2])
		return {"S1": s_ids[0], "S2": s_ids[1], "D": d, "S3": s_ids[2], "S4": s_ids[3]}
	return {"S1": ids[0], "S2": ids[1], "D": [ids[2], ids[3]], "S3": ids[4], "S4": ids[2]}

static func valid_lineup(lu: Dictionary) -> String:
	for k in ["S1", "S2", "S3", "S4"]:
		if str(lu.get(k, "")) == "":
			return "%s が空いています" % k
	var d: Array = lu.get("D", [])
	if d.size() != 2 or d[0] == d[1]:
		return "ダブルスは別々の2人を選んでください"
	var singles := [str(lu.get("S1", "")), str(lu.get("S2", "")), str(lu.get("S3", "")), str(lu.get("S4", ""))]
	for i in 4:
		for j in range(i + 1, 4):
			if singles[i] == singles[j]:
				return "シングルスは4人とも別の選手にしてください"
	if d.has(str(lu.get("S1", ""))) or d.has(str(lu.get("S2", ""))):
		return "S1・S2の選手はダブルスに入れません"
	return ""

static func sub_ids(lu: Dictionary, slot: String) -> Array:
	if slot == "D":
		return lu.get("D", [])
	return [str(lu.get(slot, ""))]

## 観戦しない団体戦を最後まで計算
static func quick_team(game: Node, sa: String, sb: String, seed: int, lu_a: Dictionary = {}) -> Dictionary:
	var la := lu_a if valid_lineup(lu_a) == "" else auto_lineup(game, sa)
	var lb := auto_lineup(game, sb)
	var wins := [0, 0]
	var subs: Array = []
	var i := 0
	for slot in ORDER:
		if wins[0] >= 3 or wins[1] >= 3:
			break
		var m := MatchSim.new()
		m.setup(side_for(game, sub_ids(la, slot), sa), side_for(game, sub_ids(lb, slot), sb), seed + i * 7919, slot == "D")
		# 観戦しない団体戦は声援なしの実力勝負。観戦時は手動声援で上乗せできる。
		m.auto_cheer = false
		var w := m.play_out()
		wins[w] += 1
		subs.append({"slot": slot, "a": m.a.names, "b": m.b.names, "winner": w, "score": m.games_text()})
		i += 1
	return {"winner": 0 if wins[0] >= 3 else 1, "wins": wins, "subs": subs}

## 32校の県大会の組み合わせ（汐風=0番枠。夕凪の位置は乱数）
static func pref_bracket(game: Node, seed: int, include_third_years: bool = true) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var others: Array = []
	for i in 30:
		others.append("p%02d" % i)
	var slots: Array = []
	slots.resize(32)
	slots[0] = "shiokaze"
	# 第1シード須磨学院は反対の山
	slots[31] = "p00"
	others.erase("p00")
	var pos_y: int = int([3, 7, 12, 15, 20, 24][rng.randi() % 6])
	slots[pos_y] = "yunagi"
	others.shuffle()
	var k := 0
	for i in 32:
		if slots[i] == null:
			slots[i] = others[k]
			k += 1
	return slots

static func national_bracket(game: Node, rep: String, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var nat: Array = []
	for i in 27:
		nat.append("n%02d" % i)
	nat.shuffle()
	var slots: Array = []
	slots.resize(32)
	slots[0] = rep
	slots[31] = "seiho"
	var rivals := ["hanakagari", "suirei", "chikukai"]
	var rpos := [8, 16, 23]
	for i in 3:
		slots[rpos[i]] = rivals[i]
	var k := 0
	for i in 32:
		if slots[i] == null:
			slots[i] = nat[k]
			k += 1
	return slots

static func winter_bracket(game: Node, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pool := ["p03", "p04", "p05", "p06", "p07", "p08"]
	pool.shuffle()
	return ["shiokaze", pool[0], "p01", pool[1], "yunagi", pool[2], "p02", "p00"]

## 個人戦（64人）。汐風から上位4名、夕凪から茜・結衣、各校上位2名で64。
static func indiv_field(game: Node, seed: int) -> Array:
	var field: Array = []
	var shio: Array = game.active_players()
	shio.sort_custom(func(x: String, y: String) -> bool: return rating(game, x) > rating(game, y))
	var entries: Array = ["sakura"]
	for p: String in shio:
		if entries.size() >= 4:
			break
		if not entries.has(p):
			entries.append(p)
	field.append_array(entries)
	field.append("akane")
	field.append("yui")
	var pool: Array = []
	for i in 30:
		var sid := "p%02d" % i
		var ids: Array = (game.roster.schools[sid].players as Array).duplicate()
		ids.sort_custom(func(x: String, y: String) -> bool: return rating(game, x) > rating(game, y))
		pool.append(ids[0])
		pool.append(ids[1])
	pool.sort_custom(func(x: String, y: String) -> bool: return rating(game, x) > rating(game, y))
	for p: String in pool:
		if field.size() >= 64:
			break
		field.append(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# 桜は0番、茜の位置は乱数（準々決勝以降で当たり得る）
	var rest: Array = field.slice(1)
	rest.erase("akane")
	for i in range(rest.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = rest[i]
		rest[i] = rest[j]
		rest[j] = t
	var out: Array = ["sakura"]
	out.append_array(rest)
	var apos: int = int([9, 17, 33, 40, 50][rng.randi() % 5])
	out.insert(apos, "akane")
	return out.slice(0, 64)

static var _school_cache: Dictionary = {}

static func school_of(game: Node, pid: String) -> String:
	if game.players.has(pid):
		return "shiokaze"
	if _school_cache.is_empty():
		for sid: String in game.roster.schools:
			for p: String in game.roster.schools[sid].players:
				_school_cache[p] = sid
	return str(_school_cache.get(pid, "seiho"))
