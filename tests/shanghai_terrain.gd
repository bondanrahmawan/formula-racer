extends "res://tests/imola_terrain.gd"

func run() -> void:
	# Turn 2, the Turn 6 hairpin, Turn 9 and the Turn 14 hairpin.
	# The bank behind the Turn 1 to 3 run-off drops 8 m to the ground at Grandstand B.
	check_terrain(preload("res://src/tracks/shanghai.gd").new(),[510,1410,2360,4560],[[470,720]])
