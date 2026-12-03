extends Node
## 一年分のゲーム状態。保存対象はすべて to_dict()/from_dict() に含める。

const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")

signal changed

const KEYS: Array[String] = ["serve", "receive", "drive", "block", "cut", "finish", "footwork", "stamina", "tactics", "adapt", "focus", "calm"]
const KEY_JA := {"serve": "サーブ", "receive": "レシーブ", "drive": "ドライブ", "block": "ブロック", "cut": "カット", "finish": "決定力",
	"footwork": "フットワーク", "stamina": "スタミナ", "tactics": "戦術", "adapt": "対応力", "focus": "集中", "calm": "平常心"}
const MENU_JA := {"TR_BASIC": "基礎打ち", "TR_SERVE": "サーブ・三球目", "TR_RECEIVE": "レシーブ", "TR_DEFENSE": "守備（ブロック）",
	"TR_FOOTWORK": "フットワーク", "TR_TACTICS": "戦術ミーティング", "TR_DOUBLES": "ダブルス", "TR_MATCH": "試合形式",
	"TR_REVIEW": "映像振り返り", "TR_REST": "休養日"}
const INTENSITY := {"light": {"growth": 0.7, "fatigue": 0.6, "ja": "軽め"}, "normal": {"growth": 1.0, "fatigue": 1.0, "ja": "普通"}, "strong": {"growth": 1.25, "fatigue": 1.8, "ja": "強め"}}
const SHIOKAZE_PLAYERS: Array[String] = ["mio", "megumi", "kotoko", "sakura", "tsumugi", "rio", "hiyori", "chikane", "suzu", "koharu", "hinata", "nagisa"]
const THIRD_YEARS: Array[String] = ["mio", "megumi", "kotoko"]

var roster: Dictionary = {}
var story: Dictionary = {}

# ---- 保存対象
var seed_value := 1
var day := 0
var slot := "morning"   # morning / main1 / main2 / night / done
var players: Dictionary = {}      # id -> {attrs:{}, fatigue:float}
var rivals: Dictionary = {}       # 他校の名前付き選手の成長分（akane, yui）
var heroines: Dictionary = {}     # id -> {bond, trust, last_day}
var flags: Dictionary = {}
var seen: Dictionary = {}
var route := ""                   # "" / "sakura_r" / "sakura_f" ...
var coach_skill := 0.0
var team := 40.0
var scout := 0.0
var plan := {"main": "TR_BASIC", "sub": "TR_SERVE", "intensity": "normal", "rest": [], "doubles": ["sakura", "tsumugi"]}
var lineup := {}                  # 団体のオーダー S1 S2 D(配列) S3 S4
var results: Dictionary = {}
var fuko_work := {"progress": 0, "reports": 0, "verified": 0, "pending": 0, "explained": []}
var action_log: Array = []             # 行動ログ（最近の成長など）
var playtime := 0.0
var meta := {}                    # 追加情報（試合記録など）
var _date_data := {}
var _after_data := {}

func _ready() -> void:
	roster = _load_json("res://config/roster.json")
	var s := _load_json("res://config/story.json")
	story = s.get("events", {})
	_ensure_date_data()
	_ensure_after_data()

func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("missing " + path)
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

func _ensure_date_data() -> void:
	if not _date_data.is_empty():
		return
	_date_data = _load_json("res://config/date_scenes.json")

func _ensure_after_data() -> void:
	if not _after_data.is_empty():
		return
	_after_data = _load_json("res://config/after_stories.json")

func date_spots() -> Array:
	_ensure_date_data()
	return (_date_data.get("spots", []) as Array).duplicate(true)

func date_spot(spot_id: String) -> Dictionary:
	_ensure_date_data()
	for s: Dictionary in _date_data.get("spots", []):
		if str(s.get("id", "")) == spot_id:
			return s.duplicate(true)
	return {}

func date_favorite(h: String) -> String:
	_ensure_date_data()
	var hd: Dictionary = (_date_data.get("heroines", {}) as Dictionary).get(h, {})
	return str(hd.get("favorite", ""))

func date_lines(h: String, spot_id: String) -> Array:
	_ensure_date_data()
	var hd: Dictionary = (_date_data.get("heroines", {}) as Dictionary).get(h, {})
	var lines: Variant = hd.get(spot_id, [])
	if lines is Array and (lines as Array).size() >= 2:
		return (lines as Array).duplicate()
	return ["……一緒に来てくれて、うれしい。", "今日のこと、覚えておきたい。"]

