extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The Senna S, the Reta Oposta, Ferradura and Junção. The climb to the pits runs along the rim
	# of the bowl, 30 to 60 m from the infield loop and 10 to 14 m above it, so the bank between
	# them is steep by nature.
	check_terrain(preload("res://src/tracks/interlagos.gd").new(),[300,1250,1900,3100],[[3680,4270]])
