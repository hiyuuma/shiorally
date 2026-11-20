extends "res://scripts/ui/overlay_base.gd"
## ヒロインのプロフィールと関係の状態。

var hid := ""

func _init() -> void:
	title_text = "プロフィール"
	subtitle_text = "3人との関係"
	accent = UI.CORAL

func _met(h: String) -> bool:
	return game.has_met(h)

func _build_content(b: VBoxContainer) -> void:
	if hid == "":
		hid = str(args.get("id", "sakura"))
	if not Cast.is_heroine(hid) or not _met(hid):
		hid = "sakura"
	var names: Array = []
	for h: String in Cast.HEROINES:
		names.append(Cast.display_name(h) if _met(h) else "？？？")
	b.add_child(tabs(names, Cast.HEROINES.find(hid), func(i: int) -> void:
		if _met(Cast.HEROINES[i]):
			hid = Cast.HEROINES[i]
			refresh_content(), Cast.color_of(hid)))
	var col: Color = Cast.color_of(hid)
	var split: BoxContainer = UI.vbox(10) if portrait else UI.hbox(20)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(split)
	# 立ち絵カード
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(col.lightened(0.82), 1.0), 24, Color(col, 0.35), 2, false, Vector4(0, 0, 0, 0)))
	card.clip_contents = true
	card.custom_minimum_size = Vector2(380, 0) if not portrait else Vector2(0, 360)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var holder := Control.new()
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(holder)
	var sp := UI.image(Cast.sprite_path(hid, "smile", "uniform"), true)
	sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	holder.add_child(sp)
	holder.resized.connect(func() -> void:
		var t: Texture2D = sp.texture
		if t == null:
			return
		var w := holder.size.x * (1.25 if not portrait else 0.75)
		var h := w * float(t.get_height()) / float(t.get_width())
		sp.size = Vector2(w, h)
		sp.position = Vector2((holder.size.x - w) / 2.0, holder.size.y * 0.04))
	split.add_child(card)
	# 情報
	var info := UI.vbox(10)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := UI.scroll(info)
	split.add_child(sc)
	var nm := UI.hbox(12)
	nm.add_child(UI.title_label(str(Cast.FULL_NAMES[hid]), 34, UI.INK))
	var rd := UI.label(str(Cast.READINGS[hid]), 15, UI.INK_FAINT, "medium")
	rd.size_flags_vertical = Control.SIZE_SHRINK_END
	nm.add_child(rd)
	info.add_child(nm)
	info.add_child(UI.chip(str(Cast.ROLE_LABEL[hid]), col, 14))
	info.add_child(UI.wrap_label(str(Cast.PROFILE[hid]), 17, UI.INK_SOFT, "medium"))
	info.add_child(UI.hsep())
	var rel := UI.grid(2, 14, 8)
	rel.add_child(UI.label("好感", 16, UI.INK_SOFT, "bold"))
	var bh := UI.hbox(10)
	bh.add_child(UI.hearts(game.bond(hid), UI.CORAL, 22))
	bh.add_child(UI.label(str(int(game.bond(hid))), 16, UI.INK, "bold"))
	rel.add_child(bh)
	rel.add_child(UI.label("信頼", 16, UI.INK_SOFT, "bold"))
	var th := UI.hbox(10)
	th.add_child(UI.bar(game.trust(hid), 100, UI.SEA, 12, 220))
	th.add_child(UI.label(str(int(game.trust(hid))), 16, UI.INK, "bold"))
	rel.add_child(th)
	rel.add_child(UI.label("関係", 16, UI.INK_SOFT, "bold"))
	rel.add_child(UI.label(_status(), 17, col.darkened(0.15), "bold"))
	info.add_child(rel)
	var av: Dictionary = game.availability(hid)
	if not bool(av.ok):
		info.add_child(UI.label("いまは会えない：" + str(av.why), 14, UI.INK_FAINT, "medium"))
	info.add_child(UI.hsep())
	var sk := PanelContainer.new()
	var unlocked: bool = game.flag("skill_" + hid)
	sk.add_theme_stylebox_override("panel", UI.box(Color(col, 0.1) if unlocked else Color(0.94, 0.95, 0.97), 18, Color(col, 0.4) if unlocked else Color(0, 0, 0, 0.05), 1, false, Vector4(16, 10, 16, 12)))
	var skv := UI.vbox(4)
	var skh := UI.hbox(8)
	skh.add_child(UI.label("奥義", 13, UI.INK_FAINT, "bold"))
	skh.add_child(UI.label(str(Cast.SKILL_NAMES[hid]) if unlocked else "？？？（物語の中で目覚める）", 19, col.darkened(0.1) if unlocked else UI.INK_FAINT, "display"))
	skv.add_child(skh)
	if unlocked:
		skv.add_child(UI.wrap_label(str(Cast.SKILL_DESC[hid]), 14, UI.INK_SOFT, "medium"))
	sk.add_child(skv)
	info.add_child(sk)
	var n := 0
	for k: String in game.seen:
		if k.begins_with(hid + "_"):
			n += 1
	info.add_child(UI.label("見た物語：%d 話" % n, 14, UI.INK_FAINT, "medium"))
	if hid == "fuko":
		var fw: Dictionary = game.fuko_work
		info.add_child(UI.label("分析の成果：報告 %d／検証 %d／説明 %d名" % [int(fw.reports), int(fw.verified), (fw.explained as Array).size()], 14, UI.VIOLET, "bold"))

func _status() -> String:
	var h: String = game.route_heroine()
	if h == hid:
		if game.flag("couple_" + hid):
			return "恋人"
		return "恋愛ルート" if game.route_mode() == "r" else "友情ルート（相棒）"
	if h != "":
		return "大切な仲間"
	var b: float = game.bond(hid)
	if b >= 60:
		return "特別な存在になりつつある"
	if b >= 35:
		return "気の置けない仲"
	if b >= 15:
		return "顔なじみ"
	return "知り合ったばかり"
