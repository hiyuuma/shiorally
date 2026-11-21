extends Control
## 重ねて開くメニュー画面の共通枠。派生クラスは _build_content(body) を実装する。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cast = preload("res://scripts/data/cast.gd")
const Cal = preload("res://scripts/data/calendar.gd")

signal closed

var host: Node
var game: Node
var args: Dictionary = {}
var body: VBoxContainer
var frame: PanelContainer
var portrait := false
var title_text := ""
var subtitle_text := ""
var accent := UI.SEA

func setup(h: Node, a: Dictionary) -> void:
	host = h
	game = h.game
	args = a

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rebuild()

func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	portrait = UI.portrait(self)
	UI.modal_dim(self, 0.5)
	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(0.97, 0.98, 1.0, 0.96), 28, Color.WHITE, 2, true, Vector4(28, 20, 28, 22)))
	UI.full(frame)
	var m := 56 if not portrait else 12
	frame.offset_left = m
	frame.offset_right = -m
	frame.offset_top = 28 if not portrait else 16
	frame.offset_bottom = -28 if not portrait else -16
	add_child(frame)
	var v := UI.vbox(12)
	frame.add_child(v)
	var head := UI.hbox(10)
	head.add_child(UI.heading(title_text, accent, 28 if not portrait else 24, subtitle_text if not portrait else ""))
	head.add_child(UI.spacer(0, 0, true))
	var close := UI.soft_button("閉じる", 17, Vector2(110, 44))
	close.pressed.connect(close_screen)
	head.add_child(close)
	v.add_child(head)
	v.add_child(UI.hsep())
	body = UI.vbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	_build_content(body)
	UI.slide_in(frame, Vector2(0, 16), 0.25)

func _build_content(_b: VBoxContainer) -> void:
	pass

func refresh_content() -> void:
	UI.clear(body)
	_build_content(body)

func close_screen() -> void:
	host.sfx("cancel")
	_on_close()
	closed.emit()
	queue_free()

func _on_close() -> void:
	pass

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		close_screen()

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_screen()

## タブ行
func tabs(names: Array, current: int, cb: Callable, col: Color = UI.SEA) -> HBoxContainer:
	var h := UI.hbox(8)
	var p := UI.portrait(self)
	for i in names.size():
		var fs := 15 if p else 17
		var bh := 40 if p else 42
		var b := UI.button(str(names[i]), col, fs, Vector2(0, bh), 21) if i == current else UI.soft_button(str(names[i]), fs, Vector2(0, bh), col, 21)
		if p:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func() -> void:
			host.sfx("confirm")
			cb.call(idx))
		h.add_child(b)
	return h
