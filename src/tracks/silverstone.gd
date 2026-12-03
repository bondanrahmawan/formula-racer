extends "res://src/tracks/mapped_track.gd"

# Silverstone: projected longitude/latitude in metres, rotated to put the Hamilton Straight between Club and Abbey along -Z.
# https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/gb-1948.geojson
# The published trace starts at the old line before Copse; the game starts it on the current line, 180 m after Club.
const LAP_METRES := 5891.0
const POINTS := [
	Vector2(0,0), Vector2(0,-187.08), Vector2(0.57,-268.78), Vector2(1.5,-284.76),
	Vector2(8.67,-305.4), Vector2(22.79,-322.81), Vector2(36.61,-334.1), Vector2(57.47,-347.43),
	Vector2(118.39,-380.96), Vector2(138.02,-392.65), Vector2(157.24,-406.11), Vector2(176.21,-425.28),
	Vector2(191.68,-444.98), Vector2(201.6,-467.86), Vector2(245.76,-644.35), Vector2(249.35,-654.94),
	Vector2(254.84,-666.43), Vector2(263.43,-674.42), Vector2(272.45,-677.27), Vector2(283.36,-676.39),
	Vector2(292.29,-672.73), Vector2(363.23,-620.06), Vector2(376.34,-614.98), Vector2(388.77,-615.27),
	Vector2(398.44,-621.98), Vector2(405.23,-634.47), Vector2(405.27,-647.67), Vector2(402.75,-659.61),
	Vector2(393.86,-687.82), Vector2(385.92,-711.44), Vector2(376.68,-733.49), Vector2(365.56,-753.27),
	Vector2(352.78,-773.32), Vector2(336.53,-791.82), Vector2(325.98,-797.61), Vector2(307.46,-801.21),
	Vector2(-315.24,-854.87), Vector2(-329.97,-853.52), Vector2(-349.21,-849.98), Vector2(-368.08,-839.44),
	Vector2(-384.21,-823.85), Vector2(-395.46,-801.36), Vector2(-395.83,-788.47), Vector2(-391.4,-773.37),
	Vector2(-352.23,-707), Vector2(-346.87,-691.35), Vector2(-348.1,-674.43), Vector2(-356.54,-657.46),
	Vector2(-369.66,-644.03), Vector2(-389.29,-635.71), Vector2(-406.86,-634.71), Vector2(-420.95,-638.49),
	Vector2(-434.68,-645.05), Vector2(-444.59,-655.95), Vector2(-451.92,-670.23), Vector2(-458.59,-697.48),
	Vector2(-483.12,-827.19), Vector2(-481.72,-856.71), Vector2(-478.47,-883.02), Vector2(-471.26,-917.54),
	Vector2(-463.23,-942.89), Vector2(-448.41,-968.83), Vector2(-434.22,-989.51), Vector2(-397.94,-1025.31),
	Vector2(-272.05,-1141.57), Vector2(-133.92,-1267.91), Vector2(-106.4,-1286.49), Vector2(-81.02,-1295.29),
	Vector2(-61.15,-1296.66), Vector2(-31.42,-1290.45), Vector2(-5.53,-1277.23), Vector2(22.59,-1257.17),
	Vector2(67.97,-1221.34), Vector2(113.01,-1186.51), Vector2(156.74,-1143.4), Vector2(182.88,-1115.24),
	Vector2(243.15,-1044.6), Vector2(292.95,-983.01), Vector2(314.3,-960.43), Vector2(341.22,-944.64),
	Vector2(383.41,-926.12), Vector2(404.84,-913.54), Vector2(415.07,-899.53), Vector2(424.19,-880.88),
	Vector2(449.93,-795.53), Vector2(468.73,-767.63), Vector2(487.19,-751.52), Vector2(508.64,-742.19),
	Vector2(559.83,-726.64), Vector2(577.75,-715.16), Vector2(592.75,-696.95), Vector2(601.63,-676.72),
	Vector2(600.89,-646.45), Vector2(592.19,-617.92), Vector2(577.6,-582.36), Vector2(566.37,-554.56),
	Vector2(562.71,-529.34), Vector2(567.44,-488.69), Vector2(581.83,-402.07), Vector2(655.88,67.56),
	Vector2(667.3,204.79), Vector2(667.85,240.1), Vector2(663.6,262.41), Vector2(653.96,282.41),
	Vector2(640.76,299.12), Vector2(624.74,309.44), Vector2(605.12,318.45), Vector2(586.29,323.08),
	Vector2(566.11,322.71), Vector2(543.31,314.98), Vector2(535.37,311.25), Vector2(492.53,288.61),
	Vector2(450.63,271.13), Vector2(411.62,260.13), Vector2(386.33,254.43), Vector2(359.13,249.5),
	Vector2(312.67,242.81), Vector2(201.34,217.88), Vector2(192.7,218.63), Vector2(183.99,223.9),
	Vector2(178.93,233.8), Vector2(171.44,274.57), Vector2(165.32,283.89), Vector2(156.29,289.41),
	Vector2(147,291.9), Vector2(129.72,290.02), Vector2(110.82,287.27), Vector2(84.25,279.9),
	Vector2(60.31,268.55), Vector2(38.85,254.6), Vector2(16.52,237.39), Vector2(9.18,229.15),
	Vector2(4.11,219.17), Vector2(2.52,207.21), Vector2(0,180)
]
# Entry and exit point indices on the mapped trace, in driving order.
const BENDS := [
	[3,6,"ABBEY"], [9,13,"FARM"], [14,20,"VILLAGE"],
	[21,27,"THE LOOP"], [29,35,"AINTREE"], [36,43,"BROOKLANDS"],
	[44,54,"LUFFIELD"], [56,62,"WOODCOTE"], [65,70,"COPSE"],
	[77,79,"MAGGOTTS"], [80,93,"BECKETTS"], [95,96,"CHAPEL"],
	[101,109,"STOWE"], [117,120,"VALE"], [121,132,"CLUB"]
]

