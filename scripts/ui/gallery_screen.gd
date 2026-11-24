extends "res://scripts/ui/overlay_base.gd"
## ギャラリー：CG・エンディング・回想。

var tab := 0
var filter := "all"

func _init() -> void:
	title_text = "ギャラリー"
	subtitle_text = "思い出を振り返る"
	accent = UI.VIOLET

func _build_content(b: VBoxContainer) -> void:
	b.add_child(tabs(["CG", "エンディング", "回想"], tab, func(i: int) -> void:
		tab = i
		refresh_content(), accent))
	match tab:
		0:
			_cg_tab(b)
		1:
			_end_tab(b)
		2:
			_replay_tab(b)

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

func _cg_tab(b: VBoxContainer) -> void:
	b.add_child(_filter_row())
	var cgs := _all_cgs()
	var n := 0
	for id: String in cgs:
		if host.save.cg_unlocked(id) and _matches_filter(id):
			n += 1
	var total := 0
	for id2: String in cgs:
		if _matches_filter(id2):
			total += 1
	b.add_child(UI.label("解放 %d / %d" % [n, total], 15, UI.INK_SOFT, "bold"))
	var g := UI.grid(2 if portrait else 3, 14, 14)
	for id: String in cgs:
		if not _matches_filter(id):
			continue
		var on: bool = host.save.cg_unlocked(id)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(0.9, 0.92, 0.96), 16, Color.WHITE, 3, true, Vector4(0, 0, 0, 0)))
		p.custom_minimum_size = Vector2(0, 170 if not portrait else 150)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.clip_contents = true
		if on:
			var img := UI.image("res://assets/cg/%s.webp" % id)
			p.add_child(img)
			p.mouse_filter = Control.MOUSE_FILTER_STOP
			p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var cid := id
			p.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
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
		if e is InputEventMouseButton and e.pressed:
			layer.queue_free())

func _end_tab(b: VBoxContainer) -> void:
	b.add_child(_filter_row())
	var g := UI.grid(1 if portrait else 2, 12, 10)
	for e: Array in _all_endings():
		if not _matches_filter(str(e[0])):
			continue
		var seen: bool = host.save.ending_seen(str(e[0]))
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

func _ev_title(eid: String) -> String:
	var ev: Dictionary = game.story.get(eid, {})
	for op: Array in ev.get("ops", []):
		if str(op[0]) == "title":
			return str(op[1])
	return eid

func _replay_tab(b: VBoxContainer) -> void:
	var read: Array = host.save.read_events()
	var list := UI.vbox(8)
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
