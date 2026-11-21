extends Control
## ホーム画面。行動を選ぶと action_chosen を発行する。メニュー類は上に重ねて開く。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")

signal action_chosen(act: Dictionary)
signal _chat_done

var host: Node
var game: Node
var root: Control
var cmd_box: VBoxContainer
var bubble_label: Label
var partner := "sakura"
var _mode := "top"
var _portrait := false
var _busy := false

func setup(h: Node, _args: Dictionary) -> void:
	host = h
	game = h.game

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rebuild()

func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	_portrait = UI.portrait(self)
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
		if rh == "akane" and not bool(game.availability("akane").ok):
			partner = "akane" if game.slot == "night" else "sakura"
		return
	var opts: Array = ["sakura", "fuko"]
	if bool(game.availability("akane").ok) and game.has_met("akane"):
		opts.append("akane")
	partner = str(opts[(game.day + (1 if game.slot == "main2" else 0)) % opts.size()])

func _partner_outfit() -> String:
	if game.slot == "night" or Cal.is_holiday(game.day) and game.slot == "main2":
		return "uniform"
	return "sport" if partner != "akane" else ("sport" if Cal.is_camp(game.day) else "uniform")

func _build_bg() -> void:
	var img := UI.image("res://assets/backgrounds/%s.webp" % _bg_id())
	UI.full(img)
	root.add_child(img)
	var veil := UI.gradient_rect(Color(0.95, 0.97, 1.0, 0.05), Color(0.05, 0.08, 0.18, 0.35))
	UI.full(veil)
	root.add_child(veil)
	var vs := UI.vsize(self)
	var sp := TextureRect.new()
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

func _idle_line() -> String:
	var lines: Array = Cast.CHAT[partner]
	return str(lines[(game.day * 3 + partner.length()) % lines.size()][1])

# ================================================================ レイアウト
func _build_landscape() -> void:
	var vs := UI.vsize(self)
	var left := UI.vbox(12)
	left.position = Vector2(24, 20)
	left.custom_minimum_size = Vector2(330, 0)
	root.add_child(left)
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
	var top := UI.vbox(10)
	top.position = Vector2(18, 18)
	top.custom_minimum_size = Vector2(vs.x - 36, 0)
	root.add_child(top)
	var row := UI.hbox(10)
	row.add_child(_date_card())
	top.add_child(row)
	top.add_child(_relation_cards(true))
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UI.glass(28, Vector4(22, 18, 22, 16), 0.95))
	# 480x854 の縦画面では 0.4 だと吹き出しに重なるため、少し低くする。
	var sh := vs.y * (0.4 if vs.y > 1000 else 0.36)
	sheet.position = Vector2(14, vs.y - sh - 150)
	sheet.size = Vector2(vs.x - 28, sh)
	sheet.custom_minimum_size = Vector2(vs.x - 28, sh)
	root.add_child(sheet)
	var sscroll := ScrollContainer.new()
	sscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_child(sscroll)
	cmd_box = UI.vbox(4 if _portrait else 10)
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
	UI.slide_in(p, Vector2(-20, 0), 0.35)
	return p

func _relation_cards(compact: bool = false) -> Control:
	var box := UI.hbox(8) if compact else UI.vbox(8)
	for hid: String in Cast.HEROINES:
		var met: bool = game.has_met(hid)
		var p := PanelContainer.new()
		var accent: Color = Cast.color_of(hid)
		var is_route: bool = game.route_heroine() == hid
		p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.82), 20, accent if is_route else Color(1, 1, 1, 0.9), 2 if is_route else 1, true, Vector4(10, 8, 14, 8)))
		if compact:
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := UI.hbox(10)
		p.add_child(h)
		h.add_child(UI.face(hid, 46 if not compact else 40, accent))
		var v := UI.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := UI.hbox(6)
		nm.add_child(UI.label(Cast.display_name(hid) if met else "？？？", 17, UI.INK, "bold"))
		if is_route:
			nm.add_child(UI.chip("恋" if game.route_mode() == "r" else "友", accent, 12))
		if met and _has_event(hid):
			nm.add_child(UI.chip("EVENT", UI.CORAL, 11))
		v.add_child(nm)
		if met:
			v.add_child(UI.hearts(game.bond(hid), UI.CORAL, 14 if not compact else 12))
			if not compact:
				var tr := UI.hbox(6)
				tr.add_child(UI.label("信頼", 12, UI.INK_FAINT, "medium"))
				tr.add_child(UI.bar(game.trust(hid), 100, UI.SEA, 6, 120))
				v.add_child(tr)
		else:
			v.add_child(UI.label("まだ出会っていない", 12, UI.INK_FAINT))
		h.add_child(v)
		if not compact:
			p.custom_minimum_size = Vector2(300, 0)
		p.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and met:
				_open("res://scripts/ui/profile_screen.gd", {"id": hid}))
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		box.add_child(p)
	return box

