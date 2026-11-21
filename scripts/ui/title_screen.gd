extends Control
## タイトル画面。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cast = preload("res://scripts/data/cast.gd")

var host: Node
var _audio_hint: Label

func setup(h: Node, _a: Dictionary) -> void:
	host = h

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rebuild()

func rebuild() -> void:
	_audio_hint = null
	for c in get_children():
		c.queue_free()
	var portrait := UI.portrait(self)
	var vs := UI.vsize(self)
	UI.backdrop(self, "road_sunset", 0.0)
	var g := UI.gradient_rect(Color(0.05, 0.1, 0.25, 0.05), Color(0.04, 0.07, 0.16, 0.7))
	UI.full(g)
	add_child(g)
	# 3人の立ち絵
	var order := ["akane", "sakura", "fuko"]
	var exprs := {"sakura": "smile", "akane": "smile", "fuko": "shy"}
	var outfits := {"sakura": "sport", "akane": "sport", "fuko": "uniform"}
	for i in 3:
		var id: String = order[i]
		var t := UI.tex(Cast.sprite_path(id, exprs[id], outfits[id]))
		if t == null:
			continue
		var sp := TextureRect.new()
		sp.texture = t
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := vs.y * (1.35 if not portrait else 0.78) * (1.06 if id == "sakura" else 1.0)
		var w := h * float(t.get_width()) / float(t.get_height())
		var cx: float = vs.x * float([0.44, 0.62, 0.8][i] if not portrait else [0.22, 0.5, 0.78][i])
		sp.size = Vector2(w, h)
		var y := vs.y * (0.08 if not portrait else 0.2) - (vs.y * 0.02 if id == "sakura" else 0.0)
		sp.position = Vector2(cx - w / 2.0, y + 40)
		add_child(sp)
		if id != "sakura":
			move_child(sp, get_child_count() - 1)
		sp.modulate.a = 0.0
		var tw := sp.create_tween().set_parallel(true)
		tw.tween_interval(0.15 * i)
		tw.chain().tween_property(sp, "position:y", y, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sp, "modulate:a", 1.0, 0.6)
	# 桜を前面に
	for c in get_children():
		if c is TextureRect and (c as TextureRect).texture == UI.tex(Cast.sprite_path("sakura", "smile", "sport")):
			move_child(c, get_child_count() - 1)
	var shade := UI.gradient_rect(Color(0.03, 0.06, 0.15, 0.0), Color(0.03, 0.06, 0.15, 0.85))
	shade.anchor_top = 0.62 if not portrait else 0.55
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	add_child(shade)
	# ロゴ
	var logo := UI.vbox(0)
	add_child(logo)
	var en := UI.label("SHIOKAZE  RALLY", 22 if not portrait else 20, Color(1, 1, 1, 0.85), "bold")
	logo.add_child(en)
	var jp := UI.shadowed(UI.outline(UI.title_label("汐風ラリー", 84 if not portrait else 72, Color.WHITE), Color("1d4f8f"), 14), Color(0, 0, 0, 0.35), Vector2(0, 5))
	logo.add_child(jp)
	var sub := UI.label("卓球部と、きみと過ごす一年。", 24 if not portrait else 22, Color("ffe7b0"), "display")
	logo.add_child(UI.shadowed(sub))
	if portrait:
		logo.position = Vector2(32, 40)
	else:
		logo.position = Vector2(48, 48)
	UI.fade_in(logo, 0.8, 0.3)
	# メニュー
	var menu := UI.vbox(12)
	menu.custom_minimum_size = Vector2(320 if not portrait else vs.x - 120, 0)
	add_child(menu)
	var has_save: bool = host.save.has_any_save()
	var items: Array = []
	if has_save:
		items.append(["つづきから", "continue", true])
	items.append_array([["はじめから", "new", true], ["ロード", "load", has_save], ["ギャラリー", "gallery", true], ["設定", "settings", true]])
	for i in items.size():
		var it: Array = items[i]
		var b := UI.button(str(it[0]), UI.SEA, 22, Vector2(0, 58), 29) if i == 0 else UI.soft_button(str(it[0]), 20, Vector2(0, 52), UI.SEA, 26)
		b.disabled = not bool(it[2])
		var act := str(it[1])
		b.pressed.connect(func() -> void: _act(act))
		menu.add_child(b)
		UI.fade_in(b, 0.35, 0.5 + 0.07 * i)
	menu.reset_size()
	if portrait:
		menu.position = Vector2(60, vs.y - 60 - (items.size() * 64))
	else:
		menu.position = Vector2(80, vs.y - 60 - (items.size() * 64))
	var foot_text := "© 汐風ラリー 制作版 v0.1（3人版）　画像・音楽はAI生成によるオリジナル素材"
	if portrait:
		foot_text = "© 汐風ラリー 制作版 v0.1（3人版）／AI生成素材"
	var foot := UI.label(foot_text, 13 if not portrait else 12, Color(1, 1, 1, 0.55), "medium")
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.anchor_left = 1.0
	foot.anchor_right = 1.0
	foot.offset_top = -30
	foot.offset_left = -620 if not portrait else -(vs.x - 20)
	foot.offset_right = -20
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(foot)
	var rank: String = host.save.best_rank()
	if rank != "":
		var c := UI.chip("最高評価 %s" % rank, UI.GOLD, 15)
		c.anchor_left = 1.0
		c.anchor_right = 1.0
		c.offset_left = -170
		c.offset_right = -24
		c.offset_top = 22
		add_child(c)
	# ブラウザは最初のタップまで音声を再生できないため、短く案内する。
	_audio_hint = UI.label("♪ タップで音声ON", 14, Color(1, 1, 1, 0.78), "medium")
	_audio_hint.anchor_left = 1.0
	_audio_hint.anchor_right = 1.0
	_audio_hint.offset_left = -220
	_audio_hint.offset_right = -24
	_audio_hint.offset_top = 58 if rank != "" else 26
	_audio_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_audio_hint)

func _process(_delta: float) -> void:
	if _audio_hint != null and is_instance_valid(_audio_hint) and AudioDirector.is_unlocked():
		_audio_hint.queue_free()
		_audio_hint = null

func _act(a: String) -> void:
	host.sfx("confirm")
	match a:
		"continue":
			host.load_game(host.save.latest_slot())
		"new":
			if host.save.has_any_save():
				var dlg: Control = host.open_screen("res://scripts/ui/confirm_dialog.gd", {"title": "はじめから", "body": "新しい一年を始めます。\n（セーブデータは消えません）", "options": ["はじめる", "やめる"]})
				var r: int = await dlg.chosen
				if r != 0:
					return
			host.new_game()
		"load":
			host.open_screen("res://scripts/ui/save_screen.gd", {"mode": "load"})
		"gallery":
			host.open_screen("res://scripts/ui/gallery_screen.gd", {})
		"settings":
			host.open_screen("res://scripts/ui/settings_screen.gd", {})
