extends "res://tests/imola_terrain.gd"

func run() -> void:
	# Turn 3, the Turn 5 hairpin, the long straight after it and the run past the Marina Grandstand.
	# From Turn 10 to Turn 15 the ground falls steeply from the barriers to the marina's water, as
	# its quays do.
	check_terrain(preload("res://src/tracks/abu_dhabi.gd").new(),[650,1350,2000,3200],[[4030,4180],[4330,4700]])
