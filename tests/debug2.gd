extends Node

const Cal = preload("res://scripts/data/calendar.gd")
const StoryRunner = preload("res://scripts/flow/story_runner.gd")

func _ready() -> void:
	var g := get_node("/root/Game")
	g.new_game(999)
	g.route = "sakura_f"
	for k: String in ["sakura_c1", "sakura_c2", "sakura_c3", "sakura_c4", "sakura_f1"]:
		g.seen[k] = Cal.day_of(9, 10)
	g.heroines.sakura.bond = 100.0
	g.heroines.sakura.trust = 100.0
	g.day = Cal.day_of(9, 20)
	print("next=", g.next_event("sakura"), " has_s1=", g.story.has("sakura_s1"))
	for eid: String in ["sakura_s1", "sakura_s2", "sakura_f2", "sakura_f3", "sakura_f4"]:
		var ev: Dictionary = g.story.get(eid, {})
		print(eid, " ops=", (ev.get("ops", []) as Array).size(), " title=", _title(ev))
		var r: Dictionary = StoryRunner.run(g, eid, func(_e: String, _opts: Array) -> int: return 0)
		print("  run=", r, " seen=", g.seen.has(eid), " next=", g.next_event("sakura"))
	print("flags ", g.flags)
	get_tree().quit()

func _title(ev: Dictionary) -> String:
	for op: Array in ev.get("ops", []):
		if str(op[0]) == "title":
			return str(op[1])
	return ""
