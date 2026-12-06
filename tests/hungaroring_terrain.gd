extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The descent to Turn 1, the run to Turn 4, the twisting middle sector and the climb to Turn 12.
	check_terrain(preload("res://src/tracks/hungaroring.gd").new(),[500,1500,2500,3500])