func date_available(h: String) -> bool:
	if not Cast.HEROINES.has(h) or not has_met(h):
		return false
	if not Cal.is_holiday(day) or Cal.is_exam(day):
		return false
	if not Cal.tournament(day).is_empty():
		return false
	if int(meta.get("last_date_day", -1)) == day:
		return false
	if bond(h) < date_min_bond():
		return false
	return bool(availability(h).ok)

func date_min_bond() -> float:
	return tune("gameplay.date_min_bond", 12.0)

func date_event(h: String, spot_id: String) -> String:
	if not Cast.HEROINES.has(h):
		return ""
	var s := date_spot(spot_id)
	if s.is_empty():
		return ""
	var lines := date_lines(h, spot_id)
	var fav := date_favorite(h) == spot_id
	var eid := "__date_%s_%s" % [h, spot_id]
	var ops: Array = []
	ops.append(["title", "休日デート　%s" % str(s.get("short", "デート"))])
	ops.append(["bgm", "intimate"])
	ops.append(["bg", str(s.get("bg", "road_sunset"))])
	ops.append(["show", h, "smile" if fav else "normal", "center"])
	ops.append(["say", "narr", "", str(s.get("intro", ""))])
	ops.append(["say", h, "smile" if fav else "normal", str(lines[0])])
	ops.append(["fx", ["bond", h, 2.0 + (1.0 if fav else 0.0)]])
	ops.append(["fx", ["trust", h, 1.0]])
	ops.append(["choice", [
		{"text": str(s.get("choice_a", "相手の話を聞く")), "fx": [["bond", h, 4.0], ["trust", h, 2.0]], "goto": "A"},
		{"text": str(s.get("choice_b", "自分の話をする")), "fx": [["bond", h, 3.0], ["trust", h, 4.0]], "goto": "B"},
	]])
	var labels := {}
	labels["A"] = ops.size()
	ops.append(["say", "narr", "", str(s.get("reply_a", ""))])
	ops.append(["goto", "JOIN"])
	labels["B"] = ops.size()
	ops.append(["say", "narr", "", str(s.get("reply_b", ""))])
	labels["JOIN"] = ops.size()
	ops.append(["say", h, "smile" if fav else "normal", str(lines[1])])
	ops.append(["say", "narr", "", str(s.get("outro", ""))])
	ops.append(["hide", h])
	story[eid] = {"ops": ops, "labels": labels}
	return eid

func after_story(h: String) -> Dictionary:
	_ensure_after_data()
	var stories: Dictionary = _after_data.get("stories", {})
	return (stories.get(h, {}) as Dictionary).duplicate(true)

func after_title(h: String) -> String:
	return str(after_story(h).get("title", "After Story"))

func after_event(h: String) -> String:
	if not Cast.HEROINES.has(h):
		return ""
	var data := after_story(h)
	if data.is_empty():
		return ""
	var eid := "__after_%s" % h
	var ops: Array = []
	ops.append(["title", after_title(h)])
	ops.append(["bgm", str(data.get("bgm", "intimate"))])
	ops.append(["bg", str(data.get("bg", "community"))])
	ops.append(["show", h, "smile", "center"])
	for line: Variant in data.get("lines", []):
		if line is Array and (line as Array).size() >= 3:
			ops.append(["say", str(line[0]), str(line[1]), str(line[2])])
	ops.append(["say", "narr", "", str(data.get("closing", ""))])
	ops.append(["hide", h])
	story[eid] = {"ops": ops, "labels": {}}
	return eid

func date_memories() -> Array:
	return (meta.get("date_memories", []) as Array).duplicate()

func date_memory_unlocked(h: String, spot_id: String) -> bool:
	return date_memories().has("%s:%s" % [h, spot_id])

func date_count(h: String) -> int:
	return int((meta.get("date_counts", {}) as Dictionary).get(h, 0))

func record_date(h: String, spot_id: String) -> Dictionary:
	var key := "%s:%s" % [h, spot_id]
	var arr := date_memories()
	var first := not arr.has(key)
	if first:
		arr.append(key)
	meta["date_memories"] = arr
	var counts: Dictionary = (meta.get("date_counts", {}) as Dictionary).duplicate(true)
	counts[h] = int(counts.get(h, 0)) + 1
	meta["date_counts"] = counts
	meta["last_date_day"] = day
	return {"first": first, "favorite": date_favorite(h) == spot_id, "count": int(counts[h])}

