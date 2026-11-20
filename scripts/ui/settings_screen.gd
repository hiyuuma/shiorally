extends "res://scripts/ui/overlay_base.gd"
## 設定。音量は TuningStore、文章関連は SaveStore に保存。

func _init() -> void:
	title_text = "設定"
	subtitle_text = "音量と文章の表示"
	accent = UI.INK_SOFT

func _build_content(b: VBoxContainer) -> void:
	var g := UI.grid(1 if portrait else 2, 30, 14)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := UI.vbox(12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(UI.label("サウンド", 18, UI.INK, "bold"))
	for it: Array in [["全体", "audio.master.volume_db", -30.0], ["BGM", "audio.music.volume_db", -40.0], ["効果音", "audio.sfx.volume_db", -40.0], ["操作音", "audio.ui.volume_db", -40.0]]:
		left.add_child(_slider(str(it[0]), float(it[2]), 0.0, 1.0, float(TuningStore.get_value(str(it[1]), 0.0)), func(v: float) -> void: TuningStore.set_value(str(it[1]), v), func(v: float) -> String: return "%d%%" % int(round((v - float(it[2])) / -float(it[2]) * 100.0))))
	left.add_child(_toggle("ミュート", bool(TuningStore.get_value("audio.master.muted", false)), func(on: bool) -> void: TuningStore.set_value("audio.master.muted", on)))
	g.add_child(left)
	var right := UI.vbox(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(UI.label("文章", 18, UI.INK, "bold"))
	right.add_child(_slider("文字の速さ", 0.4, 3.0, 0.1, float(host.save.setting("text_speed", 1.0)), func(v: float) -> void: host.save.set_setting("text_speed", v), func(v: float) -> String: return "×%.1f" % v))
	right.add_child(_slider("オートの待ち時間", 0.4, 2.5, 0.1, float(host.save.setting("auto_wait", 1.0)), func(v: float) -> void: host.save.set_setting("auto_wait", v), func(v: float) -> String: return "×%.1f" % v))
	right.add_child(_slider("ウィンドウの濃さ", 0.4, 1.0, 0.02, float(host.save.setting("window_alpha", 0.86)), func(v: float) -> void: host.save.set_setting("window_alpha", v), func(v: float) -> String: return "%d%%" % int(v * 100)))
	right.add_child(_toggle("未読の文章もスキップする", bool(host.save.setting("skip_unread", false)), func(on: bool) -> void: host.save.set_setting("skip_unread", on)))
	right.add_child(_toggle("画面の揺れ・フラッシュを控えめに", bool(TuningStore.get_value("ui.reduced_motion", false)), func(on: bool) -> void: TuningStore.set_value("ui.reduced_motion", on)))
	g.add_child(right)
	b.add_child(UI.scroll(g))
	var keys := UI.wrap_label("操作：クリック／Enter／Space で進む・右クリック／H でウィンドウ非表示・ホイール上／L でログ・Ctrl 押しっぱなしで既読スキップ・A でオート", 14, UI.INK_FAINT, "medium")
	b.add_child(keys)

func _slider(label: String, mn: float, mx: float, step: float, val: float, cb: Callable, fmt: Callable) -> Control:
	var h := UI.hbox(12)
	var l := UI.label(label, 16, UI.INK_SOFT, "medium")
	l.custom_minimum_size = Vector2(150, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step if step < 1.0 or mx - mn > 2.0 else 1.0
	if mx == 1.0 and mn < -1.0:
		s.max_value = 0.0
		s.step = 1.0
	s.value = val
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, 32)
	s.add_theme_stylebox_override("slider", UI.box(Color(0.12, 0.2, 0.4, 0.12), 6, Color(0, 0, 0, 0), 0, false, Vector4(0, 4, 0, 4)))
	s.add_theme_stylebox_override("grabber_area", UI.box(UI.SEA, 6, Color(0, 0, 0, 0), 0, false, Vector4(0, 4, 0, 4)))
	s.add_theme_stylebox_override("grabber_area_highlight", UI.box(UI.SEA.lightened(0.1), 6, Color(0, 0, 0, 0), 0, false, Vector4(0, 4, 0, 4)))
	h.add_child(s)
	var v := UI.label(str(fmt.call(val)), 15, UI.INK, "bold")
	v.custom_minimum_size = Vector2(58, 0)
	h.add_child(v)
	s.value_changed.connect(func(x: float) -> void:
		cb.call(x)
		v.text = str(fmt.call(x)))
	s.drag_ended.connect(func(_c: bool) -> void: host.sfx("confirm"))
	return h

func _toggle(label: String, on: bool, cb: Callable) -> Control:
	var c := CheckButton.new()
	c.text = label
	c.button_pressed = on
	c.add_theme_font_size_override("font_size", 16)
	c.add_theme_color_override("font_color", UI.INK_SOFT)
	c.add_theme_color_override("font_pressed_color", UI.INK)
	c.add_theme_color_override("font_hover_color", UI.INK)
	c.add_theme_color_override("font_hover_pressed_color", UI.INK)
	c.toggled.connect(func(x: bool) -> void:
		host.sfx("confirm")
		cb.call(x))
	return c
