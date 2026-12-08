extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The start straight, the esses round the stadium, the chicane under the ramps and the back
	# straight.
	check_terrain(preload("res://src/tracks/miami.gd").new(),[100,1400,3330,4300])