func _process(delta: float) -> void:
	playtime += delta

static func tune(id: String, fallback: float) -> float:
	var ts: Node = null
	if Engine.get_main_loop() != null:
		ts = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/TuningStore")
	if ts == null:
		return fallback
	var v: Variant = ts.get_value(id, fallback)
	return float(v) if v != null else fallback

# ================================================================ 新規・保存
func new_game(s: int = 0) -> void:
	seed_value = s if s != 0 else int(Time.get_unix_time_from_system()) % 1000000 + 1
	day = 0
	slot = "morning"
	players.clear()
	for pid: String in SHIOKAZE_PLAYERS:
		var base: Dictionary = roster.players[pid].attrs
		var attrs := {}
		for k in KEYS:
			attrs[k] = float(base[k])
		players[pid] = {"attrs": attrs, "fatigue": 0.0, "active": true}
	rivals.clear()
	for r: String in Cast.RIVAL_TARGETS:
		rivals[r] = 0.0
	heroines.clear()
	for h in Cast.HEROINES:
		heroines[h] = {"bond": Cast.initial_bond(h), "trust": Cast.initial_trust(h), "last_day": -10, "chat_i": 0}
	flags.clear()
	seen.clear()
	route = ""
	coach_skill = 0.0
	team = 40.0
	scout = 0.0
	plan = {"main": "TR_BASIC", "sub": "TR_SERVE", "intensity": "normal", "rest": [], "doubles": ["sakura", "tsumugi"]}
	lineup = {}
	results = {}
	fuko_work = {"progress": 0, "reports": 0, "verified": 0, "pending": 0, "explained": []}
	action_log = []
	playtime = 0.0
	meta = {}
	_ensure_meta_defaults()
	changed.emit()

func to_dict() -> Dictionary:
	return {"v": 2, "seed": seed_value, "day": day, "slot": slot, "players": players, "rivals": rivals, "heroines": heroines,
		"flags": flags, "seen": seen, "route": route, "coach_skill": coach_skill, "team": team, "scout": scout, "plan": plan,
		"lineup": lineup, "results": results, "fuko_work": fuko_work, "log": action_log, "playtime": playtime, "meta": meta}

func from_dict(d: Dictionary) -> void:
	seed_value = int(d.get("seed", 1))
	day = int(d.get("day", 0))
	slot = str(d.get("slot", "morning"))
	players = d.get("players", {})
	rivals = d.get("rivals", {})
	# 旧セーブに無い他校選手も、今後追加されるイベント用に初期化しておく。
	for r: String in Cast.RIVAL_TARGETS:
		if not rivals.has(r):
			rivals[r] = 0.0
	heroines = d.get("heroines", {})
	# 旧セーブ（3人版・4人版）に不足している対象を足す。既存の関係値は上書きしない。
	for h in Cast.HEROINES:
		if not heroines.has(h):
			heroines[h] = {"bond": Cast.initial_bond(h), "trust": Cast.initial_trust(h), "last_day": -10, "chat_i": 0}
		else:
			var e: Dictionary = heroines[h]
			if not e.has("bond"):
				e["bond"] = Cast.initial_bond(h)
			if not e.has("trust"):
				e["trust"] = Cast.initial_trust(h)
			if not e.has("last_day"):
				e["last_day"] = -10
			if not e.has("chat_i"):
				e["chat_i"] = 0
	flags = d.get("flags", {})
	seen = d.get("seen", {})
	route = str(d.get("route", ""))
	coach_skill = float(d.get("coach_skill", 0.0))
	team = float(d.get("team", 40.0))
	scout = float(d.get("scout", 0.0))
	plan = d.get("plan", plan)
	lineup = d.get("lineup", {})
	results = d.get("results", {})
	fuko_work = d.get("fuko_work", fuko_work)
	action_log = d.get("log", [])
	playtime = float(d.get("playtime", 0.0))
	meta = d.get("meta", {})
	_ensure_meta_defaults()
	changed.emit()

func _ensure_meta_defaults() -> void:
	if not meta.has("date_memories"):
		meta["date_memories"] = []
	if not meta.has("date_counts"):
		meta["date_counts"] = {}
	if not meta.has("last_date_day"):
		meta["last_date_day"] = -1

func summary_line() -> String:
	var r := route_label()
	return "%s　%s" % [Cal.date_label(day), r if r != "" else "ルート未選択"]

# ================================================================ 条件と効果（台本から）
func flag(name: String) -> bool:
	return bool(flags.get(name, false))

