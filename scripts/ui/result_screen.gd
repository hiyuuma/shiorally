extends Control
## 年度末の結果。評価ランク・成績・関係のまとめ。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cast = preload("res://scripts/data/cast.gd")

var host: Node
var game: Node
var res: Dictionary = {}
var _rank := ""

func setup(h: Node, a: Dictionary) -> void:
	host = h
	game = h.game
	res = a

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var portrait := UI.portrait(self)
	_rank = str(res.get("rank", "D"))
	UI.backdrop(self, "classroom_evening", 0.0)
	var veil := ColorRect.new()
	veil.color = Color(0.04, 0.06, 0.14, 0.5)
	UI.full(veil)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.glass(30, Vector4(36, 26, 36, 26), 0.94))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(minf(UI.vsize(self).x - 30, 880), UI.vsize(self).y - 48)
	add_child(p)
	var v := UI.vbox(14)
	p.add_child(v)
	v.add_child(UI.label("一年間の記録", 15, UI.SEA, "bold"))
	if _is_true_end():
		v.add_child(UI.label("TRUE END", 13, UI.GOLD.darkened(0.15), "bold"))
	v.add_child(UI.title_label("スマッシュ・ガールズ　年度末", 34 if not portrait else 28, UI.INK))
	var head := UI.hbox(18)
	var rv := UI.vbox(0)
	rv.custom_minimum_size.x = 96 if not portrait else 108
	rv.add_child(UI.label("評価", 14, UI.INK_FAINT, "bold"))
	var rl := UI.title_label(_rank, 96 if not portrait else 104, _rank_color())
	rv.add_child(rl)
	head.add_child(rv)
	var sv := UI.vbox(6)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_child(UI.wrap_label(_summary(), 19, UI.INK, "medium"))
	var best: String = str(host.save.best_rank())
	if best == "":
		best = _rank
	sv.add_child(UI.label("総合点 %d ／ 最高評価 %s" % [int(res.get("score", 0)), best], 15, UI.INK_SOFT, "bold"))
	head.add_child(sv)
	v.add_child(head)
	v.add_child(UI.label("結末：%s" % _ending_name(), 18, UI.GOLD.darkened(0.15) if _is_true_end() else UI.INK_SOFT, "bold"))
	v.add_child(UI.hsep())
	var g := UI.grid(3, 10, 10)
	for hid: String in Cast.HEROINES:
		g.add_child(_rel_card(hid))
	v.add_child(UI.scroll(g))
	v.add_child(UI.hsep())
	var extra := UI.hbox(10)
	if _is_true_end():
		var hid := str(res.get("ending", "")).split("_")[0]
		var after := UI.soft_button("After Storyを読む", 15 if portrait else 17, Vector2(0, 44), UI.VIOLET)
		after.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		after.pressed.connect(func() -> void:
			host.sfx("confirm")
			host.play_after_story(hid, res))
		extra.add_child(after)
	var share := UI.soft_button("シェアカード", 15 if portrait else 17, Vector2(0, 44), UI.GOLD)
	share.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share.pressed.connect(_share_card)
	extra.add_child(share)
	v.add_child(extra)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_END
	var rep := UI.soft_button("回収レポート", 15 if portrait else 17, Vector2(0, 52), UI.GOLD)
	rep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep.pressed.connect(func() -> void:
		host.sfx("confirm")
		host.open_screen("res://scripts/ui/gallery_screen.gd", {"tab": 4}))
	row.add_child(rep)
	var gal := UI.soft_button("ギャラリー", 15 if portrait else 17, Vector2(0, 52), UI.VIOLET)
	gal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gal.pressed.connect(func() -> void:
		host.sfx("confirm")
		host.open_screen("res://scripts/ui/gallery_screen.gd", {}))
	row.add_child(gal)
	var ttl := UI.soft_button("タイトルへ", 15 if portrait else 17, Vector2(0, 52))
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.pressed.connect(func() -> void:
		host.sfx("confirm")
		host.return_to_title())
	row.add_child(ttl)
	v.add_child(row)
	UI.fade_in(p, 0.5)

