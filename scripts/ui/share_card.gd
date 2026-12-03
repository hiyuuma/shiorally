extends Control
## エンディングシェアカード。SubViewport(1080x1350)に描画してPNG化する。
## 画面表示はせず、ResultScreen から生成だけに使う。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cast = preload("res://scripts/data/cast.gd")

var host: Node
var game: Node
var res: Dictionary = {}
var _hid := ""
var _ending := ""

func setup(h: Node, a: Dictionary) -> void:
	host = h
	game = h.game
	res = a

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending = str(res.get("ending", "end_normal"))
	_hid = _ending.split("_")[0]
	if not Cast.is_heroine(_hid):
		_hid = ""
	_build()

func _type_label() -> String:
	if _ending.ends_with("_end_true"):
		return "TRUE END"
	if _ending.ends_with("_end_r"):
		return "恋愛エンド"
	if _ending.ends_with("_end_f"):
		return "友情エンド"
	if _ending.ends_with("_end_open"):
		return "未完のエンド"
	return "ノーマルエンド"

func _type_color() -> Color:
	if _ending.ends_with("_end_true"):
		return UI.GOLD
	if _ending.ends_with("_end_r"):
		return UI.CORAL
	if _ending.ends_with("_end_f"):
		return UI.MINT
	if _ending.ends_with("_end_open"):
		return UI.VIOLET
	return UI.SEA

func _heroine_name() -> String:
	return Cast.full_name(_hid) if _hid != "" else "スマッシュ・ガールズ"

func _bg_path() -> String:
	if _hid != "":
		return "res://assets/cg/cg_%s_r.webp" % _hid
	return "res://assets/backgrounds/classroom_evening.webp"

func _build() -> void:
	custom_minimum_size = Vector2(1080, 1350)
	var col := Cast.color_of(_hid) if _hid != "" else UI.SEA
	var bg := UI.image(_bg_path())
	UI.full(bg)
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.1, 0.16)
	UI.full(dim)
	add_child(dim)
	var top := UI.gradient_rect(Color(0.02, 0.04, 0.1, 0.72), Color(0.02, 0.04, 0.1, 0.0), true)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 520
	add_child(top)
	var bottom := UI.gradient_rect(Color(0.02, 0.04, 0.1, 0.0), Color(0.02, 0.04, 0.1, 0.94), true)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_top = -820
	add_child(bottom)

	var bar := UI.hbox(14)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 56
	bar.offset_right = -56
	bar.offset_top = 50
	bar.offset_bottom = 112
	var brand := UI.label("SMASH GIRLS", 28, Color.WHITE, "display")
	UI.outline(brand, Color(0.02, 0.04, 0.1, 0.55), 6)
	bar.add_child(brand)
	var jp := UI.label("スマッシュ・ガールズ", 15, Color(1, 1, 1, 0.72), "bold")
	jp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(jp)
	bar.add_child(UI.spacer(0, 0, true))
	var tag := UI.chip("ENDING CARD", Color(1, 1, 1, 0.18), 14, false)
	(tag.get_child(0) as Label).add_theme_color_override("font_color", Color.WHITE)
	bar.add_child(tag)
	add_child(bar)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 56
	panel.offset_right = -56
	panel.offset_top = -620
	panel.offset_bottom = -54
	panel.add_theme_stylebox_override("panel", UI.box(Color(0.035, 0.06, 0.12, 0.9), 38,
		Color(1, 1, 1, 0.2), 2, true, Vector4(42, 34, 42, 30)))
	add_child(panel)

	var v := UI.vbox(13)
	panel.add_child(v)
	var head := UI.hbox(24)
	if _hid != "":
		head.add_child(UI.face(_hid, 112, col))
	var hv := UI.vbox(2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(UI.label(_type_label(), 21, _type_color(), "bold"))
	hv.add_child(UI.title_label(_heroine_name(), 50, Color.WHITE))
	hv.add_child(UI.label("汐風高校 女子卓球部　一年間の記録", 19, Color(1, 1, 1, 0.68), "medium"))
	head.add_child(hv)
	var rv := UI.vbox(0)
	rv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rlab := UI.label("RANK", 14, Color(1, 1, 1, 0.55), "bold")
	rlab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rlab)
	var rank := UI.title_label(str(res.get("rank", "D")), 78, _type_color())
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rank)
	head.add_child(rv)
	v.add_child(head)
	v.add_child(UI.hsep(Color(1, 1, 1, 0.18), 2))
	v.add_child(UI.wrap_label(_summary(), 20, Color(1, 1, 1, 0.86), "medium"))

	var stats := UI.hbox(14)
	for item: Array in [["総合点", str(int(res.get("score", 0)))], ["チーム", str(int(game.team))], ["指導力", "%.0f" % game.coach_skill]]:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.07), 18,
			Color(1, 1, 1, 0.12), 1, false, Vector4(18, 10, 18, 10)))
		var bv := UI.vbox(0)
		bv.add_child(UI.label(str(item[0]), 14, Color(1, 1, 1, 0.55), "bold"))
		bv.add_child(UI.title_label(str(item[1]), 34, Color.WHITE))
		box.add_child(bv)
		stats.add_child(box)
	v.add_child(stats)

	var foot := UI.hbox(10)
	foot.add_child(UI.label("PLAY TIME  %s" % _playtime(), 15, Color(1, 1, 1, 0.62), "bold"))
	foot.add_child(UI.spacer(0, 0, true))
	foot.add_child(UI.label("SMASH GIRLS  /  SHIOKAZE HIGH", 13, Color(1, 1, 1, 0.45), "bold"))
	v.add_child(foot)
	if _hid != "":
		var after: Dictionary = game.after_story(_hid)
		var closing := str(after.get("closing", ""))
		if closing != "":
			v.add_child(UI.hsep(Color(1, 1, 1, 0.12), 1))
			v.add_child(UI.wrap_label("After Story  ―  %s" % closing, 16, Color(1, 1, 1, 0.58), "medium"))

func _summary() -> String:
	var t := str(res.get("T", "t0"))
	var team := {"t3": "全国優勝", "t2": "県優勝・全国出場", "t1": "県ベスト8", "t0": "県予選敗退"}.get(t, "県予選敗退")
	var route := ""
	if game.route_heroine() != "":
		route = "　／　選んだ道：%sとの%s" % [Cast.display_name(game.route_heroine()), "恋愛" if game.route_mode() == "r" else "友情"]
	return "夏の成績：%s%s\n%s" % [team, route, _ending_name()]

func _ending_name() -> String:
	if _ending.ends_with("_end_true"):
		return "結末：%s・TRUE END" % Cast.display_name(_hid)
	if _ending.ends_with("_end_r"):
		return "結末：%s・恋愛エンド" % Cast.display_name(_hid)
	if _ending.ends_with("_end_f"):
		return "結末：%s・友情エンド" % Cast.display_name(_hid)
	if _ending.ends_with("_end_open"):
		return "結末：%s・未完のエンド" % Cast.display_name(_hid)
	return "結末：ノーマルエンド"

func _playtime() -> String:
	var total := int(game.playtime)
	var h := total / 3600
	var m := (total % 3600) / 60
	return "%d:%02d" % [h, m]
