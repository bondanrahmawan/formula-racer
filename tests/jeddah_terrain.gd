extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The first chicane, the banked Turn 13, the fast sweeps and the corniche by the sea.
	check_terrain(preload("res://src/tracks/jeddah.gd").new(),[500,2200,3200,4600])