func set_flag(name: String, on: bool = true) -> void:
	if on:
		flags[name] = true
	else:
		flags.erase(name)

func bond(h: String) -> float:
	return float(heroines.get(h, {}).get("bond", 0.0))

func trust(h: String) -> float:
	return float(heroines.get(h, {}).get("trust", 0.0))

func check_cond(c: Array) -> bool:
	match str(c[0]):
		"bond":
			return bond(str(c[1])) >= float(c[2])
		"trust":
			return trust(str(c[1])) >= float(c[2])
		"team":
			return team >= float(c[1])
		"flag":
			var v := flag(str(c[1]))
			return (not v) if bool(c[2]) else v
	return false

## 効果を適用し、トースト用の文字列を返す（空なら表示なし）
func apply_effect(fx: Array) -> String:
	match str(fx[0]):
		"bond", "trust":
			var h := str(fx[1])
			var n := float(fx[2]) * tune("gameplay.bond_gain", 1.0)
			_add_rel(h, str(fx[0]), n)
			return "%s　%s %+d" % [Cast.display_name(h), "好感" if str(fx[0]) == "bond" else "信頼", int(round(n))]
		"stat":
			var pid := str(fx[1])
			if players.has(pid):
				var k := str(fx[2])
				players[pid].attrs[k] = clampf(float(players[pid].attrs[k]) + float(fx[3]), 0, 100)
				return "%s　%s %+d" % [str(roster.players[pid].short), KEY_JA.get(k, k), int(fx[3])]
		"team":
			team = clampf(team + float(fx[1]), 0, 100)
			return "部の雰囲気 %+d" % int(fx[1])
		"fatigue":
			var p2 := str(fx[1])
			if players.has(p2):
				players[p2].fatigue = clampf(float(players[p2].fatigue) + float(fx[2]), 0, 100)
			return ""
		"flag":
			set_flag(str(fx[1]))
			return ""
	return ""

func _add_rel(h: String, kind: String, n: float) -> void:
	if not heroines.has(h):
		return
	heroines[h][kind] = clampf(float(heroines[h][kind]) + n, 0, 100)

func add_rel(h: String, b: float, t: float) -> void:
	_add_rel(h, "bond", b)
	_add_rel(h, "trust", t)

# ================================================================ ルート
func route_heroine() -> String:
	return route.split("_")[0] if route != "" else ""

func route_mode() -> String:
	return route.split("_")[1] if route != "" else ""

func route_label() -> String:
	if route == "":
		return ""
	return "%s・%s" % [Cast.display_name(route_heroine()), "恋愛" if route_mode() == "r" else "友情"]

func can_choose_route(h: String) -> bool:
	return route == "" and seen.has(h + "_c4") and day <= Cal.day_of(9, 30)

func choose_route(h: String, mode: String) -> void:
	route = "%s_%s" % [h, mode]
	set_flag("route_" + route)
	heroines[h].last_day = day

## 物語ガイド用。今その相手の物語を進められるか、次に何が必要かを返す。
## ready=true のときは「会いに行く」でイベント・告白・ルート選択に進める。
func story_hint(h: String) -> Dictionary:
	if not has_met(h):
		return {"ready": false, "label": "未遭遇", "hint": "合同練習や交流で出会う", "kind": "none"}
	var av: Dictionary = availability(h)
	var eid: String = next_event(h)
	if eid != "":
		if bool(av.ok):
			return {"ready": true, "label": "物語が進められます", "hint": event_kind_label(eid), "kind": event_kind(eid), "event": eid}
		return {"ready": false, "label": "今は会えない", "hint": str(av.why), "kind": event_kind(eid), "event": eid}
	if confession_available(h):
		return {"ready": bool(av.ok), "label": "告白できます" if bool(av.ok) else "告白期間中", "hint": "11/1〜12/24" if bool(av.ok) else str(av.why), "kind": "confession"}
	if can_choose_route(h):
		return {"ready": true, "label": "ルートを選べます", "hint": "9/30まで", "kind": "route"}
	return {"ready": false, "label": "次の物語を待っています", "hint": _next_story_hint(h), "kind": "wait"}

func event_kind(eid: String) -> String:
	var parts := eid.split("_")
	if parts.is_empty():
		return "common"
	var tail := str(parts[parts.size() - 1])
	if tail.begins_with("r") or tail == "revise":
		return "romance"
	if tail.begins_with("f"):
		return "friendship"
	if tail.begins_with("d"):
		return "graduation"
	if tail.begins_with("msg"):
		return "message"
	if tail.begins_with("end"):
		return "ending"
	return "common"

