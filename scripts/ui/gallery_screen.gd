extends "res://scripts/ui/overlay_base.gd"
## ギャラリー：CG・エンディング・回想。

var tab := 0
var filter := "all"
var missing_only := false

func _init() -> void:
	title_text = "ギャラリー"
	subtitle_text = "思い出を振り返る"
	accent = UI.VIOLET

func _ready() -> void:
	tab = int(args.get("tab", 0))
	super()

func _build_content(b: VBoxContainer) -> void:
	b.add_child(tabs(["CG", "エンド", "デート", "回想", "回収"], tab, func(i: int) -> void:
		tab = i
		refresh_content(), accent))
	match tab:
		0:
			_cg_tab(b)
		1:
			_end_tab(b)
		2:
			_date_tab(b)
		3:
			_replay_tab(b)
		4:
			_collection_tab(b)

func _all_cgs() -> Array:
	var out: Array = []
	for hid: String in Cast.HEROINES:
		for suffix: String in ["r", "f", "d"]:
			out.append("cg_%s_%s" % [hid, suffix])
	return out

func _all_endings() -> Array:
	var out: Array = []
	for hid: String in Cast.HEROINES:
		for suffix: String in ["true", "r", "f", "open"]:
			var label := "TRUE END" if suffix == "true" else ("恋愛エンド" if suffix == "r" else ("友情エンド" if suffix == "f" else "未完のエンド"))
			out.append(["%s_end_%s" % [hid, suffix], "%s・%s" % [Cast.display_name(hid), label]])
	out.append(["end_normal", "ノーマルエンド"])
	return out

func _matches_filter(id: String) -> bool:
	if filter == "all":
		return true
	if id == "end_normal":
		return true
	var hid := id.split("_")[1] if id.begins_with("cg_") else id.split("_")[0]
	return Cast.school_id_of(hid) == filter

func _filter_row() -> Control:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 34)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UI.hbox(6)
	var opts: Array = [["all", "すべて"]]
	for school: String in Cast.SCHOOL_ORDER:
		if not Cast.targets_for_school(school, true).is_empty():
			opts.append([school, str(Cast.SCHOOL_LABELS.get(school, school))])
	for opt: Array in opts:
		var key := str(opt[0])
		var active := filter == key
		var accent := UI.SEA if key == "all" else Cast.color_of(str(Cast.targets_for_school(key, true)[0]))
		var b := UI.soft_button(str(opt[1]), 12, Vector2(0, 30), accent)
		if active:
			b.add_theme_stylebox_override("normal", UI.box(accent, 15, accent.lightened(0.25), 1, false, Vector4(12, 3, 12, 4)))
			b.add_theme_color_override("font_color", Color.WHITE)
		b.pressed.connect(func() -> void:
			if filter == key:
				return
			host.sfx("confirm")
			filter = key
			refresh_content())
		row.add_child(b)
	sc.add_child(row)
	return sc

func _filter_with_missing() -> Control:
	var h := UI.hbox(8)
	h.add_child(_filter_row())
	var b := UI.soft_button("未回収のみ" if not missing_only else "✓ 未回収のみ", 11, Vector2(0, 32), UI.CORAL if missing_only else UI.INK_FAINT, 16)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		host.sfx("confirm")
		missing_only = not missing_only
		refresh_content())
	h.add_child(b)
	return h

func _cg_tab(b: VBoxContainer) -> void:
	b.add_child(_filter_with_missing())
	var cgs := _all_cgs()
	var n := 0
	for id: String in cgs:
		if host.save.cg_unlocked(id) and _matches_filter(id):
			n += 1
	var total := 0
	for id2: String in cgs:
		if _matches_filter(id2):
			total += 1
	var shown := 0
	for id3: String in cgs:
		if _matches_filter(id3) and (not missing_only or not host.save.cg_unlocked(id3)):
			shown += 1
	b.add_child(UI.label("解放 %d / %d　表示 %d件" % [n, total, shown], 15, UI.INK_SOFT, "bold"))
	var g := UI.grid(2 if portrait else 3, 14, 14)
	for id: String in cgs:
		if not _matches_filter(id):
			continue
		var on: bool = host.save.cg_unlocked(id)
		if missing_only and on:
			continue
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(0.9, 0.92, 0.96), 16, Color.WHITE, 3, true, Vector4(0, 0, 0, 0)))
		p.custom_minimum_size = Vector2(0, 170 if not portrait else 150)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.clip_contents = true
		if on:
			# 一覧ではサムネイルだけを読み、フルCGは _view() で1枚だけ読む。
			var img := UI.image("res://assets/cg/thumbs/%s.webp" % id)
			p.add_child(img)
			p.mouse_filter = Control.MOUSE_FILTER_STOP
			p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var cid := id
			p.gui_input.connect(func(e: InputEvent) -> void:
				if UI.is_primary_tap(e):
					_view(cid))
		else:
			var l := UI.label("？　未解放", 18, UI.INK_FAINT, "bold")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			p.add_child(l)
		g.add_child(p)
	b.add_child(UI.scroll(g))

