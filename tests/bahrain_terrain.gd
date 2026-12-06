extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The run to Turn 4, the drop through Turns 9 and 10, the back straight and the run to Turn 14.
	check_terrain(preload("res://src/tracks/bahrain.gd").new(),[600,1700,3300,4400])
