extends Control
## ノベル会話の再生画面。config/story.json の1イベントを実行する。

const Cast = preload("res://scripts/data/cast.gd")
const UI = preload("res://scripts/ui/ui_kit.gd")

signal finished

const POS_X := {"left": 0.25, "center": 0.5, "right": 0.75}

var host: Node
var game: Node
var event_id := ""
var ops: Array = []
var labels: Dictionary = {}
var pc := 0
var replay := false

var root: Control
var bg_a: TextureRect
var bg_b: TextureRect
var cg_bg: TextureRect
var cg_rect: TextureRect
var sprite_layer: Control
var sprites: Dictionary = {}      # id -> TextureRect
var sprite_state: Dictionary = {} # id -> {expr, pos}
var outfits: Dictionary = {}
var ui_layer: Control
var window: PanelContainer
var name_plate: PanelContainer
var name_label: Label
var name_face_holder: Control
var text_label: RichTextLabel
var next_mark: Label
var menu_row: HBoxContainer
var auto_btn: Button
var skip_btn: Button
var choice_layer: Control
var title_layer: Control
var title_main: Label
var title_sub: Label
var title_line: ColorRect
var flash_rect: ColorRect
var toast_box: VBoxContainer
var log_panel: Control
var vignette: ColorRect
var cg_top: ColorRect
var cg_bottom: ColorRect

var _typing := false
var _type_total := 0
var _shown_text := ""
var _char_accum := 0.0
var _pause_left := 0.0
var _waiting := false
var _auto := false
var _skip := false
var _hidden := false
var _running := false
var _history: Array = []
var _log_search := ""
var _log_list: VBoxContainer
var _log_count: Label
var _auto_timer := 0.0
var _speaker := ""
var _cur_read := false
var _portrait := false
var _ctrl_skip := false
var _choice_buttons: Array = []
var _expr_overlays: Dictionary = {}
var _expr_tweens: Dictionary = {}
var _cg_active := false
var _last_touch_msec := -10000

signal _advanced
signal _chosen(idx: int)

func setup(h: Node, eid: String, is_replay: bool = false) -> void:
	host = h
	game = h.game
	event_id = eid
	replay = is_replay

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_portrait = UI.portrait(self)
	_build()
	resized.connect(_on_resized)
	_run.call_deferred()

func _on_resized() -> void:
	var p := UI.portrait(self)
	_layout_window()
	for id: String in sprites.keys():
		_place_sprite(id, false)
	if p != _portrait:
		_portrait = p
		_layout_window()
		for id: String in sprites.keys():
			_place_sprite(id, false)

