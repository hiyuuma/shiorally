extends SceneTree

func _initialize() -> void:
	await process_frame
	var s: Node = root.get_node("SaveStore")
	s.record_ending("sakura_end_true", "S")
	s.record_ending("sakura_end_r", "A")
	print("CODE_BEGIN")
	print(s.export_code())
	print("CODE_END")
	quit(0)
