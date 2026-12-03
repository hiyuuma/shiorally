extends Control
## ホーム画面。行動を選ぶと action_chosen を発行する。メニュー類は上に重ねて開く。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")
const GUIDE_STEPS := [
	{"target": "plan", "title": "練習計画を決める", "desc": "主メニューと強度を選んで、今日の練習を決めよう"},
	{"target": "talk", "title": "部員と交流する", "desc": "気になる選手と話して、好感と信頼を育てよう"},
	{"target": "calendar", "title": "予定表を確認する", "desc": "次の大会とテスト期間を見て、見通しを立てよう"},
]

signal action_chosen(act: Dictionary)

var host: Node
var game: Node
var root: Control
var cmd_box: VBoxContainer
var bubble_label: Label
var partner := "sakura"
var _mode := "top"
var _portrait := false
var _busy := false
var _opening := false
var _reduced := false
var _short := false
var _report_checked := false
var _school_filter := "shiokaze"
var _pending_talk := ""

func setup(h: Node, _args: Dictionary) -> void:
	host = h
	game = h.game

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rebuild()
	call_deferred("_maybe_show_pending_report")

func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	_portrait = UI.portrait(self)
	_short = false
	_reduced = game.tune("ui.reduced_motion", 0.0) > 0.5
	_mode = "top"
	_pick_partner()
	root = Control.new()
	UI.full(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_bg()
	if _portrait:
		_build_portrait()
	else:
		_build_landscape()
	_show_commands()

func refresh() -> void:
	rebuild()

# ================================================================ 背景と相手役
func _bg_id() -> String:
	var night: bool = str(game.slot) == "night"
	if Cal.is_camp(game.day):
		return "camp_night" if night else "camp"
	if night:
		return "road_sunset"
	if Cal.is_holiday(game.day):
		return "community" if game.slot == "main2" else "gym_day"
	return "gym_evening" if game.slot == "main1" else "gym_day"

func _slot_label() -> String:
	if game.slot == "night":
		return "夜"
	if Cal.is_holiday(game.day):
		return "休日・午前" if game.slot == "main1" else "休日・午後"
	return "放課後"

func _pick_partner() -> void:
	var rh: String = game.route_heroine()
	if rh != "":
		partner = rh
		if not bool(game.availability(rh).ok):
			partner = rh if game.slot == "night" else "sakura"
		return
	var opts: Array = []
	for hid: String in Cast.targets_for_school(_school_filter, true):
		if bool(game.availability(hid).ok) and game.has_met(hid):
			opts.append(hid)
	if opts.is_empty():
		for hid2: String in Cast.HEROINES:
			if bool(game.availability(hid2).ok) and game.has_met(hid2):
				opts.append(hid2)
	if opts.is_empty():
		opts = ["sakura"]
	partner = str(opts[(game.day + (1 if game.slot == "main2" else 0)) % opts.size()])

func _partner_outfit() -> String:
	if game.slot == "night" or Cal.is_holiday(game.day) and game.slot == "main2":
		return "uniform"
	if partner == "akane" and not Cal.is_camp(game.day):
		return "uniform"
	return "sport"

func _partner_expr() -> String:
	if game.route_heroine() == partner:
		return "shy" if game.route_mode() == "r" else "smile"
	if _has_event(partner):
		return "smile"
	if game.bond(partner) >= 55.0:
		return "smile"
	return "normal"

func _build_bg() -> void:
	var img := UI.image("res://assets/backgrounds/%s.webp" % _bg_id())
	UI.full(img)
	root.add_child(img)
	var veil := UI.gradient_rect(Color(0.95, 0.97, 1.0, 0.05), Color(0.05, 0.08, 0.18, 0.35))
	UI.full(veil)
	root.add_child(veil)
	var vs := UI.vsize(self)
	var sp := TextureRect.new()
	sp.texture = UI.tex(Cast.sprite_path(partner, _partner_expr(), _partner_outfit()))
	if sp.texture == null:
		sp.texture = UI.tex(Cast.sprite_path(partner, "normal", _partner_outfit()))
	sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aspect := 0.42
	if sp.texture != null:
		aspect = float(sp.texture.get_width()) / float(sp.texture.get_height())
	var h := vs.y * (1.7 if not _portrait else 1.02)
	var w := h * aspect
	var cx: float = vs.x * (0.44 if not _portrait else 0.5)
	sp.size = Vector2(w, h)
	sp.position = Vector2(cx - w / 2.0, vs.y * (0.06 if not _portrait else 0.17))
	root.add_child(sp)
	var target := sp.position
	sp.position.x += 30
	sp.modulate.a = 0.0
	var tw := sp.create_tween().set_parallel(true)
	tw.tween_property(sp, "position", target, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "modulate:a", 1.0, 0.4)
	tw.chain().tween_callback(func() -> void: _start_idle_bob(sp, target))
	# 吹き出し
	var bub := PanelContainer.new()
	bub.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.92), 22, Color(Cast.color_of(partner), 0.6), 2, true, Vector4(18, 10, 18, 12)))
	bub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bv := UI.vbox(2)
	bub.add_child(bv)
	bv.add_child(UI.label(Cast.display_name(partner), 15, Cast.color_of(partner), "bold"))
	bubble_label = UI.wrap_label(_idle_line(), 18, UI.INK, "medium")
	bubble_label.custom_minimum_size = Vector2(280, 0)
	bv.add_child(bubble_label)
	# 吹き出しの尻尾（顔の方向を指す）
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(18, 0), Vector2(52, -24), Vector2(82, 0)])
	tail.color = Color(1, 1, 1, 0.92)
	bub.add_child(tail)
	root.add_child(bub)
	if not _portrait:
		bub.position = Vector2(cx - 60, vs.y * 0.44)
	else:
		bub.position = Vector2(vs.x * 0.5 - 160, vs.y * 0.34)
	bub.custom_minimum_size = Vector2(320, 0)
	bub.reset_size.call_deferred()
	UI.fade_in(bub, 0.35, 0.3)
	bubble_label.visible_ratio = 0.0
	var btw := bubble_label.create_tween()
	btw.tween_interval(0.45)
	btw.tween_property(bubble_label, "visible_ratio", 1.0, 0.55)

