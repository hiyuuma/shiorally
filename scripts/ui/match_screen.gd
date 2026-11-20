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
	var flash_side := -1
	var flash_t := 0.0
	var side_a_color := Color("5b7fd6")
	var side_b_color := Color("e05a5a")
	func _process(delta: float) -> void:
		if flash_t > 0.0:
			flash_t = maxf(0.0, flash_t - delta)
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
		# ボールと軌跡
		for i in trail.size():
			var p: Vector2 = trail[i]
			draw_circle(_map(p), 2.0 + i, Color(1, 0.75, 0.3, 0.1 * (i + 1)))
		var bp := _map(ball)
		draw_circle(bp + Vector2(3, 9), 6.0, Color(0, 0, 0, 0.22))
		draw_circle(bp, 8.0, Color("ffb347"))
		draw_circle(bp - Vector2(2, 2), 3.0, Color(1, 1, 1, 0.85))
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
var speed_btn: Button
var _portrait := false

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
	var col := UI.vbox(10)
	UI.full(col)
	col.offset_left = 22
	col.offset_right = -22
	col.offset_top = 16
	col.offset_bottom = -16
	add_child(col)
	var top := UI.hbox(12)
	title_l = UI.title_label(str(args.get("title", "試合")), 22 if not _portrait else 20, Color.WHITE)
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
	board.add_theme_stylebox_override("panel", UI.box(Color(0.04, 0.07, 0.15, 0.85), 22, Color(1, 1, 1, 0.18), 1, true, Vector4(24, 12, 24, 12)))
	col.add_child(board)
	var bh := UI.hbox(18)
	board.add_child(bh)
	var la := UI.vbox(2)
	la.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	la.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_a = UI.label("", 22 if not _portrait else 19, Color("a8c4ff"), "bold")
	serve_a = UI.label("", 13, UI.GOLD, "bold")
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
	pts_a = UI.title_label("0", 54 if not _portrait else 46, Color.WHITE)
	var pdash := UI.label("-", 34, Color(1, 1, 1, 0.5), "display")
	pts_b = UI.title_label("0", 54 if not _portrait else 46, Color.WHITE)
	for c: Control in [pts_a, pdash, pts_b]:
		(c as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		prow.add_child(c)
	center.add_child(prow)
	var lb := UI.vbox(2)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_b = UI.label("", 22 if not _portrait else 19, Color("ffb0b0"), "bold")
	name_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	serve_b = UI.label("", 13, UI.GOLD, "bold")
	serve_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lb.add_child(name_b)
	lb.add_child(serve_b)
	bh.add_child(lb)
	# 中央：台＋実況
	var mid := UI.hbox(14) if not _portrait else UI.vbox(10)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(mid)
	table = TableView.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.size_flags_stretch_ratio = 1.4
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(table)
	var fp := PanelContainer.new()
	fp.add_theme_stylebox_override("panel", UI.box(Color(0.04, 0.07, 0.15, 0.7), 18, Color(1, 1, 1, 0.12), 1, false, Vector4(16, 12, 16, 12)))
	fp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _portrait:
		fp.size_flags_vertical = Control.SIZE_FILL
		fp.custom_minimum_size = Vector2(0, 270)
	mid.add_child(fp)
	var fv := UI.vbox(8)
	fp.add_child(fv)
	fv.add_child(UI.label("実況", 14, Color(1, 1, 1, 0.55), "bold"))
	feed = UI.vbox(4)
	feed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fv.add_child(feed)
	insight_l = UI.wrap_label("", 14, Color("d7c8ff"), "medium")
	fv.add_child(insight_l)
	# 指示バー
	var cmd := PanelContainer.new()
	cmd.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.9), 24, Color.WHITE, 1, true, Vector4(18, 12, 18, 12)))
	col.add_child(cmd)
	var cv := UI.vbox(8) if _portrait else UI.hbox(14)
	cmd.add_child(cv)
	var cpb := UI.vbox(2)
	cpb.add_child(UI.label("声援", 13, UI.INK_SOFT, "bold"))
	cp_row = UI.hbox(5)
	cpb.add_child(cp_row)
	cv.add_child(cpb)
	var g := UI.grid(3 if _portrait else 6, 8, 8)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_child(g)
	cmd_row = g
	for spec: Array in [["attack", "攻めていこう", "1CP・攻撃↑", UI.CORAL], ["defend", "一本粘ろう", "1CP・守備↑", UI.SEA], ["calm", "落ち着いて", "1CP・流れを切る", UI.MINT],
			["sig_sakura", "桜花の先手", "2CP・奥義", Cast.color_of("sakura")], ["sig_fuko", "見える一手", "2CP・奥義", Cast.color_of("fuko")], ["timeout", "タイムアウト", "1試合1回", UI.INK_SOFT]]:
		var b := UI.soft_button("%s\n%s" % [spec[1], spec[2]], 15, Vector2(0, 58), spec[3], 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: String = spec[0]
		b.pressed.connect(func() -> void: _command(k))
		g.add_child(b)
		cheer_btns[k] = b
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

func _feed(text: String, color: Color = Color(0.9, 0.93, 1.0)) -> void:
	var l := UI.wrap_label(text, 16, color, "medium")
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
		"sig_sakura":
			msg = sim.signature("sakura")
			if msg != "":
				_cutin("sakura", msg)
		"sig_fuko":
			msg = sim.signature("fuko")
			if msg != "":
				_cutin("fuko", msg)
				_feed("楓子　" + sim.tendency_text(), Color("d7c8ff"))
		"timeout":
			msg = sim.timeout()
			if msg != "":
				host.sfx("notify")
				_feed("汐風ベンチ、タイムアウト。呼吸を整える。", UI.GOLD)
	if msg == "":
		host.sfx("invalid")
	_refresh()

func _cutin(h: String, skill: String) -> void:
	host.sfx("skill")
	var layer := Control.new()
	UI.full(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_layer.add_child(layer)
	var vs := UI.vsize(self)
	var band := ColorRect.new()
	band.color = Color(Cast.color_of(h), 0.88)
	band.position = Vector2(0, vs.y * 0.32)
	band.size = Vector2(vs.x, vs.y * 0.3)
	layer.add_child(band)
	var sp := TextureRect.new()
	sp.texture = UI.tex(Cast.sprite_path(h, "focus", "sport"))
	sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sp.position = Vector2(vs.x * 0.08, vs.y * 0.32)
	sp.size = Vector2(vs.x * 0.36, vs.y * 0.3)
	sp.clip_contents = true
	layer.add_child(sp)
	if sp.texture != null:
		var at := AtlasTexture.new()
		at.atlas = sp.texture
		var tw0: float = sp.texture.get_width()
		at.region = Rect2(0, 0, tw0, tw0 * 0.6)
		sp.texture = at
	var l := UI.shadowed(UI.title_label(skill, 52 if not _portrait else 40, Color.WHITE), Color(0, 0, 0, 0.5), Vector2(0, 3))
	l.position = Vector2(vs.x * 0.46, vs.y * 0.4)
	layer.add_child(l)
	var sub := UI.label("SIGNATURE", 18, Color(1, 1, 1, 0.75), "bold")
	sub.position = Vector2(vs.x * 0.46, vs.y * 0.36)
	layer.add_child(sub)
	layer.position.x = -vs.x * 0.3
	layer.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(layer, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(layer, "modulate:a", 1.0, 0.18)
	tw.tween_interval(0.9)
	tw.tween_property(layer, "modulate:a", 0.0, 0.3)
	tw.tween_callback(layer.queue_free)
	_feed("★ %s！" % skill, Cast.color_of(h).lightened(0.4))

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
	_refresh()
	_feed("試合開始。%s のサーブから。" % ("汐風" if sim.server == 0 else "相手"), Color(1, 1, 1, 0.7))
	_playing = true
	while not sim.finished:
		if not is_inside_tree():
			return 0
		if _auto:
			sim.auto_cheer = true
			sim.play_out()
			break
		var wait := 1.15 / _speed
		await get_tree().create_timer(wait * 0.55).timeout
		var ev: Dictionary = sim.step()
		await _animate_point(ev)
		if str(ev.note) != "":
			_feed(str(ev.note), Color("ffc9a0"))
		var who := "汐風" if int(ev.winner) == 0 else Tour.school_short(game, str(sim.b.school))
		var server_name := "・".join((sim.a if int(ev.server) == 0 else sim.b).names)
		_feed("%s → %s、%sの得点" % [server_name + "のサーブ", str(ev.text), who], Color("a8c4ff") if int(ev.winner) == 0 else Color("ffb0b0"))
		host.sfx("point" if int(ev.winner) == 0 else "hit")
		if sim.is_close() and not _close_music:
			_close_music = true
			host.music("match_close")
		if bool(ev.get("game_end", false)):
			var gs: Array = ev.game_score
			host.sfx("game")
			_banner("ゲーム %s" % ("汐風" if gs[0] > gs[1] else "相手"), "%d - %d" % [gs[0], gs[1]], UI.SEA if gs[0] > gs[1] else UI.CORAL)
			_refresh()
			pts_a.text = str(gs[0])
			pts_b.text = str(gs[1])
			await get_tree().create_timer(1.4 / _speed).timeout
		_refresh()
		await get_tree().create_timer(wait * 0.45).timeout
	_playing = false
	_refresh()
	if _close_music:
		_close_music = false
		host.music("match")
	return int(sim.winner)

func _animate_point(ev: Dictionary) -> void:
	var srv := int(ev.server)
	var w := int(ev.winner)
	var hits := 2 + (randi() % 4)
	var x_from := 0.05 if srv == 0 else 0.95
	table.trail.clear()
	table.ball = Vector2(x_from, randf_range(0.2, 0.8))
	var dur := 0.12 / _speed
	for i in hits:
		var to_b := (i % 2 == 0) == (srv == 0)
		var target := Vector2(randf_range(0.6, 0.95) if to_b else randf_range(0.05, 0.4), randf_range(0.12, 0.88))
		if i == hits - 1:
			target.x = randf_range(0.6, 0.98) if w == 0 else randf_range(0.02, 0.4)
		var tw := create_tween()
		tw.tween_property(table, "ball", target, dur)
		await tw.finished
		table.trail.append(target)
		if table.trail.size() > 4:
			table.trail.pop_front()
	table.flash_side = w
	table.flash_t = 1.0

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
	var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "試合結果", "body": "%s\n%s　%s" % ["・".join(sim.a.names) + " vs " + "・".join(sim.b.names), "勝利" if won else "敗戦", score], "options": ["次へ"]})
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
