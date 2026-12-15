extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The main straight, the run from Turn 3 to Turn 4, the esses and Turn 17.
	check_terrain(preload("res://src/tracks/mexico.gd").new(),[750,1450,2450,3850])
