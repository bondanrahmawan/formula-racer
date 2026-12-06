extends "res://tests/imola_terrain.gd"

func run() -> void:
	check_terrain(preload("res://src/tracks/barcelona.gd").new(),[1550,2850,3750,4000])