func _start_idle_bob(sp: TextureRect, target: Vector2) -> void:
	if _reduced or not is_instance_valid(sp):
		return
	var tw := sp.create_tween().set_loops()
	tw.tween_property(sp, "position:y", target.y - 5.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(sp, "position:y", target.y, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _idle_line() -> String:
	var lines: Array = Cast.chat_lines(partner)
	return str(lines[(game.day * 3 + partner.length()) % lines.size()][1])

# ================================================================ 初回ガイド
func _guide_state() -> Dictionary:
	var g: Variant = game.meta.get("guide", {})
	return g if g is Dictionary else {}

func _guide_active() -> bool:
	var g := _guide_state()
	return bool(g.get("active", false)) and int(g.get("step", 0)) < GUIDE_STEPS.size()

func _guide_step() -> Dictionary:
	if not _guide_active():
		return {}
	var g := _guide_state()
	return GUIDE_STEPS[clampi(int(g.get("step", 0)), 0, GUIDE_STEPS.size() - 1)]

func _guide_card() -> Control:
	var st := _guide_step()
	if st.is_empty():
		return UI.spacer()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.94), 18, Color(UI.CORAL, 0.45), 2, true, Vector4(12, 8, 12, 8)))
	var v := UI.vbox(3)
	p.add_child(v)
	var h := UI.hbox(8)
	h.add_child(UI.chip("はじめて %d/3" % (int(_guide_state().get("step", 0)) + 1), UI.CORAL, 11))
	var t := UI.label(str(st.title), 14, UI.INK, "bold")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var b := UI.soft_button("開く", 12, Vector2(54, 30), UI.CORAL, 16)
	b.pressed.connect(_guide_open)
	h.add_child(b)
	v.add_child(h)
	v.add_child(UI.wrap_label(str(st.desc), 11, UI.INK_SOFT, "medium"))
	return p

func _guide_open() -> void:
	var st := _guide_step()
	if st.is_empty():
		return
	host.sfx("confirm")
	match str(st.target):
		"plan":
			_menu_action("res://scripts/ui/plan_screen.gd")
		"talk":
			_show_talk_menu()
		"calendar":
			_menu_action("res://scripts/ui/calendar_screen.gd")

func _guide_complete(target: String) -> void:
	var g := _guide_state()
	if not bool(g.get("active", false)):
		return
	var idx := int(g.get("step", 0))
	if idx < 0 or idx >= GUIDE_STEPS.size():
		return
	if str(GUIDE_STEPS[idx].target) != target:
		return
	idx += 1
	g["step"] = idx
	var done: Array = g.get("done", [])
	if not done.has(target):
		done.append(target)
	g["done"] = done
	if idx >= GUIDE_STEPS.size():
		g["active"] = false
		host.toast("はじめてガイドを完了しました", UI.MINT)
	else:
		host.toast("ガイド %d/3 完了" % idx, UI.MINT)
	game.meta["guide"] = g
	host.autosave()

func _open_story_guide() -> void:
	if _opening:
		return
	_opening = true
	var s: Control = host.open_screen("res://scripts/ui/story_guide_screen.gd", {})
	if s.has_signal("talk_requested"):
		s.talk_requested.connect(func(hid: String) -> void:
			_pending_talk = hid)
	await s.closed
	_opening = false
	if _pending_talk != "":
		var h := _pending_talk
		_pending_talk = ""
		_emit("talk", h)
	elif is_inside_tree():
		rebuild()

# ================================================================ レイアウト
func _build_landscape() -> void:
	var vs := UI.vsize(self)
	var left := UI.vbox(12)
	left.position = Vector2(24, 20)
	left.custom_minimum_size = Vector2(330, 0)
	root.add_child(left)
	if _guide_active():
		left.add_child(_guide_card())
	left.add_child(_date_card())
	left.add_child(_relation_cards())
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", UI.glass(26, Vector4(22, 18, 22, 18), 0.84))
	right.position = Vector2(vs.x - 440, 20)
	right.size = Vector2(416, vs.y - 120)
	right.custom_minimum_size = Vector2(416, vs.y - 120)
	root.add_child(right)
	var rscroll := ScrollContainer.new()
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(rscroll)
	cmd_box = UI.vbox(10)
	cmd_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.add_child(cmd_box)
	UI.slide_in(right, Vector2(24, 0), 0.35)
	var bar := _menu_bar()
	bar.position = Vector2(24, vs.y - 82)
	bar.size = Vector2(vs.x - 48, 64)
	root.add_child(bar)

func _build_portrait() -> void:
	var vs := UI.vsize(self)
	# UIは480×939の仮想座標で組まれるため、実機の低い画面では939前後で判定する。
	_short = vs.y < 980.0
	var top := UI.vbox(10)
	top.position = Vector2(18, 18)
	top.custom_minimum_size = Vector2(vs.x - 36, 0)
	root.add_child(top)
	if _guide_active():
		top.add_child(_guide_card())
	var row := UI.hbox(10)
	row.add_child(_date_card())
	top.add_child(row)
	top.add_child(_relation_cards(true))
	top.size.x = vs.x - 36
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UI.glass(28, Vector4(22, 18, 22, 16), 0.95))
	# 縦画面は 0.36 に固定し、端末の高さが変わっても吹き出しと重ならないようにする。
	var sh := vs.y * 0.36
	sheet.position = Vector2(14, vs.y - sh - (140 if _short else 150))
	sheet.size = Vector2(vs.x - 28, sh)
	sheet.custom_minimum_size = Vector2(vs.x - 28, sh)
	root.add_child(sheet)
	var sscroll := ScrollContainer.new()
	sscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_child(sscroll)
	cmd_box = UI.vbox((3 if _short else 4) if _portrait else 10)
	cmd_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sscroll.add_child(cmd_box)
	var bar := _menu_bar(true)
	bar.position = Vector2(14, vs.y - 138)
	bar.size = Vector2(vs.x - 28, 124)
	root.add_child(bar)

