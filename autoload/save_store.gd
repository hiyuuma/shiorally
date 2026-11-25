extends Node
## セーブデータ: 自動セーブ1 + 手動6スロット、既読イベント、CG・エンディング記録、プレイヤー設定。

const SAVE_PATH := "user://shiorally_save.json"
const TEMP_PATH := "user://shiorally_save.tmp"
const SAVE_VERSION := 1
const SLOT_IDS: Array[String] = ["auto", "1", "2", "3", "4", "5", "6"]
const CODE_PREFIX := "SMG1:"

var _data: Dictionary = {}

func _ready() -> void:
	_load()

func _default_data() -> Dictionary:
	return {"version": SAVE_VERSION, "slots": {}, "endings": {}, "cgs": {}, "read": {}, "best_rank": "",
		"settings": {"text_speed": 1.0, "auto_wait": 1.0, "skip_unread": false, "window_alpha": 0.86}}

func _load() -> void:
	_data = _default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or int((parsed as Dictionary).get("version", 0)) != SAVE_VERSION:
		return
	var d: Dictionary = parsed
	for k: String in ["slots", "endings", "cgs", "read"]:
		if d.get(k) is Dictionary:
			_data[k] = (d[k] as Dictionary).duplicate(true)
	if d.get("settings") is Dictionary:
		(_data.settings as Dictionary).merge(d.settings, true)
	_data.best_rank = str(d.get("best_rank", ""))

func save() -> bool:
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_data))
	file.close()
	var temporary := ProjectSettings.globalize_path(TEMP_PATH)
	var destination := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		if DirAccess.remove_absolute(destination) != OK:
			return false
	return DirAccess.rename_absolute(temporary, destination) == OK

func write_slot(slot_id: String, game_dict: Dictionary, summary: Dictionary) -> bool:
	if slot_id not in SLOT_IDS:
		return false
	_data.slots[slot_id] = {"game": game_dict, "summary": summary, "saved_at": int(Time.get_unix_time_from_system())}
	return save()

func read_slot(slot_id: String) -> Dictionary:
	var s: Variant = (_data.slots as Dictionary).get(slot_id)
	if s is Dictionary and (s as Dictionary).get("game") is Dictionary:
		return (s as Dictionary).duplicate(true)
	return {}

func delete_slot(slot_id: String) -> void:
	(_data.slots as Dictionary).erase(slot_id)
	save()

func slot_summary(slot_id: String) -> Dictionary:
	var s := read_slot(slot_id)
	if s.is_empty():
		return {}
	var summary: Dictionary = (s.get("summary", {}) as Dictionary).duplicate()
	summary["saved_at"] = int(s.get("saved_at", 0))
	return summary

func has_any_save() -> bool:
	return latest_slot() != ""

func latest_slot() -> String:
	var best := ""
	var best_t := -1
	for sid: String in SLOT_IDS:
		var s := read_slot(sid)
		if not s.is_empty() and int(s.get("saved_at", 0)) > best_t:
			best_t = int(s.get("saved_at", 0))
			best = sid
	return best

func latest_saved_at() -> int:
	var sid := latest_slot()
	if sid == "":
		return 0
	return int(read_slot(sid).get("saved_at", 0))

## 全セーブデータを1本のコードにする。JSON→gzip→Base64。
## 形式: SMG1:<元サイズ>:<Base64>:<JSONのSHA-256先頭12文字>
func export_code() -> String:
	var json := JSON.stringify(_data)
	var raw := json.to_utf8_buffer()
	var packed := raw.compress(FileAccess.COMPRESSION_GZIP)
	return CODE_PREFIX + str(raw.size()) + ":" + Marshalls.raw_to_base64(packed) + ":" + json.sha256_text().substr(0, 12)

## コードを検証してからセーブデータを置き換える。失敗時は既存データを保持する。
func import_code(code: String) -> Dictionary:
	var text := code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "").replace("\t", "")
	if not text.begins_with(CODE_PREFIX):
		return {"ok": false, "error": "コードの形式が違います"}
	var rest := text.substr(CODE_PREFIX.length())
	var parts := rest.split(":")
	if parts.size() != 3:
		return {"ok": false, "error": "コードが途中で切れています"}
	var raw_size := int(parts[0])
	if raw_size <= 0 or raw_size > 16000000:
		return {"ok": false, "error": "データサイズが不正です"}
	var packed := Marshalls.base64_to_raw(parts[1])
	if packed.is_empty():
		return {"ok": false, "error": "データを復号できません"}
	if packed.size() < 18 or packed[0] != 0x1f or packed[1] != 0x8b:
		return {"ok": false, "error": "データを復号できません"}
	var raw := packed.decompress_dynamic(raw_size, FileAccess.COMPRESSION_GZIP)
	if raw.is_empty():
		return {"ok": false, "error": "データを展開できません"}
	var json := raw.get_string_from_utf8()
	if json.sha256_text().substr(0, 12) != str(parts[2]):
		return {"ok": false, "error": "チェックサムが一致しません"}
	var parsed: Variant = JSON.parse_string(json)
	if not parsed is Dictionary:
		return {"ok": false, "error": "データを読み取れません"}
	var d: Dictionary = parsed
	if int(d.get("version", 0)) != SAVE_VERSION:
		return {"ok": false, "error": "対応していないセーブ形式です"}
	var next := _default_data()
	for k: String in ["slots", "endings", "cgs", "read"]:
		if d.get(k) is Dictionary:
			next[k] = (d[k] as Dictionary).duplicate(true)
	if d.get("settings") is Dictionary:
		(next.settings as Dictionary).merge(d.settings, true)
	next.best_rank = str(d.get("best_rank", ""))
	var slots: Dictionary = next.slots
	for sid: String in slots.keys():
		var s: Variant = slots[sid]
		if not s is Dictionary or not (s as Dictionary).get("game") is Dictionary:
			slots.erase(sid)
	var old := _data
	_data = next
	if not save():
		_data = old
		return {"ok": false, "error": "保存に失敗しました"}
	return {"ok": true, "slots": slots.size()}

func record_ending(ending_id: String, rank: String) -> void:
	_data.endings[ending_id] = int((_data.endings as Dictionary).get(ending_id, 0)) + 1
	var order := ["", "D", "C", "B", "A", "S"]
	if order.find(rank) > order.find(str(_data.best_rank)):
		_data.best_rank = rank
	save()

func ending_seen(ending_id: String) -> bool:
	return int((_data.endings as Dictionary).get(ending_id, 0)) > 0

func best_rank() -> String:
	return str(_data.get("best_rank", ""))

func unlock_cg(cg_id: String) -> void:
	if not bool((_data.cgs as Dictionary).get(cg_id, false)):
		_data.cgs[cg_id] = true
		save()

func cg_unlocked(cg_id: String) -> bool:
	return bool((_data.cgs as Dictionary).get(cg_id, false))

## 既読管理（イベントID:命令番号）
func mark_read(event_id: String, pc: int) -> void:
	var r: Dictionary = _data.read
	var cur := int(r.get(event_id, -1))
	if pc > cur:
		r[event_id] = pc

func is_read(event_id: String, pc: int) -> bool:
	return pc <= int((_data.read as Dictionary).get(event_id, -1))

func flush_read() -> void:
	save()

func read_events() -> Array:
	return (_data.read as Dictionary).keys()

func setting(key: String, fallback: Variant = null) -> Variant:
	return (_data.settings as Dictionary).get(key, fallback)

func set_setting(key: String, value: Variant) -> void:
	_data.settings[key] = value
	save()
