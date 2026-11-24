extends Control
## タイトル画面。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cast = preload("res://scripts/data/cast.gd")

const GROUPS := [
	["汐風 3年", ["mio", "megumi", "kotoko"]],
	["汐風 2年", ["sakura", "fuko", "tsumugi", "rio", "hiyori", "chikane"]],
	["汐風 1年", ["honoka", "suzu", "koharu", "hinata", "nagisa"]],
	["夕凪", ["akane", "yui"]],
	["花篝・翠嶺", ["kuyo", "mahiru", "iori", "mei"]],
	["筑海・星鳳", ["yuzuha", "naho", "aoi", "renka"]],
]

var host: Node
var _audio_hint: Label
var _group_index := 0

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
	# 実装済みが4人までは従来の4人配置を維持し、増えたら実装済みグループを順に切り替える。
	var order := _title_cast()
	var exprs := {"sakura": "smile", "akane": "smile", "fuko": "shy", "yui": "smile"}
	var outfits := {"sakura": "sport", "akane": "sport", "fuko": "uniform", "yui": "uniform"}
	for i in order.size():
		var id: String = order[i]
		var expr := str(exprs.get(id, "smile"))
		var outfit := str(outfits.get(id, "uniform" if Cast.is_rival(id) else "sport"))
		var t := UI.tex(Cast.sprite_path(id, expr, outfit))
		if t == null:
			continue
		var sp := TextureRect.new()
		sp.texture = t
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := vs.y * (1.18 if not portrait else 0.72) * (1.06 if id == "sakura" else (0.96 if id == "yui" else 1.0))
		var w := h * float(t.get_width()) / float(t.get_height())
		var cx: float = vs.x * _slot_ratio(i, order.size(), portrait)
		sp.size = Vector2(w, h)
		var y := vs.y * (0.10 if not portrait else 0.23) - (vs.y * 0.02 if id == "sakura" else 0.0)
		sp.position = Vector2(cx - w / 2.0, y + 40)
		add_child(sp)
		if id != "sakura":
			move_child(sp, get_child_count() - 1)
		sp.modulate.a = 0.0
		var tw := sp.create_tween().set_parallel(true)
		tw.tween_interval(0.15 * i)
		tw.chain().tween_property(sp, "position:y", y, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sp, "modulate:a", 1.0, 0.6)
	# 桜を前面に（いないグループでは最後の立ち絵を前面に）
	var front := "sakura" if order.has("sakura") else str(order[-1])
	var front_path := Cast.sprite_path(front, str(exprs.get(front, "smile")), str(outfits.get(front, "uniform" if Cast.is_rival(front) else "sport")))
	for c in get_children():
		if c is TextureRect and (c as TextureRect).texture == UI.tex(front_path):
			move_child(c, get_child_count() - 1)
	var shade := UI.gradient_rect(Color(0.03, 0.06, 0.15, 0.0), Color(0.03, 0.06, 0.15, 0.85))
	shade.anchor_top = 0.62 if not portrait else 0.55
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	add_child(shade)
	# ロゴ
	var logo := UI.vbox(0)
	add_child(logo)
	var en := UI.label("SMASH  GIRLS", 22 if not portrait else 20, Color(1, 1, 1, 0.85), "bold")
	logo.add_child(en)
	var jp := UI.shadowed(UI.outline(UI.title_label("スマッシュ\nガールズ", 62 if not portrait else 48, Color.WHITE), Color("1d4f8f"), 12), Color(0, 0, 0, 0.35), Vector2(0, 5))
	jp.add_theme_constant_override("line_spacing", -4)
	logo.add_child(jp)
	var sub := UI.label("卓球部と、きみと過ごす一年。", 24 if not portrait else 21, Color("ffe7b0"), "display")
	logo.add_child(UI.shadowed(sub))
	if portrait:
		logo.position = Vector2(32, 28)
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
	var foot_text := "© スマッシュ・ガールズ 完成版 v1.0（%d人版）　画像・音楽はAI生成によるオリジナル素材" % Cast.HEROINES.size()
	if portrait:
		foot_text = "© スマッシュ・ガールズ v1.0（%d人版）／AI生成素材" % Cast.HEROINES.size()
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

func _title_cast() -> Array:
	if Cast.HEROINES.size() <= 4:
		var base := ["yui", "akane", "sakura", "fuko"]
		return base.filter(func(x: String) -> bool: return Cast.HEROINES.has(x))
	# 完成版では、実装済みの人物を含むグループだけをローテーションする。
	var usable: Array = []
	for g: Array in GROUPS:
		for id: String in g[1]:
			if Cast.HEROINES.has(id):
				usable.append(g)
				break
	var group: Array = usable[_group_index % usable.size()]
	_group_index += 1
	var out: Array = []
	for id: String in group[1]:
		if Cast.HEROINES.has(id):
			out.append(id)
	# グループの実装人数が4未満なら、他の実装済みから補う。
	for id2: String in Cast.HEROINES:
		if out.size() >= 4:
			break
		if not out.has(id2):
			out.append(id2)
	return out.slice(0, 4)

func _slot_ratio(i: int, n: int, portrait: bool) -> float:
	if portrait:
		match n:
			1: return 0.5
			2: return [0.3, 0.7][i]
			3: return [0.2, 0.5, 0.8][i]
			_: return [0.12, 0.37, 0.62, 0.87][mini(i, 3)]
	match n:
		1: return 0.62
		2: return [0.55, 0.72][i]
		3: return [0.48, 0.61, 0.74][i]
		_: return [0.45, 0.58, 0.71, 0.84][mini(i, 3)]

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
