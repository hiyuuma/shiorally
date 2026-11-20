extends RefCounted
## 年間カレンダー。day=0 が4月1日（水）、day=364 が翌3月31日。

const MONTH_DAYS := [30, 31, 30, 31, 31, 30, 31, 30, 31, 31, 28, 31]  # 4月〜3月
const MONTHS := [4, 5, 6, 7, 8, 9, 10, 11, 12, 1, 2, 3]
const WEEK_JA := ["月", "火", "水", "木", "金", "土", "日"]
const START_WEEKDAY := 2  # 4/1 = 水
const LAST_DAY := 364

## 祝日（月, 日）
const HOLIDAYS := [[4, 29], [5, 3], [5, 4], [5, 5], [5, 6], [7, 20], [8, 11], [9, 21], [9, 22], [9, 23], [10, 12], [11, 3], [11, 23], [1, 1], [1, 11], [2, 11], [2, 23], [3, 20]]
## 長期休暇（開始, 終了）
const BREAKS := [[[7, 21], [8, 31]], [[12, 24], [1, 7]], [[3, 21], [3, 31]]]
## 試験（練習なし）
const EXAMS := [[[5, 18], [5, 20]], [[7, 6], [7, 9]], [[10, 5], [10, 7]], [[12, 7], [12, 10]], [[2, 24], [2, 26]]]

## 固定の共通イベント（その日の朝に再生）
const FIXED_EVENTS := {
	"4-1": "com_01", "4-19": "com_02", "6-5": "com_03", "7-27": "com_04", "8-31": "com_05",
	"9-2": "com_06", "10-18": "com_07", "1-25": "com_08", "3-20": "com_09",
}

## 大会・行事。kind: joint（合同練習・練習試合）/ team（団体）/ indiv（個人）/ camp
const TOURNAMENTS := {
	"4-19": {"id": "joint_spring", "kind": "joint", "name": "夕凪高校との合同練習", "short": "合同練習"},
	"6-6": {"id": "pref_team", "kind": "team", "name": "夏季団体 県予選", "short": "県予選", "day": 1},
	"6-7": {"id": "pref_team", "kind": "team", "name": "夏季団体 県予選", "short": "県予選", "day": 2},
	"6-13": {"id": "pref_indiv", "kind": "indiv", "name": "県個人戦（シングルス）", "short": "県個人", "day": 1},
	"6-14": {"id": "pref_indiv", "kind": "indiv", "name": "県個人戦（シングルス）", "short": "県個人", "day": 2},
	"8-7": {"id": "nat_team", "kind": "team", "name": "夏季全国団体", "short": "全国団体", "day": 1},
	"8-8": {"id": "nat_team", "kind": "team", "name": "夏季全国団体", "short": "全国団体", "day": 2},
	"8-9": {"id": "nat_indiv", "kind": "indiv", "name": "夏季全国個人", "short": "全国個人", "day": 1},
	"11-14": {"id": "fall_team", "kind": "team", "name": "秋季県団体（新人戦）", "short": "秋季県団体", "day": 1},
	"11-15": {"id": "fall_team", "kind": "team", "name": "秋季県団体（新人戦）", "short": "秋季県団体", "day": 2},
	"1-24": {"id": "winter_team", "kind": "team", "name": "冬季交流大会", "short": "冬季交流", "day": 1},
}
const CAMP := [[7, 27], [7, 30]]
const CAMP_JOINT := [[7, 28], [7, 29]]

## 予定表に出す行事
const AGENDA := [
	[4, 1, "学生コーチ就任"], [4, 19, "夕凪高校と合同練習"], [5, 18, "中間試験（〜5/20）"],
	[6, 6, "夏季団体 県予選（〜6/7）"], [6, 13, "県個人戦（〜6/14）"], [7, 6, "期末試験（〜7/9）"],
	[7, 21, "夏休み"], [7, 27, "夏合宿（〜7/30）"], [8, 7, "夏季全国団体・個人（〜8/9）"],
	[8, 31, "夏の結果確定"], [9, 1, "新体制・3年生引退"], [9, 30, "ルート選択の締め切り"],
	[10, 18, "文化祭"], [11, 14, "秋季県団体（〜11/15）"], [12, 31, "関係の見直し締め切り"],
	[1, 24, "冬季交流大会"], [3, 20, "卒業式の週"], [3, 25, "年度の結び"],
]

static func month_of(day: int) -> int:
	var d := day
	for i in 12:
		if d < MONTH_DAYS[i]:
			return MONTHS[i]
		d -= MONTH_DAYS[i]
	return 3

static func dom_of(day: int) -> int:
	var d := day
	for i in 12:
		if d < MONTH_DAYS[i]:
			return d + 1
		d -= MONTH_DAYS[i]
	return 31

static func day_of(month: int, dom: int) -> int:
	var d := 0
	for i in 12:
		if MONTHS[i] == month:
			return d + dom - 1
		d += MONTH_DAYS[i]
	return 0

static func key(day: int) -> String:
	return "%d-%d" % [month_of(day), dom_of(day)]

static func weekday(day: int) -> int:
	return (START_WEEKDAY + day) % 7

static func weekday_ja(day: int) -> String:
	return WEEK_JA[weekday(day)]

static func in_range(day: int, r: Array) -> bool:
	return day >= day_of(r[0][0], r[0][1]) and day <= day_of(r[1][0], r[1][1])

static func is_holiday(day: int) -> bool:
	if weekday(day) >= 5:
		return true
	var m := month_of(day)
	var dd := dom_of(day)
	for h: Array in HOLIDAYS:
		if h[0] == m and h[1] == dd:
			return true
	for b: Array in BREAKS:
		if in_range(day, b):
			return true
	return false

static func is_break(day: int) -> bool:
	for b: Array in BREAKS:
		if in_range(day, b):
			return true
	return false

static func is_exam(day: int) -> bool:
	for e: Array in EXAMS:
		if in_range(day, e):
			return true
	return false

static func is_camp(day: int) -> bool:
	return in_range(day, CAMP)

static func is_camp_joint(day: int) -> bool:
	return in_range(day, CAMP_JOINT)

static func tournament(day: int) -> Dictionary:
	return TOURNAMENTS.get(key(day), {})

static func fixed_event(day: int) -> String:
	return str(FIXED_EVENTS.get(key(day), ""))

static func date_label(day: int) -> String:
	return "%d月%d日（%s）" % [month_of(day), dom_of(day), weekday_ja(day)]

static func season(day: int) -> String:
	var m := month_of(day)
	if m >= 4 and m <= 5:
		return "spring"
	if m >= 6 and m <= 8:
		return "summer"
	if m >= 9 and m <= 11:
		return "autumn"
	return "winter"

static func season_ja(day: int) -> String:
	return {"spring": "春", "summer": "夏", "autumn": "秋", "winter": "冬"}[season(day)]

## 次の大会（団体・個人）までの日数と名前
static func next_tournament(day: int) -> Dictionary:
	for d in range(day, LAST_DAY + 1):
		var t := tournament(d)
		if not t.is_empty() and str(t.kind) != "joint":
			return {"day": d, "in": d - day, "name": str(t.name)}
	return {}

static func agenda_from(day: int, count: int = 6) -> Array:
	var out: Array = []
	for a: Array in AGENDA:
		var d := day_of(a[0], a[1])
		if d >= day:
			out.append({"day": d, "label": str(a[2])})
		if out.size() >= count:
			break
	return out