func event_kind_label(eid: String) -> String:
	match event_kind(eid):
		"romance":
			return "恋愛ルートの物語"
		"friendship":
			return "友情ルートの物語"
		"graduation":
			return "卒業前の物語"
		"message":
			return "夜の連絡"
		"ending":
			return "エンディング"
		_:
			return "共通の物語"

## 次の共通イベント・ルートイベントの目安。日付と関係値の両方を短く示す。
func _next_story_hint(h: String) -> String:
	if not seen.has(h + "_c1"):
		return "4/20以降に交流" if Cast.is_rival(h) else "4/2以降に交流"
	if route_heroine() == h:
		if route_mode() == "r":
			if not seen.has(h + "_r1"):
				return "7/1以降に交流"
			if not seen.has(h + "_r2"):
				return "9/20以降・好感48以上"
			if not seen.has(h + "_r3"):
				return "11/1〜12/24に告白"
			if not seen.has(h + "_r4"):
				return "1/10以降・好感78以上"
			if flag("confession_failed") and not seen.has(h + "_revise"):
				return "12/31までに再考"
			return "卒業前の物語を待っています"
		if not seen.has(h + "_f1"):
			return "7/1以降に交流"
		if not seen.has(h + "_f2"):
			return "9/20以降・信頼48以上"
		if not seen.has(h + "_f3"):
			return "11/1以降・信頼62以上"
		if not seen.has(h + "_f4"):
			return "1/10以降・信頼76以上"
		return "卒業前の物語を待っています"
	if not seen.has(h + "_c2"):
		return "4/15以降・好感+信頼24以上"
	if not seen.has(h + "_c3"):
		return "5/1以降・好感+信頼38以上"
	if not seen.has(h + "_c4"):
		return "5/20以降・好感+信頼52以上"
	if not seen.has(h + "_s1"):
		return "6/15以降・好感40/信頼35以上"
	if not seen.has(h + "_s2"):
		return "7/1以降・好感55/信頼48以上"
	if not seen.has(h + "_c5"):
		return "9/3以降に交流"
	if not seen.has(h + "_c6"):
		return "11/15以降・好感+信頼90以上" if h == "yui" else "10/1以降・好感+信頼90以上"
	return "条件を満たすと次の物語が発生"

func confess_ready(h: String) -> bool:
	return bond(h) >= tune("gameplay.confess_bond", 72.0) and trust(h) >= tune("gameplay.confess_trust", 55.0)

func switch_to_friendship(h: String) -> void:
	route = h + "_f"
	set_flag("route_" + route)

# ================================================================ イベントの発生判定
func _after(m: int, d: int) -> bool:
	return day >= Cal.day_of(m, d)

func _before(m: int, d: int) -> bool:
	return day <= Cal.day_of(m, d)

func _gap(h: String, n: int = 4) -> bool:
	return day - int(heroines[h].last_day) >= n

## 主要枠で「交流」した時に再生される個別イベント（無ければ ""）
func next_event(h: String) -> String:
	var b := bond(h)
	var t := trust(h)
	var s := seen
	var start_m := 4
	var start_d := 20 if Cast.is_rival(h) else 2
	if not s.has(h + "_c1"):
		return h + "_c1" if _after(start_m, start_d) else ""
	# 主ルートの物語を優先
	if route_heroine() == h:
		var ev := _route_event(h, b, t)
		if ev != "":
			return ev
	if not s.has(h + "_c2"):
		return h + "_c2" if _after(4, 15) and b + t >= 24 and _gap(h, 3) else ""
	if not s.has(h + "_c3"):
		return h + "_c3" if _after(5, 1) and b + t >= 38 and _gap(h, 3) else ""
	if not s.has(h + "_c4"):
		return h + "_c4" if _after(5, 20) and b + t >= 52 and _gap(h, 3) else ""
	if not s.has(h + "_s1") and _after(6, 15) and b >= 40 and t >= 35 and _gap(h):
		return h + "_s1"
	if s.has(h + "_s1") and not s.has(h + "_s2") and _after(7, 1) and b >= tune("gameplay.skill_bond", 55.0) and t >= tune("gameplay.skill_trust", 48.0) and _gap(h):
		return h + "_s2"
	if not s.has(h + "_c5") and _after(9, 3) and _gap(h):
		return h + "_c5"
	if s.has(h + "_c5") and not s.has(h + "_c6") and _after(10, 1) and b + t >= 90 and _gap(h):
		# 結衣のc6は秋季新人戦（11/14〜15）の後に置く。
		if h != "yui" or _after(11, 15):
			return h + "_c6"
	return ""

