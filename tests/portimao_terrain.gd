extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The dive into Turn 1, the Turn 5 hairpin, the climb after Turn 8, the crest at Turn 11 and
	# the fall through Turn 15.
	check_terrain(preload("res://src/tracks/portimao.gd").new(),[300,1440,2200,2750,3900])
