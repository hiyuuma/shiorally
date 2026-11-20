extends "res://scripts/ui/overlay_base.gd"
## セーブ・ロード。args.mode = save / load。

var mode := "save"

func _init() -> void:
	title_text = "セーブ"
	accent = UI.SEA

func setup(h: Node, a: Dictionary) -> void:
	super.setup(h, a)
	mode = str(a.get("mode", "save"))
	title_text = "セーブ" if mode == "save" else "ロード"
	subtitle_text = "自動セーブは毎朝更新" if mode == "save" else "続きから再開する"
	accent = UI.SEA if mode == "save" else UI.MINT

func _build_content(b: VBoxContainer) -> void:
	var g := UI.grid(1 if portrait else 2, 14, 12)
	for sid: String in host.save.SLOT_IDS:
		g.add_child(_slot_card(sid))
	b.add_child(UI.scroll(g))

func _fmt_time(sec: int) -> String:
	return "%d:%02d" % [sec / 3600, (sec / 60) % 60]

func _slot_card(sid: String) -> Control:
	var s: Dictionary = host.save.slot_summary(sid)
	var empty := s.is_empty()
	var locked := (mode == "save" and sid == "auto") or (mode == "load" and empty)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 96)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.disabled = locked
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pad := Vector4(16, 10, 16, 10)
	btn.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.95), 20, Color(accent, 0.25), 2, false, pad))
	btn.add_theme_stylebox_override("hover", UI.box(Color(accent.lightened(0.85), 1), 20, accent, 2, true, pad))
	btn.add_theme_stylebox_override("pressed", UI.box(Color(accent.lightened(0.7), 1), 20, accent, 2, false, pad))
	btn.add_theme_stylebox_override("disabled", UI.box(Color(0.95, 0.96, 0.98, 0.85), 20, Color(0, 0, 0, 0.05), 1, false, pad))
	btn.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 20, UI.GOLD, 2, false))
	var h := UI.hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 16
	h.offset_right = -16
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(h)
	var no := UI.title_label("AUTO" if sid == "auto" else "No.%s" % sid, 22, accent if not empty else UI.INK_FAINT)
	no.custom_minimum_size = Vector2(92, 0)
	no.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(no)
	var v := UI.vbox(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if empty:
		v.add_child(UI.label("— 空きスロット —", 17, UI.INK_FAINT, "medium"))
	else:
		v.add_child(UI.label(str(s.get("label", "")), 20, UI.INK, "bold"))
		v.add_child(UI.label("%s　部の雰囲気 %d" % [str(s.get("route", "")), int(s.get("team", 0))], 14, UI.INK_SOFT, "medium"))
		var dt := Time.get_datetime_dict_from_unix_time(int(s.get("saved_at", 0)) + 9 * 3600)
		v.add_child(UI.label("保存 %d/%02d/%02d %02d:%02d　プレイ %s" % [dt.year, dt.month, dt.day, dt.hour, dt.minute, _fmt_time(int(s.get("playtime", 0)))], 13, UI.INK_FAINT, "medium"))
	h.add_child(v)
	if sid == "auto" and mode == "save":
		h.add_child(UI.label("自動専用", 13, UI.INK_FAINT, "bold"))
	btn.pressed.connect(func() -> void: _on_slot(sid, empty))
	return btn

func _on_slot(sid: String, empty: bool) -> void:
	host.sfx("confirm")
	if mode == "save":
		if not empty:
			var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "上書きセーブ", "body": "No.%s に上書きしますか？" % sid, "options": ["上書きする", "やめる"]})
			var r: int = await dlg.chosen
			if r != 0:
				return
		if host.save_game(sid):
			host.toast("No.%s にセーブしました" % sid, UI.SEA_DEEP)
		else:
			host.toast("セーブに失敗しました", UI.CORAL)
		refresh_content()
	else:
		var dlg2: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "ロード", "body": "%s のデータを読み込みますか？\n現在の進行は失われます。" % ("自動セーブ" if sid == "auto" else "No." + sid), "options": ["ロードする", "やめる"]})
		var r2: int = await dlg2.chosen
		if r2 == 0:
			closed.emit()
			host.load_game(sid)