func _view(id: String) -> void:
	host.sfx("confirm")
	var layer := Control.new()
	UI.full(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.95)
	UI.full(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)
	var img := UI.image("res://assets/cg/%s.webp" % id, false)
	UI.full(img)
	layer.add_child(img)
	add_child(layer)
	UI.fade_in(layer, 0.25)
	layer.gui_input.connect(func(e: InputEvent) -> void:
		if UI.is_primary_tap(e):
			layer.queue_free())

func _end_tab(b: VBoxContainer) -> void:
	b.add_child(_filter_with_missing())
	var seen_n := 0
	var total_n := 0
	for e0: Array in _all_endings():
		if _matches_filter(str(e0[0])):
			total_n += 1
			if host.save.ending_seen(str(e0[0])):
				seen_n += 1
	b.add_child(UI.label("到達 %d / %d" % [seen_n, total_n], 15, UI.INK_SOFT, "bold"))
	var g := UI.grid(1 if portrait else 2, 12, 10)
	for e: Array in _all_endings():
		if not _matches_filter(str(e[0])):
			continue
		var seen: bool = host.save.ending_seen(str(e[0]))
		if missing_only and seen:
			continue
		var hid := str(e[0]).split("_")[0]
		var col: Color = Cast.color_of(hid) if Cast.is_heroine(hid) else UI.SEA
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(col, 0.12) if seen else Color(0.95, 0.96, 0.98), 16, Color(col, 0.4) if seen else Color(0, 0, 0, 0.05), 1, false, Vector4(14, 10, 14, 10)))
		var h := UI.hbox(12)
		if Cast.is_heroine(hid):
			h.add_child(UI.face(hid, 44, col))
		h.add_child(UI.label(str(e[1]) if seen else "？？？", 18, UI.INK if seen else UI.INK_FAINT, "bold"))
		h.add_child(UI.spacer(0, 0, true))
		if seen:
			h.add_child(UI.chip("到達", col, 13))
		p.add_child(h)
		g.add_child(p)
	b.add_child(UI.scroll(g))
	if host.save.best_rank() != "":
		b.add_child(UI.label("これまでの最高評価：%s" % host.save.best_rank(), 16, UI.GOLD.darkened(0.2), "bold"))

func _matches_school(hid: String) -> bool:
	return filter == "all" or Cast.school_id_of(hid) == filter

func _date_tab(b: VBoxContainer) -> void:
	b.add_child(_filter_row())
	var total := 0
	var got := 0
	var spots: Array = game.date_spots()
	for hid: String in Cast.HEROINES:
		if not _matches_school(hid):
			continue
		for s: Dictionary in spots:
			total += 1
			if game.date_memory_unlocked(hid, str(s.get("id", ""))):
				got += 1
	b.add_child(UI.label("思い出 %d / %d　（休日のデートで解放）" % [got, total], 15, UI.INK_SOFT, "bold"))
	var g := UI.grid(2 if portrait else 3, 10, 10)
	for hid: String in Cast.HEROINES:
		if not _matches_school(hid):
			continue
		for s: Dictionary in spots:
			g.add_child(_date_card(hid, str(s.get("id", ""))))
	b.add_child(UI.scroll(g))

