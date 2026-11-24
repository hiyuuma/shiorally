extends Control
## 試合画面。mode=single（MatchSim を1試合）/ team（S1 S2 D S3 S4 の団体戦）。done({won, score}) を発行。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cast = preload("res://scripts/data/cast.gd")
const Tour = preload("res://scripts/sim/tournament.gd")
const MatchSim = preload("res://scripts/sim/match_sim.gd")

signal done(result: Dictionary)
signal _next_sub(auto: bool)

class TableView extends Control:
	var ball := Vector2(0.5, 0.5)
	var trail: Array = []
	var trail_h: Array = []
	var ball_h := 0.0
	var impact := Vector2(0.5, 0.5)
	var impact_t := 0.0
	var hit_pos := Vector2(0.5, 0.5)
	var hit_t := 0.0
	var flash_side := -1
	var flash_t := 0.0
	var side_a_color := Color("5b7fd6")
	var side_b_color := Color("e05a5a")
	func _process(delta: float) -> void:
		if flash_t > 0.0:
			flash_t = maxf(0.0, flash_t - delta)
		if impact_t > 0.0:
			impact_t = maxf(0.0, impact_t - delta * 2.6)
		if hit_t > 0.0:
			hit_t = maxf(0.0, hit_t - delta * 3.8)
		queue_redraw()
	func _map(p: Vector2) -> Vector2:
		var fy := size.y * 0.17
		var ny := size.y * 0.87
		var cx := size.x * 0.5
		var far_half := size.x * 0.31
		var near_half := size.x * 0.46
		var t := clampf(p.y, 0.0, 1.0)
		var y := lerp(fy, ny, t)
		var half := lerp(far_half, near_half, t)
		return Vector2(cx + (clampf(p.x, 0.0, 1.0) - 0.5) * 2.0 * half, y)
	func _draw() -> void:
		var quad := PackedVector2Array([_map(Vector2(0, 0)), _map(Vector2(1, 0)), _map(Vector2(1, 1)), _map(Vector2(0, 1))])
		# 床への影
		var shadow := PackedVector2Array()
		for p in quad:
			shadow.append(p + Vector2(8, 18))
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.28))
		# 天板：奥を濃く、手前を明るく
		for i in 8:
			var y0 := float(i) / 8.0
			var y1 := float(i + 1) / 8.0
			var strip := PackedVector2Array([_map(Vector2(0, y0)), _map(Vector2(1, y0)), _map(Vector2(1, y1)), _map(Vector2(0, y1))])
			draw_colored_polygon(strip, Color("174b86").lerp(Color("3a86d6"), y0 * 0.85))
		var border := quad.duplicate()
		border.append(quad[0])
		draw_polyline(border, Color(1, 1, 1, 0.92), 3.0, true)
		draw_line(_map(Vector2(0.5, 0)), _map(Vector2(0.5, 1)), Color(1, 1, 1, 0.3), 1.5)
		# ネット
		var nl := _map(Vector2(0, 0.5))
		var nr := _map(Vector2(1, 0.5))
		var nh := size.y * 0.075
		draw_rect(Rect2(Vector2(nl.x, nl.y - nh), Vector2(nr.x - nl.x, nh + 3)), Color(0.03, 0.06, 0.12, 0.32))
		var net_top := PackedVector2Array([Vector2(nl.x, nl.y - nh), Vector2(nr.x, nr.y - nh), Vector2(nr.x, nr.y + 3), Vector2(nl.x, nl.y + 3)])
		draw_colored_polygon(net_top, Color(0.88, 0.92, 1.0, 0.18))
		var cols := 18
		for i in cols + 1:
			var x := lerpf(nl.x, nr.x, float(i) / cols)
			draw_line(Vector2(x, nl.y - nh), Vector2(x, nl.y + 3), Color(1, 1, 1, 0.28), 1.0)
		for j in 3:
			var yy := lerpf(nl.y - nh, nl.y + 3, float(j) / 3.0)
			draw_line(Vector2(nl.x, yy), Vector2(nr.x, yy), Color(1, 1, 1, 0.22), 1.0)
		draw_line(Vector2(nl.x, nl.y - nh), Vector2(nr.x, nr.y - nh), Color(0.96, 0.97, 1.0), 3.0)
		draw_line(Vector2(nl.x, nl.y - nh), Vector2(nl.x, nl.y + 10), Color(0.9, 0.92, 0.96), 4.0)
		draw_line(Vector2(nr.x, nr.y - nh), Vector2(nr.x, nr.y + 10), Color(0.9, 0.92, 0.96), 4.0)
		# 得点フラッシュ
		if flash_t > 0.0 and flash_side >= 0:
			var half := PackedVector2Array([_map(Vector2(0, 0)), _map(Vector2(0.5, 0)), _map(Vector2(0.5, 1)), _map(Vector2(0, 1))]) if flash_side == 1 else PackedVector2Array([_map(Vector2(0.5, 0)), _map(Vector2(1, 0)), _map(Vector2(1, 1)), _map(Vector2(0.5, 1))])
			draw_colored_polygon(half, Color(1, 0.85, 0.3, 0.2 * flash_t))
		# 着弾の波紋
		if impact_t > 0.0:
			var ip := _map(impact)
			var k := 1.0 - impact_t
			draw_arc(ip, 8.0 + k * 28.0, 0.0, TAU, 32, Color(1, 0.82, 0.38, 0.55 * impact_t), 2.5, true)
			draw_circle(ip, 4.0 + k * 6.0, Color(1, 0.9, 0.6, 0.18 * impact_t))
		# ボールと軌跡（高さを影で表現）
		for i in trail.size():
			var p: Vector2 = trail[i]
			var th: float = float(trail_h[i]) if i < trail_h.size() else 0.0
			var tp := _map(p) - Vector2(0, th)
			draw_circle(tp, 1.8 + i * 0.65, Color(1, 0.76, 0.3, 0.07 * (i + 1)))
		var bp := _map(ball)
		var lift := Vector2(0, ball_h)
		var shadow_scale := clampf(1.0 - ball_h / 110.0, 0.45, 1.0)
		draw_circle(bp + Vector2(3, 9), 6.5 * shadow_scale, Color(0, 0, 0, 0.26 * shadow_scale))
		var on_ball := bp - lift
		draw_circle(on_ball, 13.0, Color(1, 0.72, 0.26, 0.12))
		draw_circle(on_ball, 8.0, Color("ffb347"))
		draw_circle(on_ball - Vector2(2, 2), 3.0, Color(1, 1, 1, 0.9))
		if hit_t > 0.0:
			var hp := _map(hit_pos) - Vector2(0, ball_h)
			draw_arc(hp, 12.0 + (1.0 - hit_t) * 16.0, 0.0, TAU, 24, Color(1, 1, 1, 0.55 * hit_t), 2.0, true)
		draw_rect(Rect2(Vector2(0, size.y - 4), Vector2(size.x * 0.48, 4)), side_a_color)
		draw_rect(Rect2(Vector2(size.x * 0.52, size.y - 4), Vector2(size.x * 0.48, 4)), side_b_color)

