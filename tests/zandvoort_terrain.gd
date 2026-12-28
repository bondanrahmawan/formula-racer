extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The surveyed dunes stand straight behind the barriers and drop into a hollow outside
	# Slotemaker, so long stretches of bank are steep: the limit here is DUNE_GRADE everywhere.
	var track := preload("res://src/tracks/zandvoort.gd").new()
	check_terrain(track,[899,1099,1598,4095],[[0.0,4260.0]],track.DUNE_GRADE+0.01)
