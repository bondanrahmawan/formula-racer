extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The run to Turn 1, the back straight past the rowing canal, the esses and the Peraltada.
	check_terrain(preload("res://src/tracks/mexico.gd").new(),[600,1300,2300,3700])
