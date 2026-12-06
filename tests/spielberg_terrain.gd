extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The climb to Turn 3, the run down to Turn 4, Turn 6 and the last two corners. The Turn 3
	# hairpin stands 12 m above its own approach 65 m away, so the hillside between them is steep.
	check_terrain(preload("res://src/tracks/spielberg.gd").new(),[700,1700,2500,3700],[[1290,1390]])
