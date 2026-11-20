extends Control
## 汎用の確認ダイアログ。chosen(index) を発行して閉じる。

const UI = preload("res://scripts/ui/ui_kit.gd")

signal chosen(index: int)
signal closed

var host: Node
var args: Dictionary

func setup(h: Node, a: Dictionary) -> void:
	host = h
	args = a

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.modal_dim(self, 0.55)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.glass(26, Vector4(32, 26, 32, 24), 0.96))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(minf(UI.vsize(self).x - 40, 560), 0)
	add_child(p)
	var v := UI.vbox(16)
	p.add_child(v)
	v.add_child(UI.heading(str(args.get("title", "確認")), UI.SEA, 24))
	var body := UI.wrap_label(str(args.get("body", "")), 18, UI.INK_SOFT, "medium")
	v.add_child(body)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var opts: Array = args.get("options", ["OK"])
	for i in opts.size():
		var b := UI.button(str(opts[i]), UI.SEA if i == 0 else UI.INK_FAINT, 19, Vector2(170, 52)) if i == 0 else UI.soft_button(str(opts[i]), 18, Vector2(170, 52))
		var idx := i
		b.pressed.connect(func() -> void:
			host.sfx("confirm" if idx == 0 else "cancel")
			chosen.emit(idx)
			closed.emit()
			queue_free())
		row.add_child(b)
	v.add_child(row)
	UI.fade_in(p, 0.2)
