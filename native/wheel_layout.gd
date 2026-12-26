extends RefCounted

# The DLL build reads these two enums to share the packed buffer layout.
# Each group of four is ordered front left, front right, rear left, rear right.
enum Suspension {
	DISTANCE = 0, PREVIOUS = 4, LOAD = 8, LENGTH = 12,
	DT = 16, BUMP, RADIUS, REST, FRONT, REAR, COMPRESSION, REBOUND,
	STOP_LENGTH, STOP_RATE, FRONT_ROLL, REAR_ROLL, SIZE
}
enum Tyre {
	SPIN = 0, SLIP = 4, LONG_SPEED = 8, LATERAL = 12, PEAK = 16,
	REFERENCE = 20, ROLLING = 24, INERTIA = 28, SURFACE = 32,
	LONG_SUM = 36, SIDE_SUM = 40, SLIDE = 44,
	DT = 48, AXLE, LOCKING, LEFT_BRAKE, RIGHT_BRAKE, REAR_BRAKE,
	ABS_FACTOR, SPEED, AIR_REFERENCE, REAR_INERTIA, RADIUS, WHEEL_INERTIA,
	PEAK_RATIO, SLIDING, GRASS, DISC_WORK, MOST_SLIP, HARD_SLIP, REAR_SLIDE, SIZE
}

const EXTENSION := "res://native/bin/wheels.gdextension"

static func available() -> bool:
	if ClassDB.class_exists(&"FormulaWheels"): return true
	if not OS.has_feature("windows") or not OS.has_feature("x86_64"): return false
	if not FileAccess.file_exists(EXTENSION): return false
	GDExtensionManager.load_extension(EXTENSION)
	return ClassDB.class_exists(&"FormulaWheels")