func _date_card() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.glass(24, Vector4(20, 12, 22, 14), 0.86))
	var h := UI.hbox(16)
	p.add_child(h)
	var dv := UI.vbox(-6)
	var m := UI.label(str(Cal.month_of(game.day)), 18, UI.INK_SOFT, "bold")
	m.text = "%d月" % Cal.month_of(game.day)
	dv.add_child(m)
	var d := UI.title_label(str(Cal.dom_of(game.day)), 56, UI.SEA_DEEP)
	dv.add_child(d)
	h.add_child(dv)
	var iv := UI.vbox(6)
	var wk := Cal.weekday(game.day)
	var wcol := UI.CORAL if wk == 6 or Cal.is_holiday(game.day) and wk != 5 else (UI.SEA if wk == 5 else UI.INK_SOFT)
	var r1 := UI.hbox(6)
	r1.add_child(UI.chip("%s曜" % Cal.weekday_ja(game.day), wcol, 15))
	r1.add_child(UI.chip(_slot_label(), UI.INK if game.slot != "night" else UI.VIOLET, 15))
	iv.add_child(r1)
	var tags: Array = []
	if Cal.is_exam(game.day):
		tags.append("試験期間")
	if Cal.is_camp(game.day):
		tags.append("夏合宿")
	elif Cal.is_break(game.day):
		tags.append("長期休暇")
	var nt := Cal.next_tournament(game.day)
	var info := ""
	if not nt.is_empty():
		info = "%sまで あと%d日" % [str(nt.name), int(nt["in"])] if int(nt["in"]) > 0 else "%s 当日" % str(nt.name)
	if tags.size() > 0:
		iv.add_child(UI.label(" ・ ".join(tags), 15, UI.CORAL, "bold"))
	iv.add_child(UI.label(info, 15, UI.INK_SOFT, "medium"))
	var st := UI.hbox(8)
	st.add_child(UI.label("部の雰囲気", 13, UI.INK_FAINT, "medium"))
	st.add_child(UI.bar(game.team, 100, UI.MINT, 8, 90))
	iv.add_child(st)
	h.add_child(iv)
	# VBox 内で position を動かすとガイドカードと重なるため、フェードのみにする。
	UI.fade_in(p, 0.3)
	return p

func _relation_cards(compact: bool = false) -> Control:
	var panel := UI.vbox(6)
	var head := UI.hbox(8)
	head.add_child(UI.label("関係", 12, UI.INK_FAINT, "bold"))
	head.add_child(UI.spacer(0, 0, true))
	var guide_btn := UI.soft_button("物語ガイド", 12, Vector2(0, 30), UI.CORAL, 15)
	guide_btn.pressed.connect(_open_story_guide)
	head.add_child(guide_btn)
	panel.add_child(head)
	# 学校タブ。実装済みの対象がいる学校だけを出す（F0では汐風・夕凪）。
	var tab_scroll := ScrollContainer.new()
	tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_scroll.custom_minimum_size = Vector2(0, 32)
	tab_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tabs := UI.hbox(4)
	for school: String in Cast.SCHOOL_ORDER:
		var ids: Array = Cast.targets_for_school(school, true)
		if ids.is_empty():
			continue
		tabs.add_child(_school_tab(school, ids.size(), school == _school_filter))
	tab_scroll.add_child(tabs)
	panel.add_child(tab_scroll)
	var shown: Array = Cast.targets_for_school(_school_filter, true)
	if shown.is_empty():
		for school2: String in Cast.SCHOOL_ORDER:
			shown = Cast.targets_for_school(school2, true)
			if not shown.is_empty():
				break
	# 物語が進められる相手を先頭に。同順位の並びは学校順のまま。
	var ready_ids: Array = []
	var other_ids: Array = []
	for hid0: String in shown:
		if _has_event(hid0):
			ready_ids.append(hid0)
		else:
			other_ids.append(hid0)
	shown = ready_ids + other_ids
	if compact:
		var hscroll := ScrollContainer.new()
		hscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		hscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		hscroll.custom_minimum_size = Vector2(0, 72)
		hscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := UI.hbox(6)
		for hid: String in shown:
			row.add_child(_relation_card(hid, true))
		hscroll.add_child(row)
		panel.add_child(hscroll)
	else:
		var list := UI.vbox(6)
		for hid2: String in shown:
			list.add_child(_relation_card(hid2, false))
		var scroll := UI.scroll(list)
		# 横画面では下端のメニューバーまで余白があるため、高さに応じて4枚前後を見せる。
		var list_h := 420 if UI.vsize(self).y >= 650 else 320
		if _guide_active():
			list_h -= 120
		scroll.custom_minimum_size = Vector2(0, list_h)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel.add_child(scroll)
	return panel

func _school_tab(school: String, count: int, active: bool) -> Button:
	var first: Array = Cast.targets_for_school(school, true)
	var accent: Color = Cast.color_of(str(first[0])) if not first.is_empty() else UI.SEA_DEEP
	var b := UI.soft_button("%s %d" % [str(Cast.SCHOOL_LABELS.get(school, school)), count], 12, Vector2(0, 30), accent)
	if active:
		b.add_theme_stylebox_override("normal", UI.box(accent, 15, accent.lightened(0.25), 1, false, Vector4(12, 3, 12, 4)))
		b.add_theme_stylebox_override("hover", UI.box(accent.lightened(0.08), 15, Color.WHITE, 1, true, Vector4(12, 3, 12, 4)))
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.pressed.connect(func() -> void:
		if _school_filter == school:
			return
		host.sfx("confirm")
		_school_filter = school
		rebuild())
	return b