var host: Node
var game: Node
var args: Dictionary
var mode := "single"
var sim: RefCounted
var opp := ""
var lu_a: Dictionary
var lu_b: Dictionary
var sub_idx := 0
var team_wins := [0, 0]
var sub_results: Array = []
var _auto := false
var _speed := 1.0
var _timer := 0.0
var _playing := false
var _rally_anim := false
var _close_music := false
var _practice := false

var table: TableView
var name_a: Label
var name_b: Label
var games_a: Label
var games_b: Label
var pts_a: Label
var pts_b: Label
var serve_a: Label
var serve_b: Label
var feed: VBoxContainer
var cp_row: HBoxContainer
var cmd_row: Control
var cheer_btns: Dictionary = {}
var team_row: HBoxContainer
var title_l: Label
var insight_l: Label
var banner_layer: Control
var fx_layer: Control
var status_l: Label
var rally_chip: PanelContainer
var rally_l: Label
var speed_btn: Button
var _portrait := false
var _reduced := false
var _cutin_active := false
var _intro_shown := false
var _stats := {"points": 0, "max_rally": 0, "signatures": 0, "cheers": 0}

func setup(h: Node, a: Dictionary) -> void:
	host = h
	game = h.game
	args = a
	mode = str(a.get("mode", "single"))
	_practice = bool(a.get("practice", false))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_portrait = UI.portrait(self)
	_reduced = game.tune("ui.reduced_motion", 0.0) > 0.5
	_build()
	host.music("match")
	if mode == "team":
		opp = str(args.opp)
		lu_a = game.lineup if not game.lineup.is_empty() else Tour.auto_lineup(game, "shiokaze")
		lu_b = Tour.auto_lineup(game, opp)
		_team_loop.call_deferred()
	else:
		sim = args.sim
		_single_loop.call_deferred()

