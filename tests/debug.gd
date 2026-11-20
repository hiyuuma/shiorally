extends Node

const Cal = preload("res://scripts/data/calendar.gd")

func _ready() -> void:
	var g := get_node("/root/Game")
	g.new_game(999)
	g.route = "sakura_f"
	g.seen["sakura_c1"] = 1
	g.seen["sakura_c2"] = 1
	g.seen["sakura_c3"] = 1
	g.seen["sakura_c4"] = 1
	g.seen["sakura_f1"] = Cal.day_of(9, 10)
	g.heroines.sakura.bond = 100.0
	g.heroines.sakura.trust = 100.0
	g.heroines.sakura.last_day = Cal.day_of(9, 10)
	for d: int in [Cal.day_of(9, 16), Cal.day_of(9, 20), Cal.day_of(9, 25), Cal.day_of(10, 1), Cal.day_of(11, 5), Cal.day_of(1, 15)]:
		g.day = d
		print("day %d (%d/%d) next=%s gap=%s story=%s" % [d, Cal.month_of(d), Cal.dom_of(d), g.next_event("sakura"), g.day - int(g.heroines.sakura.last_day), g.story.has("sakura_f2")])
	print("--- nationals")
	g.new_game(999)
	g.set_flag("shiokaze_nat")
	var d8 := Cal.day_of(8, 7)
	print("tournament 8/7: ", Cal.tournament(d8), " today_flag=", g.flag("shiokaze_nat"))
	g.day = d8
	print("pref result: ", g.results.get("pref_team", {}))
	var Comp = load("res://scripts/sim/competition.gd")
	var c = Comp.create(g, "nat_team")
	print("bracket size ", c.bracket.size(), " first ", c.bracket.slice(0, 8), " opp ", c.our_opponent())
	print("rounds today would be 3")
	get_tree().quit()
