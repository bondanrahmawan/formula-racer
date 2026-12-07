extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The run to Turn 1, the climb past the Old City walls, the top of the lap after Turn 12 and the
	# drop toward Turn 15. Where the leg from Turn 6 to Turn 7 runs beside the return to the line,
	# the ground between them is steep.
	check_terrain(preload("res://src/tracks/baku.gd").new(),[300,1300,3000,3500],
		[[2060,2450],[4600,5000]])