func _route_event(h: String, b: float, t: float) -> String:
	var s := seen
	# ②-D 卒業前エピローグ。r4/f4のどちらかを迎えた後に一度だけ発生する。
	if (s.has(h + "_r4") or s.has(h + "_f4")) and not s.has(h + "_d1") and _after(2, 20) and _before(3, 19) and _gap(h, 2):
		return h + "_d1"
	if route_mode() == "r":
		if not s.has(h + "_r1"):
			return h + "_r1" if _after(7, 1) and _gap(h, 2) else ""
		if not s.has(h + "_r2"):
			return h + "_r2" if _after(9, 20) and b >= 48 and _gap(h) else ""
		if not s.has(h + "_r3"):
			return ""  # 告白はプレイヤーが選ぶ
		if flag("dating") and not s.has(h + "_r4"):
			return h + "_r4" if _after(1, 10) and _before(3, 19) and b >= 78 and _gap(h) else ""
		if flag("confession_failed") and not s.has(h + "_revise"):
			return h + "_revise" if _before(12, 31) and _gap(h, 2) else ""
		return ""
	# 友情
	var rev := flag("revision_accepted")
	if not s.has(h + "_f1"):
		return h + "_f1" if (_after(7, 1) or rev) and _gap(h, 2) else ""
	if not s.has(h + "_f2"):
		return h + "_f2" if (_after(9, 20) or rev) and t >= 48 and _gap(h, 5) else ""
	if not s.has(h + "_f3"):
		return h + "_f3" if (_after(11, 1) or rev) and t >= 62 and _gap(h, 5) else ""
	if not s.has(h + "_f4"):
		return h + "_f4" if _after(1, 10) and _before(3, 19) and t >= 76 and _gap(h) else ""
	return ""

## 告白（r3）が選べるか
func confession_available(h: String) -> bool:
	return route == h + "_r" and seen.has(h + "_r2") and not seen.has(h + "_r3") and _after(11, 1) and _before(12, 24)

## 夜の連絡イベント
func next_message(h: String) -> String:
	var gates := [[4, 8, 0], [5, 15, 20], [7, 15, 30], [9, 5, 38], [10, 15, 46], [12, 10, 54]]
	if not has_met(h):
		return ""
	for i in 6:
		var id := "%s_msg%d" % [h, i + 1]
		if seen.has(id):
			continue
		var g: Array = gates[i]
		if _after(g[0], g[1]) and bond(h) + trust(h) >= float(g[2]):
			return id
		return ""
	return ""

## その日に会えるか（理由付き）
func availability(h: String) -> Dictionary:
	var t := Cal.tournament(day)
	if not t.is_empty() and str(t.kind) != "joint":
		return {"ok": false, "why": "大会の日"}
	if Cast.is_rival(h):
		if Cal.is_camp(day) and not Cal.is_camp_joint(day):
			return {"ok": false, "why": "合宿中（夕凪は合同日のみ）"}
		if Cal.is_camp_joint(day) or Cal.is_holiday(day) or str(t.get("kind", "")) == "joint":
			return {"ok": true, "why": ""}
		return {"ok": false, "why": "平日は会えない（%sは合同日のみ／夜に連絡）" % Cast.school_label_of(h)}
	return {"ok": true, "why": ""}

func event_story_exists(id: String) -> bool:
	return story.has(id)

func mark_seen(id: String) -> void:
	seen[id] = day
	var h := id.split("_")[0]
	if heroines.has(h):
		heroines[h].last_day = day
		if not id.contains("_msg"):
			add_rel(h, 3, 3)
	if id.ends_with("_r3"):
		set_flag("confess_ok", false)

## 汐風の部員はプロローグ（com_01）、他校の対象は4/19の合同練習（com_02）で顔を合わせている。
func has_met(h: String) -> bool:
	if seen.has(h + "_c1"):
		return true
	return seen.has("com_02" if Cast.is_rival(h) else "com_01")

# ================================================================ 練習・成長
func menus() -> Array:
	return roster.menus

func menu_def(mid: String) -> Dictionary:
	for m: Dictionary in roster.menus:
		if str(m.id) == mid:
			return m
	return {}

