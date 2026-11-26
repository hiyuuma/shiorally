extends "res://scripts/ui/overlay_base.gd"
## セーブ・ロード。args.mode = save / load。スロットとセーブコードを切り替える。

var mode := "save"
var tab := 0
var _code_edit: TextEdit
var _import_edit: TextEdit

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
	b.add_child(tabs(["スロット", "セーブコード"], tab, func(i: int) -> void:
		tab = i
		refresh_content(), accent))
	if tab == 0:
		_slots_tab(b)
	else:
		_code_tab(b)

func _slots_tab(b: VBoxContainer) -> void:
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
	if not empty:
		var hid := str(s.get("heroine", ""))
		if hid != "":
			h.add_child(UI.face(hid, 42, Cast.color_of(hid)))
	var v := UI.vbox(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if empty:
		v.add_child(UI.label("— 空きスロット —", 17, UI.INK_FAINT, "medium"))
	else:
		v.add_child(UI.label(str(s.get("label", "")), 20, UI.INK, "bold"))
		var route_txt := str(s.get("route", ""))
		if route_txt == "":
			route_txt = "ルート未選択"
		v.add_child(UI.label("%s　部の雰囲気 %d" % [route_txt, int(s.get("team", 0))], 14, UI.INK_SOFT, "medium"))
		var dt := Time.get_datetime_dict_from_unix_time(int(s.get("saved_at", 0)) + 9 * 3600)
		v.add_child(UI.label("保存 %d/%02d/%02d %02d:%02d　プレイ %s" % [dt.year, dt.month, dt.day, dt.hour, dt.minute, _fmt_time(int(s.get("playtime", 0)))], 13, UI.INK_FAINT, "medium"))
	h.add_child(v)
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

# ================================================================ セーブコード
func _code_tab(b: VBoxContainer) -> void:
	var content := UI.vbox(10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(UI.wrap_label("一年分のセーブデータを1本のコードにまとめます。機種変更やブラウザのデータ消去に備えて、メモアプリなどに保存してください。", 13, UI.INK_SOFT, "medium"))
	var has_save: bool = host.save.has_any_save()
	var export_btn := UI.button("セーブコードを発行", accent, 17, Vector2(0, 48), 24)
	export_btn.disabled = not has_save
	export_btn.pressed.connect(_make_code)
	content.add_child(export_btn)
	_code_edit = _code_box(false)
	_code_edit.custom_minimum_size = Vector2(0, 104)
	content.add_child(_code_edit)
	var row := UI.hbox(8)
	var copy_btn := UI.soft_button("コピー", 14, Vector2(100, 40), accent, 20)
	copy_btn.pressed.connect(_copy_code)
	row.add_child(copy_btn)
	if OS.has_feature("web"):
		var share_btn := UI.soft_button("共有", 14, Vector2(0, 40), UI.CORAL, 20)
		share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		share_btn.pressed.connect(_share_code)
		row.add_child(share_btn)
		var file_btn := UI.soft_button("ファイル保存", 14, Vector2(0, 40), UI.SEA, 20)
		file_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		file_btn.pressed.connect(_save_code_file)
		row.add_child(file_btn)
	content.add_child(row)
	content.add_child(UI.wrap_label("共有シート対応端末では共有、非対応ではコピーされます。長いコードのため、コピーできない場合は全文を選択してください。", 11, UI.INK_FAINT, "medium"))
	content.add_child(UI.hsep())
	content.add_child(UI.label("セーブコードを読み込む", 17, UI.INK, "bold"))
	content.add_child(UI.wrap_label("貼り付けて「読み込む」を押すと、現在のセーブデータを置き換えます。", 12, UI.INK_SOFT, "medium"))
	_import_edit = _code_box(true)
	_import_edit.custom_minimum_size = Vector2(0, 104)
	_import_edit.placeholder_text = "SMG1: から始まるコードを貼り付け"
	content.add_child(_import_edit)
	var import_btn := UI.button("このコードを読み込む", UI.CORAL, 17, Vector2(0, 48), 24)
	import_btn.pressed.connect(_import_code)
	content.add_child(import_btn)
	b.add_child(UI.scroll(content))

func _code_box(editable: bool) -> TextEdit:
	var te := TextEdit.new()
	te.editable = editable
	te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	te.custom_minimum_size = Vector2(0, 104)
	te.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	te.add_theme_font_size_override("font_size", 12)
	te.add_theme_color_override("font_color", UI.INK)
	te.add_theme_color_override("font_readonly_color", UI.INK)
	te.add_theme_color_override("font_placeholder_color", UI.INK_FAINT)
	te.add_theme_color_override("caret_color", accent)
	te.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.96), 14, Color(accent, 0.25), 1, false, Vector4(10, 8, 10, 8)))
	te.add_theme_stylebox_override("focus", UI.box(Color(1, 1, 1, 0.99), 14, accent, 2, false, Vector4(10, 8, 10, 8)))
	te.add_theme_stylebox_override("read_only", UI.box(Color(0.98, 0.99, 1.0, 0.98), 14, Color(accent, 0.22), 1, false, Vector4(10, 8, 10, 8)))
	te.add_theme_stylebox_override("read_only_focus", UI.box(Color(1, 1, 1, 0.99), 14, accent, 2, false, Vector4(10, 8, 10, 8)))
	return te

