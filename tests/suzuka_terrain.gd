extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The S curves, Degner, Spoon and the run to the final chicane. The climb from the hairpin to
	# Spoon runs 40 to 65 m beside the back straight and up to 8 m above it, on a steep bank.
	check_terrain(preload("res://src/tracks/suzuka.gd").new(),[930,2000,3490,5100],[[3120,3490]])
