extends "res://scripts/ui/overlay_base.gd"
## 練習計画とオーダー。plan はその日の終わりの練習に適用される。

const Tour = preload("res://scripts/sim/tournament.gd")

const MENU_DESC := {
	"TR_BASIC": "レシーブ・ドライブ・ブロックを満遍なく", "TR_SERVE": "サーブと三球目の決定力",
	"TR_RECEIVE": "レシーブと対応力", "TR_DEFENSE": "カット・ブロックで粘る力",
	"TR_FOOTWORK": "フットワークと体力（疲れやすい）", "TR_TACTICS": "戦術眼と集中力",
	"TR_DOUBLES": "ダブルスの連携", "TR_MATCH": "実戦感覚（疲れやすい）",
	"TR_REVIEW": "映像で振り返り（疲労が少ない）", "TR_REST": "全員休養（大きく回復）",
}
const MENU_COLOR := {
	"TR_BASIC": Color("2f7fd0"), "TR_SERVE": Color("f08a3c"), "TR_RECEIVE": Color("37b6a6"), "TR_DEFENSE": Color("3d6ab0"),
	"TR_FOOTWORK": Color("e0566f"), "TR_TACTICS": Color("7a64d8"), "TR_DOUBLES": Color("c47a2c"), "TR_MATCH": Color("d24d4d"),
	"TR_REVIEW": Color("5d6b85"), "TR_REST": Color("37a86b"),
}

var tab := 0
var picking := "main"
var lu: Dictionary = {}

func _init() -> void:
	title_text = "練習計画"
	subtitle_text = "毎日の練習とオーダーを決める"
	accent = Color("f08a3c")

func _build_content(b: VBoxContainer) -> void:
	if lu.is_empty():
		lu = (game.lineup as Dictionary).duplicate(true) if not game.lineup.is_empty() else Tour.auto_lineup(game, "shiokaze")
	var tab_names := ["練習メニュー", "休養と強度", "団体戦オーダー"]
	if portrait:
		tab_names = ["練習", "強度", "オーダー"]
	b.add_child(tabs(tab_names, tab, func(i: int) -> void:
		tab = i
		refresh_content(), accent))
	match tab:
		0:
			_menu_tab(b)
		1:
			_rest_tab(b)
		2:
			_order_tab(b)

func _menu_tab(b: VBoxContainer) -> void:
	var sel := UI.hbox(10)
	for k: String in ["main", "sub"]:
		var mid := str(game.plan[k])
		var p := PanelContainer.new()
		var on := picking == k
		p.add_theme_stylebox_override("panel", UI.box(Color(MENU_COLOR.get(mid, UI.SEA), 0.12 if not on else 0.22), 18, MENU_COLOR.get(mid, UI.SEA) if on else Color(0, 0, 0, 0.06), 2, false, Vector4(16, 8, 16, 10)))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UI.vbox(2)
		v.add_child(UI.label("主メニュー（効果 100%）" if k == "main" else "副メニュー（効果 40%）", 13, UI.INK_SOFT, "bold"))
		v.add_child(UI.label(str(game.MENU_JA.get(mid, mid)), 22, UI.INK, "display"))
		p.add_child(v)
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var kk := k
		p.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				picking = kk
				host.sfx("confirm")
				refresh_content())
		sel.add_child(p)
	b.add_child(sel)
	b.add_child(UI.label("▼ %sに設定するメニューを選ぶ" % ("主メニュー" if picking == "main" else "副メニュー"), 15, UI.INK_SOFT, "medium"))
	var g := UI.grid(2 if portrait else 5, 10, 10)
	for m: Dictionary in game.menus():
		var mid := str(m.id)
		if picking == "sub" and mid == "TR_REST":
			continue
		var col: Color = MENU_COLOR.get(mid, UI.SEA)
		var current := str(game.plan[picking]) == mid
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 106)
		btn.clip_contents = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var pad := Vector4(12, 8, 12, 8)
		btn.add_theme_stylebox_override("normal", UI.box(Color(col, 0.9) if current else Color(1, 1, 1, 0.95), 18, col, 2, current, pad))
		btn.add_theme_stylebox_override("hover", UI.box(Color(col, 0.18) if not current else Color(col, 0.95), 18, col, 2, true, pad))
		btn.add_theme_stylebox_override("pressed", UI.box(Color(col, 0.8), 18, col, 2, false, pad))
		btn.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 18, UI.GOLD, 2, false))
		var v := UI.vbox(4)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 12
		v.offset_right = -10
		v.offset_top = 8
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tc := Color.WHITE if current else UI.INK
		v.add_child(UI.label(str(game.MENU_JA.get(mid, mid)), 17, tc, "bold"))
		var d := UI.wrap_label(str(MENU_DESC.get(mid, "")), 12, Color(1, 1, 1, 0.9) if current else UI.INK_SOFT, "medium")
		v.add_child(d)
		var fat := int(m.get("base_fatigue", 8))
		v.add_child(UI.label(("疲労 +%d" % fat) if fat >= 0 else "疲労 %d" % fat, 12, Color(1, 1, 1, 0.85) if current else (UI.CORAL if fat >= 12 else UI.INK_FAINT), "bold"))
		btn.add_child(v)
		btn.pressed.connect(func() -> void:
			host.sfx("confirm")
			game.plan[picking] = mid
			if picking == "main" and str(game.plan.sub) == mid:
				game.plan.sub = "TR_REVIEW" if mid != "TR_REVIEW" else "TR_BASIC"
			refresh_content())
		g.add_child(btn)
	b.add_child(UI.scroll(g))

