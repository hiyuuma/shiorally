extends RefCounted
## 人物の表示データ（名前・テーマ色・立ち絵パス）と、イベントのない日の雑談。

const HEROINES: Array[String] = ["sakura", "akane", "fuko", "yui", "mio", "megumi", "kotoko", "honoka", "tsumugi", "rio", "hiyori", "chikane", "suzu", "koharu", "hinata", "nagisa"]
## 正本の24対象。HEROINESは「実装済み」、ALL_TARGETSは「完全版の全対象」。
const ALL_TARGETS: Array[String] = [
	"sakura", "akane", "fuko", "yui",
	"mio", "megumi", "kotoko", "honoka",
	"tsumugi", "rio", "hiyori", "chikane",
	"suzu", "koharu", "hinata", "nagisa",
	"kuyo", "mahiru", "iori", "mei",
	"yuzuha", "naho", "aoi", "renka",
]
const RIVAL_TARGETS: Array[String] = ["akane", "yui", "kuyo", "mahiru", "iori", "mei", "yuzuha", "naho", "aoi", "renka"]
const SCHOOL_ORDER: Array[String] = ["shiokaze", "yunagi", "hanakagari", "suirei", "chikukai", "seiho"]
const SCHOOL_LABELS := {"shiokaze": "汐風", "yunagi": "夕凪", "hanakagari": "花篝", "suirei": "翠嶺", "chikukai": "筑海", "seiho": "星鳳", "none": "関係者"}
const SUPPORT_SPRITES: Array[String] = ["megumi", "suzu", "tsumugi", "honoka", "makoto"]

static var _full_data: Dictionary = {}
static var _target_index: Dictionary = {}
static var _support_index: Dictionary = {}
static var _relationship_index: Dictionary = {}

