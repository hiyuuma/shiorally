extends RefCounted
## 共通UI部品。モダンな恋愛ADV風：半透明のガラスパネル、丸ゴシックの見出し、柔らかい影。

const INK := Color("1f2b45")
const INK_SOFT := Color("5d6b85")
const INK_FAINT := Color("8f9bb2")
const SEA := Color("2f7fd0")
const SEA_DEEP := Color("1d4f8f")
const SEA_LIGHT := Color("bfe0ff")
const CORAL := Color("ff6f86")
const GOLD := Color("f2b844")
const MINT := Color("37b6a6")
const VIOLET := Color("7a64d8")
const GLASS := Color(1, 1, 1, 0.78)
const GLASS_STRONG := Color(1, 1, 1, 0.92)
const NIGHT := Color(0.06, 0.09, 0.17, 0.82)

static var _tex_cache: Dictionary = {}
static var _tex_order: Array[String] = []
static var _display_font: Font
static var _bold_font: Font
static var _medium_font: Font
static var _last_touch_tap_msec := -10000

## 画像は画面遷移で入れ替わるため、無制限に保持するとスマホのメモリを圧迫する。
## 表示中の TextureRect が参照している間は解放されないので、ここでは
## キャッシュだけを LRU で切り、再読み込みの頻発を避ける。
## 立ち絵1枚でも 443x1400x4 ≒ 2.5MB あるため、12枚（約30MB）を上限にする。
const TEX_CACHE_LIMIT := 12

## タップ（左クリックまたは指の接触）かどうか。
## タッチ端末では同じ操作が合成マウスイベントとしても届くため、
## 直後のマウスイベントは無視して二重実行を防ぐ。
static func is_primary_tap(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		if not e.pressed:
			return false
		_last_touch_tap_msec = Time.get_ticks_msec()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		return Time.get_ticks_msec() - _last_touch_tap_msec >= 300
	return false

## タッチ端末（スマートフォン・タブレット）では、指で押しやすい最小44pxを確保する。
static func touch_mode() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")

static func tex(path: String) -> Texture2D:
	if path == "":
		return null
	# フルCGは1枚 1920x1080x4 ≒ 8.3MB。ギャラリーやストーリーで何枚も
	# キャッシュに残るとスマホがOOMになるため、フルCGだけはキャッシュしない。
	# 画面が参照している間だけ保持し、画面を閉じたら即座に解放する。
	if path.begins_with("res://assets/cg/") and not path.begins_with("res://assets/cg/thumbs/"):
		return _load_texture(path)
	if _tex_cache.has(path):
		var at := _tex_order.find(path)
		if at >= 0:
			_tex_order.remove_at(at)
			_tex_order.append(path)
		return _tex_cache[path]
	var t := _load_texture(path)
	_tex_cache[path] = t
	_tex_order.append(path)
	while _tex_order.size() > TEX_CACHE_LIMIT:
		var old: String = _tex_order.pop_front()
		if old != path:
			_tex_cache.erase(old)
	return t

static func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	# ResourceLoader の内部キャッシュにも残さない。UI側のLRUだけが参照を持つ。
	var t := ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if t == null:
		t = load(path) as Texture2D
	return t

static func display_font() -> Font:
	if _display_font == null:
		_display_font = load("res://assets/fonts/display.tres") as Font
	return _display_font

static func bold_font() -> Font:
	if _bold_font == null:
		_bold_font = load("res://assets/fonts/jp_bold.tres") as Font
	return _bold_font

static func medium_font() -> Font:
	if _medium_font == null:
		_medium_font = load("res://assets/fonts/jp_medium.tres") as Font
	return _medium_font

## 縦持ち（スマホ）判定
static func portrait(c: Control) -> bool:
	var s: Vector2 = c.get_viewport_rect().size if c.is_inside_tree() else Vector2(1280, 720)
	return s.x < s.y * 0.95

static func vsize(c: Control) -> Vector2:
	return c.get_viewport_rect().size if c.is_inside_tree() else Vector2(1280, 720)

static func box(bg: Color, radius: int = 16, border: Color = Color(0, 0, 0, 0), border_w: int = 0, shadow: bool = false, pad: Vector4 = Vector4(14, 10, 14, 10)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	if shadow:
		sb.shadow_color = Color(0.05, 0.1, 0.25, 0.22)
		sb.shadow_size = 14
		sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	sb.anti_aliasing = true
	return sb

static func glass(radius: int = 20, pad: Vector4 = Vector4(18, 14, 18, 14), alpha: float = 0.8) -> StyleBoxFlat:
	return box(Color(1, 1, 1, alpha), radius, Color(1, 1, 1, 0.9), 1, true, pad)

static func panel(bg: Color = GLASS, radius: int = 20, shadow: bool = true, pad: Vector4 = Vector4(18, 14, 18, 14)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, radius, Color(1, 1, 1, 0.85), 1, shadow, pad))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p

static func dark_panel(radius: int = 18, pad: Vector4 = Vector4(18, 14, 18, 14)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(NIGHT, radius, Color(1, 1, 1, 0.16), 1, true, pad))
	return p

static func label(text: String, size: int = 20, color: Color = INK, weight: String = "") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	match weight:
		"display":
			l.add_theme_font_override("font", display_font())
		"bold":
			l.add_theme_font_override("font", bold_font())
		"medium":
			l.add_theme_font_override("font", medium_font())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func title_label(text: String, size: int = 30, color: Color = INK) -> Label:
	return label(text, size, color, "display")

static func wrap_label(text: String, size: int = 20, color: Color = INK, weight: String = "") -> Label:
	var l := label(text, size, color, weight)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func outline(l: Label, color: Color = Color(0, 0, 0, 0.45), size: int = 6) -> Label:
	l.add_theme_color_override("font_outline_color", color)
	l.add_theme_constant_override("outline_size", size)
	return l

static func shadowed(l: Label, color: Color = Color(0, 0, 0, 0.4), off: Vector2 = Vector2(0, 2)) -> Label:
	l.add_theme_color_override("font_shadow_color", color)
	l.add_theme_constant_override("shadow_offset_x", int(off.x))
	l.add_theme_constant_override("shadow_offset_y", int(off.y))
	l.add_theme_constant_override("shadow_outline_size", 4)
	return l

static func _btn_colors(b: Button, c: Color) -> void:
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, c)