func _relation_card(hid: String, compact: bool) -> Control:
	var met: bool = game.has_met(hid)
	var accent: Color = Cast.color_of(hid)
	var is_route: bool = game.route_heroine() == hid
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.90), 18,
		accent if is_route else Color(1, 1, 1, 0.95), 2 if is_route else 1, true,
		Vector4(7, 6, 7, 7) if compact else Vector4(9, 7, 10, 8)))
	if compact:
		p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		p.custom_minimum_size = Vector2(118, 0)
	var v := UI.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(v)
	var top_line := ColorRect.new()
	top_line.color = accent if met else Color(0.75, 0.78, 0.84)
	top_line.custom_minimum_size = Vector2(0, 3)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top_line)
	if compact:
		# 縦画面では学校ごとに横スクロールし、立ち絵の顔を隠さない高さに抑える。
		var ch := UI.hbox(4)
		ch.add_child(UI.face(hid, 26, accent))
		var cm := UI.vbox(1)
		cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cm.add_child(UI.label(Cast.display_name(hid) if met else "？", 12, UI.INK, "bold"))
		if met:
			var cs := UI.hbox(3)
			cs.add_child(UI.label("♥%d" % int(game.bond(hid)), 8, UI.CORAL, "bold"))
			cs.add_child(UI.label("信%d" % int(game.trust(hid)), 8, UI.SEA, "bold"))
			cm.add_child(cs)
		else:
			cm.add_child(UI.label("未遭遇", 8, UI.INK_FAINT, "medium"))
		ch.add_child(cm)
		if met and _has_event(hid):
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(8, 8)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.tooltip_text = "物語が進められます"
			dot.add_theme_stylebox_override("panel", UI.box(UI.CORAL, 4, Color(1, 1, 1, 0.9), 1, false, Vector4(0, 0, 0, 0)))
			ch.add_child(dot)
		v.add_child(ch)
		p.gui_input.connect(func(e: InputEvent) -> void:
			if UI.is_primary_tap(e) and met:
				_open("res://scripts/ui/profile_screen.gd", {"id": hid}))
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return p
	var h := UI.hbox(7)
	h.add_child(UI.face(hid, 36 if compact else 44, accent))
	var mid := UI.vbox(0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := UI.hbox(4)
	nm.add_child(UI.label(Cast.display_name(hid) if met else "？？？", 15 if compact else 17, UI.INK, "bold"))
	if is_route:
		nm.add_child(UI.chip("恋" if game.route_mode() == "r" else "友", accent, 9 if compact else 11))
	if met and _has_event(hid):
		nm.add_child(UI.label("●", 9 if compact else 11, UI.CORAL, "bold"))
	mid.add_child(nm)
	if met:
		var hb := UI.hbox(3)
		hb.add_child(UI.hearts(game.bond(hid), UI.CORAL, 10 if compact else 13))
		hb.add_child(UI.label(str(int(game.bond(hid))), 9 if compact else 11, UI.CORAL, "bold"))
		mid.add_child(hb)
	else:
		mid.add_child(UI.label("まだ出会っていない", 9 if compact else 11, UI.INK_FAINT, "medium"))
	h.add_child(mid)
	v.add_child(h)
	if met:
		var tr := UI.hbox(4)
		tr.add_child(UI.label("信頼", 9 if compact else 11, UI.INK_FAINT, "medium"))
		tr.add_child(UI.bar(game.trust(hid), 100, UI.SEA, 4 if compact else 6))
		tr.add_child(UI.label(str(int(game.trust(hid))), 9 if compact else 10, UI.INK_SOFT, "bold"))
		v.add_child(tr)
		if not compact:
			var stage := UI.hbox(4)
			stage.add_child(UI.label(_bond_stage(hid), 11, UI.INK_SOFT, "medium"))
			if _has_event(hid):
				stage.add_child(UI.chip("物語", UI.CORAL, 10))
			v.add_child(stage)
	if not compact:
		p.custom_minimum_size = Vector2(300, 0)
		p.tooltip_text = "タップしてプロフィール"
	p.gui_input.connect(func(e: InputEvent) -> void:
		if UI.is_primary_tap(e) and met:
			_open("res://scripts/ui/profile_screen.gd", {"id": hid}))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return p

func _bond_stage(hid: String) -> String:
	if game.flag("couple_" + hid):
		return "恋人"
	if game.route_heroine() == hid:
		return "最高の相棒" if game.route_mode() == "f" else "特別な関係"
	var b: float = game.bond(hid)
	var t: float = game.trust(hid)
	if b >= 70.0:
		return "かけがえのない存在"
	if b >= 45.0:
		return "心を開きはじめた"
	if t >= 45.0:
		return "信頼されはじめた"
	if b >= 20.0:
		return "仲間としての距離"
	return "顔見知り"

func _has_event(hid: String) -> bool:
	if not game.has_met(hid):
		return false
	if not bool(game.availability(hid).ok):
		return false
	return game.next_event(hid) != "" or game.confession_available(hid) or game.can_choose_route(hid)

func _menu_bar(two_rows: bool = false) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.1, 0.2, 0.7), 22, Color(1, 1, 1, 0.18), 1, true, Vector4(10, 8, 10, 8)))
	var g := UI.grid(4 if two_rows else 8, 8, 8)
	p.add_child(g)
	var items := [["練習計画", "res://scripts/ui/plan_screen.gd"], ["部員", "res://scripts/ui/roster_screen.gd"],
		["予定表", "res://scripts/ui/calendar_screen.gd"], ["プロフィール", "res://scripts/ui/profile_screen.gd"],
		["セーブ", "save"], ["ロード", "load"], ["設定", "res://scripts/ui/settings_screen.gd"], ["タイトルへ", "title"]]
	for it: Array in items:
		var b := UI.ghost_button(str(it[0]), 16, Vector2(0, 46))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var target := str(it[1])
		b.pressed.connect(func() -> void:
			host.sfx("confirm")
			_menu_action(target))
		g.add_child(b)
	return p

func _menu_action(target: String) -> void:
	match target:
		"save":
			_open("res://scripts/ui/save_screen.gd", {"mode": "save"})
		"load":
			_open("res://scripts/ui/save_screen.gd", {"mode": "load"})
		"title":
			var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "タイトルへ戻る", "body": "保存していない進行は失われます。\n（毎朝、自動セーブされています）", "options": ["タイトルへ", "やめる"]})
			var r: int = await dlg.chosen
			if r == 0:
				host.return_to_title()
		_:
			_open(target, {"id": partner})

func _open(path: String, args: Dictionary) -> void:
	if _opening:
		return
	_opening = true
	if path.ends_with("plan_screen.gd"):
		_guide_complete("plan")
	elif path.ends_with("calendar_screen.gd"):
		_guide_complete("calendar")
	var s: Control = host.open_screen(path, args)
	if s.has_signal("closed"):
		await s.closed
		if is_inside_tree():
			rebuild()
	_opening = false

# ================================================================ コマンド
func _clear_cmd() -> void:
	UI.clear(cmd_box)

