extends RefCounted
## 人物の表示データ（名前・テーマ色・立ち絵パス）と、イベントのない日の雑談。

const HEROINES: Array[String] = ["sakura", "akane", "fuko"]
const SUPPORT_SPRITES: Array[String] = ["megumi", "suzu", "yui", "tsumugi", "honoka", "makoto"]

const NAMES := {
	"you": "一毅", "sakura": "桜", "akane": "茜", "fuko": "楓子",
	"megumi": "めぐみ", "suzu": "すず", "yui": "結衣", "tsumugi": "つむぎ", "honoka": "ほのか", "makoto": "真琴先生",
	"mio": "澪", "kotoko": "琴子", "rio": "莉緒", "hiyori": "ひより", "chikane": "千歌音", "koharu": "こはる",
	"hinata": "ひなた", "nagisa": "なぎさ", "takumi": "拓海", "yoshino": "母さん", "shiho": "志帆さん",
	"renka": "蓮花", "announcer": "アナウンス", "all": "みんな", "unknown": "？？？", "narr": "",
}

const FULL_NAMES := {
	"sakura": "青木 桜", "akane": "桐谷 茜", "fuko": "黒柳 楓子",
}
const READINGS := {
	"sakura": "おおぎ さくら", "akane": "きりたに あかね", "fuko": "くろやなぎ かえでこ",
}
const PROFILE := {
	"sakura": "汐風高校2年。左利きの前陣ドライブ型で次期エース候補。一毅の幼なじみ。『天才の幼なじみ』ではなく、自分の名前で全国に立ちたい。",
	"akane": "夕凪高校2年、女子卓球部主将。前陣速攻型。誰か一人に頼らない団体戦を目指す行動派。腕まくりが癖。",
	"fuko": "汐風高校2年、卓球部マネージャー（分析・記録）。映像と配球分析が好きで、戦術の話になると早口。数字に表れない迷いを扱うのが課題。",
}
const ROLE_LABEL := {
	"sakura": "汐風高校 2年 ／ 次期エース候補", "akane": "夕凪高校 2年 ／ 主将", "fuko": "汐風高校 2年 ／ 分析マネージャー",
}
const SKILL_NAMES := {"sakura": "桜花の先手", "akane": "夕凪の号令", "fuko": "見える一手"}
const SKILL_DESC := {
	"sakura": "桜のサーブから4本、左利きの角度で先手を取りやすくなる。読まれれば返される。",
	"akane": "夕凪のダブルスで事前の合図に切り替え、ペアの連携不足を一時的に補う（相手校の技）。",
	"fuko": "観測済みの相手の傾向を整理して示す。次の声援の効果が1.5倍になる。未知の弱点は表示しない。",
}

const COLORS := {
	"you": Color("4a6fa5"), "sakura": Color("5b7fd6"), "akane": Color("ee7b3f"), "fuko": Color("6b5fc7"),
	"megumi": Color("c4573a"), "suzu": Color("3d4a66"), "yui": Color("4d6b5a"), "tsumugi": Color("8a6a4a"),
	"honoka": Color("d9822b"), "makoto": Color("3f5873"), "takumi": Color("7a8a3a"), "yoshino": Color("a07a5a"),
	"shiho": Color("4a7a8a"), "renka": Color("8a5ab0"),
}

static func display_name(id: String) -> String:
	return str(NAMES.get(id, id))

static func color_of(id: String) -> Color:
	return COLORS.get(id, Color("5c6f88"))

static func has_sprite(id: String) -> bool:
	return HEROINES.has(id) or SUPPORT_SPRITES.has(id)

static func is_heroine(id: String) -> bool:
	return HEROINES.has(id)

static func sprite_path(id: String, expr: String = "normal", outfit: String = "uniform") -> String:
	if HEROINES.has(id):
		return "res://assets/chars/%s_%s_%s.webp" % [id, outfit, expr]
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
}
