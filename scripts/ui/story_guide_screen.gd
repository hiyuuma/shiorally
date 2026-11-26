extends "res://scripts/ui/overlay_base.gd"
## 物語ガイド。今日進められるイベント、次の解放条件、ルート期限を一覧する。
signal talk_requested(hid: String)

var _tab := 0
var _school := ""
var _grade := 0

func _init() -> void:
	title_text = "物語ガイド"
	subtitle_text = "次に進める物語"
	accent = UI.CORAL

func _build_content(b: VBoxContainer) -> void:
	b.add_child(_summary_card())
	b.add_child(tabs(["進められる", "全員"], _tab, func(i: int) -> void:
		_tab = i
		refresh_content(), accent))
	b.add_child(_filter_bar())
	var ids := _ordered_ids()
	if _tab == 0:
		var ready: Array = []
		for hid: String in ids:
			if bool(game.story_hint(hid).get("ready", false)):
				ready.append(hid)
		ids = ready
	if ids.is_empty():
		b.add_child(_empty_card())
		return
	var list := UI.vbox(8)
	for hid: String in ids:
		list.add_child(_row(hid))
	b.add_child(UI.scroll(list))

func _summary_card() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.94), 18, Color(UI.CORAL, 0.22), 1, false, Vector4(16, 10, 16, 12)))
	var v := UI.vbox(4)
	p.add_child(v)
	var ready_count := 0
	for hid: String in Cast.HEROINES:
		if bool(game.story_hint(hid).get("ready", false)):
			ready_count += 1
	var h := UI.hbox(8)
	h.add_child(UI.label("今日進められる物語", 18, UI.INK, "bold"))
	h.add_child(UI.chip("%d人" % ready_count, UI.CORAL, 12))
	v.add_child(h)
	var route_txt := ""
	if game.route == "":
		var left: int = int(Cal.day_of(9, 30)) - int(game.day)
		if left > 0:
			route_txt = "ルート未選択。9/30まで（あと%d日）" % left
		elif left == 0:
			route_txt = "ルート未選択。今日が選択期限です"
		else:
			route_txt = "ルート未選択。選択期限を過ぎました"
	else:
		route_txt = "選択中のルート：%s" % game.route_label()
	v.add_child(UI.wrap_label(route_txt, 13, UI.INK_SOFT, "medium"))
	v.add_child(UI.wrap_label("3年生は夏で引退。秋以降は卒業準備として関係が続きます。", 11, UI.INK_FAINT, "medium"))
	return p

func _filter_bar() -> Control:
	var v := UI.vbox(6)
	var schools := HFlowContainer.new()
	schools.add_theme_constant_override("h_separation", 6)
	schools.add_theme_constant_override("v_separation", 6)
	schools.add_child(UI.label("学校", 11, UI.INK_FAINT, "bold"))
	var school_opts: Array = [""]
	school_opts.append_array(Cast.SCHOOL_ORDER)
	for sid: String in school_opts:
		var s := sid
		var txt := "すべて" if s == "" else str(Cast.SCHOOL_LABELS.get(s, s))
		var active := _school == s
		var b := UI.soft_button(("✓ " if active else "") + txt, 11, Vector2(0, 30), UI.SEA if active else UI.INK_FAINT, 15)
		b.pressed.connect(func() -> void:
			host.sfx("confirm")
			_school = s
			refresh_content())
		schools.add_child(b)
	v.add_child(schools)
	var grades := UI.hbox(6)
	grades.add_child(UI.label("学年", 11, UI.INK_FAINT, "bold"))
	for g: int in [0, 1, 2, 3]:
		var grade := g
		var txt := "すべて" if grade == 0 else "%d年" % grade
		var active := _grade == grade
		var b := UI.soft_button(("✓ " if active else "") + txt, 11, Vector2(0, 30), UI.SEA if active else UI.INK_FAINT, 15)
		b.pressed.connect(func() -> void:
			host.sfx("confirm")
			_grade = grade
			refresh_content())
		grades.add_child(b)
	v.add_child(grades)
	return v

func _ordered_ids() -> Array:
	var ready: Array = []
	var rest: Array = []
	for hid: String in Cast.HEROINES:
		if _school != "" and Cast.school_id_of(hid) != _school:
			continue
		if _grade > 0 and Cast.grade_of(hid) != _grade:
			continue
		if bool(game.story_hint(hid).get("ready", false)):
			ready.append(hid)
		else:
			rest.append(hid)
	var by_rel := func(a: String, b: String) -> bool:
		return game.bond(a) + game.trust(a) > game.bond(b) + game.trust(b)
	ready.sort_custom(by_rel)
	rest.sort_custom(by_rel)
	return ready + rest