func build_layout() -> void:
	# Ground height near the start line, EU-DEM through OpenTopoData, for the air density.
	altitude_m = 156.0
	build_mapped_layout(POINTS,BENDS,LAP_METRES)
	pit_from = -190.0
	pit_to = 230.0
	pit_box_from = -90.0
	# The sprint ends after Aintree.
	sprint_finish = bends[4].y+50

func has_outside_runoff(s: float) -> bool:
	# Runoff on the outside of the heavy braking zones.
	for i in [2, 3, 5, 12, 14]:
		if s>=bends[i].x-12 and s<bends[i].y+10: return true
	return false

func tree_excluded(s: float,side: float) -> bool:
	return s<LINE+220 or s>length_m-260 or in_landmark_zone(s,side)

# Silverstone began as an airfield: a curved-roof hangar beside the end of the Hangar Straight,
# on the outside of the braking zone for Stowe, and an old control tower beyond it.
func build_landmarks() -> void:
	var stowe := bends[12]
	var side := outside_of(stowe)
	var hangar_at := stowe.x-150.0
	var lane := side*52.0
	var base := forest_floor(road(hangar_at,lane))
	if clear_of_road(base,30.0):
		var hangar := MeshInstance3D.new()
		var vault := CylinderMesh.new()
		vault.top_radius = 14.0
		vault.bottom_radius = 14.0
		vault.height = 48.0
		vault.radial_segments = 20
		vault.rings = 0
		vault.material = material(Color("#a3abaf"))
		hangar.mesh = vault
		# The cylinder lies along the road, half below the ground, so its roof is a vault.
		var ahead := direction(hangar_at)
		hangar.basis = Basis.looking_at(Vector3(ahead.x,0,ahead.z).normalized(),Vector3.UP)*Basis(Vector3.RIGHT,PI/2)
		hangar.position = base
		hangar.name = "LandmarkHangar"
		add_child(hangar)
		var door := block(Vector3(20,9,0.6),base+Vector3.UP*4.5-Vector3(ahead.x,0,ahead.z).normalized()*24.2,Color("#5f6a70"))
		door.rotation.y = atan2(-ahead.x,-ahead.z)
	var tower_at := stowe.x-60.0
	var tower := landmark_block(Vector3(9,10,9),tower_at,side*48.0,0.0,Color("#e4e1d6"))
	if tower!=null: landmark_block(Vector3(10,3.4,10),tower_at,side*48.0,10.0,Color("#6fa3bd"))
	landmark_zones.append(Vector3(hangar_at-40.0,tower_at+25.0,side))

func build_scenery() -> void:
	build_start_bridge("S I L V E R S T O N E")
	build_corner_boards(BENDS,[2, 3, 5, 12, 13])
	# Pit garages on one side of the start straight and a grandstand on the other.
	for i in range(15):
		var s := LINE-110+i*13
		var garage := block(Vector3(9,4.5,12.5),road(s,22)+Vector3.UP*2.25,Color("#d9d9d3"))
		garage.rotation.y = atan2(-direction(s).x,-direction(s).z)
		var roof := block(Vector3(10.2,0.4,12.8),garage.position+Vector3.UP*2.4,Color("#3d4f86"))
		roof.rotation.y = garage.rotation.y
	for row in range(5):
		for section in range(4):
			var s := LINE-60+section*29
			var height := 1.3+row*0.9
			var seats := block(Vector3(2.3,height,27.5),road(s,-18-row*2.3)+Vector3.UP*height/2,Color("#97a3a6"))
			seats.rotation.y = atan2(-direction(s).x,-direction(s).z)
	crowd_spots.append(road(LINE-15,-26)+Vector3.UP*3.0)
	# A second stand on the outside of Luffield.
	var corner := bends[6]
	var middle := (corner.x+corner.y)*0.5
	var outside := 1.0 if Vector2(direction(corner.x).x,direction(corner.x).z).cross(Vector2(direction(corner.y).x,direction(corner.y).z))<0 else -1.0
	for row in range(4):
		var height := 1.2+row*0.9
		var seats := block(Vector3(2.3,height,24.0),road(middle,outside*(30+row*2.3))+Vector3.UP*height/2,Color("#97a3a6"))
		seats.rotation.y = atan2(-direction(middle).x,-direction(middle).z)
	crowd_spots.append(road(middle,outside*34)+Vector3.UP*3.0)
	build_landmarks()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	build_forest(rng,700)
