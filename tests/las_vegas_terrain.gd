extends "res://tests/imola_terrain.gd"

func run() -> void:
	# Koval Lane, the run past the Sphere toward Turn 10, the Strip and Harmon Avenue.
	check_terrain(preload("res://src/tracks/las_vegas.gd").new(),[1000,2400,4000,5400])
