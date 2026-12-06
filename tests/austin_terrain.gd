extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The climb to Turn 1, the esses, the back straight and the Turn 16-18 sweep. Inside the
	# Turn 1 hairpin the hilltop falls away more steeply than a bank, toward the road's own
	# lower exit, as the hill itself does.
	check_terrain(preload("res://src/tracks/austin.gd").new(),[270,1000,2600,4300],[[380,440]])
