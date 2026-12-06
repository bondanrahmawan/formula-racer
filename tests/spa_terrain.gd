extends "res://tests/imola_terrain.gd"

func run() -> void:
	# Eau Rouge, the Kemmel straight, Pouhon and Blanchimont. Two hillsides are steep by nature:
	# where the road climbs to La Source 45 m above the start of the descent to Eau Rouge, and
	# between the legs of the Bruxelles hairpin, 90 m apart and 22 m apart in height.
	check_terrain(preload("res://src/tracks/spa.gd").new(),[780,1700,3560,5900],[[210,320],[2620,2880]])