func _cmd_header(title: String, sub: String, back: bool) -> void:
	var h := UI.hbox(8)
	if back:
		var b := UI.soft_button("‹ 戻る", 15 if _short else 16, Vector2(80 if _short else 88, 34 if _short else 38))
		b.pressed.connect(func() -> void:
			host.sfx("cancel")
			_show_commands())
		h.add_child(b)
	var v := UI.vbox(0)
	v.add_child(UI.title_label(title, 20 if _short else 24, UI.INK))
	if sub != "":
		v.add_child(UI.label(sub, 12 if _short else 14, UI.INK_FAINT, "medium"))
	h.add_child(v)
	cmd_box.add_child(h)
	var rh: String = game.route_heroine()
	if rh != "":
		cmd_box.add_child(UI.label("ルート固定：%s（%s）" % [Cast.display_name(rh), "恋愛" if game.route_mode() == "r" else "友情"], 12 if _short else 13,
			Cast.color_of(rh), "bold"))
	elif game.route == "":
		var left: int = int(Cal.day_of(9, 30)) - int(game.day)
		if left > 0:
			cmd_box.add_child(UI.label("ルート選択まで、あと%d日（9/30期限）" % left, 12 if _short else 13, UI.CORAL, "bold"))
		elif left == 0:
			cmd_box.add_child(UI.label("今日がルート選択の期限です", 12 if _short else 13, UI.CORAL, "bold"))
	cmd_box.add_child(UI.hsep())

func _cmd_button(title: String, desc: String, color: Color, cb: Callable, enabled: bool = true, badge: String = "", face_id: String = "") -> void:
	var b := Button.new()
	b.set_meta("title", title)
	b.tooltip_text = title
	b.custom_minimum_size = Vector2(0, ((40 if _short else 46) if _portrait else 62) if desc != "" else ((40 if _short else 44) if _portrait else 52))
	b.disabled = not enabled
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pad := Vector4(16, 6, 16, 6)
	b.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.9), 18, Color(color, 0.25), 2, false, pad))
	b.add_theme_stylebox_override("hover", UI.box(Color(color.lightened(0.85), 1.0), 18, color, 2, true, pad))
	b.add_theme_stylebox_override("pressed", UI.box(Color(color.lightened(0.7), 1.0), 18, color, 2, false, pad))
	b.add_theme_stylebox_override("disabled", UI.box(Color(0.94, 0.95, 0.97, 0.7), 18, Color(0.85, 0.87, 0.9), 1, false, pad))
	b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 18, UI.GOLD, 2, false))
	var h := UI.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -12
	b.add_child(h)
	if face_id != "":
		var f := UI.face(face_id, 42, color)
		f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(f)
	else:
		var dot := ColorRect.new()
		dot.color = color if enabled else Color(0.75, 0.78, 0.84)
		dot.custom_minimum_size = Vector2(6, 30)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(dot)
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UI.label(title, 17 if _short else 19, UI.INK if enabled else UI.INK_FAINT, "bold"))
	if desc != "":
		v.add_child(UI.label(desc, 11 if _short else 13, UI.INK_SOFT if enabled else UI.INK_FAINT, "medium"))
	h.add_child(v)
	if badge != "":
		var c := UI.chip(badge, UI.CORAL, 12)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(c)
	b.pressed.connect(func() -> void:
		if _busy:
			return
		host.sfx("confirm")
		cb.call())
	cmd_box.add_child(b)

func _emit(kind: String, arg: Variant = "", free: bool = false) -> void:
	if _busy:
		return
	if kind == "talk" or kind == "date":
		_guide_complete("talk")
	_busy = true
	action_chosen.emit({"kind": kind, "arg": arg, "free": free})
	await get_tree().process_frame
	_busy = false

func _show_commands() -> void:
	_clear_cmd()
	_mode = "top"
	if game.slot == "night":
		_cmd_header("夜の過ごし方", "一日の終わりに", false)
		var has_msg := false
		for hid: String in Cast.HEROINES:
			if game.next_message(hid) != "":
				has_msg = true
		_cmd_button("連絡する", "スマホでメッセージを送る", UI.VIOLET, _show_message_menu, true, "新着" if has_msg else "")
		_cmd_button("戦術ノート", "夜のうちに考えを整理する（指導力 +）", UI.SEA, func() -> void: _emit("selfstudy"))
		_cmd_button("早めに休む", "部員の疲労が少し抜ける", UI.MINT, func() -> void: _emit("sleep"))
		return
	_cmd_header("今日はどうする？", "%s　行動 %s" % [_slot_label(), "1/1" if not Cal.is_holiday(game.day) else ("1/2" if game.slot == "main1" else "2/2")], false)
	var any_route := false
	for hid: String in Cast.HEROINES:
		if game.can_choose_route(hid):
			any_route = true
	if any_route:
		_cmd_button("想いの行き先を決める", "誰と、どんな一年を歩むか（〜9/30）", UI.CORAL, _show_route_menu, true, "選択可")
	var ev := false
	for hid: String in Cast.HEROINES:
		if _has_event(hid):
			ev = true
	_cmd_button("交流する", "部員や他校の選手と過ごす", UI.CORAL, _show_talk_menu, true, "EVENT" if ev else "")
	if Cal.is_holiday(game.day):
		var date_ok := false
		var date_count := 0
		for hid: String in Cast.HEROINES:
			if game.date_available(hid):
				date_ok = true
				date_count += 1
		var date_desc := "16人それぞれの行き先と思い出"
		if int(game.meta.get("last_date_day", -1)) == game.day:
			date_desc = "今日はもうデートした（1日1回）"
		elif not Cal.tournament(game.day).is_empty():
			date_desc = "大会・合同練習の日はデートできない"
		elif Cal.is_exam(game.day):
			date_desc = "模試の日はデートできない"
		elif not date_ok:
			date_desc = "好感12以上の相手と、休日に出かけよう"
		_cmd_button("デートする", date_desc, UI.CORAL, _show_date_menu, date_ok, "誘える %d人" % date_count if date_ok else "")
	_cmd_button("個別指導", "選手1人の弱点を集中的に伸ばす", Color("f08a3c"), _show_coach_menu)
	var fuko_ok: bool = game.has_met("fuko")
	_cmd_button("楓子と分析", "記録を集め、報告を検証し、選手に伝える", UI.VIOLET, _show_analysis_menu, fuko_ok)
	_cmd_button("自主研究", "試合映像を見て指導力を上げる", UI.SEA, func() -> void: _emit("study"))
	_cmd_button("部員を休ませる", "練習を早めに切り上げる（疲労 −6）", UI.MINT, func() -> void: _emit("rest"))

