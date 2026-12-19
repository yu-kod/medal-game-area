extends SceneTree

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var t0 := Time.get_ticks_msec()
	await main.island.player_station().warmed_up
	print("warm after ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	quit()
