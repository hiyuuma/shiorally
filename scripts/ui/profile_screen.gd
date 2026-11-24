extends "res://scripts/ui/overlay_base.gd"
## 登場人物のプロフィール。学校別の一覧から個別詳細を開く。

var hid := ""

func _init() -> void:
	title_text = "プロフィール"
	subtitle_text = "登場人物との関係"
	accent = UI.CORAL

func _met(h: String) -> bool:
	return game.has_met(h)

func _build_content(b: VBoxContainer) -> void:
	var want := str(args.get("id", ""))
	if want != "" and Cast.is_target(want) and _met(want):
		hid = want
	if hid != "" and (not Cast.is_target(hid) or not _met(hid)):
		hid = ""
	if hid == "":
		_build_directory(b)
	else:
		_build_detail(b)

# ================================================================ 一覧
func _build_directory(b: VBoxContainer) -> void:
	var intro := UI.wrap_label("学校ごとに、出会った選手と関係を振り返る。カードをタップすると詳細を開く。", 14, UI.INK_SOFT, "medium")
	b.add_child(intro)
	var list := UI.vbox(14)
	var sc := UI.scroll(list)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(sc)
	for school: String in Cast.SCHOOL_ORDER:
		var ids: Array = Cast.targets_for_school(school, true)
		if ids.is_empty():
			continue
		var head := UI.hbox(8)
		head.add_child(UI.title_label(str(Cast.SCHOOL_LABELS.get(school, school)), 21, UI.INK))
		head.add_child(UI.chip("%d名" % ids.size(), Cast.color_of(str(ids[0])), 12))
		list.add_child(head)
		var g := UI.grid(2 if portrait else 3, 10, 10)
		for id: String in ids:
			g.add_child(_person_card(id))
		list.add_child(g)

func _person_card(id: String) -> Control:
	var met := _met(id)
	var col := Cast.color_of(id)
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.9), 18, Color(col, 0.28), 1, true, Vector4(12, 10, 12, 10)))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := UI.vbox(5)
	p.add_child(v)
	var top := UI.hbox(8)
	top.add_child(UI.face(id, 46 if portrait else 54, col))
	var mid := UI.vbox(0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(UI.label(Cast.display_name(id) if met else "？？？", 17 if portrait else 18, UI.INK, "bold"))
	mid.add_child(UI.label("%s %d年" % [Cast.school_label_of(id), Cast.grade_of(id)], 11, UI.INK_FAINT, "medium"))
	top.add_child(mid)
	v.add_child(top)
	if met:
		v.add_child(UI.wrap_label(Cast.role_text(id), 11, col.darkened(0.15), "bold"))
		var rel := UI.hbox(6)
		rel.add_child(UI.hearts(game.bond(id), UI.CORAL, 12))
		rel.add_child(UI.label("♥%d" % int(game.bond(id)), 10, UI.CORAL, "bold"))
		rel.add_child(UI.label("信%d" % int(game.trust(id)), 10, UI.SEA, "bold"))
		v.add_child(rel)
	else:
		v.add_child(UI.label("まだ出会っていない", 11, UI.INK_FAINT, "medium"))
	p.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and met:
			host.sfx("confirm")
			hid = id
			refresh_content())
	return p

# ================================================================ 詳細
func _build_detail(b: VBoxContainer) -> void:
	var top := UI.hbox(8)
	var back := UI.soft_button("‹ 一覧へ", 14, Vector2(96, 36), Cast.color_of(hid))
	back.pressed.connect(func() -> void:
		host.sfx("cancel")
		hid = ""
		refresh_content())
	top.add_child(back)
	top.add_child(UI.label("%s ／ %s" % [Cast.school_label_of(hid), Cast.role_label(hid)], 13, UI.INK_FAINT, "medium"))
	b.add_child(top)
	var col: Color = Cast.color_of(hid)
	var split: BoxContainer = UI.vbox(10) if portrait else UI.hbox(20)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(split)
	# 立ち絵カード
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(col.lightened(0.82), 1.0), 24, Color(col, 0.35), 2, false, Vector4(0, 0, 0, 0)))
	card.clip_contents = true
	card.custom_minimum_size = Vector2(380, 0) if not portrait else Vector2(0, 340)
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
	nm.add_child(UI.title_label(Cast.full_name(hid), 34, UI.INK))
	var rd := UI.label(Cast.reading(hid), 15, UI.INK_FAINT, "medium")
	rd.size_flags_vertical = Control.SIZE_SHRINK_END
	nm.add_child(rd)
	info.add_child(nm)
	info.add_child(UI.chip(Cast.role_label(hid), col, 14))
	info.add_child(UI.wrap_label(Cast.profile(hid), 17, UI.INK_SOFT, "medium"))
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
	skh.add_child(UI.label(Cast.skill_name(hid) if unlocked else "？？？（物語の中で目覚める）", 19, col.darkened(0.1) if unlocked else UI.INK_FAINT, "display"))
	skv.add_child(skh)
	if unlocked:
		skv.add_child(UI.wrap_label(Cast.skill_desc(hid), 14, UI.INK_SOFT, "medium"))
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
	_build_relationships(info)

func _build_relationships(info: VBoxContainer) -> void:
	var rels: Array = Cast.relationships_for(hid)
	if rels.is_empty():
		return
	info.add_child(UI.hsep())
	info.add_child(UI.label("主な関係", 15, UI.INK_SOFT, "bold"))
	for i in mini(4, rels.size()):
		var r: Dictionary = rels[i]
		var other := str(r.get("b", "")) if str(r.get("a", "")) == hid else str(r.get("a", ""))
		var other_name := "一毅" if other == "you" else Cast.display_name(other)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.72), 14, Color(0, 0, 0, 0.05), 1, false, Vector4(12, 8, 12, 9)))
		var v := UI.vbox(3)
		var h := UI.hbox(6)
		h.add_child(UI.label(other_name, 15, UI.INK, "bold"))
		h.add_child(UI.chip(str(r.get("category", "")), UI.VIOLET, 10))
		v.add_child(h)
		v.add_child(UI.wrap_label(str(r.get("current", "")), 12, UI.INK_SOFT, "medium"))
		p.add_child(v)
		info.add_child(p)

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