func _date_card(hid: String, spot_id: String) -> Control:
	var s: Dictionary = game.date_spot(spot_id)
	var on: bool = game.date_memory_unlocked(hid, spot_id)
	var col: Color = Cast.color_of(hid)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(0, 164 if portrait else 150)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.clip_contents = true
	p.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.08, 0.15), 18, Color(col, 0.5), 2, true, Vector4(0, 0, 0, 0)))
	var root := Control.new()
	root.custom_minimum_size = Vector2(0, 164 if portrait else 150)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(root)
	var img := UI.image("res://assets/backgrounds/%s.webp" % str(s.get("bg", "road_sunset")))
	UI.full(img)
	img.modulate = Color(1, 1, 1, 1) if on else Color(0.55, 0.6, 0.7, 1)
	root.add_child(img)
	var shade := UI.gradient_rect(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.86), true)
	UI.full(shade)
	root.add_child(shade)
	var v := UI.vbox(0)
	UI.full(v)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 8
	v.offset_bottom = -8
	root.add_child(v)
	var top := UI.hbox(5)
	top.add_child(UI.face(hid, 26, col))
	top.add_child(UI.spacer(0, 0, true))
	top.add_child(UI.chip(str(s.get("short", "デート")), UI.CORAL if on else UI.INK_FAINT, 9))
	v.add_child(top)
	v.add_child(UI.spacer(0, 0, true))
	v.add_child(UI.label(Cast.display_name(hid), 14, Color.WHITE, "bold"))
	if on:
		var lines: Array = game.date_lines(hid, spot_id)
		var line := str(lines[1]) if lines.size() > 1 else "今日のこと、覚えておきたい。"
		var l := UI.wrap_label(line, 10, Color(1, 1, 1, 0.88), "medium")
		l.max_lines_visible = 2
		v.add_child(l)
	else:
		v.add_child(UI.label("まだ一緒に行っていない", 10, Color(1, 1, 1, 0.55), "medium"))
	if on:
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.gui_input.connect(func(e: InputEvent) -> void:
			if UI.is_primary_tap(e):
				_date_view(hid, spot_id))
	return p

