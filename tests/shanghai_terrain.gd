extends "res://tests/imola_terrain.gd"

func run() -> void:
	# Turn 2, the Turn 6 hairpin, Turn 9 and the Turn 14 hairpin.
	check_terrain(preload("res://src/tracks/shanghai.gd").new(),[510,1410,2360,4560])
