extends "res://tests/imola_terrain.gd"

func run() -> void:
	# The run to Turn 3, the lakeside straight toward Turn 9, the back of the lake before Turn 11 and
	# the approach to Turn 13. Where Albert Park Lake comes within about 30 m of the road, the bank
	# drops steeply to the water.
	check_terrain(preload("res://src/tracks/melbourne.gd").new(),[800,2600,3800,4500],
		[[910,1010],[2010,2150],[3240,3370],[3630,3740]])