func _show_talk_menu() -> void:
	_clear_cmd()
	_cmd_header("交流する", "誰と過ごす？", true)
	for school: String in Cast.SCHOOL_ORDER:
		var ids: Array = Cast.targets_for_school(school, true)
		if ids.is_empty():
			continue
		cmd_box.add_child(UI.label(str(Cast.SCHOOL_LABELS.get(school, school)), 13, UI.INK_FAINT, "bold"))
		for hid: String in ids:
			var av: Dictionary = game.availability(hid)
			var desc: String = Cast.role_label(hid) if bool(av.ok) else str(av.why)
			var ev: String = game.next_event(hid) if bool(av.ok) else ""
			var badge := "EVENT" if ev != "" else ""
			var h := hid
			_cmd_button(Cast.full_name(hid), desc, Cast.color_of(hid), func() -> void: _emit("talk", h), bool(av.ok), badge, hid)
			if game.confession_available(hid) and bool(av.ok):
				_cmd_button("　%sに想いを伝える" % Cast.display_name(hid), "告白する（好感・信頼が足りないと届かないことも）", UI.CORAL, func() -> void: _confirm_confess(h), true, "告白")
	_cmd_button("部員たちと話す", "部の雰囲気を良くする", UI.MINT, func() -> void: _emit("talk", "team"))

func _show_date_menu() -> void:
	_clear_cmd()
	_cmd_header("デートする", "休日の街へ。誰を誘う？", true)
	for school: String in Cast.SCHOOL_ORDER:
		var ids: Array = Cast.targets_for_school(school, true)
		if ids.is_empty():
			continue
		cmd_box.add_child(UI.label(str(Cast.SCHOOL_LABELS.get(school, school)), 13, UI.INK_FAINT, "bold"))
		for hid: String in ids:
			if not game.has_met(hid):
				continue
			var h := hid
			var ok: bool = game.date_available(hid)
			var fav: Dictionary = game.date_spot(game.date_favorite(hid))
			var desc := "好み：%s　思い出 %d回" % [str(fav.get("short", "街歩き")), game.date_count(hid)]
			if not ok:
				desc = _date_reason(hid)
			_cmd_button(Cast.full_name(hid), desc, Cast.color_of(hid), func() -> void: _show_date_spots(h), ok, "好み" if game.date_favorite(hid) != "" else "", hid)
	if cmd_box.get_child_count() <= 2:
		cmd_box.add_child(UI.label("まだデートできる相手がいません。まずは交流して好感を深めましょう。", 14, UI.INK_SOFT, "medium"))

func _date_reason(h: String) -> String:
	if not game.has_met(h):
		return "まだ出会っていない"
	if int(game.meta.get("last_date_day", -1)) == game.day:
		return "今日はもうデートした"
	if not Cal.is_holiday(game.day):
		return "デートは休日だけ"
	if Cal.is_exam(game.day):
		return "模試の日はデートできない"
	if not Cal.tournament(game.day).is_empty():
		return "大会・合同練習の日はデートできない"
	if game.bond(h) < game.date_min_bond():
		return "好感%d以上で誘える（現在 %d）" % [int(game.date_min_bond()), int(game.bond(h))]
	var av: Dictionary = game.availability(h)
	if not bool(av.ok):
		return str(av.why)
	return "今日は誘えない"

func _show_date_spots(h: String) -> void:
	_clear_cmd()
	_cmd_header("%sを誘う" % Cast.display_name(h), "行き先を選ぶ", true)
	for s: Dictionary in game.date_spots():
		var sid := str(s.get("id", ""))
		var spot_name := str(s.get("name", "デート"))
		var desc := str(s.get("desc", ""))
		if game.date_memory_unlocked(h, sid):
			desc += "　思い出あり"
		else:
			desc += "　初めて"
		var badge := ""
		if game.date_favorite(h) == sid:
			desc = "好みの場所　" + desc
			badge = "好み"
		_cmd_button(spot_name, desc, UI.CORAL if badge != "" else UI.SEA, func() -> void: _emit("date", {"heroine": h, "spot": sid}), true, badge, h)

func _confirm_confess(h: String) -> void:
	var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "想いを伝える", "body": "%sに、自分の気持ちを伝えますか？\n（告白は一度きりです）" % Cast.display_name(h), "options": ["伝える", "まだやめておく"]})
	var r: int = await dlg.chosen
	if r == 0:
		_emit("confess", h)

func _show_route_menu() -> void:
	_clear_cmd()
	_cmd_header("想いの行き先", "一度決めると変えられません", true)
	for hid: String in Cast.HEROINES:
		if not game.can_choose_route(hid):
			continue
		var h := hid
		_cmd_button("%s と恋をする" % Cast.display_name(hid), "恋人としての一年へ", Cast.color_of(hid), func() -> void: _confirm_route(h, "r"), true, "恋愛", hid)
		_cmd_button("%s と友情を結ぶ" % Cast.display_name(hid), "対等な仲間としての一年へ", Cast.color_of(hid).lightened(0.2), func() -> void: _confirm_route(h, "f"), true, "友情", hid)

func _confirm_route(h: String, mode: String) -> void:
	var body := "%sと%sの物語を歩みます。\nこの選択は年度末まで変えられません。\n他の相手の恋愛・友情ルートは選べなくなります。\n（ギャラリー・回収の記録は引き継がれます）" % [Cast.display_name(h), "恋愛" if mode == "r" else "友情"]
	var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "想いの行き先を決める", "body": body, "options": ["決める", "考え直す"]})
	var r: int = await dlg.chosen
	if r == 0:
		await _emit("route", "%s:%s" % [h, mode], true)

func _show_coach_menu() -> void:
	_clear_cmd()
	_cmd_header("個別指導", "誰を見る？", true)
	var list := UI.vbox(8)
	for pid: String in game.active_players():
		var info: Dictionary = game.roster.players[pid]
		var fat := int(game.players[pid].fatigue)
		var p := pid
		var b := UI.soft_button("%s　%d年　%s　疲労%d" % [str(info.name), int(info.grade), str(game.roster.style_ja.get(str(info.style), "")), fat], 16, Vector2(0, 44))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			host.sfx("confirm")
			_emit("coach", p))
		list.add_child(b)
	var sc := UI.scroll(list)
	cmd_box.add_child(sc)