# ================================================================ 構築
func _build() -> void:
	root = Control.new()
	UI.full(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var base := ColorRect.new()
	base.color = Color("0b1222")
	UI.full(base)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(base)
	bg_a = _make_full_rect()
	bg_b = _make_full_rect()
	bg_b.modulate.a = 0.0
	sprite_layer = Control.new()
	UI.full(sprite_layer)
	sprite_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sprite_layer)
	cg_bg = _make_full_rect()
	cg_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cg_bg.modulate = Color(0.55, 0.6, 0.7, 0.0)
	var cg_sh := Shader.new()
	cg_sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * 9.0;
	vec4 c = texture(TEXTURE, UV) * 0.2;
	c += texture(TEXTURE, UV + vec2(px.x, 0.0)) * 0.1;
	c += texture(TEXTURE, UV - vec2(px.x, 0.0)) * 0.1;
	c += texture(TEXTURE, UV + vec2(0.0, px.y)) * 0.1;
	c += texture(TEXTURE, UV - vec2(0.0, px.y)) * 0.1;
	c += texture(TEXTURE, UV + px) * 0.075;
	c += texture(TEXTURE, UV - px) * 0.075;
	c += texture(TEXTURE, UV + vec2(px.x, -px.y)) * 0.075;
	c += texture(TEXTURE, UV + vec2(-px.x, px.y)) * 0.075;
	COLOR = vec4(c.rgb * 0.55, 1.0);
}
"""
	var cg_mat := ShaderMaterial.new()
	cg_mat.shader = cg_sh
	cg_bg.material = cg_mat
	cg_rect = _make_full_rect()
	cg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cg_rect.modulate.a = 0.0
	vignette = _make_vignette()
	root.add_child(vignette)
	ui_layer = Control.new()
	UI.full(ui_layer)
	ui_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ui_layer)
	cg_top = _make_cg_bar(true)
	cg_bottom = _make_cg_bar(false)
	ui_layer.add_child(cg_top)
	ui_layer.add_child(cg_bottom)
	# 下部のグラデーション
	var grad := UI.gradient_rect(Color(0.02, 0.04, 0.1, 0.0), Color(0.02, 0.04, 0.1, 0.62))
	grad.anchor_top = 0.55
	grad.anchor_right = 1.0
	grad.anchor_bottom = 1.0
	ui_layer.add_child(grad)
	# メッセージウィンドウ
	window = PanelContainer.new()
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(window)
	var wv := UI.vbox(6)
	wv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(wv)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = false
	text_label.fit_content = false
	text_label.scroll_active = false
	text_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.add_theme_font_override("normal_font", UI.medium_font())
	text_label.add_theme_constant_override("line_separation", 8)
	text_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	text_label.add_theme_constant_override("shadow_offset_y", 2)
	text_label.add_theme_constant_override("shadow_offset_x", 0)
	wv.add_child(text_label)
	menu_row = UI.hbox(8)
	menu_row.alignment = BoxContainer.ALIGNMENT_END
	menu_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wv.add_child(menu_row)
	var log_btn := UI.ghost_button("ログ")
	log_btn.pressed.connect(_show_log)
	auto_btn = UI.ghost_button("オート")
	auto_btn.toggle_mode = true
	auto_btn.toggled.connect(_on_auto)
	skip_btn = UI.ghost_button("スキップ")
	skip_btn.toggle_mode = true
	skip_btn.toggled.connect(_on_skip)
	var hide_btn := UI.ghost_button("非表示")
	hide_btn.pressed.connect(_toggle_hide)
	for b: Button in [log_btn, auto_btn, skip_btn, hide_btn]:
		b.focus_mode = Control.FOCUS_NONE
		menu_row.add_child(b)
	next_mark = UI.label("▼", 18, UI.GOLD)
	next_mark.visible = false
	ui_layer.add_child(next_mark)
	# 名前欄（顔アイコン＋名前）
	name_plate = PanelContainer.new()
	name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(name_plate)
	var nh := UI.hbox(10)
	nh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_plate.add_child(nh)
	name_face_holder = Control.new()
	name_face_holder.custom_minimum_size = Vector2(40, 40)
	name_face_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nh.add_child(name_face_holder)
	name_label = UI.label("", 24, Color.WHITE, "display")
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nh.add_child(name_label)
	choice_layer = Control.new()
	UI.full(choice_layer)
	choice_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(choice_layer)
	toast_box = UI.vbox(6)
	toast_box.offset_left = 20
	toast_box.offset_top = 18
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	UI.full(flash_rect)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)
	_build_title_layer()
	window.visible = false
	name_plate.visible = false
	_layout_window()

func _build_title_layer() -> void:
	title_layer = Control.new()
	UI.full(title_layer)
	title_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_layer.modulate.a = 0.0
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.12, 0.72)
	UI.full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_layer.add_child(dim)
	var v := UI.vbox(14)
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	# タイトルカードは表示専用。透明になった後も入力を受けると、
	# 真下の選択肢ボタンを遮ってしまうため、VBox と子要素をすべて IGNORE にする。
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_layer.add_child(v)
	var cap := UI.label("EPISODE", 16, Color(1, 1, 1, 0.6), "bold")
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cap)
	title_sub = UI.label("", 18, Color(1, 1, 1, 0.72), "bold")
	title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title_sub)
	title_main = UI.shadowed(UI.title_label("", 40, Color.WHITE))
	title_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_main.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	title_main.custom_minimum_size = Vector2(minf(UI.vsize(self).x - 48.0, 720.0), 0)
	title_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title_main)
	title_line = ColorRect.new()
	title_line.color = UI.GOLD
	title_line.custom_minimum_size = Vector2(0, 3)
	title_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title_line)
	root.add_child(title_layer)
	title_layer.visible = false

func _make_full_rect() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UI.full(t)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(t)
	return t

func _make_vignette() -> ColorRect:
	var v := ColorRect.new()
	v.color = Color.WHITE
	UI.full(v)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float strength = 0.24;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = smoothstep(0.55, 1.25, d) * strength;
	COLOR = vec4(0.02, 0.03, 0.07, a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	v.material = mat
	return v

func _make_cg_bar(top: bool) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.01, 0.02, 0.05, 0.94)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.anchor_left = 0.0
	r.anchor_right = 1.0
	if top:
		r.anchor_top = 0.0
		r.anchor_bottom = 0.0
		r.offset_top = 0.0
		r.offset_bottom = 0.0
	else:
		r.anchor_top = 1.0
		r.anchor_bottom = 1.0
		r.offset_top = 0.0
		r.offset_bottom = 0.0
	r.visible = false
	return r

func _layout_window() -> void:
	var vs := UI.vsize(self)
	var portrait := UI.portrait(self)
	var fs := 25 if not portrait else 23
	text_label.add_theme_font_size_override("normal_font_size", fs)
	if portrait:
		window.anchor_left = 0.0
		window.anchor_right = 1.0
		window.anchor_top = 1.0
		window.anchor_bottom = 1.0
		window.offset_left = 18
		window.offset_right = -18
		window.offset_top = -vs.y * 0.27
		window.offset_bottom = -24
	else:
		window.anchor_left = 0.5
		window.anchor_right = 0.5
		window.anchor_top = 1.0
		window.anchor_bottom = 1.0
		var w := minf(vs.x - 80, 1180)
		window.offset_left = -w / 2.0
		window.offset_right = w / 2.0
		window.offset_top = -214
		window.offset_bottom = -18
	name_plate.anchor_left = window.anchor_left
	name_plate.anchor_right = window.anchor_left
	name_plate.anchor_top = 1.0
	name_plate.anchor_bottom = 1.0
	name_plate.offset_left = window.offset_left + 26
	name_plate.offset_top = window.offset_top - 26
	name_plate.offset_bottom = window.offset_top + 22
	name_plate.offset_right = name_plate.offset_left + 10
	next_mark.anchor_left = window.anchor_right
	next_mark.anchor_right = window.anchor_right
	next_mark.anchor_top = 1.0
	next_mark.anchor_bottom = 1.0
	next_mark.offset_left = window.offset_right - 46
	next_mark.offset_top = window.offset_bottom - 92
	cg_rect.pivot_offset = vs / 2.0
	var bar_h := vs.y * 0.065
	cg_top.offset_bottom = bar_h if _cg_active else 0.0
	cg_bottom.offset_top = -bar_h if _cg_active else 0.0
	_set_name_plate_style(_speaker)

func _set_name_plate_style(who: String) -> void:
	var col: Color = Cast.color_of(who)
	var sb := UI.box(col, 24, Color(1, 1, 1, 0.85), 2, true, Vector4(10, 4, 26, 4))
	name_plate.add_theme_stylebox_override("panel", sb)
	_style_window(who)

func _style_window(who: String) -> void:
	var alpha := float(host.save.setting("window_alpha", 0.86)) if host != null else 0.86
	var pad := Vector4(30, 30, 30, 10) if _portrait else Vector4(40, 34, 40, 10)
	var border := Color(1, 1, 1, 0.22)
	var bw := 1
	if who != "" and who != "narr" and who != "you":
		border = Color(Cast.color_of(who), 0.55)
		bw = 2
	window.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.08, 0.17, alpha), 22, border, bw, true, pad))

# ================================================================ 入力
func _gui_input(event: InputEvent) -> void:
	# スマートフォンでは InputEventScreenTouch が直接届く。
	# マウス入力を待つと、端末やブラウザによっては文章送りが止まるため、
	# タッチを第一級の入力として扱う。
	if event is InputEventScreenTouch:
		if event.pressed:
			_last_touch_msec = Time.get_ticks_msec()
			accept_event()
			_primary_tap()
		return
	if event is InputEventMouseButton and event.pressed:
		# タッチからの合成マウスイベントで二重に進めない。
		if Time.get_ticks_msec() - _last_touch_msec < 250:
			return
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				accept_event()
				_primary_tap()
			MOUSE_BUTTON_RIGHT:
				accept_event()
				_toggle_hide()
			MOUSE_BUTTON_WHEEL_UP:
				accept_event()
				_show_log()
			MOUSE_BUTTON_WHEEL_DOWN:
				accept_event()
				_on_click()

func _primary_tap() -> void:
	if _hidden:
		_toggle_hide()
	else:
		_on_click()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		if event.pressed and not event.echo and log_panel != null:
			if event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				get_viewport().set_input_as_handled()
				_close_log()
			return
		if event.pressed and not event.echo and not _choice_buttons.is_empty():
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				var pick: int = int(event.keycode) - int(KEY_1)
				if pick >= 0 and pick < _choice_buttons.size():
					var cb: Button = _choice_buttons[pick]
					if not cb.disabled:
						get_viewport().set_input_as_handled()
						cb.pressed.emit()
						return
			return
		if event.keycode == KEY_CTRL:
			_ctrl_skip = event.pressed
			return
		if event.pressed and not event.echo:
			if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z]:
				get_viewport().set_input_as_handled()
				if _hidden:
					_toggle_hide()
				else:
					_on_click()
			elif event.keycode == KEY_H:
				_toggle_hide()
			elif event.keycode == KEY_L:
				_show_log()
			elif event.keycode == KEY_A:
				auto_btn.button_pressed = not auto_btn.button_pressed

func _on_auto(on: bool) -> void:
	_auto = on
	auto_btn.text = "オート中" if on else "オート"
	if on and _skip:
		skip_btn.button_pressed = false

func _on_skip(on: bool) -> void:
	if on and not _can_skip_current():
		host.toast("未読の文章は既読スキップできません（設定で変更可）", UI.INK_SOFT)
		skip_btn.set_pressed_no_signal(false)
		skip_btn.text = "スキップ"
		return
	_skip = on
	skip_btn.text = "スキップ中" if on else "スキップ"
	if on:
		if _auto:
			auto_btn.button_pressed = false
		if _typing:
			_finish_typing()

func _can_skip_current() -> bool:
	return _cur_read or bool(host.save.setting("skip_unread", false)) or replay

func _toggle_hide() -> void:
	_hidden = not _hidden
	var tw := create_tween()
	tw.tween_property(ui_layer, "modulate:a", 0.0 if _hidden else 1.0, 0.2)

func _on_click() -> void:
	if log_panel != null:
		return
	if _skip:
		skip_btn.button_pressed = false
		return
	if _typing:
		_finish_typing()
	elif _waiting:
		_trigger_advance()

func _trigger_advance() -> void:
	if _waiting:
		_waiting = false
		next_mark.visible = false
		_advanced.emit()

func _finish_typing() -> void:
	_typing = false
	_pause_left = 0.0
	_char_accum = 0.0
	text_label.visible_characters = -1
	_waiting = true
	_auto_timer = 0.0
	next_mark.visible = true

func _process(delta: float) -> void:
	var skipping := _skip or (_ctrl_skip and _can_skip_current())
	if _typing:
		if skipping:
			_finish_typing()
		else:
			var pace := maxf(0.4, float(host.save.setting("text_speed", 1.0)))
			var spd := 48.0 * pace
			if _pause_left > 0.0:
				_pause_left = maxf(0.0, _pause_left - delta)
			else:
				_char_accum += delta * spd
				var guard := 0
				while _char_accum >= 1.0 and text_label.visible_characters < _type_total and _pause_left <= 0.0 and guard < 12:
					_char_accum -= 1.0
					var n := text_label.visible_characters + 1
					text_label.visible_characters = n
					var ch := _shown_text.substr(n - 1, 1)
					if ch in "、，":
						_pause_left = 0.05 / pace
					elif ch in "。．！？!?…":
						_pause_left = 0.13 / pace
					elif ch == "」":
						_pause_left = 0.06 / pace
					guard += 1
				if text_label.visible_characters >= _type_total:
					_finish_typing()
	elif _waiting:
		next_mark.modulate.a = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() / 320.0))
		if skipping:
			if not _can_skip_current():
				if _skip:
					skip_btn.button_pressed = false
				return
			_auto_timer += delta
			if _auto_timer > 0.05:
				_auto_timer = 0.0
				_trigger_advance()
		elif _auto:
			_auto_timer += delta
			var wait_s: float = (1.1 + float(_type_total) * 0.06) * float(host.save.setting("auto_wait", 1.0))
			if _auto_timer > wait_s:
				_auto_timer = 0.0
				_trigger_advance()

func _fast() -> bool:
	return _skip or (_ctrl_skip and _can_skip_current())

# ================================================================ 実行
func _run() -> void:
	if not game.story.has(event_id):
		push_error("missing event: " + event_id)
		finished.emit()
		return
	_running = true
	ops = game.story[event_id].ops
	labels = game.story[event_id].labels
	outfits.clear()
	pc = 0
	while pc < ops.size() and _running:
		var op: Array = ops[pc]
		var here := pc
		pc += 1
		_cur_read = host.save.is_read(event_id, here)
		await _exec(op)
		if str(op[0]) == "say":
			host.save.mark_read(event_id, here)
	_running = false
	host.save.flush_read()
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.3)
	await tw.finished
	finished.emit()

func _exec(op: Array) -> void:
	match str(op[0]):
		"title":
			await _show_title(str(op[1]))
		"say":
			await _say(str(op[1]), str(op[2]), str(op[3]))
		"choice":
			await _choice(op[1])
		"bg":
			await _set_bg(str(op[1]))
		"cg":
			await _show_cg(str(op[1]))
		"cgoff":
			await _hide_cg()
		"bgm":
			host.music(str(op[1]))
		"se":
			host.sfx(str(op[1]))
		"show":
			_show_sprite(str(op[1]), str(op[2]), str(op[3]))
			if not _fast():
				await get_tree().create_timer(0.1).timeout
		"expr":
			_set_expr(str(op[1]), str(op[2]))
		"outfit":
			outfits[str(op[1])] = str(op[2])
			if sprites.has(str(op[1])):
				_set_expr(str(op[1]), str(sprite_state[str(op[1])].expr), true)
		"hide":
			_hide_sprite(str(op[1]))
		"hideall":
			for id: String in sprites.keys():
				_hide_sprite(id)
		"wait":
			if not _fast():
				await get_tree().create_timer(float(op[1])).timeout
		"shake":
			_shake()
		"flash":
			_flash()
		"goto":
			_goto(str(op[1]))
		"if":
			if game.check_cond(op[1]):
				_goto(str(op[2]))
		"fx":
			_apply_fx(op[1])
		"end":
			pc = ops.size()

func _goto(label: String) -> void:
	if labels.has(label):
		pc = int(labels[label])
	else:
		push_warning("missing label " + label)

func _apply_fx(fx: Array) -> void:
	if replay:
		return
	var msg: String = game.apply_effect(fx)
	if msg != "":
		_toast(msg, str(fx[0]))

func _toast(msg: String, kind: String) -> void:
	var col := UI.CORAL
	match kind:
		"trust": col = UI.SEA
		"stat": col = Color("f08a3c")
		"team": col = UI.MINT
	var icon := {"bond": "♥ ", "trust": "◆ ", "stat": "▲ ", "team": "★ "}.get(kind, "")
	var c := UI.chip(icon + msg, col, 17)
	toast_box.add_child(c)
	UI.fade_in(c, 0.2)
	var tw := c.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(c, "modulate:a", 0.0, 0.4)
	tw.tween_callback(c.queue_free)

# ================================================================ 表示
func _show_title(text: String) -> void:
	var sub := ""
	var main := text
	var parts := text.split("　")
	if parts.size() >= 2:
		sub = parts[0]
		main = text.substr(sub.length() + 1)
	title_sub.text = sub
	title_sub.visible = sub != ""
	title_main.text = main
	title_layer.visible = true
	title_main.custom_minimum_size.x = minf(UI.vsize(self).x - 48.0, 720.0)
	title_main.add_theme_font_size_override("font_size", 40 if main.length() <= 12 else 32)
	window.visible = false
	name_plate.visible = false
	next_mark.visible = false
	title_line.custom_minimum_size.x = 0
	title_sub.modulate.a = 0.0
	var line_w := minf(280.0, UI.vsize(self).x * 0.62)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(title_layer, "modulate:a", 1.0, 0.35)
	tw.tween_property(title_sub, "modulate:a", 1.0, 0.5).set_delay(0.1)
	tw.tween_property(title_line, "custom_minimum_size:x", line_w, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	if not _fast():
		await get_tree().create_timer(1.35).timeout
	var tw2 := create_tween()
	tw2.tween_property(title_layer, "modulate:a", 0.0, 0.4)
	await tw2.finished
	title_layer.visible = false

func _set_bg(id: String) -> void:
	var t: Texture2D = null if id == "black" else UI.tex("res://assets/backgrounds/%s.webp" % id)
	if _fast():
		bg_a.texture = t
		bg_b.modulate.a = 0.0
		return
	bg_b.texture = t
	bg_b.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(bg_b, "modulate:a", 1.0, 0.5)
	await tw.finished
	bg_a.texture = t
	bg_b.modulate.a = 0.0

func _show_cg(id: String) -> void:
	host.save.unlock_cg(id)
	cg_rect.texture = UI.tex("res://assets/cg/%s.webp" % id)
	cg_bg.texture = cg_rect.texture
	cg_rect.pivot_offset = UI.vsize(self) / 2.0
	cg_rect.scale = Vector2.ONE
	# 縦画面では16:9 CGの上下に背景が透けるため、CG中は背景を黒へ落とす。
	bg_a.visible = false
	bg_b.visible = false
	if _fast():
		cg_rect.modulate.a = 1.0
		cg_bg.modulate.a = 0.55
		sprite_layer.modulate.a = 0.0
		_cg_active = false
		cg_top.visible = false
		cg_bottom.visible = false
		return
	_cg_active = true
	cg_top.visible = true
	cg_bottom.visible = true
	cg_top.offset_bottom = 0.0
	cg_bottom.offset_top = 0.0
	var bar_h := UI.vsize(self).y * 0.065
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cg_rect, "modulate:a", 1.0, 0.8)
	tw.tween_property(cg_bg, "modulate:a", 0.55, 0.8)
	tw.tween_property(sprite_layer, "modulate:a", 0.0, 0.5)
	tw.tween_property(cg_top, "offset_bottom", bar_h, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(cg_bottom, "offset_top", -bar_h, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_soft_flash(0.18)
	if _motion_ok():
		var zoom := create_tween()
		zoom.tween_property(cg_rect, "scale", Vector2(1.035, 1.035), 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished

func _hide_cg() -> void:
	_cg_active = false
	if _fast():
		cg_rect.modulate.a = 0.0
		cg_bg.modulate.a = 0.0
		sprite_layer.modulate.a = 1.0
		bg_a.visible = true
		bg_b.visible = true
		cg_rect.scale = Vector2.ONE
		cg_top.visible = false
		cg_bottom.visible = false
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cg_rect, "modulate:a", 0.0, 0.5)
	tw.tween_property(cg_bg, "modulate:a", 0.0, 0.5)
	tw.tween_property(sprite_layer, "modulate:a", 1.0, 0.5)
	tw.tween_property(cg_top, "offset_bottom", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(cg_bottom, "offset_top", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished
	bg_a.visible = true
	bg_b.visible = true
	cg_rect.scale = Vector2.ONE
	cg_top.visible = false
	cg_bottom.visible = false

func _sprite_tex(id: String, expr: String) -> Texture2D:
	var outfit := str(outfits.get(id, "uniform"))
	var t := UI.tex(Cast.sprite_path(id, expr, outfit))
	if t == null:
		t = UI.tex(Cast.sprite_path(id, "normal", outfit))
	if t == null:
		t = UI.tex(Cast.sprite_path(id, "normal", "uniform"))
	return t

func _show_sprite(id: String, expr: String, pos: String) -> void:
	var tr: TextureRect
	var fresh := false
	if sprites.has(id):
		tr = sprites[id]
	else:
		tr = TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite_layer.add_child(tr)
		sprites[id] = tr
		fresh = true
	sprite_state[id] = {"expr": expr, "pos": pos}
	tr.texture = _sprite_tex(id, expr)
	_place_sprite(id, fresh)
	if _portrait:
		for other: String in sprites.keys():
			_place_sprite(other, false)

func _sprite_rect(id: String) -> Rect2:
	var vs := UI.vsize(self)
	var t: Texture2D = sprites[id].texture
	var aspect := 0.62
	if t != null:
		aspect = float(t.get_width()) / maxf(1.0, float(t.get_height()))
	var pos := str(sprite_state[id].pos)
	var heroine := Cast.is_heroine(id)
	var h: float
	var y: float
	if _portrait:
		h = vs.y * (1.15 if heroine else 0.62)
		y = vs.y * 0.06 if heroine else vs.y * 0.73 - h
		if not heroine:
			y = vs.y * 0.74 - h
	else:
		h = vs.y * (1.78 if heroine else 1.02)
		y = vs.y * 0.035 if heroine else vs.y - h + 6.0
	var w := h * aspect
	var cx: float = vs.x * float(POS_X.get(pos, 0.5))
	if _portrait:
		cx = vs.x * 0.5
	return Rect2(cx - w / 2.0, y, w, h)

func _place_sprite(id: String, fresh: bool) -> void:
	var tr: TextureRect = sprites[id]
	var r := _sprite_rect(id)
	tr.size = r.size
	var visible_now := true
	if _portrait and sprites.size() > 1:
		# 縦画面は話者（または最後に表示した人物）だけを中央に大きく
		var focus := _speaker if sprites.has(_speaker) else id
		visible_now = id == focus
	if fresh:
		tr.position = r.position + Vector2(0, 26)
		tr.modulate.a = 0.0
		if _fast():
			tr.position = r.position
			tr.modulate.a = 1.0 if visible_now else 0.0
			return
		var tw := tr.create_tween().set_parallel(true)
		tw.tween_property(tr, "position", r.position, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(tr, "modulate:a", 1.0 if visible_now else 0.0, 0.3)
	else:
		var tw2 := tr.create_tween().set_parallel(true)
		tw2.tween_property(tr, "position", r.position, 0.0 if _fast() else 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw2.tween_property(tr, "modulate:a", 1.0 if visible_now else 0.0, 0.0 if _fast() else 0.2)

func _set_expr(id: String, expr: String, force: bool = false) -> void:
	if not sprites.has(id):
		return
	var tr: TextureRect = sprites[id]
	if not force and str(sprite_state[id].expr) == expr:
		return
	sprite_state[id].expr = expr
	var new_tex := _sprite_tex(id, expr)
	if new_tex == null:
		return
	if _fast() or not Cast.is_heroine(id) or not _motion_ok():
		tr.texture = new_tex
		return
	if _expr_overlays.has(id):
		var old_overlay: TextureRect = _expr_overlays[id]
		if is_instance_valid(old_overlay):
			old_overlay.queue_free()
		_expr_overlays.erase(id)
	if _expr_tweens.has(id):
		var old_tween: Tween = _expr_tweens[id]
		if old_tween != null and old_tween.is_valid():
			old_tween.kill()
		_expr_tweens.erase(id)
	var overlay := TextureRect.new()
	overlay.texture = new_tex
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 0.0
	overlay.offset_top = 0.0
	overlay.offset_right = 0.0
	overlay.offset_bottom = 0.0
	overlay.modulate.a = 0.0
	tr.add_child(overlay)
	_expr_overlays[id] = overlay
	var tw := create_tween()
	tw.tween_property(overlay, "modulate:a", 1.0, 0.16)
	tw.tween_callback(func() -> void:
		if is_instance_valid(tr):
			tr.texture = new_tex
		if is_instance_valid(overlay):
			overlay.queue_free()
		_expr_overlays.erase(id)
		_expr_tweens.erase(id))
	_expr_tweens[id] = tw
	var pulse := tr.create_tween()
	pulse.tween_property(tr, "scale", Vector2(1.006, 1.006), 0.08)
	pulse.tween_property(tr, "scale", Vector2.ONE, 0.12)

func _hide_sprite(id: String) -> void:
	if not sprites.has(id):
		return
	if _expr_overlays.has(id):
		var ov: TextureRect = _expr_overlays[id]
		if is_instance_valid(ov):
			ov.queue_free()
		_expr_overlays.erase(id)
	if _expr_tweens.has(id):
		var et: Tween = _expr_tweens[id]
		if et != null and et.is_valid():
			et.kill()
		_expr_tweens.erase(id)
	var tr: TextureRect = sprites[id]
	sprites.erase(id)
	sprite_state.erase(id)
	var tw := tr.create_tween()
	tw.tween_property(tr, "modulate:a", 0.0, 0.2)
	tw.tween_callback(tr.queue_free)

func _motion_ok() -> bool:
	return game == null or game.tune("ui.reduced_motion", 0.0) < 0.5

func _pop(c: Control, dur: float = 0.16, from: float = 0.96, fade: bool = true) -> void:
	if c == null or _fast() or not _motion_ok():
		return
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(from, from)
	if fade:
		c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if fade:
		tw.tween_property(c, "modulate:a", 1.0, dur * 0.8)

func _soft_flash(strength: float = 0.2, dur: float = 0.7) -> void:
	if not _motion_ok():
		strength = minf(strength, 0.08)
	flash_rect.color = Color(1, 1, 1, strength)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, dur)

func _shake() -> void:
	if not _motion_ok():
		return
	var tw := create_tween()
	for i in 5:
		tw.tween_property(root, "position", Vector2(randf_range(-7, 7), randf_range(-5, 5)), 0.04)
	tw.tween_property(root, "position", Vector2.ZERO, 0.05)

func _flash() -> void:
	flash_rect.color.a = 0.7 if game.tune("ui.reduced_motion", 0.0) < 0.5 else 0.25
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.6)

func _highlight(who: String) -> void:
	for id: String in sprites.keys():
		var tr: TextureRect = sprites[id]
		var target := Color(1, 1, 1, 1)
		if who != "" and who != id and Cast.has_sprite(who) and sprites.has(who):
			target = Color(0.66, 0.69, 0.78, 1)
		elif who == "narr" or who == "you":
			target = Color(0.92, 0.93, 0.97, 1)
		var tw := tr.create_tween()
		tw.tween_property(tr, "self_modulate", target, 0.18)
		if not _portrait:
			sprite_layer.move_child(tr, sprite_layer.get_child_count() - 1 if id == who else 0)

func _set_face(who: String) -> void:
	for c in name_face_holder.get_children():
		c.queue_free()
	if Cast.has_sprite(who):
		var f := UI.face(who, 40, Color(1, 1, 1, 0.95))
		name_face_holder.add_child(f)
		name_face_holder.custom_minimum_size = Vector2(40, 40)
		name_face_holder.visible = true
	else:
		name_face_holder.custom_minimum_size = Vector2(4, 40)
		name_face_holder.visible = who == "you"

func _say(who: String, ex: String, text: String) -> void:
	if ex != "" and sprites.has(who):
		_set_expr(who, ex)
	var prev := _speaker
	_speaker = who
	window.visible = true
	var shown_name: String = Cast.display_name(who)
	if who == "narr" or shown_name == "":
		name_plate.visible = false
		text_label.add_theme_color_override("default_color", Color(0.86, 0.9, 0.98) if not _cur_read else Color(0.78, 0.84, 0.94))
	else:
		name_plate.visible = true
		name_label.text = shown_name
		_set_name_plate_style(who)
		_set_face(who)
		name_plate.reset_size()
		text_label.add_theme_color_override("default_color", Color.WHITE if not _cur_read else Color(0.84, 0.9, 1.0))
	_style_window(who)
	if prev != who and not _fast():
		_pop(window, 0.18, 0.985, false)
		if name_plate.visible:
			_pop(name_plate, 0.2, 0.9)
	if _portrait and prev != who and sprites.has(who):
		for id: String in sprites.keys():
			_place_sprite(id, false)
	_highlight(who)
	var shown := text
	if who != "narr" and who != "" and not text.begins_with("（") and not text.begins_with("「"):
		shown = "「" + text + "」"
	text_label.text = shown
	_history.append({"who": shown_name, "text": shown, "color": Cast.color_of(who)})
	_shown_text = shown
	_type_total = shown.length()
	if _fast():
		_finish_typing()
	else:
		text_label.visible_characters = 0
		_typing = true
		_waiting = false
		next_mark.visible = false
	await _advanced

func _choice(options: Array) -> void:
	if _skip:
		skip_btn.set_pressed_no_signal(false)
		_on_skip(false)
	if _auto:
		auto_btn.set_pressed_no_signal(false)
		_on_auto(false)
	_ctrl_skip = false
	if _hidden:
		_toggle_hide()
	UI.clear(choice_layer)
	_choice_buttons.clear()
	var vs := UI.vsize(self)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.08, 0.6)
	UI.full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_layer.add_child(dim)
	var w := minf(vs.x - 54, 760)
	var head := UI.vbox(2)
	head.anchor_left = 0.5
	head.anchor_right = 0.5
	head.anchor_top = 0.255 if _portrait else 0.20
	head.anchor_bottom = head.anchor_top
	head.offset_left = -w / 2.0
	head.offset_right = w / 2.0
	head.grow_vertical = Control.GROW_DIRECTION_END
	choice_layer.add_child(head)
	var kicker := UI.label("SELECT", 14, UI.GOLD, "bold")
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(kicker)
	var question := UI.title_label("どうする？", 27 if _portrait else 25, Color.WHITE)
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(question)
	var rule := ColorRect.new()
	rule.color = Color(UI.GOLD, 0.85)
	rule.custom_minimum_size = Vector2(54, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	head.add_child(rule)
	UI.fade_in(head, 0.28, 0.02)
	var col := UI.vbox(14)
	col.anchor_left = 0.5
	col.anchor_right = 0.5
	col.anchor_top = 0.40 if not _portrait else 0.365
	col.anchor_bottom = col.anchor_top
	col.offset_left = -w / 2.0
	col.offset_right = w / 2.0
	col.grow_vertical = Control.GROW_DIRECTION_END
	choice_layer.add_child(col)
	choice_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var idx := 0
	var buttons: Array = []
	for opt: Dictionary in options:
		var row := UI.hbox(10)
		row.custom_minimum_size = Vector2(0, 78 if _portrait else 66)
		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(42, 42)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel", UI.box(Color(UI.SEA_DEEP, 0.94), 21, Color(1, 1, 1, 0.55), 1, true, Vector4.ZERO))
		var num := UI.label(str(idx + 1), 17, Color.WHITE, "bold")
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(num)
		row.add_child(badge)
		var b := Button.new()
		b.text = str(opt.text)
		b.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		b.custom_minimum_size = Vector2(0, 78 if _portrait else 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 21 if _portrait else 20)
		b.add_theme_font_override("font", UI.medium_font())
		b.add_theme_constant_override("line_spacing", 2)
		for k in ["font_color", "font_focus_color"]:
			b.add_theme_color_override(k, UI.INK)
		for k in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(k, Color.WHITE)
		var pad := Vector4(22, 8, 22, 8)
		b.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.92), 24, Color(1, 1, 1, 1), 2, true, pad))
		b.add_theme_stylebox_override("hover", UI.box(Color(UI.SEA, 0.97), 24, Color.WHITE, 2, true, pad))
		b.add_theme_stylebox_override("pressed", UI.box(UI.SEA_DEEP, 24, Color.WHITE, 2, false, pad))
		b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 24, UI.GOLD, 3, false))
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var i := idx
		b.pressed.connect(func() -> void:
			for bb: Button in buttons:
				bb.disabled = true
			host.sfx("confirm")
			_chosen.emit(i))
		row.add_child(b)
		col.add_child(row)
		buttons.append(b)
		UI.slide_in(row, Vector2(18, 0), 0.24, 0.055 * idx)
		idx += 1
	_choice_buttons = buttons
	# 誤入力防止：表示直後の短い間はクリックを受けない
	for bb: Button in buttons:
		bb.disabled = true
	await get_tree().create_timer(0.35).timeout
	for bb: Button in buttons:
		bb.disabled = false
	if buttons.size() > 0:
		(buttons[0] as Button).grab_focus.call_deferred()
	var chosen: int = await _chosen
	_choice_buttons.clear()
	choice_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.clear(choice_layer)
	var o: Dictionary = options[chosen]
	_history.append({"who": "一毅", "text": "▶ " + str(o.text), "color": UI.GOLD})
	for fx: Array in o.fx:
		_apply_fx(fx)
	if str(o.goto) != "":
		_goto(str(o.goto))

# ================================================================ ログ
func _show_log() -> void:
	if log_panel != null or _history.is_empty():
		return
	log_panel = Control.new()
	UI.full(log_panel)
	log_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := UI.modal_dim(log_panel, 0.9)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) \
			or (e is InputEventScreenTouch and e.pressed):
			_close_log())
	var p := UI.dark_panel(22, Vector4(28, 20, 28, 20))
	UI.full(p)
	var m := 90 if not _portrait else 18
	p.offset_left = m
	p.offset_right = -m
	p.offset_top = 40 if not _portrait else 24
	p.offset_bottom = -40 if not _portrait else -24
	log_panel.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	var head := UI.hbox(10)
	head.add_child(UI.title_label("バックログ", 26, Color.WHITE))
	_log_count = UI.label("%d件" % _history.size(), 14, Color(1, 1, 1, 0.55), "bold")
	_log_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_log_count)
	head.add_child(UI.spacer(0, 0, true))
	var close := UI.ghost_button("閉じる", 18, Vector2(110, 44))
	close.pressed.connect(_close_log)
	head.add_child(close)
	v.add_child(head)
	var search := LineEdit.new()
	search.placeholder_text = "話者・セリフを検索"
	search.text = _log_search
	search.custom_minimum_size = Vector2(0, 42)
	search.add_theme_font_size_override("font_size", 16)
	search.add_theme_font_override("font", UI.medium_font())
	search.add_theme_color_override("font_color", Color.WHITE)
	search.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.4))
	search.add_theme_color_override("caret_color", UI.GOLD)
	search.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.08), 12, Color(1, 1, 1, 0.2), 1, false, Vector4(12, 6, 12, 6)))
	search.add_theme_stylebox_override("focus", UI.box(Color(1, 1, 1, 0.12), 12, UI.GOLD, 1, false, Vector4(12, 6, 12, 6)))
	search.text_changed.connect(func(t: String) -> void:
		_log_search = t
		_fill_log())
	v.add_child(search)
	v.add_child(UI.hsep(Color(1, 1, 1, 0.15)))
	_log_list = UI.vbox(18)
	var sc := UI.scroll(_log_list)
	v.add_child(sc)
	_fill_log()
	var hint := UI.label("画面外タップ / Esc / Enter で閉じる", 13, Color(1, 1, 1, 0.42))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	add_child(log_panel)
	UI.fade_in(log_panel, 0.2)
	log_panel.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_close_log())
	await get_tree().process_frame
	await get_tree().process_frame
	sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)

func _fill_log() -> void:
	if _log_list == null or not is_instance_valid(_log_list):
		return
	UI.clear(_log_list)
	var q := _log_search.strip_edges().to_lower()
	var shown := 0
	for h: Dictionary in _history:
		var who := str(h.who)
		var text := str(h.text)
		if q != "" and not (who.to_lower().contains(q) or text.to_lower().contains(q)):
			continue
		shown += 1
		var row := UI.hbox(12)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dot := PanelContainer.new()
		dot.custom_minimum_size = Vector2(9, 9)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", UI.box((h.color as Color).lightened(0.2), 5, Color(0, 0, 0, 0), 0, false, Vector4.ZERO))
		row.add_child(dot)
		var nm := UI.label(who, 18, (h.color as Color).lightened(0.35), "bold")
		nm.custom_minimum_size = Vector2(96 if not _portrait else 70, 0)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(nm)
		var body := UI.wrap_label(text, 19, Color(0.9, 0.93, 1.0))
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(body)
		_log_list.add_child(row)
	if shown == 0:
		_log_list.add_child(UI.label("該当するログがありません。", 16, Color(1, 1, 1, 0.55), "medium"))
	if _log_count != null and is_instance_valid(_log_count):
		_log_count.text = "%d件 / 全%d件" % [shown, _history.size()]

func _close_log() -> void:
	if log_panel != null:
		log_panel.queue_free()
		log_panel = null