## 主ボタン（塗り）
static func button(text: String, base: Color = SEA, size: int = 22, min_size: Vector2 = Vector2(0, 56), radius: int = 28) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", bold_font())
	_btn_colors(b, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.75))
	var pad := Vector4(24, 8, 24, 10)
	b.add_theme_stylebox_override("normal", box(base, radius, base.lightened(0.3), 2, true, pad))
	b.add_theme_stylebox_override("hover", box(base.lightened(0.1), radius, Color.WHITE, 2, true, pad))
	b.add_theme_stylebox_override("pressed", box(base.darkened(0.12), radius, base.lightened(0.2), 2, false, pad))
	b.add_theme_stylebox_override("hover_pressed", box(base.darkened(0.08), radius, Color.WHITE, 2, false, pad))
	b.add_theme_stylebox_override("disabled", box(Color(0.66, 0.7, 0.78, 0.8), radius, Color(1, 1, 1, 0.3), 1, false, pad))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), radius, GOLD, 3, false))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

## 副ボタン（白ガラス）
static func soft_button(text: String, size: int = 20, min_size: Vector2 = Vector2(0, 48), accent: Color = SEA, radius: int = 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", medium_font())
	_btn_colors(b, INK)
	b.add_theme_color_override("font_hover_color", accent.darkened(0.15))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.48, 0.53, 0.62, 1.0))
	var pad := Vector4(20, 6, 20, 8)
	b.add_theme_stylebox_override("normal", box(Color(1, 1, 1, 0.86), radius, Color(accent, 0.28), 2, false, pad))
	b.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.98), radius, accent, 2, true, pad))
	b.add_theme_stylebox_override("pressed", box(accent, radius, accent.lightened(0.3), 2, false, pad))
	b.add_theme_stylebox_override("hover_pressed", box(accent.lightened(0.08), radius, Color.WHITE, 2, false, pad))
	b.add_theme_stylebox_override("disabled", box(Color(0.91, 0.94, 0.98, 0.96), radius, Color(0.76, 0.8, 0.87, 0.9), 1, false, pad))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), radius, GOLD, 3, false))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

## 暗い背景上の半透明ボタン（会話画面のメニューなど）
static func ghost_button(text: String, size: int = 16, min_size: Vector2 = Vector2(0, 36)) -> Button:
	if touch_mode():
		min_size.y = maxf(min_size.y, 44.0)
		size = maxi(size, 17)
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", medium_font())
	_btn_colors(b, Color(1, 1, 1, 0.92))
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_hover_pressed_color", INK)
	var pad := Vector4(14, 4, 14, 5)
	b.add_theme_stylebox_override("normal", box(Color(0.05, 0.08, 0.16, 0.45), 18, Color(1, 1, 1, 0.35), 1, false, pad))
	b.add_theme_stylebox_override("hover", box(Color(0.1, 0.16, 0.3, 0.7), 18, Color(1, 1, 1, 0.9), 1, false, pad))
	b.add_theme_stylebox_override("pressed", box(Color(1, 1, 1, 0.92), 18, Color.WHITE, 1, false, pad))
	b.add_theme_stylebox_override("hover_pressed", box(Color(1, 1, 1, 0.98), 18, GOLD, 1, false, pad))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 18, GOLD, 2, false))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func grid(cols: int, h: int = 10, v: int = 10) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", h)
	g.add_theme_constant_override("v_separation", v)
	return g

static func margin(child: Control, l: int = 16, t: int = 16, r: int = 16, b: int = 16) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(child)
	return m

static func spacer(w: int = 0, h: int = 0, expand: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func hsep(color: Color = Color(0.12, 0.2, 0.4, 0.12), h: int = 1) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func clear(c: Node) -> void:
	for ch in c.get_children():
		ch.queue_free()

static func full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c

static func image(path: String, cover: bool = true) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func gradient_rect(top: Color, bottom: Color, vertical: bool = true) -> TextureRect:
	var tr := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, top)
	g.set_color(1, bottom)
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	gt.width = 64
	gt.height = 64
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