func _show_analysis_menu() -> void:
	_clear_cmd()
	var fw: Dictionary = game.fuko_work
	_cmd_header("楓子と分析", "報告 %d件　検証 %d件　説明 %d名" % [int(fw.reports), int(fw.verified), (fw.explained as Array).size()], true)
	_cmd_button("データを集める", "3回で分析報告が1件完成（いま %d/3）" % int(fw.progress), UI.VIOLET, func() -> void: _emit("analysis", "collect"))
	_cmd_button("報告を検証する", "未検証の報告：%d件" % int(fw.pending), UI.SEA, func() -> void: _emit("analysis", "verify"), int(fw.pending) > 0)
	if int(fw.verified) > 0:
		cmd_box.add_child(UI.label("選手に説明する（楓子が伝える）", 15, UI.INK_SOFT, "bold"))
		var g := UI.grid(3, 6, 6)
		for pid: String in game.active_players().slice(0, 9):
			var p := pid
			var done := (fw.explained as Array).has(pid)
			var b := UI.soft_button(str(game.roster.players[pid].short) + ("済" if done else ""), 15, Vector2(0, 40), UI.VIOLET)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func() -> void:
				host.sfx("confirm")
				_emit("analysis", "explain:" + p))
			g.add_child(b)
		cmd_box.add_child(g)

func _show_message_menu() -> void:
	_clear_cmd()
	_cmd_header("連絡する", "誰にメッセージを送る？", true)
	for hid: String in Cast.HEROINES:
		if not game.has_met(hid):
			continue
		var h := hid
		var has: bool = game.next_message(hid) != ""
		_cmd_button(Cast.display_name(hid), "返事が来ている" if has else "短いメッセージを送る", Cast.color_of(hid), func() -> void: _emit("message", h), true, "新着" if has else "", hid)

# ================================================================ 雑談・日の切り替え
func show_chat(h: String, expr: String, line: String, gain: float) -> void:
	var layer := Control.new()
	UI.full(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var bg := UI.image("res://assets/backgrounds/%s.webp" % _bg_id())
	UI.full(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.1, 0.42)
	UI.full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var vs := UI.vsize(self)
	var sp := TextureRect.new()
	var outfit := "uniform" if game.slot == "night" else ("sport" if h != "akane" or Cal.is_camp(game.day) else "uniform")
	sp.texture = UI.tex(Cast.sprite_path(h, expr, outfit))
	if sp.texture == null:
		sp.texture = UI.tex(Cast.sprite_path(h, "normal", "uniform"))
	sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aspect := float(sp.texture.get_width()) / float(sp.texture.get_height()) if sp.texture else 0.42
	var hh := vs.y * (1.7 if not _portrait else 1.1)
	sp.size = Vector2(hh * aspect, hh)
	sp.position = Vector2(vs.x * 0.5 - hh * aspect / 2.0, vs.y * 0.05)
	layer.add_child(sp)
	UI.fade_in(sp, 0.25)
	var win := PanelContainer.new()
	win.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.08, 0.17, 0.88), 22, Color(1, 1, 1, 0.22), 1, true, Vector4(36, 30, 36, 24)))
	var w := minf(vs.x - 60, 1000)
	win.position = Vector2((vs.x - w) / 2.0, vs.y - 200)
	win.size = Vector2(w, 170)
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UI.vbox(8)
	win.add_child(v)
	var nh := UI.hbox(10)
	nh.add_child(UI.label(Cast.display_name(h), 22, Cast.color_of(h).lightened(0.4), "display"))
	nh.add_child(UI.chip("♥ +%d" % int(round(gain)), UI.CORAL, 14))
	v.add_child(nh)
	var t := UI.wrap_label("「%s」" % line, 24, Color.WHITE, "medium")
	v.add_child(t)
	layer.add_child(win)
	UI.slide_in(win, Vector2(0, 16), 0.3)
	var close := UI.ghost_button("閉じる")
	close.size = Vector2(104, 40)
	close.position = Vector2(vs.x - 136, 24)
	# 表示直後のタップを取りこぼすと、全画面レイヤーが残って操作不能になる。
	# シグナル待ちではなくフラグを立て、表示アニメーション後も確実に閉じる。
	var closed := [false]
	close.pressed.connect(func() -> void: closed[0] = true)
	layer.add_child(close)
	layer.focus_mode = Control.FOCUS_ALL
	layer.grab_focus()
	layer.gui_input.connect(func(e: InputEvent) -> void:
		if UI.is_primary_tap(e):
			closed[0] = true
		if e is InputEventKey and e.pressed and (e.keycode == KEY_ENTER or e.keycode == KEY_SPACE or e.keycode == KEY_ESCAPE):
			closed[0] = true)
	await get_tree().create_timer(0.3).timeout
	while not closed[0]:
		await get_tree().process_frame
	host.sfx("confirm")
	var tw := layer.create_tween()
	tw.tween_property(layer, "modulate:a", 0.0, 0.2)
	await tw.finished
	layer.queue_free()

func _maybe_show_pending_report() -> void:
	if _report_checked:
		return
	_report_checked = true
	var snap: Variant = game.meta.get("pending_report", {})
	if snap is Dictionary and not (snap as Dictionary).is_empty():
		await show_day_transition(snap)
		game.meta.erase("pending_report")

func _report_data(snapshot: Dictionary) -> Dictionary:
	if not snapshot.is_empty():
		return snapshot
	var practiced: bool = bool(game.meta.get("practiced", false))
	return {
		"label": Cal.date_label(game.day),
		"practiced": practiced,
		"menu": str(game.MENU_JA.get(str(game.plan.main), "")),
		"sub": str(game.MENU_JA.get(str(game.plan.sub), "")),
		"intensity": str(game.INTENSITY[str(game.plan.intensity)].ja),
		"gains": game.meta.get("last_gains", {}),
		"lines": [],
		"team": int(game.team),
		"fatigue": _average_fatigue(),
	}

func _average_fatigue() -> int:
	var total := 0.0
	var n := 0
	for pid: String in game.active_players():
		total += float(game.players[pid].fatigue)
		n += 1
	return int(round(total / maxf(1.0, float(n))))

