extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The start straight, Raffles Boulevard before Turn 7, the Padang after Turn 9 and the run
	# along the bay after Turn 15.
	check_terrain(preload("res://src/tracks/singapore.gd").new(),[300,1400,2200,3900])
