from pathlib import Path
p=Path("src/tracks/hill_track.gd")
s=p.read_text()
i=s.index("\t# Keep the coarse")
j=s.index("\tvar terrain :=",i)
chunk=s[i:j].replace("\t\t\tif rolling_terrain:\n\t\t\t\thill_heights[z*hill_columns+x] = local_height(at)\n\t\t\t\tcontinue\n","")
s=s[:i]+"\tif rolling_terrain:\n\t\tbuild_rolling_heights()\n\telse:\n"+"".join("\t"+l for l in chunk.splitlines(True))+s[j:]
i=s.index("# Distant low")
j=s.index("const BANK_STRIPS",i)
s=s[:i]+'''# Sample the broad landscape every three cells. Inverse fourth power weights
# let a nearby crest dominate without pinning the whole hill to the lowest road.
func build_rolling_heights() -> void:
	const STRIDE := 3
	var columns := ceili(float(hill_columns)/STRIDE)+1
	var rows := ceili(float(hill_rows)/STRIDE)+1
	var field := PackedFloat32Array()
	for z in range(rows):
		for x in range(columns):
			var at := hill_origin+Vector2(x,z)*grid_spacing*STRIDE
			var total := 0.0
			var weights := 0.0
			for i in range(0,centres.size()-1,8):
				var p := centres[i]
				var w := 1.0/(at.distance_squared_to(Vector2(p.x,p.z))+1600.0)
				total += p.y*w*w
				weights += w*w
			field.append(total/weights)
	for z in range(hill_rows):
		for x in range(hill_columns):
			var u := float(x)/STRIDE
			var v := float(z)/STRIDE
			var k := floori(v)*columns+floori(u)
			var a := lerpf(field[k],field[k+1],u-floorf(u))
			var b := lerpf(field[k+columns],field[k+columns+1],u-floorf(u))
			var at := hill_origin+Vector2(x,z)*grid_spacing
			var relief := 2.8*sin(at.x/72.0)*cos(at.y/58.0)+1.6*sin((at.x+at.y)/43.0)
			hill_heights[z*hill_columns+x] = lerpf(a,b,v-floorf(v))+relief
	# Limit only nearby vertices. Include a cell diagonal so the entire triangle
	# under the verge clears the pavement, including the pit-side extension.
	var radius := ceili(132.0/grid_spacing)
	for i in range(0,centres.size()-1,4):
		var p := centres[i]
		var cell := (Vector2(p.x,p.z)-hill_origin)/grid_spacing
		var verge := PIT_EDGE+2.0 if paved_pit_side(i*STEP)!=0.0 else VERGE
		var clearance := verge+grid_spacing*sqrt(2.0)
		for z in range(maxi(0,floori(cell.y)-radius),mini(hill_rows,ceili(cell.y)+radius+1)):
			for x in range(maxi(0,floori(cell.x)-radius),mini(hill_columns,ceili(cell.x)+radius+1)):
				var distance := cell.distance_to(Vector2(x,z))*grid_spacing
				var limit := p.y+maxf(0.0,distance-clearance)*0.24-0.35
				var index := z*hill_columns+x
				hill_heights[index] = minf(hill_heights[index],limit)

'''+s[j:]
s=s.replace("\tadd_ground_mesh(terrain)","\tif rolling_terrain: terrain.generate_normals()\n\tadd_ground_mesh(terrain)")
p.write_text(s)