func _gain_rows(gains: Dictionary) -> Array:
	var ranked: Array = []
	for pid: String in gains:
		var total := 0.0
		for k: String in gains[pid]:
			total += float(gains[pid][k])
		ranked.append([pid, total])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	var max_total := 1.0
	if ranked.size() > 0:
		max_total = maxf(1.0, float(ranked[0][1]))
	var rows: Array = []
	for i in mini(3, ranked.size()):
		var pid: String = str(ranked[i][0])
		var total: float = float(ranked[i][1])
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.055), 12, Color(1, 1, 1, 0.10), 1, false, Vector4(10, 6, 10, 7)))
		var h := UI.hbox(9)
		h.add_child(UI.face(pid, 30, Color(1, 1, 1, 0.7)))
		var v := UI.vbox(1)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var top := UI.hbox(6)
		var pname := str(game.roster.players[pid].short) if game.roster.players.has(pid) else pid
		top.add_child(UI.label(pname, 14, Color.WHITE, "bold"))
		top.add_child(UI.label("+%.1f" % total, 13, UI.MINT, "bold"))
		v.add_child(top)
		var stats: Array = []
		for k: String in gains[pid]:
			stats.append([k, float(gains[pid][k])])
		stats.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
		var parts: Array = []
		for j in mini(2, stats.size()):
			parts.append("%s +%.1f" % [str(game.KEY_JA.get(str(stats[j][0]), str(stats[j][0]))), float(stats[j][1])])
		if parts.size() > 0:
			v.add_child(UI.label("　".join(parts), 10, Color(0.78, 0.86, 1.0, 0.78), "medium"))
		h.add_child(v)
		var bar := UI.bar(total, max_total, UI.MINT, 4, 54)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		p.add_child(h)
		rows.append(p)
	return rows

func show_day_transition(snapshot: Dictionary = {}) -> void:
	if not is_inside_tree():
		return
	game.meta.erase("pending_report")
	var data := _report_data(snapshot)
	var vs := UI.vsize(self)
	var layer := Control.new()
	UI.full(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.10, 0.0)
	UI.full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(0.035, 0.06, 0.13, 0.94), 26, Color(1, 1, 1, 0.20), 1, true, Vector4(22, 18, 22, 18)))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(minf(vs.x - 28, 680), 0)
	# カード本体がタップを吸うと「タップでも閉じます」が効かない。
	# 子の「次へ」ボタンはそのまま押せるよう、カードとVBoxだけ透過する。
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	var v := UI.vbox(9)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var head := UI.hbox(12)
	var dv := UI.vbox(-2)
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_child(UI.label("DAY REPORT", 11, UI.GOLD, "bold"))
	var date_l := UI.title_label(str(data.get("label", Cal.date_label(game.day))), 32 if not _portrait else 27, Color.WHITE)
	date_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(date_l)
	head.add_child(dv)
	var mood := int(data.get("team", int(game.team)))
	head.add_child(UI.chip("部の雰囲気 %d" % mood, UI.MINT, 12))
	v.add_child(head)
	var rule := ColorRect.new()
	rule.color = Color(UI.GOLD, 0.7)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(rule)
	var practice_row := UI.hbox(6)
	if bool(data.get("practiced", false)):
		practice_row.add_child(UI.chip("練習", UI.SEA, 12))
		var menu := str(data.get("menu", ""))
		var sub := str(data.get("sub", ""))
		if menu != "":
			practice_row.add_child(UI.chip(menu, UI.SEA_DEEP, 12))
		if sub != "":
			practice_row.add_child(UI.chip(sub, UI.VIOLET, 12))
		var inten := str(data.get("intensity", ""))
		if inten != "":
			practice_row.add_child(UI.chip(inten, UI.CORAL, 12))
	else:
		practice_row.add_child(UI.label("今日は練習なし", 14, Color(0.82, 0.88, 1.0, 0.78), "medium"))
	v.add_child(practice_row)
	var gains: Dictionary = data.get("gains", {})
	if not gains.is_empty():
		v.add_child(UI.label("成長", 11, Color(1, 1, 1, 0.46), "bold"))
		for row: Control in _gain_rows(gains):
			v.add_child(row)
	var lines: Array = data.get("lines", [])
	if lines.size() > 0:
		v.add_child(UI.label("今日の記録", 11, Color(1, 1, 1, 0.46), "bold"))
		for i in mini(3, lines.size()):
			var lb := UI.wrap_label("・" + str(lines[i]), 13, Color(0.86, 0.91, 1.0, 0.86), "medium")
			v.add_child(lb)
	var foot := UI.hbox(6)
	foot.add_child(UI.chip("平均疲労 %d" % int(data.get("fatigue", 0)), UI.CORAL if int(data.get("fatigue", 0)) >= 55 else UI.SEA, 11))
	foot.add_child(UI.spacer(0, 0, true))
	var close := UI.soft_button("次へ", 15, Vector2(96, 42), UI.SEA, 21)
	foot.add_child(close)
	v.add_child(foot)
	var hint := UI.label("タップでも閉じます", 10, Color(1, 1, 1, 0.36), "medium")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	card.pivot_offset = card.size * 0.5
	card.modulate.a = 0.0
	if not _reduced:
		card.scale = Vector2(0.96, 0.96)
	var closed := [false]
	close.pressed.connect(func() -> void: closed[0] = true)
	layer.gui_input.connect(func(e: InputEvent) -> void:
		if UI.is_primary_tap(e):
			closed[0] = true)
	var tw := layer.create_tween()
	tw.tween_property(dim, "color:a", 0.86, 0.25)
	tw.parallel().tween_property(card, "modulate:a", 1.0, 0.30)
	if not _reduced:
		tw.parallel().tween_property(card, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	host.sfx("notify")
	var t := 0.0
	while t < 3.2 and not closed[0]:
		await get_tree().process_frame
		t += get_process_delta_time()
	var tw2 := layer.create_tween()
	tw2.tween_property(layer, "modulate:a", 0.0, 0.22)
	await tw2.finished
	layer.queue_free()

func _practice_summary() -> Array:
	var out: Array = []
	if not bool(game.meta.get("practiced", false)):
		return ["今日は練習なし"]
	var gains: Dictionary = game.meta.get("last_gains", {})
	var menu: String = str(game.MENU_JA.get(str(game.plan.main), ""))
	out.append("練習：%s ＋ %s（%s）" % [menu, str(game.MENU_JA.get(str(game.plan.sub), "")), str(game.INTENSITY[str(game.plan.intensity)].ja)])
	var best := []
	for pid: String in gains:
		var tot := 0.0
		for k: String in gains[pid]:
			tot += float(gains[pid][k])
		best.append([pid, tot])
	best.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	var names: Array = []
	for i in mini(3, best.size()):
		names.append("%s +%.1f" % [str(game.roster.players[best[i][0]].short), float(best[i][1])])
	if names.size() > 0:
		out.append("よく伸びた：" + "　".join(names))
	return out