# ================================================================ 構築
func _build() -> void:
	var bgid := "yunagi_gym" if _practice else "arena"
	UI.backdrop(self, bgid, 0.0)
	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.06, 0.14, 0.62)
	UI.full(veil)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var vs := UI.vsize(self)
	var col := UI.vbox(8)
	UI.full(col)
	col.offset_left = 22
	col.offset_right = -22
	col.offset_top = 10
	col.offset_bottom = -10
	add_child(col)
	var top := UI.hbox(12)
	title_l = UI.title_label(str(args.get("title", "試合")), 22 if not _portrait else 18, Color.WHITE)
	top.add_child(title_l)
	top.add_child(UI.spacer(0, 0, true))
	speed_btn = UI.ghost_button("速度 ×1", 15, Vector2(96, 36))
	speed_btn.pressed.connect(_toggle_speed)
	top.add_child(speed_btn)
	var skip := UI.ghost_button("結果まで進める", 15, Vector2(140, 36))
	skip.pressed.connect(_skip_to_end)
	top.add_child(skip)
	col.add_child(top)
	team_row = UI.hbox(8)
	col.add_child(team_row)
	# 得点板
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", UI.box(Color(0.04, 0.07, 0.15, 0.85), 22, Color(1, 1, 1, 0.18), 1, true, Vector4(22, 8, 22, 8)))
	col.add_child(board)
	var bh := UI.hbox(18)
	board.add_child(bh)
	var la := UI.vbox(2)
	la.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	la.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_a = UI.label("", 22 if not _portrait else 18, Color("a8c4ff"), "bold")
	serve_a = UI.label("", 12, UI.GOLD, "bold")
	la.add_child(name_a)
	la.add_child(serve_a)
	bh.add_child(la)
	# 中央：上段がゲーム、下段がポイント
	var center := UI.vbox(1)
	center.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bh.add_child(center)
	var grow := UI.hbox(7)
	grow.alignment = BoxContainer.ALIGNMENT_CENTER
	var glab := UI.label("ゲーム", 11, Color(1, 1, 1, 0.55), "bold")
	glab.custom_minimum_size = Vector2(50, 0)
	glab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grow.add_child(glab)
	games_a = UI.label("0", 24, Color(1, 1, 1, 0.82), "display")
	var gdash := UI.label("-", 18, Color(1, 1, 1, 0.45), "display")
	games_b = UI.label("0", 24, Color(1, 1, 1, 0.82), "display")
	for c: Control in [games_a, gdash, games_b]:
		(c as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grow.add_child(c)
	center.add_child(grow)
	var prow := UI.hbox(7)
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	var plab := UI.label("ポイント", 11, UI.GOLD, "bold")
	plab.custom_minimum_size = Vector2(50, 0)
	plab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prow.add_child(plab)
	pts_a = UI.title_label("0", 54 if not _portrait else 42, Color.WHITE)
	var pdash := UI.label("-", 34, Color(1, 1, 1, 0.5), "display")
	pts_b = UI.title_label("0", 54 if not _portrait else 42, Color.WHITE)
	for c: Control in [pts_a, pdash, pts_b]:
		(c as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		prow.add_child(c)
	center.add_child(prow)
	status_l = UI.label("", 10, UI.GOLD, "bold")
	status_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(status_l)
	var lb := UI.vbox(2)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_b = UI.label("", 22 if not _portrait else 18, Color("ffb0b0"), "bold")
	name_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	serve_b = UI.label("", 12, UI.GOLD, "bold")
	serve_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lb.add_child(name_b)
	lb.add_child(serve_b)
	bh.add_child(lb)
	# 中央：台＋実況
	var mid := UI.hbox(14) if not _portrait else UI.vbox(7)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(mid)
	table = TableView.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.size_flags_stretch_ratio = 1.4
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(table)
	rally_chip = PanelContainer.new()
	rally_chip.add_theme_stylebox_override("panel", UI.box(Color(0.02, 0.05, 0.1, 0.62), 12, Color(1, 1, 1, 0.22), 1, false, Vector4(9, 3, 9, 4)))
	rally_chip.position = Vector2(12, 12)
	rally_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rally_chip.visible = false
	rally_l = UI.label("", 12, Color.WHITE, "bold")
	rally_chip.add_child(rally_l)
	table.add_child(rally_chip)
	var fp := PanelContainer.new()
	fp.add_theme_stylebox_override("panel", UI.box(Color(0.04, 0.07, 0.15, 0.7), 18, Color(1, 1, 1, 0.12), 1, false, Vector4(16, 12, 16, 12)))
	fp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _portrait:
		fp.size_flags_vertical = Control.SIZE_FILL
		fp.custom_minimum_size = Vector2(0, clampf(vs.y * 0.26, 175.0, 220.0))
	mid.add_child(fp)
	var fv := UI.vbox(8)
	fp.add_child(fv)
	fv.add_child(UI.label("実況", 14, Color(1, 1, 1, 0.55), "bold"))
	feed = UI.vbox(4)
	feed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fv.add_child(feed)
	insight_l = UI.wrap_label("", 13 if _portrait else 14, Color("d7c8ff"), "medium")
	fv.add_child(insight_l)
	# 指示バー
	var cmd := PanelContainer.new()
	cmd.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.9), 24, Color.WHITE, 1, true, Vector4(14, 7, 14, 7)))
	col.add_child(cmd)
	var cv := UI.vbox(4) if _portrait else UI.hbox(14)
	cmd.add_child(cv)
	var cpb := UI.vbox(2)
	cpb.add_child(UI.label("声援", 11, UI.INK_SOFT, "bold"))
	cp_row = UI.hbox(5)
	cpb.add_child(cp_row)
	cv.add_child(cpb)
	var g := UI.grid(3 if _portrait else 6, 7, 7)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_child(g)
	cmd_row = g
	var cmd_h := clampf(vs.y * 0.052, 44.0, 50.0) if _portrait else 58.0
	for spec: Array in [["attack", "攻めていこう", "1CP・攻撃↑", UI.CORAL], ["defend", "一本粘ろう", "1CP・守備↑", UI.SEA], ["calm", "落ち着いて", "1CP・流れを切る", UI.MINT],
			["sig_sakura", "桜花の先手", "2CP・奥義", Cast.color_of("sakura")], ["sig_fuko", "見える一手", "2CP・奥義", Cast.color_of("fuko")], ["timeout", "タイムアウト", "1試合1回", UI.INK_SOFT]]:
		var b := UI.soft_button("%s\n%s" % [spec[1], spec[2]], 13 if _portrait else 15, Vector2(0, cmd_h), spec[3], 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: String = spec[0]
		b.pressed.connect(func() -> void: _command(k))
		g.add_child(b)
		cheer_btns[k] = b
	fx_layer = Control.new()
	UI.full(fx_layer)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	banner_layer = Control.new()
	UI.full(banner_layer)
	banner_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banner_layer)
	if _portrait:
		vs = vs