func _share_card() -> void:
	host.sfx("confirm")
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1350)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.gui_disable_input = true
	add_child(vp)
	var card: Control = load("res://scripts/ui/share_card.gd").new()
	card.setup(host, res)
	vp.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		host.toast("シェアカードを生成できませんでした", UI.CORAL)
		return
	var png := img.save_png_to_buffer()
	if png.is_empty():
		host.toast("シェアカードを生成できませんでした", UI.CORAL)
		return
	if OS.has_feature("web"):
		var data := "data:image/png;base64," + Marshalls.raw_to_base64(png)
		var arg := JSON.stringify(data)
		var js := "window.smgShareImage ? window.smgShareImage(%s, 'smash-girls-ending.png') : (window.smgDownloadDataUrl ? window.smgDownloadDataUrl(%s, 'smash-girls-ending.png') : 'failed')" % [arg, arg]
		JavaScriptBridge.eval(js, true)
		host.toast("シェアカードを準備しました", UI.GOLD)
	else:
		var path := "user://smash_girls_ending.png"
		if img.save_png(path) == OK:
			host.toast("シェアカードを保存しました: %s" % ProjectSettings.globalize_path(path), UI.GOLD)
		else:
			host.toast("シェアカードを保存できませんでした", UI.CORAL)

func _rank_color() -> Color:
	match _rank:
		"S": return Color("e0a020")
		"A": return Color("d0563c")
		"B": return Color("2f7fd0")
		"C": return Color("37b6a6")
	return UI.INK_SOFT

func _is_true_end() -> bool:
	return str(res.get("ending", "")).ends_with("_end_true")

func _ending_name() -> String:
	var eid := str(res.get("ending", ""))
	var hid := eid.split("_")[0]
	var who := Cast.display_name(hid) if Cast.is_heroine(hid) else ""
	if eid.ends_with("_end_true"):
		return "%s・TRUE END" % who
	if eid.ends_with("_end_r"):
		return "%s・恋愛エンド" % who
	if eid.ends_with("_end_f"):
		return "%s・友情エンド" % who
	if eid.ends_with("_end_open"):
		return "%s・未完のエンド" % who
	return "ノーマルエンド"

func _summary() -> String:
	var t := str(res.get("T", "t0"))
	var team := {"t3": "全国優勝", "t2": "県優勝・全国出場", "t1": "県ベスト8", "t0": "県予選敗退"}.get(t, "県予選敗退")
	var lines: Array = ["夏の成績：%s" % team]
	if game.flag("fall_win"):
		lines.append("秋季県団体：優勝")
	elif game.flag("fall_best4"):
		lines.append("秋季県団体：ベスト4")
	if game.flag("winter_win"):
		lines.append("冬季交流大会：優勝")
	lines.append("部の雰囲気：%d ／ 指導力：%.0f" % [int(game.team), game.coach_skill])
	var r: String = game.route_heroine()
	if r != "":
		lines.append("選んだ道：%sとの%s" % [Cast.display_name(r), "恋愛" if game.route_mode() == "r" else "友情"])
	else:
		lines.append("選んだ道：誰とも決めずに終えた一年")
	return "\n".join(lines)

func _rel_card(hid: String) -> Control:
	var col: Color = Cast.color_of(hid)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(col, 0.1), 18, Color(col, 0.4), 1, false, Vector4(12, 10, 12, 10)))
	var v := UI.vbox(4)
	var hh := UI.hbox(8)
	hh.add_child(UI.face(hid, 38, col))
	hh.add_child(UI.label(Cast.display_name(hid), 18, UI.INK, "bold"))
	v.add_child(hh)
	var b: float = float(game.bond(hid))
	v.add_child(UI.hearts(b, UI.CORAL, 16))
	v.add_child(UI.label(_state(hid), 13, UI.INK_SOFT, "medium"))
	p.add_child(v)
	return p

func _state(hid: String) -> String:
	if game.flag("couple_" + hid):
		return "恋人になった"
	if game.flag("friend_pact") and game.route_heroine() == hid:
		return "最高の相棒"
	if game.route_heroine() == hid:
		return "言葉を交わせずに終えた"
	if game.bond(hid) >= 50:
		return "かけがえのない仲間"
	return "仲間"