func active_players() -> Array:
	var out: Array = []
	for pid: String in SHIOKAZE_PLAYERS:
		if bool(players[pid].get("active", true)):
			out.append(pid)
	return out

func condition_factor(pid: String) -> float:
	var f := float(players[pid].fatigue)
	return maxf(0.55, 1.0 - f * 0.004)

func eff_attr(pid: String, k: String) -> float:
	return float(players[pid].attrs[k]) * condition_factor(pid)

func player_rating(pid: String) -> float:
	var st := str(roster.players[pid].style)
	var w: Dictionary = roster.style_weights[st]
	var r := 0.0
	for k: String in w:
		r += float(w[k]) * float(players[pid].attrs[k])
	return r

## 1日の練習を適用（camp=合宿で1.5倍）。戻り値: {gains:{pid:{key:delta}}, note}
func apply_practice(camp: bool = false) -> Dictionary:
	var main := menu_def(str(plan.main))
	var sub := menu_def(str(plan.sub))
	var inten: Dictionary = INTENSITY[str(plan.intensity)]
	var mult := tune("gameplay.growth", 1.0) * (1.0 + coach_skill * 0.012) * (1.5 if camp else 1.0) * (0.9 + team / 500.0)
	var gains := {}
	for pid: String in active_players():
		var p: Dictionary = players[pid]
		var rest: bool = plan.rest.has(pid) or float(p.fatigue) >= 90.0
		if rest or str(plan.main) == "TR_REST":
			p.fatigue = maxf(0.0, float(p.fatigue) - 35.0)
			continue
		var fresh := maxf(0.25, 1.0 - float(p.fatigue) / 140.0)
		var g := {}
		for pair: Array in [[main, 1.0], [sub, 0.4]]:
			var m: Dictionary = pair[0]
			if m.is_empty():
				continue
			var w: Dictionary = m.attribute_weights
			for k: String in w:
				var cur := float(p.attrs[k])
				var dim := maxf(0.12, 1.0 - cur / 120.0)
				var dv := 2.0 * float(w[k]) * float(pair[1]) * float(inten.growth) * mult * fresh * dim
				p.attrs[k] = minf(99.0, cur + dv)
				g[k] = float(g.get(k, 0.0)) + dv
		var fat := float(main.get("base_fatigue", 8)) * float(inten.fatigue) + float(sub.get("base_fatigue", 8)) * 0.3 * float(inten.fatigue)
		p.fatigue = clampf(float(p.fatigue) + fat, 0, 100)
		gains[pid] = g
	# 他校の名前付き選手も少しずつ伸びる。関係値が高い相手ほど伸びが早い。
	for r: String in Cast.RIVAL_TARGETS:
		rivals[r] = float(rivals.get(r, 0.0)) + 0.045 * (1.0 + trust(r) / 200.0)
	return {"gains": gains}

func overnight() -> void:
	for pid: String in players:
		players[pid].fatigue = maxf(0.0, float(players[pid].fatigue) - 10.0)

## 個別指導
func coach_player(pid: String) -> Dictionary:
	var st := str(roster.players[pid].style)
	var w: Dictionary = roster.style_weights[st]
	var ks: Array = w.keys()
	ks.sort_custom(func(a: String, b2: String) -> bool: return float(players[pid].attrs[a]) < float(players[pid].attrs[b2]))
	var out := {}
	for i in mini(2, ks.size()):
		var k: String = ks[i]
		var dv := (1.2 + coach_skill * 0.03) * tune("gameplay.growth", 1.0) * maxf(0.3, 1.0 - float(players[pid].attrs[k]) / 130.0)
		players[pid].attrs[k] = minf(99.0, float(players[pid].attrs[k]) + dv)
		out[k] = dv
	players[pid].fatigue = clampf(float(players[pid].fatigue) + 4.0, 0, 100)
	if pid == "sakura":
		add_rel("sakura", 1, 2)
	return out

