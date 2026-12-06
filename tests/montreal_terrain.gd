extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The run past the river to Turn 3, the straight to Turns 8 and 9, the run to the hairpin and the
	# back straight beside the Olympic Basin.
	check_terrain(preload("res://src/tracks/montreal.gd").new(),[600,1600,2500,3400])
