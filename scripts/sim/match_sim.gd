extends RefCounted
## 卓球1試合（シングルス/ダブルス）の1点ごとのシミュレーション。
## 11点先取・2点差・5ゲーム3先取。声援CP（開始3/最大5）、通常声援1、奥義2、タイムアウト1回。

const SCALE := 30.0

var rng := RandomNumberGenerator.new()
var a: Dictionary   # {ids:[], names:[], attrs:{}, style:"", hand:"", skill:"", school:""}
var b: Dictionary
var doubles := false
var games := [0, 0]
var points := [0, 0]
var game_log: Array = []      # [[11,8], ...]
var server := 0               # 0=a 1=b
var first_server := 0
var finished := false
var winner := -1
var streak := [0, 0]
var form := [0.0, 0.0]
var cp := 3
var cooldown := 0
var buffs: Array = []         # {side, kind, amount, left, on_serve_only}
var timeout_used := [false, false]
var skill_used := {}
var insight := false          # 楓子「見える一手」で次の声援1.5倍
var history: Array = []       # 点ごとの記録
var observed := {}            # 相手(b)の得点パターン集計
var opp_skill_used := false
var auto_cheer := false       # ヘッドレス・観戦しない試合用（a側を自動で応援）

const KIND_JA := {
	"serve": "サーブで崩して", "third": "三球目攻撃", "receive": "レシーブから先手", "rally": "ラリー戦",
	"block": "ブロックで粘って", "cut": "カットで揺さぶって", "error": "相手のミス", "net": "ネットイン", "smash": "スマッシュ",
}

func setup(side_a: Dictionary, side_b: Dictionary, seed: int, is_doubles: bool = false) -> void:
	a = side_a
	b = side_b
	doubles = is_doubles
	rng.seed = seed
	first_server = rng.randi() % 2
	server = first_server
	_new_game_form()

func _new_game_form() -> void:
	form = [rng.randfn(0.0, 2.2), rng.randfn(0.0, 2.2)]

func side(i: int) -> Dictionary:
	return a if i == 0 else b

func attr(i: int, k: String) -> float:
	return float(side(i).attrs.get(k, 50.0))

func style_rating(i: int) -> float:
	var s: Dictionary = side(i)
	var w: Dictionary = s.weights
	var r := 0.0
	for k: String in w:
		r += float(w[k]) * attr(i, k)
	return r

func score_text() -> String:
	return "%d - %d" % [points[0], points[1]]

func is_deuce() -> bool:
	return points[0] >= 10 and points[1] >= 10

func game_point_for() -> int:
	for i in 2:
		if points[i] >= 10 and points[i] - points[1 - i] >= 1:
			return i
	return -1

func is_close() -> bool:
	return is_deuce() or (games[0] == 2 and games[1] == 2) or (games[0] + games[1] >= 3 and absi(points[0] - points[1]) <= 2 and points[0] + points[1] >= 14)

# ---------------------------------------------------------------- 声援
func can_cheer() -> bool:
	return not finished and cp >= 1 and cooldown <= 0

func cheer(kind: String) -> String:
	if not can_cheer():
		return ""
	cp -= 1
	cooldown = 2
	var amt := 4.0
	var fit := _style_fit(kind)
	amt *= fit
	if insight:
		amt *= 1.5
		insight = false
	match kind:
		"attack":
			buffs.append({"side": 0, "kind": "attack", "amount": amt, "left": 3, "serve_only": false})
			return "「攻めていこう！」"
		"defend":
			buffs.append({"side": 0, "kind": "defend", "amount": amt, "left": 3, "serve_only": false})
			return "「一本、粘ろう！」"
		"calm":
			streak[1] = 0
			var behind: int = int(points[1]) - int(points[0])
			buffs.append({"side": 0, "kind": "calm", "amount": amt * (1.3 if behind >= 2 else 0.8), "left": 2, "serve_only": false})
			return "「大丈夫、落ち着いて」"
	return ""

func _style_fit(kind: String) -> float:
	var w: Dictionary = a.weights
	var keys: Array = {"attack": ["drive", "finish", "serve"], "defend": ["block", "receive", "cut"], "calm": ["calm", "focus", "adapt"]}[kind]
	var s := 0.0
	for k: String in keys:
		s += float(w.get(k, 0.0))
	return clampf(0.85 + s, 0.85, 1.25)

func can_signature(owner: String) -> bool:
	return not finished and cp >= 2 and not skill_used.has(owner) and str(a.get("skill", "")).contains(owner)

func signature(owner: String) -> String:
	if not can_signature(owner):
		return ""
	cp -= 2
	skill_used[owner] = true
	match owner:
		"sakura":
			buffs.append({"side": 0, "kind": "sig_sakura", "amount": 9.0, "left": 4, "serve_only": true})
			return "桜花の先手"
		"fuko":
			insight = true
			cp = mini(cp + 1, 5)
			return "見える一手"
	return ""

func tendency_text() -> String:
	## 観測済みの相手の得点パターン（未知の弱点は出さない）
	if observed.is_empty():
		return "まだ相手の得点パターンは観測できていない。"
	var best := ""
	var n := 0
	for k: String in observed:
		if int(observed[k]) > n:
			n = int(observed[k])
			best = k
	return "観測：相手の得点は「%s」が最多（%d本）。そこを先に潰す声かけを。" % [KIND_JA.get(best, best), n]

func can_timeout() -> bool:
	return not finished and not timeout_used[0]

func timeout() -> String:
	if not can_timeout():
		return ""
	timeout_used[0] = true
	streak[1] = 0
	form[0] = maxf(form[0], 0.0)
	buffs.append({"side": 0, "kind": "calm", "amount": 4.0, "left": 2, "serve_only": false})
	return "タイムアウト"

