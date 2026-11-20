extends "res://scripts/ui/overlay_base.gd"
## 部員の能力。左に一覧、右に選んだ選手の詳細。

const Tour = preload("res://scripts/sim/tournament.gd")

class Radar extends Control:
	var values: Array = []
	var labels: Array = []
	var color := Color("2f7fd0")
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.36
		var n := values.size()
		if n < 3:
			return
		for ring in [0.25, 0.5, 0.75, 1.0]:
			var pts := PackedVector2Array()
			for i in n + 1:
				var a := -PI / 2.0 + TAU * float(i % n) / n
				pts.append(c + Vector2(cos(a), sin(a)) * r * ring)
			draw_polyline(pts, Color(0.12, 0.2, 0.4, 0.14), 1.0, true)
		var poly := PackedVector2Array()
		for i in n:
			var a := -PI / 2.0 + TAU * float(i) / n
			poly.append(c + Vector2(cos(a), sin(a)) * r * clampf(float(values[i]) / 100.0, 0.05, 1.0))
		draw_colored_polygon(poly, Color(color, 0.28))
		var closed := poly.duplicate()
		closed.append(poly[0])
		draw_polyline(closed, color, 2.5, true)
		var font: Font = load("res://assets/fonts/jp_bold.tres")
		for i in n:
			var a := -PI / 2.0 + TAU * float(i) / n
			var p := c + Vector2(cos(a), sin(a)) * (r + 26)
			var t := str(labels[i])
			var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(font, p - Vector2(w / 2.0, -5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("5d6b85"))

const GROUPS := [["サーブ", ["serve"]], ["レシーブ", ["receive"]], ["攻撃", ["drive", "finish"]], ["守備", ["block", "cut"]], ["体力", ["footwork", "stamina"]], ["頭脳", ["tactics", "adapt"]], ["精神", ["focus", "calm"]]]

var sel := ""

func _init() -> void:
	title_text = "部員"
	subtitle_text = "汐風高校 女子卓球部"
	accent = UI.SEA

func _build_content(b: VBoxContainer) -> void:
	var ids: Array = game.active_players()
	if sel == "" or not ids.has(sel):
		sel = "sakura"
	var split: BoxContainer = UI.vbox(10) if portrait else UI.hbox(16)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(split)
	var list := UI.vbox(6)
	for pid: String in ids:
		var info: Dictionary = game.roster.players[pid]
		var on := pid == sel
		var btn := UI.button("", UI.SEA, 16, Vector2(0, 46), 16) if on else UI.soft_button("", 16, Vector2(0, 46), UI.SEA, 16)
		btn.text = "%s　%d年　%s" % [str(info.name), int(info.grade), str(int(Tour.rating(game, pid)))]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var pp := pid
		btn.pressed.connect(func() -> void:
			host.sfx("confirm")
			sel = pp
			refresh_content())
		list.add_child(btn)
	if portrait:
		var g := UI.grid(3, 6, 6)
		for c in list.get_children():
			list.remove_child(c)
			(c as Button).text = (c as Button).text.split("　")[0]
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(c)
		split.add_child(g)
	else:
		var sc := UI.scroll(list)
		sc.custom_minimum_size = Vector2(330, 0)
		sc.size_flags_horizontal = Control.SIZE_FILL
		split.add_child(sc)
	split.add_child(_detail(sel))

func _detail(pid: String) -> Control:
	var info: Dictionary = game.roster.players[pid]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.9), 22, Color(0, 0, 0, 0.05), 1, false, Vector4(20, 16, 20, 16)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(10)
	p.add_child(v)
	var head := UI.hbox(14)
	if Cast.has_sprite(pid):
		head.add_child(UI.face(pid, 72, Cast.color_of(pid)))
	var hv := UI.vbox(2)
	hv.add_child(UI.title_label(str(info.name), 28, UI.INK))
	var tags := UI.hbox(6)
	tags.add_child(UI.chip("%d年" % int(info.grade), UI.SEA, 13))
	tags.add_child(UI.chip("%s" % str(game.roster.style_ja.get(str(info.style), "")), UI.VIOLET, 13))
	tags.add_child(UI.chip("左利き" if str(info.hand) == "L" else "右利き", UI.INK_SOFT, 13))
	hv.add_child(tags)
	head.add_child(hv)
	head.add_child(UI.spacer(0, 0, true))
	var rv := UI.vbox(0)
	rv.add_child(UI.label("総合", 13, UI.INK_FAINT, "bold"))
	rv.add_child(UI.title_label(str(int(Tour.rating(game, pid))), 40, UI.SEA_DEEP))
	head.add_child(rv)
	v.add_child(head)
	var body2: BoxContainer = UI.vbox(8) if portrait else UI.hbox(18)
	body2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body2)
	var radar := Radar.new()
	radar.custom_minimum_size = Vector2(260, 240)
	var vals: Array = []
	var labs: Array = []
	for gdef: Array in GROUPS:
		var s := 0.0
		for k: String in gdef[1]:
			s += float(game.players[pid].attrs[k])
		vals.append(s / float((gdef[1] as Array).size()))
		labs.append(gdef[0])
	radar.values = vals
	radar.labels = labs
	radar.color = Cast.color_of(pid) if Cast.has_sprite(pid) else UI.SEA
	var radar_card := PanelContainer.new()
	radar_card.add_theme_stylebox_override("panel", UI.box(Color(0.94, 0.97, 1.0, 0.9), 20, Color(UI.SEA, 0.16), 1, false, Vector4(10, 8, 10, 8)))
	radar_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	radar_card.add_child(radar)
	body2.add_child(radar_card)
	var stats := UI.grid(1 if not portrait else 2, 14, 6)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k: String in game.KEYS:
		var val := float(game.players[pid].attrs[k])
		var col := UI.SEA if val < 75 else (UI.MINT if val < 85 else UI.GOLD)
		stats.add_child(UI.stat_row(str(game.KEY_JA[k]), val, 100, col, 92, 15))
	body2.add_child(stats)
	var fat := float(game.players[pid].fatigue)
	var fr := UI.hbox(8)
	fr.add_child(UI.label("疲労", 15, UI.INK_SOFT, "bold"))
	fr.add_child(UI.bar(fat, 100, UI.MINT if fat < 40 else (UI.GOLD if fat < 70 else UI.CORAL), 10))
	fr.add_child(UI.label("%d　調子 %d%%" % [int(fat), int(game.condition_factor(pid) * 100)], 15, UI.INK, "bold"))
	v.add_child(fr)
	return p
