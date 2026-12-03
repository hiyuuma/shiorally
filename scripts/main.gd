extends Control
## ルート。画面切替・音・通知・セーブ・縦横の基準解像度切替を担当し、進行は Flow に任せる。

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cal = preload("res://scripts/data/calendar.gd")
const Cast = preload("res://scripts/data/cast.gd")
const AssetManifest = preload("res://scripts/data/asset_manifest.gd")

var game: Node
var save: Node
var flow: Node
var screen_layer: Control
var overlay_layer: Control
var toast_layer: VBoxContainer
var fade_rect: ColorRect
var current_screen: Control
var _cur_music := ""
var _portrait := false

func _ready() -> void:
	game = get_node("/root/Game")
	save = get_node("/root/SaveStore")
	if AssetManifest.ALL.is_empty():
		push_warning("asset manifest is empty")
	var th := Theme.new()
	var jp: Font = load("res://assets/fonts/jp_regular.tres")
	if jp != null:
		th.default_font = jp
	th.default_font_size = 18
	theme = th
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("0b1222")
	UI.full(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	screen_layer = Control.new()
	UI.full(screen_layer)
	screen_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen_layer)
	overlay_layer = Control.new()
	UI.full(overlay_layer)
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay_layer)
	toast_layer = UI.vbox(8)
	toast_layer.anchor_left = 0.5
	toast_layer.anchor_right = 0.5
	toast_layer.offset_left = -300
	toast_layer.offset_right = 300
	toast_layer.offset_top = 80
	toast_layer.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.03, 0.05, 0.11, 0.0)
	UI.full(fade_rect)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_rect)
	get_tree().root.size_changed.connect(_apply_orientation)
	_apply_orientation()
	flow = load("res://scripts/flow/flow.gd").new()
	flow.name = "Flow"
	flow.main = self
	add_child(flow)
	show_title()

## 縦持ちでは基準幅を 480 に固定し、高さは実際のウィンドウ比率から求める。
## これにより iPhone の 19.5:9 でも黒帯なく全画面に収まり、
## 文字とタップ領域は CSS 幅 390px でも読みやすい大きさを保てる。
func _apply_orientation() -> void:
	var win := get_window()
	if win == null:
		return
	var s: Vector2 = Vector2(win.size)
	var p := s.x < s.y * 0.95
	var want := Vector2i(1280, 720)
	if p:
		var h := int(round(480.0 * s.y / maxf(s.x, 1.0)))
		want = Vector2i(480, clampi(h, 854, 1120))
	if win.content_scale_size != want:
		win.content_scale_size = want
	if p != _portrait:
		_portrait = p
		if current_screen != null and current_screen.has_method("rebuild"):
			current_screen.call_deferred("rebuild")

func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch) and event.is_pressed():
		AudioDirector.unlock_audio()
		if _cur_music != "" and _cur_music != "none":
			AudioDirector.play_music("music." + _cur_music)

# ================================================================ 共通API
func sfx(id: String) -> void:
	AudioDirector.play_cue("se." + id)

func music(id: String) -> void:
	if id == _cur_music:
		return
	_cur_music = id
	if id == "none" or id == "":
		AudioDirector.stop_music(0.8)
	else:
		AudioDirector.play_music("music." + id, 0.9)

func toast(text: String, color: Color = UI.SEA) -> void:
	if text == "":
		return
	var c := UI.chip(text, color, 18)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toast_layer.add_child(c)
	UI.fade_in(c, 0.18)
	var tw := c.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(c, "modulate:a", 0.0, 0.4)
	tw.tween_callback(c.queue_free)

func fade_black(dur: float = 0.3) -> void:
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, dur)
	await tw.finished

func unfade(dur: float = 0.3) -> void:
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, dur)
	await tw.finished

