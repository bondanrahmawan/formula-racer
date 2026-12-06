extends "res://tests/pit_stops.gd"
func _initialize():
	circuits=["imola"]
	begin.call_deferred()
func start_long_race():
	print("Imola pit failures ",failures)
	quit(1 if failures else 0)
