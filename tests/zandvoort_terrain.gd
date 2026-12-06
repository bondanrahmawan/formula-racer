extends "res://tests/imola_terrain.gd"

func run() -> void:
	check_terrain(preload("res://src/tracks/zandvoort.gd").new(),[899,1099,1598,4095])

