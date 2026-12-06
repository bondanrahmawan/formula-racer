extends "res://tests/imola_terrain.gd"

func run() -> void:
	# Farm, the Wellington Straight, the run to Copse and the Hangar Straight.
	check_terrain(preload("res://src/tracks/silverstone.gd").new(),[700,1700,3000,4400])
