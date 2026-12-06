extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The run to the first chicane, Curva Grande, the run out of Lesmo 2 toward the banking bridge
	# and Ascari.
	check_terrain(preload("res://src/tracks/monza.gd").new(),[500,1250,2500,3800])
