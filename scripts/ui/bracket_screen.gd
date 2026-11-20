extends Control
## 大会画面。intro=true で開幕（初戦の相手）、false で今日の結果。done を発行。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cast = preload("res://scripts/data/cast.gd")
const Tour = preload("res://scripts/sim/tournament.gd")

signal done

var host: Node
var game: Node
var comp: RefCounted
var t: Dictionary
var intro := true

func setup(h: Node, a: Dictionary) -> void:
	host = h
	game = h.game
	comp = a.comp
	t = a.t
	intro = bool(a.get("intro", true))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var portrait := UI.portrait(self)
	UI.backdrop(self, "arena", 0.0)
	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.06, 0.15, 0.55)
	UI.full(veil)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.glass(28, Vector4(34, 26, 34, 26), 0.93))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(minf(UI.vsize(self).x - 32, 860), 0)
	add_child(p)
	var v := UI.vbox(14)
	p.add_child(v)
	var cap := UI.label("TOURNAMENT" if intro else "RESULT", 15, UI.SEA, "bold")
	v.add_child(cap)
	v.add_child(UI.title_label(str(t.name), 34 if not portrait else 28, UI.INK))
	var info := UI.hbox(8)
	info.add_child(UI.chip("%d日目" % int(t.get("day", 1)), UI.SEA, 14))
	info.add_child(UI.chip("団体戦" if comp.kind == "team" else "シングルス", UI.VIOLET, 14))
	info.add_child(UI.chip("残り %d %s" % [comp.bracket.size(), "校" if comp.kind == "team" else "名"], UI.INK_SOFT, 14))
	v.add_child(info)
	v.add_child(UI.hsep())
	if intro:
		_build_intro(v)
	else:
		_build_result(v)
	var row := UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	if intro and comp.kind == "team":
		var ord := UI.soft_button("オーダーを確認", 18, Vector2(190, 52))
		ord.pressed.connect(func() -> void:
			host.sfx("confirm")
			var s: Control = host.open_screen("res://scripts/ui/plan_screen.gd", {})
			s.tab = 2
			s.refresh_content())
		row.add_child(ord)
	var go := UI.button("試合会場へ" if intro else "次へ", UI.SEA, 20, Vector2(200, 54))
	go.pressed.connect(func() -> void:
		host.sfx("confirm")
		done.emit())
	row.add_child(go)
	v.add_child(row)
	UI.slide_in(p, Vector2(0, 20), 0.35)

func _build_intro(v: VBoxContainer) -> void:
	var opp: String = comp.our_opponent()
	if opp == "":
		v.add_child(UI.label("汐風の出番はありません。", 18, UI.INK_SOFT, "medium"))
		return
	v.add_child(UI.label("%s の相手" % comp.round_name(), 15, UI.INK_FAINT, "bold"))
	var h := UI.hbox(18)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var us := UI.title_label("汐風高校" if comp.kind == "team" else "青木 桜", 30, Color("2f5fb0"))
	h.add_child(us)
	h.add_child(UI.label("VS", 26, UI.CORAL, "display"))
	h.add_child(UI.title_label(comp.display_name(opp), 30, Color("b84040")))
	v.add_child(h)
	var note := ""
	if comp.kind == "team":
		var lu: Dictionary = game.lineup if not game.lineup.is_empty() else Tour.auto_lineup(game, "shiokaze")
		var avg := 0.0
		for k in ["S1", "S2", "S3", "S4"]:
			avg += Tour.rating(game, str(lu[k]))
		var oavg := 0.0
		var olu := Tour.auto_lineup(game, opp)
		for k in ["S1", "S2", "S3", "S4"]:
			oavg += Tour.rating(game, str(olu[k]))
		var diff: float = (avg - oavg) / 4.0
		note = "戦力差の見立て：%s" % ("こちらが優勢" if diff > 3 else ("互角" if diff > -3 else "相手が格上"))
		if game.has_met("fuko"):
			note += "（楓子の記録より）"
	else:
		var d2 := Tour.rating(game, "sakura") - Tour.rating(game, opp)
		note = "見立て：%s" % ("桜が優勢" if d2 > 3 else ("互角" if d2 > -3 else "相手が格上"))
	v.add_child(UI.label(note, 17, UI.INK_SOFT, "medium"))

func _build_result(v: VBoxContainer) -> void:
	if comp.match_log.is_empty():
		v.add_child(UI.label("汐風の試合はありませんでした。", 17, UI.INK_SOFT, "medium"))
	for r: Dictionary in comp.match_log:
		var row := PanelContainer.new()
		var won := bool(r.won)
		row.add_theme_stylebox_override("panel", UI.box(Color(0.9, 0.95, 1.0) if won else Color(1, 0.93, 0.94), 14, UI.SEA if won else UI.CORAL, 1, false, Vector4(16, 8, 16, 8)))
		var h := UI.hbox(14)
		var rl := UI.label(str(r.round), 16, UI.INK_SOFT, "bold")
		rl.custom_minimum_size = Vector2(90, 0)
		h.add_child(rl)
		var ol := UI.label("vs " + comp.display_name(str(r.opp)), 17, UI.INK, "medium")
		ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(ol)
		h.add_child(UI.label(str(r.score), 15, UI.INK_SOFT, "medium"))
		h.add_child(UI.chip("勝ち" if won else "負け", UI.SEA if won else UI.CORAL, 14))
		row.add_child(h)
		v.add_child(row)
	var msg := ""
	var col := UI.SEA
	if comp.done():
		if comp.champion == comp.our_key():
			msg = "優勝！　汐風の名前がいちばん上に刻まれた。"
			col = UI.GOLD.darkened(0.15)
		else:
			msg = "大会終了。優勝は %s。" % comp.display_name(comp.champion)
			col = UI.INK_SOFT
			if comp.our_alive == false:
				msg = "汐風は %d勝で敗退。　優勝は %s。" % [comp.our_wins, comp.display_name(comp.champion)]
	elif comp.our_alive:
		msg = "汐風は勝ち残り、明日へ。"
	else:
		msg = "汐風はここで敗退。"
		col = UI.CORAL
	v.add_child(UI.label(msg, 20, col, "display"))
