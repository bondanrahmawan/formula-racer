extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The fall from Turn 1 to Turn 3, the climb to Turn 4, the climb from the Turn 9 hairpin to
	# Turn 11, and the back straight.
	check_terrain(preload("res://src/tracks/sepang.gd").new(),[900,1550,3400,4700])