func _toggle_speed() -> void:
	_speed = 2.5 if _speed < 2.0 else (1.0 if _speed > 2.0 else 2.0)
	speed_btn.text = "速度 ×%s" % ("1" if _speed == 1.0 else ("2" if _speed == 2.0 else "3"))

func _skip_to_end() -> void:
	_auto = true

# ================================================================ 表示更新
func _refresh() -> void:
	if sim == null:
		return
	name_a.text = "・".join(sim.a.names) + "（汐風）" if sim.a.school == "shiokaze" else "・".join(sim.a.names)
	name_b.text = "%s（%s）" % ["・".join(sim.b.names), Tour.school_short(game, str(sim.b.school))]
	games_a.text = str(sim.games[0])
	games_b.text = str(sim.games[1])
	pts_a.text = str(sim.points[0])
	pts_b.text = str(sim.points[1])
	serve_a.text = "● サーブ" if sim.server == 0 else ""
	serve_b.text = "サーブ ●" if sim.server == 1 else ""
	UI.clear(cp_row)
	for i in 5:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(22, 22)
		pip.add_theme_stylebox_override("panel", UI.box(UI.GOLD if i < sim.cp else Color(0.85, 0.88, 0.93), 11, Color.WHITE, 2, false, Vector4.ZERO))
		cp_row.add_child(pip)
	var cool: bool = sim.cooldown > 0
	for k in ["attack", "defend", "calm"]:
		cheer_btns[k].disabled = not sim.can_cheer()
		cheer_btns[k].tooltip_text = "次の声援まで %d点" % sim.cooldown if cool else ""
	cheer_btns.sig_sakura.visible = str(sim.a.skill).contains("sakura")
	cheer_btns.sig_sakura.disabled = not sim.can_signature("sakura")
	cheer_btns.sig_fuko.visible = str(sim.a.skill).contains("fuko")
	cheer_btns.sig_fuko.disabled = not sim.can_signature("fuko")
	cheer_btns.timeout.disabled = not sim.can_timeout()
	insight_l.text = ("楓子：" + sim.tendency_text()) if game.has_met("fuko") else ""
	status_l.text = _status_text()
	status_l.add_theme_color_override("font_color", UI.CORAL if sim.game_point_for() >= 0 or sim.is_deuce() else Color(1, 1, 1, 0.42))

func _side_label(i: int) -> String:
	if i == 0:
		return "汐風"
	return Tour.school_short(game, str(sim.b.school))