static func _ensure_full() -> void:
	if not _full_data.is_empty():
		return
	var f := FileAccess.open("res://config/cast_full.json", FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not parsed is Dictionary:
		return
	_full_data = parsed
	for t: Dictionary in _full_data.get("targets", []):
		_target_index[str(t.get("id", ""))] = t
	for s: Dictionary in _full_data.get("supports", []):
		_support_index[str(s.get("id", ""))] = s
	var rf := FileAccess.open("res://config/relationships_full.json", FileAccess.READ)
	if rf != null:
		var rel: Variant = JSON.parse_string(rf.get_as_text())
		if rel is Dictionary:
			for r: Dictionary in rel.get("items", []):
				var a := str(r.get("a", ""))
				var b := str(r.get("b", ""))
				if a != "":
					if not _relationship_index.has(a):
						_relationship_index[a] = []
					_relationship_index[a].append(r)
				if b != "" and b != a:
					if not _relationship_index.has(b):
						_relationship_index[b] = []
					_relationship_index[b].append(r)

static func all_targets() -> Array:
	return ALL_TARGETS.duplicate()

static func implemented_targets() -> Array:
	return HEROINES.duplicate()

static func target(id: String) -> Dictionary:
	_ensure_full()
	return _target_index.get(id, {})

static func support(id: String) -> Dictionary:
	_ensure_full()
	return _support_index.get(id, {})

static func is_target(id: String) -> bool:
	return ALL_TARGETS.has(id)

static func is_implemented(id: String) -> bool:
	return HEROINES.has(id)

static func is_rival(id: String) -> bool:
	return RIVAL_TARGETS.has(id)

static func school_id_of(id: String) -> String:
	var t := target(id)
	return str(t.get("school_id", "shiokaze" if not is_rival(id) else ""))

static func school_label_of(id: String) -> String:
	var t := target(id)
	return str(t.get("school", SCHOOL_LABELS.get(school_id_of(id), "")))

static func grade_of(id: String) -> int:
	return int(target(id).get("grade", 0))

static func cid_of(id: String) -> String:
	return str(target(id).get("cid", ""))

static func wave_of(id: String) -> int:
	return int(target(id).get("wave", 0))

static func initial_bond(id: String) -> float:
	return float(target(id).get("initial_bond", 5.0))

static func initial_trust(id: String) -> float:
	return float(target(id).get("initial_trust", 5.0))

static func targets_for_school(school_id: String, only_implemented: bool = true) -> Array:
	var out: Array = []
	for id: String in ALL_TARGETS:
		if only_implemented and not HEROINES.has(id):
			continue
		if school_id_of(id) == school_id:
			out.append(id)
	return out

static func relationships_for(id: String) -> Array:
	_ensure_full()
	return (_relationship_index.get(id, []) as Array).duplicate()

static func id_for_cid(cid: String) -> String:
	for id: String in ALL_TARGETS:
		if cid_of(id) == cid:
			return id
	for id: String in _support_index:
		if str(_support_index[id].get("cid", "")) == cid:
			return id
	return ""

const NAMES := {
	"you": "一毅", "sakura": "桜", "akane": "茜", "fuko": "楓子",
	"megumi": "めぐみ", "suzu": "すず", "yui": "結衣", "tsumugi": "つむぎ", "honoka": "ほのか", "makoto": "真琴先生",
	"mio": "澪", "kotoko": "琴子", "rio": "莉緒", "hiyori": "ひより", "chikane": "千歌音", "koharu": "こはる",
	"hinata": "ひなた", "nagisa": "なぎさ", "takumi": "拓海", "yoshino": "母さん", "shiho": "志帆さん",
	"renka": "蓮花", "announcer": "アナウンス", "all": "みんな", "unknown": "？？？", "narr": "",
}

const FULL_NAMES := {
	"sakura": "青木 桜", "akane": "桐谷 茜", "fuko": "黒柳 楓子", "yui": "雨宮 結衣",
	"mio": "御影 澪", "megumi": "芦屋 めぐみ", "kotoko": "香枦園 琴子", "honoka": "白石 ほのか",
}
const READINGS := {
	"sakura": "おおぎ さくら", "akane": "きりたに あかね", "fuko": "くろやなぎ かえでこ", "yui": "あまみや ゆい",
	"mio": "みかげ みお", "megumi": "あしや めぐみ", "kotoko": "こうろえん ことこ", "honoka": "しらいし ほのか",
}
const PROFILE := {
	"sakura": "汐風高校2年。左利きの前陣ドライブ型で次期エース候補。一毅の幼なじみ。『天才の幼なじみ』ではなく、自分の名前で全国に立ちたい。",
	"akane": "夕凪高校2年、女子卓球部主将。前陣速攻型。誰か一人に頼らない団体戦を目指す行動派。腕まくりが癖。",
	"fuko": "汐風高校2年、卓球部マネージャー（分析・記録）。映像と配球分析が好きで、戦術の話になると早口。数字に表れない迷いを扱うのが課題。",
	"yui": "夕凪高校1年。研究好きの新人で、左利きの回転重視ドライブ型。茜のダブルス相棒。観戦ノートに選手の癖を書き込むが、憧れの相手の弱点を突くことに遠慮がある。",
	"mio": "汐風高校3年、女子卓球部主将。右利きのカウンター型。穏やかで判断が早いが、自分の不調まで隠して背負い込む。一毅を学生コーチに推薦した。",
	"megumi": "汐風高校3年、女子卓球部エース。右利きの両ハンド攻撃型。反復練習でエースになった努力家。大学でも卓球を続けるため、最後の夏に自分の挑戦を諦めない。",
	"kotoko": "汐風高校3年、守備の要。右利きのカット主戦型。ラリーの間合いを楽しむ物静かな選手で、美術好き。守る誇りを保ちながら、自分から決める一球を求める。",
	"honoka": "汐風高校1年、マネージャー（運営・連絡担当）。人が集まる場を作ることが好きで、スポーツイベントの企画に憧れる。頼られると引き受けすぎるのが課題。",
}
const ROLE_LABEL := {
	"sakura": "汐風高校 2年 ／ 次期エース候補", "akane": "夕凪高校 2年 ／ 主将", "fuko": "汐風高校 2年 ／ 分析マネージャー",
	"yui": "夕凪高校 1年 ／ 研究好きの新人",
	"mio": "汐風高校 3年 ／ 主将・カウンター型", "megumi": "汐風高校 3年 ／ エース・両ハンド攻撃型",
	"kotoko": "汐風高校 3年 ／ 守備の要・カット主戦型", "honoka": "汐風高校 1年 ／ 運営・連絡マネージャー",
}
const SKILL_NAMES := {
	"sakura": "桜花の先手", "akane": "夕凪の号令", "fuko": "見える一手", "yui": "読み筋の共有",
	"mio": "凪のカウンター", "megumi": "積み重ねの連打", "kotoko": "静画一閃", "honoka": "みんなの準備完了",
}
const SKILL_DESC := {
	"sakura": "桜のサーブから4本、左利きの角度で先手を取りやすくなる。読まれれば返される。",
	"akane": "夕凪のダブルスで事前の合図に切り替え、ペアの連携不足を一時的に補う（相手校の技）。",
	"fuko": "観測済みの相手の傾向を整理して示す。次の声援の効果が1.5倍になる。未知の弱点は表示しない。",
	"yui": "合同練習で観測した相手の傾向を試合前に共有する。開始3点の間、汐風の守備が少し上がる。未知の弱点は表示しない。",
	"mio": "相手の強打への対応を一時的に高め、返球の安定性を上げる。攻撃側の能力・配球により打ち破れる。",
	"megumi": "連続する攻撃機会で両ハンドの安定性を高める。準備不足や疲労時は連続性が下がる。",
	"kotoko": "カットから攻撃へ転じる好機の判断を補助する。どの球からでも攻撃できる効果にはしない。",
	"honoka": "事前に完了した準備を前提に、試合間の休息・連絡による支援効率を高める。登録ミスは取り消さない。",
}

const COLORS := {
	"you": Color("4a6fa5"), "sakura": Color("5b7fd6"), "akane": Color("ee7b3f"), "fuko": Color("6b5fc7"),
	"megumi": Color("c4573a"), "suzu": Color("3d4a66"), "yui": Color("4d6b5a"), "tsumugi": Color("8a6a4a"),
	"honoka": Color("d9822b"), "mio": Color("3e6fa3"), "kotoko": Color("6b5b8e"),
	"makoto": Color("3f5873"), "takumi": Color("7a8a3a"), "yoshino": Color("a07a5a"),
	"shiho": Color("4a7a8a"), "renka": Color("8a5ab0"),
}

static func display_name(id: String) -> String:
	if NAMES.has(id):
		return str(NAMES[id])
	var t := target(id)
	return str(t.get("name", id))

static func full_name(id: String) -> String:
	if FULL_NAMES.has(id):
		return str(FULL_NAMES[id])
	var t := target(id)
	return str(t.get("full_name", display_name(id)))

static func reading(id: String) -> String:
	if READINGS.has(id):
		return str(READINGS[id])
	var t := target(id)
	return str(t.get("reading", ""))

static func profile(id: String) -> String:
	if PROFILE.has(id):
		return str(PROFILE[id])
	var t := target(id)
	return str(t.get("profile", ""))

static func role_label(id: String) -> String:
	if ROLE_LABEL.has(id):
		return str(ROLE_LABEL[id])
	var t := target(id)
	var school := str(t.get("school", ""))
	var grade := int(t.get("grade", 0))
	var role := str(t.get("role", ""))
	if school == "":
		return role
	return "%s %d年 ／ %s" % [school, grade, role]

static func role_text(id: String) -> String:
	if ROLE_LABEL.has(id):
		return str(ROLE_LABEL[id]).split("／")[-1].strip_edges()
	return str(target(id).get("role", ""))

static func skill_name(id: String) -> String:
	if SKILL_NAMES.has(id):
		return str(SKILL_NAMES[id])
	return str(target(id).get("skill_name", ""))

static func skill_desc(id: String) -> String:
	if SKILL_DESC.has(id):
		return str(SKILL_DESC[id])
	return str(target(id).get("skill_desc", ""))

static func color_of(id: String) -> Color:
	if COLORS.has(id):
		return COLORS[id]
	var t := target(id)
	var c := str(t.get("color", "5c6f88"))
	return Color(c)

static func chat_lines(id: String) -> Array:
	if CHAT.has(id):
		return CHAT[id]
	# 未実装の対象が誤って表示された時も落ちないための汎用雑談。
	return [
		["normal", "今日の練習、見ていてくれましたか。"],
		["smile", "少しだけ、話してもいいですか。"],
		["focus", "次の一本、一緒に考えたいんです。"],
		["worried", "うまく言えないんですけど……。"],
		["shy", "……そんなに見ないでください。"],
		["normal", "明日も、台に立ってみます。"],
		["smile", "あなたと話すと、整理できます。"],
		["focus", "自分の選択を、言葉にしてみます。"],
	]

static func has_sprite(id: String) -> bool:
	return HEROINES.has(id) or SUPPORT_SPRITES.has(id)

static func is_heroine(id: String) -> bool:
	return HEROINES.has(id)

static func sprite_path(id: String, expr: String = "normal", outfit: String = "uniform") -> String:
	if HEROINES.has(id):
		var path := "res://assets/chars/%s_%s_%s.webp" % [id, outfit, expr]
		if ResourceLoader.exists(path):
			return path
		# 表情差分が未生成でも、同じ衣装の通常立ち絵で表示を止めない。
		var fallback := "res://assets/chars/%s_%s_normal.webp" % [id, outfit]
		if ResourceLoader.exists(fallback):
			return fallback
		return path
	return "res://assets/chars/%s_normal.webp" % id

static func face_path(id: String) -> String:
	return "res://assets/chars/%s_face.webp" % id

## イベントが無い日の短い交流。季節キー: spring summer autumn winter
const CHAT := {
	"sakura": [
		["normal", "一毅、今日のフォア前、ちょっと良くなってたでしょ。……見てた？"],
		["smile", "帰りにコンビニ寄ってこ。新しいアイス出てたんだって。"],
		["focus", "台上、まだ浮く。もう少しだけ付き合って。あと十本。"],
		["worried", "めぐみ先輩の三球目、なんであんなに速いんだろ。私と何が違うのかな。"],
		["shy", "……別に、一毅を待ってたわけじゃないから。たまたま。"],
		["normal", "すず、また居残りしてた。負けてられないなあ。"],
		["smile", "左利きの得って、相手が慣れてないことだけじゃないんだよね。たぶん。"],
		["focus", "今の、昔の一毅の真似じゃなかった。自分で選んだコース。"],
	],
	"akane": [
		["smile", "高瀬くん、ええとこおった！　ちょっと付き合うて。海沿い歩こ。"],
		["normal", "結衣がな、またノートに一毅のこと書いとったで。『観察対象』やって。"],
		["focus", "次の合同練習、汐風のダブルスに本気でいくから。覚悟しといて。"],
		["worried", "主将って、決めんのも待つのも、どっちも難しいなあ。"],
		["smile", "このたこ焼き屋、夕凪の部員はみんな常連やねん。一個あげるわ。"],
		["shy", "……なんや、じっと見て。腕まくり、そんな気になる？"],
		["normal", "うちらも汐風も、夏はたぶん同じブロックやろな。楽しみやわ。"],
		["focus", "流れが悪い時ほど、自分で打ちにいきたくなんねん。悪い癖や。"],
	],
	"fuko": [
		["focus", "今週のサーブ別得点率です。……長いサーブ、まだ使いすぎですね。"],
		["normal", "高瀬くんの『感覚』、言葉にしてくれたら記録できるんですけど。"],
		["smile", "つむぎさんと、新しい配球表を作りました。色を一つ増やしました。"],
		["worried", "ほのかさんにまた怒られました。私、締め切りを一人で抱えがちみたいで。"],
		["shy", "……今のは、記録に残さないでおきます。"],
		["focus", "すみません、話しすぎました。でも、ここからが面白いところで。"],
		["normal", "数字は嘘をつきません。でも、数字だけじゃ足りない時もあります。"],
		["smile", "缶コーヒー、二本買ってしまいました。一本どうぞ。分析代です。"],
	],
	"yui": [
		["normal", "高瀬さん。今日の練習、左の回転を測ってもいいですか。"],
		["smile", "茜先輩が、また無茶を言って。でも、その無茶を記録するのが私の仕事です。"],
		["focus", "このサーブ、三球目までで七割は同じコース。……まだ、試合では言いません。"],
		["worried", "憧れている選手の弱点を、試合で突くの。少し怖いです。"],
		["shy", "ノート、見ますか。……高瀬さんのページは、まだ白いんですけど。"],
		["normal", "莉緒さんのプレー、今日もきれいでした。私も、ああいう一本を打ちたい。"],
		["smile", "つむぎさんと配球の話をしたら、時間が足りませんでした。"],
		["focus", "観察だけじゃなく、自分が選ぶ番です。"],
	],
	"mio": [
		["normal", "高瀬くん、今日の練習、最後まで見てくれてありがとう。"],
		["smile", "海沿いの帰り道、少し遠回りして帰らない？"],
		["focus", "めぐみの強打、次は受けるだけでなく、返し切るところまで試したい。"],
		["worried", "主将のまま、自分の不調を隠していていいのかな。"],
		["shy", "……その、手を貸してくれる？　荷物が多くて。"],
		["normal", "琴子のカット、今日は一本も崩れなかったね。"],
		["smile", "卒業しても、この部のことは気にかけていたいな。"],
		["focus", "自分の望みも、ちゃんと言葉にしてみる。"],
	],
	"megumi": [
		["normal", "高瀬、今日の多球、あと一箱付き合って。"],
		["smile", "この辺りのたこ焼き、美味しいって聞いたんだけど。"],
		["focus", "感覚じゃなく、言葉で。私が納得できる説明をして。"],
		["worried", "最後の夏、自分の挑戦を諦めたくない。……わがまま、かな。"],
		["shy", "……そんなにじっと見られると、調子が狂うんだけど。"],
		["normal", "桜、また居残りしてた？　なら、私も負けてられないね。"],
		["smile", "大学でも卓球を続ける。その先のことも、少しずつ考えてる。"],
		["focus", "一本の強打より、次の一本へつなぐ足。そこを詰めたい。"],
	],
	"kotoko": [
		["normal", "……このラリー、あと十本は続けられる。"],
		["smile", "部室の窓、夕日がきれいだった。……描いてもいい？"],
		["focus", "守るだけじゃ、終われない。今日は、私から決める。"],
		["worried", "自分の一球を選ぶの、まだ少し怖い。"],
		["shy", "その顔、面白い。……スケッチブック、見る？"],
		["normal", "ひなたの思いつき、嫌いじゃない。次は合わせてみたい。"],
		["smile", "美術館の企画、一緒に行ってみない？"],
		["focus", "カットの間合い、今日は少し変えてみる。"],
	],
	"honoka": [
		["smile", "はいはーい、遠征の連絡、全部わたしが回しときます！"],
		["normal", "高瀬さん、この企画書、ちょっと見てもらえますか？"],
		["focus", "段取りを一人で抱えるの、そろそろ卒業します！"],
		["worried", "全部引き受けると、たぶん、また倒れます。……笑わないでくださいね。"],
		["shy", "わ、わたしの企画、そんなに褒めないでください。照れます。"],
		["smile", "楓子先輩と分担、ちょっとずつ上手くなってる気がします。"],
		["normal", "文化祭、絶対に成功させましょうね！"],
		["focus", "自分の企画を、自分の言葉で説明できるようになりたいです。"],
	],
}
