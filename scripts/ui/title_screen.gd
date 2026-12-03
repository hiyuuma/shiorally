extends Control
## タイトル画面。キービジュアル1枚にロゴとメニューを重ねる。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cast = preload("res://scripts/data/cast.gd")
const KEY_ART := "res://assets/ui/title_key_art.webp"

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
	# 指定キービジュアル。16:9の画面では全体、縦画面では中央を基準にカバー表示する。
	var art := UI.image(KEY_ART)
	UI.full(art)
	add_child(art)
	UI.fade_in(art, 0.7, 0.0)
	# 左側はロゴ、下部はメニューの可読性を確保するためのグラデーション。
	var side := UI.gradient_rect(Color(0.02, 0.05, 0.12, 0.62), Color(0.02, 0.05, 0.12, 0.0), false)
	UI.full(side)
	side.anchor_right = 0.46 if not portrait else 1.0
	add_child(side)
	var shade := UI.gradient_rect(Color(0.03, 0.06, 0.15, 0.0), Color(0.03, 0.06, 0.15, 0.86))
	shade.anchor_top = 0.56 if not portrait else 0.48
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	add_child(shade)
	# ロゴ
	var logo := UI.vbox(0)
	add_child(logo)
	var en := UI.label("SMASH  GIRLS", 20 if not portrait else 17, Color(1, 1, 1, 0.9), "bold")
	logo.add_child(en)
	var title_text := "スマッシュ\nガールズ" if portrait else "スマッシュ・ガールズ"
	var jp := UI.shadowed(UI.outline(UI.title_label(title_text, 46 if portrait else 54, Color.WHITE), Color("1d4f8f"), 12), Color(0, 0, 0, 0.35), Vector2(0, 5))
	jp.add_theme_constant_override("line_spacing", -4)
	logo.add_child(jp)
	var sub := UI.label("卓球部と、きみと過ごす一年。", 18 if portrait else 22, Color("ffe7b0"), "display")
	logo.add_child(UI.shadowed(sub))
	if portrait:
		logo.position = Vector2(28, 26)
	else:
		logo.position = Vector2(48, 36)
	UI.fade_in(logo, 0.8, 0.25)
	# メニュー
	var menu := UI.vbox(12)
	menu.custom_minimum_size = Vector2(320 if not portrait else vs.x - 72, 0)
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
		menu.position = Vector2(36, vs.y - 56 - (items.size() * 64))
	else:
		menu.position = Vector2(64, vs.y - 60 - (items.size() * 64))
	var foot_text := "© スマッシュ・ガールズ v1.3（%d人版）　画像・音楽はAI生成によるオリジナル素材" % Cast.HEROINES.size()
	if portrait:
		foot_text = "© スマッシュ・ガールズ v1.3（%d人版）／AI生成素材" % Cast.HEROINES.size()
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
	_audio_hint = UI.outline(UI.label("♪ タップで音声ON", 14, Color(1, 1, 1, 0.82), "medium"), Color(0.02, 0.05, 0.12, 0.6), 4)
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
