extends "res://scripts/ui/overlay_base.gd"
## 予定表。月ごとのカレンダーと、今後の行事一覧。

var month_i := -1

func _init() -> void:
	title_text = "予定表"
	subtitle_text = "大会・試験・行事"
	accent = UI.MINT

func _build_content(b: VBoxContainer) -> void:
	if month_i < 0:
		month_i = Cal.MONTHS.find(Cal.month_of(game.day))
	var split: BoxContainer = UI.vbox(12) if portrait else UI.hbox(18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(split)
	var left := UI.vbox(10)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.6
	split.add_child(left)
	var nav := UI.hbox(10)
	var prev := UI.soft_button("‹", 22, Vector2(52, 44), accent)
	prev.disabled = month_i <= 0
	prev.pressed.connect(func() -> void:
		month_i -= 1
		refresh_content())
	nav.add_child(prev)
	var ml := UI.title_label("%d月" % int(Cal.MONTHS[month_i]), 28, UI.INK)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(ml)
	var nxt := UI.soft_button("›", 22, Vector2(52, 44), accent)
	nxt.disabled = month_i >= 11
	nxt.pressed.connect(func() -> void:
		month_i += 1
		refresh_content())
	nav.add_child(nxt)
	left.add_child(nav)
	var g := UI.grid(7, 6, 6)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in 7:
		var w := UI.label(str(Cal.WEEK_JA[i]), 14, UI.CORAL if i == 6 else (UI.SEA if i == 5 else UI.INK_SOFT), "bold")
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(w)
	var first := Cal.day_of(int(Cal.MONTHS[month_i]), 1)
	for i in Cal.weekday(first):
		g.add_child(UI.spacer())
	for dom in range(1, int(Cal.MONTH_DAYS[month_i]) + 1):
		var d := first + dom - 1
		g.add_child(_cell(d, dom))
	left.add_child(g)
	var leg := UI.hbox(10)
	for it: Array in [["大会", UI.CORAL], ["行事", UI.VIOLET], ["試験", UI.GOLD], ["休日", Color("ffd9df")], ["今日", UI.SEA]]:
		leg.add_child(UI.chip(str(it[0]), it[1], 12))
	left.add_child(leg)
	var right := UI.vbox(8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	right.add_child(UI.label("これからの予定", 18, UI.INK, "bold"))
	for a: Dictionary in Cal.agenda_from(game.day, 8):
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.92), 14, Color(0, 0, 0, 0.05), 1, false, Vector4(14, 6, 14, 8)))
		var h := UI.hbox(12)
		var dl := UI.label("%d/%d" % [Cal.month_of(int(a.day)), Cal.dom_of(int(a.day))], 17, UI.SEA_DEEP, "display")
		dl.custom_minimum_size = Vector2(62, 0)
		h.add_child(dl)
		h.add_child(UI.wrap_label(str(a.label), 15, UI.INK, "medium"))
		var left_days := int(a.day) - int(game.day)
		h.add_child(UI.label("今日" if left_days == 0 else "あと%d日" % left_days, 13, UI.INK_FAINT, "bold"))
		row.add_child(h)
		right.add_child(row)

func _cell(d: int, dom: int) -> Control:
	var t := Cal.tournament(d)
	var fe := Cal.fixed_event(d)
	var bg := Color(1, 1, 1, 0.9)
	var border := Color(0, 0, 0, 0.05)
	var mark := ""
	var mc := UI.INK_FAINT
	if Cal.is_holiday(d):
		bg = Color("fff1f3")
	if Cal.is_exam(d):
		bg = Color("fff6dc")
		mark = "試験"
		mc = Color("b8862a")
	if Cal.is_camp(d):
		mark = "合宿"
		mc = UI.MINT
	if fe != "":
		mark = "行事"
		mc = UI.VIOLET
	if not t.is_empty():
		mark = str(t.short)
		mc = UI.CORAL
	if d == game.day:
		border = UI.SEA
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(bg if d >= game.day else Color(0.93, 0.94, 0.96, 0.8), 10, border, 2 if d == game.day else 1, false, Vector4(6, 2, 6, 3)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 48 if not portrait else 56)
	var v := UI.vbox(0)
	var wk := Cal.weekday(d)
	v.add_child(UI.label(str(dom), 16, UI.CORAL if wk == 6 or Cal.is_holiday(d) and wk != 5 else UI.INK, "bold"))
	if mark != "":
		var ml := UI.label(mark, 11, mc, "bold")
		ml.clip_text = true
		v.add_child(ml)
	p.add_child(v)
	return p