func _row(hid: String) -> Control:
	var st: Dictionary = game.story_hint(hid)
	var accent: Color = Cast.color_of(hid)
	var ready := bool(st.get("ready", false))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.94), 18, Color(accent, 0.28), 1, false, Vector4(12, 9, 12, 9)))
	var outer := UI.vbox(6)
	p.add_child(outer)
	var head := UI.hbox(10)
	head.add_child(UI.face(hid, 44, accent))
	var who := UI.vbox(2)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := UI.hbox(6)
	var name_label := UI.label(Cast.display_name(hid), 16, UI.INK, "bold")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	top.add_child(UI.chip(_short_status(st, ready), UI.CORAL if ready else UI.INK_FAINT, 10))
	who.add_child(top)
	who.add_child(UI.label("%s %d年　好感%d／信頼%d" % [Cast.school_label_of(hid), Cast.grade_of(hid), int(game.bond(hid)), int(game.trust(hid))], 11, UI.INK_FAINT, "medium"))
	head.add_child(who)
	if ready:
		var b := UI.button("会う", accent, 13, Vector2(64, 38), 19)
		b.pressed.connect(func() -> void:
			talk_requested.emit(hid)
			close_screen())
		head.add_child(b)
	outer.add_child(head)
	outer.add_child(UI.wrap_label(str(st.get("hint", "")), 12, UI.INK_SOFT, "medium"))
	var te := _true_end_text(hid)
	outer.add_child(UI.wrap_label(str(te.text), 10, UI.GOLD.darkened(0.15) if bool(te.ok) else UI.INK_FAINT, "medium"))
	p.gui_input.connect(func(e: InputEvent) -> void:
		if UI.is_primary_tap(e):
			host.open_screen("res://scripts/ui/profile_screen.gd", {"id": hid}))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return p

func _true_end_text(hid: String) -> Dictionary:
	var d1: bool = game.seen.has(hid + "_d1")
	var b := int(game.bond(hid))
	var t := int(game.trust(hid))
	var summer: bool = str(game.results.get("T", "t0")) in ["t2", "t3"]
	var route_ok: bool = game.route_heroine() == hid
	var ok: bool = d1 and b >= 82 and t >= 78 and summer and route_ok
	var mark := func(v: bool) -> String: return "✓" if v else "−"
	var txt := "TRUE END条件　ルート%s / D1%s / 好感%d/82 / 信頼%d/78 / 夏T2%s" % [
		mark.call(route_ok), mark.call(d1), b, t, mark.call(summer)]
	if not ok:
		var missing: Array = []
		if not route_ok:
			missing.append("ルート選択")
		if not d1:
			missing.append("D1視聴")
		if b < 82:
			missing.append("好感+%d" % (82 - b))
		if t < 78:
			missing.append("信頼+%d" % (78 - t))
		if not summer:
			missing.append("夏T2以上")
		txt += "\nあと " + "・".join(missing)
	return {"ok": ok, "text": txt}

func _short_status(st: Dictionary, ready: bool) -> String:
	if ready:
		match str(st.get("kind", "")):
			"confession":
				return "告白可"
			"route":
				return "選択可"
			_:
				return "進行可"
	match str(st.get("label", "")):
		"未遭遇":
			return "未遭遇"
		"今は会えない":
			return "今は会えない"
		_:
			return "待機中"

func _empty_card() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.92), 18, Color(UI.INK_FAINT, 0.15), 1, false, Vector4(16, 14, 16, 14)))
	var v := UI.vbox(8)
	p.add_child(v)
	v.add_child(UI.label("今日進められる物語はありません", 17, UI.INK, "bold"))
	v.add_child(UI.wrap_label("予定表で次の大会を確認するか、気になる選手と交流して関係を育てましょう。", 13, UI.INK_SOFT, "medium"))
	var b := UI.soft_button("予定表を見る", 13, Vector2(130, 40), UI.MINT, 20)
	b.pressed.connect(func() -> void:
		close_screen()
		host.open_screen("res://scripts/ui/calendar_screen.gd", {}))
	v.add_child(b)
	return p