func _date_view(hid: String, spot_id: String) -> void:
	host.sfx("confirm")
	var s: Dictionary = game.date_spot(spot_id)
	var lines: Array = game.date_lines(hid, spot_id)
	var layer := Control.new()
	UI.full(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UI.image("res://assets/backgrounds/%s.webp" % str(s.get("bg", "road_sunset")), false)
	UI.full(bg)
	layer.add_child(bg)
	var shade := UI.gradient_rect(Color(0, 0, 0, 0.1), Color(0, 0, 0, 0.88), true)
	UI.full(shade)
	layer.add_child(shade)
	var v := UI.vbox(8)
	v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_left = 24
	v.offset_right = -24
	v.offset_bottom = -34
	v.add_child(UI.label(str(s.get("name", "デート")), 16, UI.GOLD, "bold"))
	v.add_child(UI.label(Cast.full_name(hid), 28, Color.WHITE, "bold"))
	v.add_child(UI.wrap_label(str(lines[1]) if lines.size() > 1 else "", 18, Color(1, 1, 1, 0.92), "medium"))
	v.add_child(UI.label("タップして閉じる", 12, Color(1, 1, 1, 0.55), "medium"))
	layer.add_child(v)
	add_child(layer)
	UI.fade_in(layer, 0.25)
	layer.gui_input.connect(func(e: InputEvent) -> void:
		if UI.is_primary_tap(e):
			layer.queue_free())

func _collection_stats() -> Dictionary:
	var cg_ids := _all_cgs()
	var cg_total := cg_ids.size()
	var cg_got := 0
	for id: String in cg_ids:
		if host.save.cg_unlocked(id):
			cg_got += 1
	var end_rows := _all_endings()
	var end_total := end_rows.size()
	var end_got := 0
	for e: Array in end_rows:
		if host.save.ending_seen(str(e[0])):
			end_got += 1
	var spots: Array = game.date_spots()
	var date_total: int = Cast.HEROINES.size() * spots.size()
	var date_got := 0
	for hid: String in Cast.HEROINES:
		for s: Dictionary in spots:
			if game.date_memory_unlocked(hid, str(s.get("id", ""))):
				date_got += 1
	var total := cg_total + end_total + date_total
	var after_total: int = Cast.HEROINES.size()
	var after_got := 0
	for hid2: String in Cast.HEROINES:
		if host.save.is_read("__after_%s" % hid2, 0):
			after_got += 1
	total += after_total
	var got := cg_got + end_got + date_got + after_got
	return {"cg_total": cg_total, "cg_got": cg_got, "end_total": end_total, "end_got": end_got,
		"date_total": date_total, "date_got": date_got, "after_total": after_total, "after_got": after_got,
		"total": total, "got": got,
		"pct": int(round(100.0 * got / maxf(1.0, float(total))))}

func _heroine_collection(hid: String) -> Dictionary:
	var got := 0
	var missing: Array = []
	var spots: Array = game.date_spots()
	for suffix: String in ["r", "f", "d"]:
		if host.save.cg_unlocked("cg_%s_%s" % [hid, suffix]):
			got += 1
		else:
			missing.append("CG")
	for suffix2: String in ["true", "r", "f", "open"]:
		if host.save.ending_seen("%s_end_%s" % [hid, suffix2]):
			got += 1
		else:
			missing.append("END")
	for s: Dictionary in spots:
		if game.date_memory_unlocked(hid, str(s.get("id", ""))):
			got += 1
		else:
			missing.append("デート")
	if host.save.is_read("__after_%s" % hid, 0):
		got += 1
	else:
		missing.append("After")
	return {"got": got, "total": 11, "missing": missing}

func _collection_tab(b: VBoxContainer) -> void:
	var st := _collection_stats()
	var content := UI.vbox(10)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(UI.VIOLET, 0.1), 20, Color(UI.VIOLET, 0.3), 1, false, Vector4(16, 12, 16, 14)))
	var v := UI.vbox(6)
	p.add_child(v)
	var top := UI.hbox(10)
	top.add_child(UI.label("全体回収率", 17, UI.INK, "bold"))
	top.add_child(UI.spacer(0, 0, true))
	top.add_child(UI.title_label("%d%%" % int(st.pct), 38, UI.GOLD.darkened(0.08)))
	v.add_child(top)
	v.add_child(UI.bar(float(st.got), float(st.total), UI.GOLD, 12))
	v.add_child(UI.label("CG %d/%d　エンド %d/%d　デート %d/%d　After %d/%d" % [
		int(st.cg_got), int(st.cg_total), int(st.end_got), int(st.end_total), int(st.date_got), int(st.date_total),
		int(st.after_got), int(st.after_total)],
		12, UI.INK_SOFT, "medium"))
	content.add_child(p)
	var quick := UI.hbox(8)
	var qcg := UI.soft_button("未回収CGを見る", 12, Vector2(0, 38), UI.VIOLET)
	qcg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qcg.pressed.connect(func() -> void:
		tab = 0
		missing_only = true
		filter = "all"
		refresh_content())
	quick.add_child(qcg)
	var qend := UI.soft_button("未回収ENDを見る", 12, Vector2(0, 38), UI.CORAL)
	qend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qend.pressed.connect(func() -> void:
		tab = 1
		missing_only = true
		filter = "all"
		refresh_content())
	quick.add_child(qend)
	var qafter := UI.soft_button("After Storyを見る（TRUE ENDで解放）", 12, Vector2(0, 38), UI.GOLD)
	qafter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qafter.pressed.connect(func() -> void:
		tab = 3
		missing_only = false
		filter = "all"
		refresh_content())
	content.add_child(qafter)
	content.add_child(quick)
	content.add_child(UI.label("次に狙う3人", 17, UI.INK, "bold"))
	var rows: Array = []
	for hid: String in Cast.HEROINES:
		rows.append([hid, _heroine_collection(hid)])
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		var ga := int((a[1] as Dictionary).got)
		var gb := int((b[1] as Dictionary).got)
		if ga == gb:
			return game.bond(str(a[0])) > game.bond(str(b[0]))
		return ga > gb)
	var targets: Array = []
	for row: Array in rows:
		if int((row[1] as Dictionary).got) < int((row[1] as Dictionary).total) and targets.size() < 3:
			targets.append(row)
	if targets.is_empty():
		content.add_child(UI.wrap_label("全員コンプリート。すべての思い出が手元にあります。", 14, UI.GOLD.darkened(0.15), "bold"))
	else:
		for row: Array in targets:
			content.add_child(_collection_target(str(row[0]), row[1] as Dictionary))
	content.add_child(UI.hsep())
	content.add_child(UI.label("人物別の回収状況", 17, UI.INK, "bold"))
	for row: Array in rows:
		content.add_child(_collection_person(str(row[0]), row[1] as Dictionary))
	b.add_child(UI.scroll(content))

func _collection_target(hid: String, st: Dictionary) -> Control:
	var col: Color = Cast.color_of(hid)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.94), 16, Color(col, 0.3), 1, false, Vector4(12, 8, 12, 8)))
	var h := UI.hbox(10)
	h.add_child(UI.face(hid, 38, col))
	var v := UI.vbox(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label(Cast.display_name(hid), 15, UI.INK, "bold"))
	var miss: Array = st.missing
	v.add_child(UI.label("あと%d件　%s" % [int(st.total) - int(st.got), "・".join(miss.slice(0, 5))], 11, UI.INK_SOFT, "medium"))
	h.add_child(v)
	h.add_child(UI.chip("%d/%d" % [int(st.got), int(st.total)], col, 11))
	p.add_child(h)
	return p