## 楓子との分析
func analysis(kind: String, target: String = "") -> String:
	match kind:
		"collect":
			fuko_work.progress = int(fuko_work.progress) + 1
			scout = minf(100.0, scout + 4.0)
			add_rel("fuko", 1, 2)
			if int(fuko_work.progress) >= 3:
				fuko_work.progress = 0
				fuko_work.reports = int(fuko_work.reports) + 1
				fuko_work.pending = int(fuko_work.pending) + 1
				return "楓子が分析報告を書き上げた（報告 %d 件目）" % int(fuko_work.reports)
			return "配球データを集めた（報告まで あと%d回）" % (3 - int(fuko_work.progress))
		"verify":
			if int(fuko_work.pending) <= 0:
				return "検証できる報告がまだない"
			fuko_work.pending = int(fuko_work.pending) - 1
			fuko_work.verified = int(fuko_work.verified) + 1
			add_rel("fuko", 1, 3)
			coach_skill += 0.5
			return "報告の仮説を試合記録で検証した（検証済み %d 件）" % int(fuko_work.verified)
		"explain":
			if int(fuko_work.verified) <= 0:
				return "説明できる検証済みの報告がまだない"
			var ex: Array = fuko_work.explained
			if not ex.has(target):
				ex.append(target)
			add_rel("fuko", 2, 2)
			if players.has(target):
				players[target].attrs.tactics = minf(99.0, float(players[target].attrs.tactics) + 1.5)
				players[target].attrs.adapt = minf(99.0, float(players[target].attrs.adapt) + 1.0)
			return "楓子が%sに分析を説明し、試してもらった（説明 %d 名）" % [str(roster.players.get(target, {}).get("short", target)), ex.size()]
	return ""

# ================================================================ 夏・秋冬の確定
func pref_round_name(r: int) -> String:
	return ["1回戦", "2回戦", "3回戦", "準々決勝", "準決勝", "決勝", "優勝"][clampi(r, 0, 6)]

func finalize_summer() -> void:
	if flag("summer_fixed"):
		return
	var pt: Dictionary = results.get("pref_team", {})
	var nt: Dictionary = results.get("nat_team", {})
	var pref_wins := int(pt.get("wins", 0))
	var t := "t0"
	if bool(nt.get("champion", false)):
		t = "t3"
	elif bool(pt.get("champion", false)):
		t = "t2"
	elif pref_wins >= 2:   # 32校でベスト8 = 2勝
		t = "t1"
	set_flag(t)
	results["T"] = t
	for h: String in ["sakura", "akane"]:
		var ind: Dictionary = results.get("pref_indiv", {}).get(h, {})
		var w := int(ind.get("wins", 0))  # 64人: 2勝=ベスト16, 4勝=ベスト4
		var p := "p0"
		if w >= 4:
			p = "p2"
		elif w >= 2:
			p = "p1"
		set_flag(h + "_" + p)
		results[h + "_P"] = p
	var fp := "p0"
	if int(fuko_work.reports) >= 2 and int(fuko_work.verified) >= 2:
		fp = "p1"
		if (fuko_work.explained as Array).size() >= 2:
			fp = "p2"
	set_flag("fuko_" + fp)
	results["fuko_P"] = fp
	set_flag("summer_fixed")

func retire_third_years() -> void:
	for pid in THIRD_YEARS:
		players[pid].active = false
	plan.rest = (plan.rest as Array).filter(func(x: String) -> bool: return not THIRD_YEARS.has(x))

# ================================================================ エンディング・評価
func ending_event() -> String:
	var h := route_heroine()
	if h == "":
		return "end_normal"
	# ②-D TRUE END: 卒業前エピローグを見て、関係と夏の結果が高い場合だけ。
	var true_ready := seen.has(h + "_d1") and bond(h) >= 82.0 and trust(h) >= 78.0 \
		and str(results.get("T", "t0")) in ["t2", "t3"]
	if true_ready:
		return h + "_end_true"
	if flag("couple_" + h):
		return h + "_end_r"
	if flag("friend_pact") and route_mode() == "f":
		return h + "_end_f"
	return h + "_end_open"

func final_rank() -> Dictionary:
	var score := 0.0
	var t := str(results.get("T", "t0"))
	score += {"t3": 40, "t2": 28, "t1": 16, "t0": 6}.get(t, 6)
	if flag("fall_win"):
		score += 10
	elif flag("fall_best4"):
		score += 5
	if flag("winter_win"):
		score += 6
	for h in Cast.HEROINES:
		if flag("skill_" + h):
			score += 4
		if flag("g_" + h):
			score += 4
	var h2 := route_heroine()
	if h2 != "":
		if flag("couple_" + h2) or (flag("friend_pact") and route_mode() == "f"):
			score += 16
		score += (bond(h2) + trust(h2)) / 20.0
	score += team / 10.0
	var rank := "D"
	if score >= 85:
		rank = "S"
	elif score >= 68:
		rank = "A"
	elif score >= 50:
		rank = "B"
	elif score >= 32:
		rank = "C"
	return {"score": int(round(score)), "rank": rank}
