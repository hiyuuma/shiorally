extends "res://autoload/save_store.gd"
## テスト用。import_code() が実ディスクを書き換えないように save() を無効化する。

func save() -> bool:
	return true