## 小さな色付きラベル（タグ・トースト）
static func chip(text: String, color: Color = SEA, size: int = 16, filled: bool = true) -> PanelContainer:
	var p := PanelContainer.new()
	var bg := color if filled else Color(color, 0.12)
	p.add_theme_stylebox_override("panel", box(bg, 14, Color(1, 1, 1, 0.6) if filled else Color(color, 0.4), 1, filled, Vector4(12, 3, 12, 4)))
	var l := label(text, size, Color.WHITE if filled else color.darkened(0.2), "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p

## 丸い顔アイコン
static func face(id: String, sz: int = 64, ring: Color = Color(1, 1, 1, 0.95)) -> Control:
	var holder := Panel.new()
	holder.custom_minimum_size = Vector2(sz, sz)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_stylebox_override("panel", box(Color("eef4fb"), int(sz / 2.0), ring, maxi(2, int(sz / 22.0)), false, Vector4(0, 0, 0, 0)))
	holder.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var t := tex("res://assets/chars/%s_face.webp" % id)
	if t != null:
		var tr := TextureRect.new()
		tr.texture = t
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tr)
	else:
		var l := label(id.substr(0, 1).to_upper(), int(sz * 0.4), INK_SOFT, "bold")
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		holder.add_child(l)
	var ringp := Panel.new()
	ringp.set_anchors_preset(Control.PRESET_FULL_RECT)
	ringp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := box(Color(0, 0, 0, 0), int(sz / 2.0), ring, maxi(2, int(sz / 22.0)), false, Vector4(0, 0, 0, 0))
	sb.draw_center = false
	ringp.add_theme_stylebox_override("panel", sb)
	holder.add_child(ringp)
	return holder

## 横棒ゲージ
static func bar(value: float, max_v: float, color: Color, h: int = 10, w: int = 0) -> Control:
	var back := Panel.new()
	back.custom_minimum_size = Vector2(w, h)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL if w == 0 else Control.SIZE_SHRINK_BEGIN
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", box(Color(0.12, 0.2, 0.4, 0.1), int(h / 2.0), Color(0, 0, 0, 0), 0, false, Vector4.ZERO))
	var fill := Panel.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.add_theme_stylebox_override("panel", box(color, int(h / 2.0), Color(0, 0, 0, 0), 0, false, Vector4.ZERO))
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(value / maxf(1.0, max_v), 0.0, 1.0)
	back.add_child(fill)
	return back

## ラベル付きゲージ（名称・数値）
static func stat_row(name: String, value: float, max_v: float, color: Color, name_w: int = 96, size: int = 16) -> HBoxContainer:
	var h := hbox(10)
	var n := label(name, size, INK_SOFT, "medium")
	n.custom_minimum_size = Vector2(name_w, 0)
	h.add_child(n)
	h.add_child(bar(value, max_v, color, 10))
	var v := label(str(int(round(value))), size, INK, "bold")
	v.custom_minimum_size = Vector2(34, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v)
	return h

static func fade_in(c: CanvasItem, dur: float = 0.25, delay: float = 0.0) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(c, "modulate:a", 1.0, dur)

static func slide_in(c: Control, from: Vector2 = Vector2(0, 18), dur: float = 0.3, delay: float = 0.0) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		var target := c.position
		c.position = target + from
		var t2 := c.create_tween().set_parallel(true)
		t2.tween_property(c, "position", target, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t2.tween_property(c, "modulate:a", 1.0, dur))

static func scroll(child: Control) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(child)
	return sc

## 画面の背景：写真＋淡いグラデーション＋ぼかし代わりの白膜
static func backdrop(parent: Control, bg_id: String, veil: float = 0.35, tint: Color = Color(0.92, 0.96, 1.0)) -> void:
	var img := image("res://assets/backgrounds/%s.webp" % bg_id)
	full(img)
	parent.add_child(img)
	var v := ColorRect.new()
	v.color = Color(tint, veil)
	full(v)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(v)

static func modal_dim(parent: Control, alpha: float = 0.55) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.14, alpha)
	full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(dim)
	return dim

## 見出し（アクセントの縦線＋タイトル）
static func heading(text: String, accent: Color = SEA, size: int = 24, sub: String = "") -> HBoxContainer:
	var h := hbox(10)
	var bar_r := ColorRect.new()
	bar_r.color = accent
	bar_r.custom_minimum_size = Vector2(5, size + 4)
	bar_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar_r)
	h.add_child(title_label(text, size, INK))
	if sub != "":
		var s := label(sub, int(size * 0.62), INK_FAINT, "medium")
		s.size_flags_vertical = Control.SIZE_SHRINK_END
		h.add_child(s)
	return h

## ハート型の好感度表示（5段階）
static func hearts(value: float, color: Color, sz: int = 16) -> Label:
	var n := clampi(int(value / 20.0), 0, 5)
	var s := ""
	for i in 5:
		s += "♥" if i < n else "♡"
	var l := label(s, sz, color)
	return l