func _collection_person(hid: String, st: Dictionary) -> Control:
	var col: Color = Cast.color_of(hid)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.9), 14, Color(col, 0.2), 1, false, Vector4(10, 6, 10, 6)))
	var h := UI.hbox(8)
	h.add_child(UI.face(hid, 30, col))
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label(Cast.display_name(hid), 13, UI.INK, "bold"))
	v.add_child(UI.bar(float(st.got), float(st.total), col, 6))
	h.add_child(v)
	h.add_child(UI.label("%d/%d" % [int(st.got), int(st.total)], 11, UI.INK_SOFT, "bold"))
	p.add_child(h)
	return p

func _ev_title(eid: String) -> String:
	var ev: Dictionary = game.story.get(eid, {})
	for op: Array in ev.get("ops", []):
		if str(op[0]) == "title":
			return str(op[1])
	return eid

func _after_section(list: VBoxContainer) -> void:
	var read_n := 0
	for hid: String in Cast.HEROINES:
		if host.save.is_read("__after_%s" % hid, 0):
			read_n += 1
	list.add_child(UI.label("After Story", 19, UI.GOLD.darkened(0.12), "bold"))
	list.add_child(UI.wrap_label("TRUE ENDを迎えた相手の、一年後の短編。全16話。既読 %d / 16" % read_n, 13, UI.INK_SOFT, "medium"))
	var g := UI.grid(1 if portrait else 2, 8, 8)
	for hid2: String in Cast.HEROINES:
		var unlocked: bool = host.save.ending_seen("%s_end_true" % hid2)
		var read: bool = host.save.is_read("__after_%s" % hid2, 0)
		var col: Color = Cast.color_of(hid2)
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(col, 0.1) if unlocked else Color(0.95, 0.96, 0.98), 14,
			Color(col, 0.35) if unlocked else Color(0, 0, 0, 0.05), 1, false, Vector4(10, 6, 10, 6)))
		var h := UI.hbox(9)
		h.add_child(UI.face(hid2, 34, col))
		var v := UI.vbox(1)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UI.label(Cast.display_name(hid2), 14, UI.INK if unlocked else UI.INK_FAINT, "bold"))
		v.add_child(UI.label("既読" if read else ("未読" if unlocked else "TRUE ENDで解放"), 10,
			UI.GOLD.darkened(0.1) if read else UI.INK_FAINT, "medium"))
		h.add_child(v)
		if unlocked:
			var b := UI.soft_button("再読" if read else "読む", 11, Vector2(58, 30), col)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var hh := hid2
			b.pressed.connect(func() -> void: _play_after(hh))
			h.add_child(b)
		else:
			h.add_child(UI.chip("LOCK", UI.INK_FAINT, 9))
		p.add_child(h)
		g.add_child(p)
	list.add_child(g)
	list.add_child(UI.hsep())

func _play_after(hid: String) -> void:
	host.sfx("confirm")
	closed.emit()
	queue_free()
	host.play_after_story(hid, {}, true)

func _replay_tab(b: VBoxContainer) -> void:
	var read: Array = host.save.read_events()
	var list := UI.vbox(8)
	_after_section(list)
	for hid: String in ["com"] + Array(Cast.HEROINES):
		var items: Array = []
		for eid: String in game.story.keys():
			if eid.begins_with(hid + "_") and read.has(eid) and not eid.contains("_msg"):
				items.append(eid)
		if items.is_empty():
			continue
		items.sort()
		list.add_child(UI.label("共通" if hid == "com" else Cast.full_name(hid), 17, Cast.color_of(hid) if hid != "com" else UI.SEA, "bold"))
		var g := UI.grid(1 if portrait else 2, 8, 8)
		for eid: String in items:
			var bt := UI.soft_button(_ev_title(eid), 15, Vector2(0, 44), accent)
			bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
			bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bt.clip_text = true
			var e := eid
			bt.pressed.connect(func() -> void: _replay(e))
			g.add_child(bt)
		list.add_child(g)
	if list.get_child_count() == 0:
		list.add_child(UI.label("まだ回想できる物語がありません。", 16, UI.INK_FAINT, "medium"))
	b.add_child(UI.scroll(list))

func _replay(eid: String) -> void:
	host.sfx("confirm")
	closed.emit()
	queue_free()
	await host.play_event(eid, true)
	host.show_title()