func _has_event(hid: String) -> bool:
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
	var s: Control = host.open_screen(path, args)
	if s.has_signal("closed"):
		await s.closed
		if is_inside_tree():
			rebuild()

# ================================================================ コマンド
func _clear_cmd() -> void:
	UI.clear(cmd_box)

func _cmd_header(title: String, sub: String, back: bool) -> void:
	var h := UI.hbox(8)
	if back:
		var b := UI.soft_button("‹ 戻る", 16, Vector2(88, 38))
		b.pressed.connect(func() -> void:
			host.sfx("cancel")
			_show_commands())
		h.add_child(b)
	var v := UI.vbox(0)
	v.add_child(UI.title_label(title, 24, UI.INK))
	if sub != "":
		v.add_child(UI.label(sub, 14, UI.INK_FAINT, "medium"))
	h.add_child(v)
	cmd_box.add_child(h)
	cmd_box.add_child(UI.hsep())

func _cmd_button(title: String, desc: String, color: Color, cb: Callable, enabled: bool = true, badge: String = "", face_id: String = "") -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, (46 if _portrait else 62) if desc != "" else (44 if _portrait else 52))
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
	v.add_child(UI.label(title, 19, UI.INK if enabled else UI.INK_FAINT, "bold"))
	if desc != "":
		v.add_child(UI.label(desc, 13, UI.INK_SOFT if enabled else UI.INK_FAINT, "medium"))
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
	_cmd_button("交流する", "桜・茜・楓子や部員たちと過ごす", UI.CORAL, _show_talk_menu, true, "EVENT" if ev else "")
	_cmd_button("個別指導", "選手1人の弱点を集中的に伸ばす", Color("f08a3c"), _show_coach_menu)
	var fuko_ok: bool = game.has_met("fuko")
	_cmd_button("楓子と分析", "記録を集め、報告を検証し、選手に伝える", UI.VIOLET, _show_analysis_menu, fuko_ok)
	_cmd_button("自主研究", "試合映像を見て指導力を上げる", UI.SEA, func() -> void: _emit("study"))
	_cmd_button("部員を休ませる", "練習を早めに切り上げる（疲労 −6）", UI.MINT, func() -> void: _emit("rest"))

func _show_talk_menu() -> void:
	_clear_cmd()
	_cmd_header("交流する", "誰と過ごす？", true)
	for hid: String in Cast.HEROINES:
		var av: Dictionary = game.availability(hid)
		var desc: String = str(Cast.ROLE_LABEL[hid]) if bool(av.ok) else str(av.why)
		var ev: String = game.next_event(hid) if bool(av.ok) else ""
		var badge := "EVENT" if ev != "" else ""
		var h := hid
		_cmd_button(Cast.FULL_NAMES[hid], desc, Cast.color_of(hid), func() -> void: _emit("talk", h), bool(av.ok), badge, hid)
		if game.confession_available(hid) and bool(av.ok):
			_cmd_button("　%sに想いを伝える" % Cast.display_name(hid), "告白する（好感・信頼が足りないと届かないことも）", UI.CORAL, func() -> void: _confirm_confess(h), true, "告白")
	_cmd_button("部員たちと話す", "部の雰囲気を良くする", UI.MINT, func() -> void: _emit("talk", "team"))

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
	var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "想いの行き先を決める", "body": "%sと%sの物語を歩みます。\nこの選択は年度末まで変えられません。" % [Cast.display_name(h), "恋愛" if mode == "r" else "友情"], "options": ["決める", "考え直す"]})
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
	close.pressed.connect(func() -> void: _chat_done.emit())
	layer.add_child(close)
	layer.focus_mode = Control.FOCUS_ALL
	layer.grab_focus()
	layer.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			_chat_done.emit()
		if e is InputEventKey and e.pressed and (e.keycode == KEY_ENTER or e.keycode == KEY_SPACE or e.keycode == KEY_ESCAPE):
			_chat_done.emit())
	await get_tree().create_timer(0.3).timeout
	await _chat_done
	host.sfx("confirm")
	var tw := layer.create_tween()
	tw.tween_property(layer, "modulate:a", 0.0, 0.2)
	await tw.finished
	layer.queue_free()

func show_day_transition() -> void:
	var layer := Control.new()
	UI.full(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.12, 0.0)
	UI.full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var v := UI.vbox(10)
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(v)
	var d := UI.shadowed(UI.title_label(Cal.date_label(game.day), 44, Color.WHITE))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	var lines := _practice_summary()
	for l: String in lines:
		var lb := UI.label(l, 18, Color(0.88, 0.93, 1.0), "medium")
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lb)
	v.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(dim, "color:a", 0.82, 0.25)
	tw.parallel().tween_property(v, "modulate:a", 1.0, 0.3)
	var skip := [false]
	layer.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			skip[0] = true)
	var t := 0.0
	while t < 1.3 and not skip[0]:
		await get_tree().process_frame
		t += get_process_delta_time()
	var tw2 := layer.create_tween()
	tw2.tween_property(layer, "modulate:a", 0.0, 0.25)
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