# ---------------------------------------------------------------- 1点
func _buff_total(i: int, serving: bool) -> float:
	var t := 0.0
	for bf: Dictionary in buffs:
		if int(bf.side) != i:
			continue
		if bool(bf.serve_only) and not serving:
			continue
		if str(bf.kind) == "defend" and serving:
			t += float(bf.amount) * 0.5
		else:
			t += float(bf.amount)
	return t

func _tick_buffs(served_side: int) -> void:
	var keep: Array = []
	for bf: Dictionary in buffs:
		if bool(bf.serve_only) and int(bf.side) != served_side:
			keep.append(bf)
			continue
		bf.left = int(bf.left) - 1
		if int(bf.left) > 0:
			keep.append(bf)
	buffs = keep

func _ai_opponent() -> String:
	## 相手ベンチ：劣勢でタイムアウト、夕凪のダブルスは「夕凪の号令」
	var note := ""
	if not timeout_used[1] and games[1] <= games[0] and points[0] - points[1] >= 4 and points[0] >= 6:
		timeout_used[1] = true
		streak[0] = 0
		buffs.append({"side": 1, "kind": "calm", "amount": 3.5, "left": 2, "serve_only": false})
		note = "相手ベンチがタイムアウトを取った"
	if doubles and str(b.get("skill", "")).contains("akane") and not opp_skill_used and points[0] - points[1] >= 3:
		opp_skill_used = true
		buffs.append({"side": 1, "kind": "sig_akane", "amount": 7.0, "left": 4, "serve_only": false})
		note = "夕凪ペアが合図を交わした――『夕凪の号令』"
	return note

func _ai_cheer() -> void:
	if not auto_cheer:
		return
	if can_signature("sakura") and server == 0 and (games[0] + games[1] >= 2 or is_close()):
		signature("sakura")
		return
	if can_signature("fuko") and cp >= 3:
		signature("fuko")
	if not can_cheer():
		return
	var diff: int = int(points[0]) - int(points[1])
	if is_close() or (diff <= -3 and points[1] >= 5):
		cheer("calm" if diff < 0 else "attack")
	elif cp >= 4:
		cheer("attack")

func step() -> Dictionary:
	if finished:
		return {}
	_ai_cheer()
	var note := _ai_opponent()
	var s := server
	var r := 1 - s
	var serve_edge := (attr(s, "serve") * 0.6 + attr(s, "tactics") * 0.4) - (attr(r, "receive") * 0.6 + attr(r, "adapt") * 0.4)
	var rally_edge := style_rating(s) - style_rating(r)
	var press := 0.0
	if is_close():
		press = (attr(s, "calm") * 0.5 + attr(s, "focus") * 0.5 - attr(r, "calm") * 0.5 - attr(r, "focus") * 0.5) * 0.3
	var hand_edge := 1.5 if str(side(s).hand) == "L" and str(side(r).hand) != "L" else 0.0
	var mom := [minf(4.5, maxf(0.0, (streak[0] - 1) * 1.5)), minf(4.5, maxf(0.0, (streak[1] - 1) * 1.5))]
	var diff: float = 0.4 * serve_edge + 0.6 * rally_edge + press + hand_edge + 3.0
	diff += form[s] - form[r] + mom[s] - mom[r]
	diff += _buff_total(s, true) - _buff_total(r, false)
	var p := clampf(1.0 / (1.0 + exp(-diff / SCALE)), 0.03, 0.97)
	var won_by_server := rng.randf() < p
	var w := s if won_by_server else r
	var kind := _point_kind(w, won_by_server)
	points[w] += 1
	streak[w] += 1
	streak[1 - w] = 0
	if w == 1:
		observed[kind] = int(observed.get(kind, 0)) + 1
	if cooldown > 0:
		cooldown -= 1
	_tick_buffs(s)
	var ev := {"winner": w, "server": s, "kind": kind, "text": KIND_JA.get(kind, kind), "note": note, "game_end": false, "match_end": false}
	# ゲーム終了判定
	if points[w] >= 11 and points[w] - points[1 - w] >= 2:
		games[w] += 1
		game_log.append([points[0], points[1]])
		ev.game_end = true
		ev.game_score = [points[0], points[1]]
		cp = mini(cp + 1, 5)
		if games[w] >= 3:
			finished = true
			winner = w
			ev.match_end = true
		else:
			points = [0, 0]
			streak = [0, 0]
			buffs = []
			first_server = 1 - first_server
			server = first_server
			_new_game_form()
	else:
		var total: int = points[0] + points[1]
		if is_deuce():
			server = 1 - server
		elif total % 2 == 0:
			server = 1 - server
	history.append(ev)
	return ev

func _point_kind(w: int, by_server: bool) -> String:
	var st := str(side(w).style)
	var roll := rng.randf()
	if roll < 0.08:
		return "error"
	if roll < 0.11:
		return "net"
	if by_server:
		if roll < 0.3:
			return "serve"
		if roll < 0.62:
			return "third"
	else:
		if roll < 0.38:
			return "receive"
	if st == "chop" and roll < 0.8:
		return "cut"
	if (st == "block" or st == "counter") and roll < 0.8:
		return "block"
	if roll > 0.9:
		return "smash"
	return "rally"

func play_out() -> int:
	var guard := 0
	while not finished and guard < 400:
		step()
		guard += 1
	return winner

func games_text() -> String:
	var parts: Array = []
	for g: Array in game_log:
		parts.append("%d-%d" % [g[0], g[1]])
	return "%d-%d（%s）" % [games[0], games[1], ", ".join(parts)]