func _status_text() -> String:
	if sim.is_deuce():
		return "DEUCE"
	var gp: int = sim.game_point_for()
	if gp >= 0:
		if int(sim.games[gp]) >= 2:
			return "MATCH POINT  %s" % _side_label(gp)
		return "GAME POINT  %s" % _side_label(gp)
	return "第%dゲーム" % (int(sim.games[0]) + int(sim.games[1]) + 1)

func _feed(text: String, color: Color = Color(0.9, 0.93, 1.0)) -> void:
	var l := UI.wrap_label(text, 15 if _portrait else 16, color, "medium")
	feed.add_child(l)
	UI.fade_in(l, 0.15)
	while feed.get_child_count() > (5 if not _portrait else 3):
		var c := feed.get_child(0)
		feed.remove_child(c)
		c.queue_free()

func _command(k: String) -> void:
	if sim == null or sim.finished:
		return
	var msg := ""
	match k:
		"attack", "defend", "calm":
			msg = sim.cheer(k)
			if msg != "":
				host.sfx("confirm")
				_feed("一毅　" + msg, UI.GOLD)
				_stats["cheers"] += 1
		"sig_sakura":
			msg = sim.signature("sakura")
			if msg != "":
				_stats["signatures"] += 1
				await _cutin("sakura", msg)
		"sig_fuko":
			msg = sim.signature("fuko")
			if msg != "":
				_stats["signatures"] += 1
				await _cutin("fuko", msg)
				_feed("楓子　" + sim.tendency_text(), Color("d7c8ff"))
		"timeout":
			msg = sim.timeout()
			if msg != "":
				host.sfx("notify")
				_feed("汐風ベンチ、タイムアウト。呼吸を整える。", UI.GOLD)
				_stats["cheers"] += 1
	if msg == "":
		host.sfx("invalid")
	_refresh()

