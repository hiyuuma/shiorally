extends SceneTree
## セーブコードのエクスポート→インポート、チェックサム改ざん、不正形式を検証する。

var failures: Array[String] = []

func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS ", label)
	else:
		failures.append(label)
		print("FAIL ", label)

func _initialize() -> void:
	var store: Node = load("res://tests/fake_save_store.gd").new()
	store._data = store._default_data()
	store._data.slots["1"] = {
		"game": {"day": 42, "route": "sakura_r", "bond": {"sakura": 61.0}},
		"summary": {"label": "5月13日（水）", "route": "桜井 咲", "team": 44, "playtime": 3600},
		"saved_at": 1700000000,
	}
	store._data.settings["text_speed"] = 1.35
	var code: String = store.export_code()
	print("CODE length=", code.length())
	_check(code.begins_with("SMG1:"), "code has SMG1 prefix")
	_check(code.count(":") == 3, "code has three separators")

	# データを消してから復元する
	store._data = store._default_data()
	var res: Dictionary = store.import_code(code)
	_check(bool(res.get("ok", false)), "valid code imports")
	_check(int(res.get("slots", -1)) == 1, "imported slot count is 1")
	var slot: Dictionary = store.read_slot("1")
	_check(int(slot.get("game", {}).get("day", 0)) == 42, "imported game day restored")
	_check(abs(float(store.setting("text_speed", 0.0)) - 1.35) < 0.001, "settings restored")

	# 改ざん（末尾1文字変更）は拒否し、既存データを保持する
	var last := code.substr(code.length() - 1, 1)
	var bad := code.substr(0, code.length() - 1) + ("0" if last != "0" else "1")
	var before: int = int(store._data.slots.size())
	var bad_res: Dictionary = store.import_code(bad)
	_check(not bool(bad_res.get("ok", true)), "tampered checksum rejected")
	_check(store._data.slots.size() == before, "tampered code keeps existing data")

	# 形式不正・途中切断
	_check(not bool(store.import_code("hello").get("ok", true)), "garbage rejected")
	_check(not bool(store.import_code(code.substr(0, code.length() / 2)).get("ok", true)), "truncated code rejected")
	_check(not bool(store.import_code("SMG1:10:AAAA:000000000000").get("ok", true)), "bad payload rejected")

	if failures.is_empty():
		print("SAVE CODE PROBE OK")
		quit(0)
	else:
		print("SAVE CODE PROBE FAILED: ", failures)
		quit(1)
