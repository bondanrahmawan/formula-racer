extends "res://tests/imola_terrain.gd"

func run() -> void:
	# Outside Slotemaker, 1470 to 1575 m after the line, the surveyed dunes drop 6 to 8 m beside
	# the road into a hollow with two ponds, more steeply than a bank.
	check_terrain(preload("res://src/tracks/zandvoort.gd").new(),[899,1099,1598,4095],[[1530.0,1640.0]])