func _cutin(h: String, skill: String) -> void:
	_cutin_active = true
	host.sfx("skill")
	if fx_layer != null and is_instance_valid(fx_layer):
		for c in fx_layer.get_children():
			c.queue_free()
	if rally_chip != null:
		rally_chip.visible = false
	var layer := Control.new()
	UI.full(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	banner_layer.add_child(layer)
	var vs := UI.vsize(self)
	var accent := Cast.color_of(h)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08, 0.82)
	UI.full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var content := Control.new()
	UI.full(content)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(content)
	# 斜めの帯と集中線
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([Vector2(-vs.x * 0.12, vs.y * 0.18), Vector2(vs.x * 1.12, vs.y * 0.09),
		Vector2(vs.x * 1.12, vs.y * 0.82), Vector2(-vs.x * 0.12, vs.y * 0.91)])
	band.color = Color(accent, 0.94)
	content.add_child(band)
	var stripe := Polygon2D.new()
	stripe.polygon = PackedVector2Array([Vector2(-vs.x * 0.12, vs.y * 0.20), Vector2(vs.x * 1.12, vs.y * 0.11),
		Vector2(vs.x * 1.12, vs.y * 0.18), Vector2(-vs.x * 0.12, vs.y * 0.27)])
	stripe.color = Color(1, 1, 1, 0.16)
	content.add_child(stripe)
	for i in 7:
		var yy := vs.y * (0.22 + i * 0.095)
		var line := Polygon2D.new()
		line.polygon = PackedVector2Array([Vector2(-vs.x * 0.1, yy), Vector2(vs.x * 1.1, yy - vs.y * 0.06),
			Vector2(vs.x * 1.1, yy - vs.y * 0.058), Vector2(-vs.x * 0.1, yy + 1.5)])
		line.color = Color(1, 1, 1, 0.05 + (i % 3) * 0.025)
		content.add_child(line)
	# 立ち絵
	var sp := TextureRect.new()
	sp.texture = UI.tex(Cast.sprite_path(h, "focus", "sport"))
	if sp.texture == null:
		sp.texture = UI.tex(Cast.sprite_path(h, "focus", "uniform"))
	sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sp.position = Vector2(vs.x * 0.02, vs.y * (0.10 if not _portrait else 0.08))
	sp.size = Vector2(vs.x * (0.42 if not _portrait else 0.40), vs.y * 0.8)
	sp.clip_contents = true
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(sp)
	var glow := ColorRect.new()
	glow.color = Color(1, 1, 1, 0.10)
	glow.position = Vector2(vs.x * 0.02, vs.y * 0.14)
	glow.size = Vector2(vs.x * 0.40, 3)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(glow)
	# テキスト
	var tag := UI.label("SIGNATURE PLAY", 14, Color(1, 1, 1, 0.72), "bold")
	tag.position = Vector2(vs.x * (0.48 if not _portrait else 0.46), vs.y * 0.25)
	content.add_child(tag)
	var nm := UI.label(Cast.display_name(h), 18, Color(1, 1, 1, 0.86), "bold")
	nm.position = Vector2(vs.x * (0.48 if not _portrait else 0.46), vs.y * 0.30)
	content.add_child(nm)
	var l := UI.shadowed(UI.title_label(skill, 52 if not _portrait else 34, Color.WHITE), Color(0, 0, 0, 0.42), Vector2(0, 3))
	l.position = Vector2(vs.x * (0.48 if not _portrait else 0.46), vs.y * 0.36)
	l.size = Vector2(vs.x * (0.48 if not _portrait else 0.50), 90)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(l)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.72)
	rule.position = Vector2(vs.x * (0.48 if not _portrait else 0.46), vs.y * 0.51)
	rule.size = Vector2(vs.x * (0.34 if not _portrait else 0.40), 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(rule)
	var hint := UI.label("ここで、流れを変える。", 16, Color(1, 1, 1, 0.78), "medium")
	hint.position = Vector2(vs.x * (0.48 if not _portrait else 0.46), vs.y * 0.54)
	content.add_child(hint)
	content.pivot_offset = vs * 0.5
	content.position.x = -vs.x * 0.10
	content.scale = Vector2(0.97, 0.97)
	layer.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(layer, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(content, "position:x", 0.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(content, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not _reduced:
		var flash := ColorRect.new()
		flash.color = Color(1, 1, 1, 0.0)
		UI.full(flash)
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(flash)
		var ft := flash.create_tween()
		ft.tween_property(flash, "color:a", 0.42, 0.08)
		ft.tween_property(flash, "color:a", 0.0, 0.24)
	tw.tween_interval(1.15 if not _reduced else 0.8)
	tw.tween_property(layer, "modulate:a", 0.0, 0.28)
	await tw.finished
	layer.queue_free()
	_cutin_active = false
	_feed("★ %s！" % skill, accent.lightened(0.4))

func _banner(text: String, sub: String = "", color: Color = UI.SEA) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(color, 0.92), 28, Color.WHITE, 2, true, Vector4(40, 16, 40, 18)))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UI.vbox(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var l := UI.title_label(text, 40, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	if sub != "":
		var s := UI.label(sub, 18, Color(1, 1, 1, 0.9), "medium")
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	banner_layer.add_child(p)
	p.pivot_offset = Vector2(200, 50)
	p.scale = Vector2(0.85, 0.85)
	p.modulate.a = 0.0
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.chain().tween_interval(1.1)
	tw.chain().tween_property(p, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(p.queue_free)

# ================================================================ 1試合
func _play_sim() -> int:
	_stats = {"points": 0, "max_rally": 0, "signatures": 0, "cheers": 0, "won": 0, "lost": 0}
	_refresh()
	if not _intro_shown:
		_intro_shown = true
		_banner("MATCH START", "%s  vs  %s" % ["・".join(sim.a.names), "・".join(sim.b.names)], UI.SEA)
		await get_tree().create_timer(1.0).timeout
	_feed("試合開始。%s のサーブから。" % ("汐風" if sim.server == 0 else "相手"), Color(1, 1, 1, 0.7))
	_playing = true
	while not sim.finished:
		if not is_inside_tree():
			return 0
		while _cutin_active and not sim.finished:
			await get_tree().process_frame
		if _auto:
			sim.auto_cheer = true
			sim.play_out()
			break
		var wait := 1.15 / _speed
		await get_tree().create_timer(wait * 0.55).timeout
		while _cutin_active and not sim.finished:
			await get_tree().process_frame
		var ev: Dictionary = sim.step()
		var hits: int = await _animate_point(ev)
		_stats["points"] += 1
		_stats["max_rally"] = maxi(int(_stats["max_rally"]), hits)
		_show_point_fx(ev, hits)
		if str(ev.note) != "":
			_feed(str(ev.note), Color("ffc9a0"))
		var who := "汐風" if int(ev.winner) == 0 else Tour.school_short(game, str(sim.b.school))
		var server_name := "・".join((sim.a if int(ev.server) == 0 else sim.b).names)
		_feed("%s → %s、%sの得点（%d球）" % [server_name + "のサーブ", str(ev.text), who, hits], Color("a8c4ff") if int(ev.winner) == 0 else Color("ffb0b0"))
		host.sfx("point" if int(ev.winner) == 0 else "hit")
		if sim.is_close() and not _close_music:
			_close_music = true
			host.music("match_close")
		if bool(ev.get("game_end", false)):
			var gs: Array = ev.game_score
			host.sfx("game")
			_banner("GAME  %s" % ("汐風" if gs[0] > gs[1] else "相手"), "%d - %d" % [gs[0], gs[1]], UI.SEA if gs[0] > gs[1] else UI.CORAL)
			_refresh()
			pts_a.text = str(gs[0])
			pts_b.text = str(gs[1])
			await get_tree().create_timer(1.4 / _speed).timeout
		_refresh()
		await get_tree().create_timer(wait * 0.45).timeout
	_playing = false
	if rally_chip != null:
		rally_chip.visible = false
	_refresh()
	if _close_music:
		_close_music = false
		host.music("match")
	return int(sim.winner)

func _ball_arc(t: float, from: Vector2, to: Vector2, arc: float) -> void:
	if not is_instance_valid(table):
		return
	table.ball = from.lerp(to, t)
	table.ball_h = sin(t * PI) * arc

func _show_point_fx(ev: Dictionary, hits: int) -> void:
	var w := int(ev.winner)
	var accent := UI.SEA if w == 0 else UI.CORAL
	_pulse_label(pts_a if w == 0 else pts_b)
	_spawn_point_pop(w, "+1", accent)
	if w == 0:
		_stats["won"] += 1
	else:
		_stats["lost"] += 1
	if bool(ev.get("game_end", false)):
		_pulse_label(games_a if w == 0 else games_b)

func _pulse_label(l: Label) -> void:
	if l == null or not is_instance_valid(l):
		return
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2(1.24, 1.24)
	l.modulate = Color(1.25, 1.12, 0.82, 1.0)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate", Color.WHITE, 0.34)

func _spawn_point_pop(side: int, text: String, color: Color) -> void:
	if fx_layer == null or not is_instance_valid(fx_layer):
		return
	var rect := table.get_global_rect()
	var point := rect.position + Vector2(rect.size.x * (0.30 if side == 0 else 0.70), 18)
	var local := fx_layer.get_global_transform().affine_inverse() * point
	var l := UI.shadowed(UI.title_label(text, 26, color), Color(0, 0, 0, 0.42), Vector2(0, 2))
	l.position = local - Vector2(18, 30)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(l)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 28, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 1.0, 0.08)
	tw.tween_property(l, "modulate:a", 0.0, 0.18)
	tw.tween_callback(l.queue_free)

func _animate_point(ev: Dictionary) -> int:
	var srv := int(ev.server)
	var w := int(ev.winner)
	var hits := 2 + (randi() % 5)
	var x_from := 0.05 if srv == 0 else 0.95
	table.trail.clear()
	table.trail_h.clear()
	table.ball = Vector2(x_from, randf_range(0.2, 0.8))
	table.ball_h = 0.0
	rally_chip.visible = true
	var dur := (0.11 if not _reduced else 0.08) / _speed
	for i in hits:
		var to_b := (i % 2 == 0) == (srv == 0)
		var target := Vector2(randf_range(0.6, 0.95) if to_b else randf_range(0.05, 0.4), randf_range(0.12, 0.88))
		if i == hits - 1:
			target.x = randf_range(0.6, 0.98) if w == 0 else randf_range(0.02, 0.4)
		var from := table.ball
		var arc := randf_range(22.0, 44.0) * (1.0 if not _reduced else 0.45)
		rally_l.text = "RALLY  %d" % (i + 1)
		var tw := create_tween()
		tw.tween_method(_ball_arc.bind(from, target, arc), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw.finished
		table.ball_h = 0.0
		table.hit_pos = target
		table.hit_t = 1.0
		for j in 2:
			var tt := 0.52 + j * 0.18
			table.trail.append(from.lerp(target, tt))
			table.trail_h.append(sin(tt * PI) * arc)
		if table.trail.size() > 7:
			table.trail.pop_front()
		if table.trail_h.size() > 7:
			table.trail_h.pop_front()
	table.flash_side = w
	table.flash_t = 1.0
	table.impact = table.ball
	table.impact_t = 1.0
	return hits

func _single_loop() -> void:
	if bool(args.get("tutorial", false)):
		await _tutorial()
	var w := await _play_sim()
	var won := w == 0
	host.sfx("team" if won else "game")
	_banner("勝利！" if won else "敗戦", sim.games_text(), UI.SEA if won else UI.CORAL)
	await get_tree().create_timer(1.8).timeout
	await _result_card(won, sim.games_text())
	done.emit({"won": won, "score": sim.games_text()})

func _tutorial() -> void:
	var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "試合の指揮（チュートリアル）",
		"body": "試合は自動で1点ずつ進みます。一毅はベンチから声援を送れます。\n・声援は開始時3CP、ゲームを取るたび+1（最大5）\n・通常の声援は1CP、奥義は2CP。使うと2点の間は次の声援を送れません\n・タイムアウトは1試合1回。相手の連続得点を止めます\n・楓子は観測できた相手の得点パターンだけを伝えます\nこの練習試合の結果は成績に影響しません。",
		"options": ["はじめる"]})
	await dlg.chosen

func _result_card(won: bool, score: String) -> void:
	var body := "%s\n%s　%s\n\n最大ラリー　%d球\n奥義　%d回　　声援　%d回\n獲得ポイント　%d - %d" % [
		"・".join(sim.a.names) + " vs " + "・".join(sim.b.names), "勝利" if won else "敗戦", score,
		int(_stats["max_rally"]), int(_stats["signatures"]), int(_stats["cheers"]), int(_stats["won"]), int(_stats["lost"])]
	var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "試合結果", "body": body, "options": ["次へ"]})
	await dlg.chosen

# ================================================================ 団体戦
func _team_chips() -> void:
	UI.clear(team_row)
	var total := UI.chip("団体　汐風 %d - %d %s" % [team_wins[0], team_wins[1], Tour.school_short(game, opp)], UI.SEA_DEEP, 16)
	team_row.add_child(total)
	for i in Tour.ORDER.size():
		var slot: String = Tour.ORDER[i]
		var txt := slot
		var col := Color(1, 1, 1, 0.35)
		if i < sub_results.size():
			var r: Dictionary = sub_results[i]
			txt = "%s %s" % [slot, "○" if int(r.winner) == 0 else "●"]
			col = UI.SEA if int(r.winner) == 0 else UI.CORAL
		elif i == sub_idx:
			txt = slot + " 試合中"
			col = UI.GOLD
		team_row.add_child(UI.chip(txt, col, 14))

func _names(ids: Array) -> String:
	var n: Array = []
	for p: String in ids:
		n.append(str(game.roster.players[p].short))
	return "・".join(n)

func _team_loop() -> void:
	_team_chips()
	var seed := int(args.get("seed", 1))
	while team_wins[0] < 3 and team_wins[1] < 3 and sub_idx < Tour.ORDER.size():
		var slot: String = Tour.ORDER[sub_idx]
		var ida: Array = Tour.sub_ids(lu_a, slot)
		var idb: Array = Tour.sub_ids(lu_b, slot)
		sim = MatchSim.new()
		sim.setup(Tour.side_for(game, ida, "shiokaze"), Tour.side_for(game, idb, opp), seed + sub_idx * 7919, slot == "D")
		feed.get_children().map(func(c: Node) -> void: c.queue_free())
		_team_chips()
		_refresh()
		if not _auto:
			var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "%s　%s" % [slot, "ダブルス" if slot == "D" else "シングルス"],
				"body": "汐風：%s\n%s：%s\n\n団体 %d - %d" % [_names(ida), Tour.school_short(game, opp), _names(idb), team_wins[0], team_wins[1]],
				"options": ["ベンチで指揮する", "この試合は任せる", "団体戦の結果まで進める"]})
			var r: int = await dlg.chosen
			if r == 2:
				_auto = true
			elif r == 1:
				sim.auto_cheer = true
				sim.play_out()
		var w := await _play_sim()
		team_wins[w] += 1
		sub_results.append({"slot": slot, "winner": w, "score": sim.games_text()})
		host.sfx("game")
		_feed("%s　%s　%s" % [slot, "勝ち" if w == 0 else "負け", sim.games_text()], UI.GOLD)
		if not _auto:
			_banner("%s %s" % [slot, "勝利" if w == 0 else "敗戦"], "団体 %d - %d" % [team_wins[0], team_wins[1]], UI.SEA if w == 0 else UI.CORAL)
			await get_tree().create_timer(1.6).timeout
		sub_idx += 1
	_team_chips()
	var won: bool = team_wins[0] >= 3
	host.sfx("team")
	_banner("団体戦 勝利！" if won else "団体戦 敗退", "汐風 %d - %d %s" % [team_wins[0], team_wins[1], Tour.school_short(game, opp)], UI.SEA if won else UI.CORAL)
	await get_tree().create_timer(2.0).timeout
	var lines: Array = []
	for r2: Dictionary in sub_results:
		lines.append("%s　%s　%s" % [str(r2.slot), "○" if int(r2.winner) == 0 else "●", str(r2.score)])
	var dlg2: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "団体戦の結果　%s" % ("勝利" if won else "敗退"), "body": "汐風 %d - %d %s\n\n%s" % [team_wins[0], team_wins[1], Tour.school_name(game, opp), "\n".join(lines)], "options": ["次へ"]})
	await dlg2.chosen
	done.emit({"won": won, "score": "%d-%d" % [team_wins[0], team_wins[1]], "subs": sub_results})