func _make_code() -> void:
	if not host.save.has_any_save():
		host.toast("セーブデータがありません", UI.CORAL)
		return
	host.sfx("confirm")
	_code_edit.text = host.save.export_code()
	host.toast("セーブコードを発行しました", accent)

func _copy_code() -> void:
	if _code_edit == null or _code_edit.text.strip_edges() == "":
		host.toast("先にセーブコードを発行してください", UI.CORAL)
		return
	if OS.has_feature("web"):
		var js := "window.smgCopyText ? window.smgCopyText(%s) : false" % JSON.stringify(_code_edit.text)
		JavaScriptBridge.eval(js, true)
		host.toast("セーブコードをコピーしました", accent)
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(_code_edit.text)
		host.toast("セーブコードをコピーしました", accent)
	else:
		_code_edit.select_all()
		host.toast("全文を選択しました。長押しでコピーしてください", UI.CORAL)

func _share_code() -> void:
	if _code_edit == null or _code_edit.text.strip_edges() == "":
		host.toast("先にセーブコードを発行してください", UI.CORAL)
		return
	if not OS.has_feature("web"):
		host.toast("共有はWeb版で利用できます", UI.CORAL)
		return
	var js := "window.smgShareText ? window.smgShareText(%s) : false" % JSON.stringify(_code_edit.text)
	JavaScriptBridge.eval(js, true)
	host.toast("共有シートを開きました（非対応の場合はコピーされます）", accent)

func _save_code_file() -> void:
	if _code_edit == null or _code_edit.text.strip_edges() == "":
		host.toast("先にセーブコードを発行してください", UI.CORAL)
		return
	if not OS.has_feature("web"):
		host.toast("ファイル保存はWeb版で利用できます", UI.CORAL)
		return
	var js := "window.smgDownloadText ? window.smgDownloadText(%s, %s) : false" % [
		JSON.stringify(_code_edit.text), JSON.stringify("smash-girls-save.txt")]
	JavaScriptBridge.eval(js, true)
	host.toast("セーブコードをファイルに保存しました", accent)

func _import_code() -> void:
	var code := ""
	if _import_edit != null:
		code = _import_edit.text.strip_edges()
	if code == "":
		host.toast("セーブコードを貼り付けてください", UI.CORAL)
		return
	var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "セーブコードを読み込む", "body": "現在のセーブデータを置き換えます。\nこの操作は取り消せません。", "options": ["読み込む", "やめる"]})
	var r: int = await dlg.chosen
	if r != 0:
		return
	var res: Dictionary = host.save.import_code(code)
	if not bool(res.get("ok", false)):
		host.toast("読み込めませんでした：%s" % str(res.get("error", "コードが不正です")), UI.CORAL)
		return
	host.sfx("confirm")
	host.toast("セーブデータを復元しました", UI.MINT)
	tab = 0
	refresh_content()