func set_screen(node: Control) -> void:
	var old := current_screen
	current_screen = node
	UI.full(node)
	screen_layer.add_child(node)
	node.modulate.a = 0.0
	var tw := node.create_tween()
	tw.tween_property(node, "modulate:a", 1.0, 0.25)
	if old != null and is_instance_valid(old):
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw2 := old.create_tween()
		tw2.tween_interval(0.25)
		tw2.tween_callback(old.queue_free)

func show_overlay(node: Control) -> void:
	UI.full(node)
	overlay_layer.add_child(node)
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	# オーバーレイを個別に閉じたときも、全画面の overlay_layer が
	# MOUSE_FILTER_PASS のまま残ると、下の画面が一切操作できなくなる。
	# 最後の1枚が消えたら必ず入力を透過させる。
	if not node.tree_exited.is_connected(_sync_overlay_layer):
		node.tree_exited.connect(_sync_overlay_layer)

func _sync_overlay_layer() -> void:
	if overlay_layer.get_child_count() == 0:
		overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

func close_overlay(node: Control) -> void:
	if is_instance_valid(node):
		node.queue_free()
	await get_tree().process_frame
	if overlay_layer.get_child_count() == 0:
		overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

func open_screen(path: String, args: Dictionary = {}) -> Control:
	var s: Control = load(path).new()
	if s.has_method("setup"):
		s.setup(self, args)
	show_overlay(s)
	return s

## イベントを再生して終了を待つ
func play_event(eid: String, is_replay: bool = false) -> void:
	if not game.story.has(eid):
		push_warning("event not found: " + eid)
		return
	var s: Control = load("res://scripts/ui/story_screen.gd").new()
	s.setup(self, eid, is_replay)
	set_screen(s)
	await s.finished
	if not is_replay:
		game.mark_seen(eid)

## After Storyを再生し、結果画面またはギャラリーへ戻す。
## 呼び出し元の画面は play_event 内で破棄されるため、待機は main 側で行う。
func play_after_story(hid: String, return_args: Dictionary = {}, reopen_gallery: bool = false) -> void:
	var eid: String = game.after_event(hid)
	if eid == "":
		toast("After Storyを開けませんでした", UI.CORAL)
		return
	await play_event(eid, true)
	if reopen_gallery:
		show_title()
		open_screen("res://scripts/ui/gallery_screen.gd", {"tab": 3})
	elif return_args.is_empty():
		show_title()
	else:
		var s: Control = load("res://scripts/ui/result_screen.gd").new()
		s.setup(self, return_args)
		set_screen(s)

# ================================================================ セーブ
func save_summary() -> Dictionary:
	return {"label": Cal.date_label(game.day), "route": game.route_label(), "team": int(game.team), "playtime": int(game.playtime), "heroine": game.route_heroine()}

func save_game(slot: String) -> bool:
	return save.write_slot(slot, game.to_dict(), save_summary())

func autosave() -> void:
	save_game("auto")

func load_game(slot: String) -> bool:
	var d: Dictionary = save.read_slot(slot)
	if d.is_empty():
		toast("セーブデータを読み込めませんでした", UI.CORAL)
		return false
	close_all_overlays()
	await fade_black(0.35)
	game.from_dict(d.game)
	flow.resume()
	await unfade(0.35)
	return true

func close_all_overlays() -> void:
	for c in overlay_layer.get_children():
		c.queue_free()
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

# ================================================================ タイトル
func show_title() -> void:
	music("title")
	var t: Control = load("res://scripts/ui/title_screen.gd").new()
	t.setup(self, {})
	set_screen(t)

func new_game() -> void:
	close_all_overlays()
	await fade_black(0.5)
	game.new_game()
	# 初回だけ、ホームに3日分の短いガイドを出す。既存セーブには影響しない。
	game.meta["guide"] = {"active": true, "step": 0, "done": []}
	flow.start()
	await unfade(0.4)

func return_to_title() -> void:
	flow.stop()
	close_all_overlays()
	await fade_black(0.35)
	show_title()
	await unfade(0.35)