func _rest_tab(b: VBoxContainer) -> void:
	b.add_child(UI.label("練習の強度", 17, UI.INK, "bold"))
	var row := UI.hbox(10)
	for k: String in ["light", "normal", "strong"]:
		var on := str(game.plan.intensity) == k
		var inf: Dictionary = game.INTENSITY[k]
		var txt := "%s　成長×%.1f／疲労×%.1f" % [str(inf.ja), float(inf.growth), float(inf.fatigue)]
		var btn := UI.button(txt, Color("f08a3c"), 16, Vector2(0, 48), 22) if on else UI.soft_button(txt, 16, Vector2(0, 48), Color("f08a3c"), 22)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kk := k
		btn.pressed.connect(func() -> void:
			host.sfx("confirm")
			game.plan.intensity = kk
			refresh_content())
		row.add_child(btn)
	b.add_child(row)
	b.add_child(UI.label("休ませる部員（タップで切替）　疲労90以上は自動で休みます", 15, UI.INK_SOFT, "medium"))
	var g := UI.grid(2 if portrait else 4, 10, 10)
	for pid: String in game.active_players():
		var info: Dictionary = game.roster.players[pid]
		var fat := float(game.players[pid].fatigue)
		var resting: bool = (game.plan.rest as Array).has(pid)
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(0.9, 0.97, 0.94) if resting else Color(1, 1, 1, 0.95), 16, UI.MINT if resting else Color(0, 0, 0, 0.06), 2, false, Vector4(12, 8, 12, 8)))
		var v := UI.vbox(4)
		var nh := UI.hbox(6)
		nh.add_child(UI.label("%s（%d年）" % [str(info.name), int(info.grade)], 16, UI.INK, "bold"))
		if resting:
			nh.add_child(UI.chip("休養", UI.MINT, 12))
		v.add_child(nh)
		var fc := UI.MINT if fat < 40 else (UI.GOLD if fat < 70 else UI.CORAL)
		var fr := UI.hbox(6)
		fr.add_child(UI.label("疲労", 12, UI.INK_FAINT, "medium"))
		fr.add_child(UI.bar(fat, 100, fc, 8))
		fr.add_child(UI.label(str(int(fat)), 13, UI.INK, "bold"))
		v.add_child(fr)
		p.add_child(v)
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var pp := pid
		p.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				host.sfx("confirm")
				var r: Array = game.plan.rest
				if r.has(pp):
					r.erase(pp)
				else:
					r.append(pp)
				refresh_content())
		g.add_child(p)
	b.add_child(UI.scroll(g))

func _player_picker(slot: String, idx: int, current: String) -> OptionButton:
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(0, 44)
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.add_theme_font_size_override("font_size", 17)
	var ids: Array = game.active_players()
	for i in ids.size():
		var pid: String = ids[i]
		var info: Dictionary = game.roster.players[pid]
		ob.add_item("%s　%d年　総合%d" % [str(info.name), int(info.grade), int(Tour.rating(game, pid))], i)
		if pid == current:
			ob.select(i)
	ob.item_selected.connect(func(i: int) -> void:
		host.sfx("confirm")
		if slot == "D":
			var d: Array = (lu.D as Array).duplicate()
			d[idx] = ids[i]
			lu.D = d
			game.plan.doubles = d
		else:
			lu[slot] = ids[i]
		refresh_content())
	return ob

func _order_tab(b: VBoxContainer) -> void:
	b.add_child(UI.wrap_label("団体戦は S1・S2・D（ダブルス）・S3・S4 の順で、先に3勝した学校の勝ち。S1・S2の選手はダブルスに出られません。", 15, UI.INK_SOFT, "medium"))
	var g := UI.grid(2, 12, 10)
	for slot: String in Tour.ORDER:
		var l := UI.label(slot if slot != "D" else "D（2名）", 20, UI.INK, "display")
		l.custom_minimum_size = Vector2(110, 0)
		g.add_child(l)
		if slot == "D":
			var h := UI.hbox(8)
			h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(_player_picker("D", 0, str(lu.D[0])))
			h.add_child(_player_picker("D", 1, str(lu.D[1])))
			g.add_child(h)
		else:
			g.add_child(_player_picker(slot, 0, str(lu[slot])))
	b.add_child(g)
	var err := Tour.valid_lineup(lu)
	var row := UI.hbox(12)
	var st := UI.label("○ このオーダーで登録できます" if err == "" else "注意 " + err, 17, UI.MINT if err == "" else UI.CORAL, "bold")
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(st)
	var auto := UI.soft_button("総合力で自動編成", 16, Vector2(200, 46), accent)
	auto.pressed.connect(func() -> void:
		host.sfx("confirm")
		lu = Tour.auto_lineup(game, "shiokaze")
		refresh_content())
	row.add_child(auto)
	var ok := UI.button("登録する", accent, 18, Vector2(160, 46), 23)
	ok.disabled = err != ""
	ok.pressed.connect(func() -> void:
		game.lineup = lu.duplicate(true)
		host.toast("団体戦のオーダーを登録した", UI.SEA_DEEP))
	row.add_child(ok)
	b.add_child(row)
	if not game.lineup.is_empty() and Tour.valid_lineup(game.lineup) == "":
		b.add_child(UI.label("登録済み：S1 %s ／ S2 %s ／ D %s・%s ／ S3 %s ／ S4 %s" % [_s(game.lineup.S1), _s(game.lineup.S2), _s(game.lineup.D[0]), _s(game.lineup.D[1]), _s(game.lineup.S3), _s(game.lineup.S4)], 14, UI.INK_FAINT, "medium"))
	else:
		b.add_child(UI.label("未登録の場合、大会当日に総合力で自動編成されます。", 14, UI.INK_FAINT, "medium"))

func _s(pid: Variant) -> String:
	return str(game.roster.players.get(str(pid), {}).get("short", str(pid)))
