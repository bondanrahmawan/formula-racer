# Formula Racer

An offline Windows open-wheel racing game with Cima Circuit, Monza, Spa-Francorchamps, Suzuka, Imola, Interlagos, Silverstone, Monaco, Zandvoort, Mexico City and Bahrain. On Windows, [Play.cmd](Play.cmd) uses the local portable Godot engine in `.tools` or `godot.exe` on PATH. For a fresh clone, install Godot 4.7.2 or open the project in that version of the editor. Developers can open [project.godot](project.godot) in Godot 4.7.2 and use the project's main scene.

## Drive

The main menu opens on Quick Race, or on the next round when a championship is in progress. **Circuit** opens a list of Cima, Monza, Spa-Francorchamps, Suzuka, Imola, Interlagos, Silverstone, Monaco, Zandvoort, Mexico City and Bahrain with each circuit's outline and your best lap there; the circuit you confirm is loaded. Quick Race, Time Trial, the opening sprint and the driving school use the selected circuit. Each circuit keeps its own best lap and latest race result.

| Mode | Objective |
|---|---|
| Quick Race | Race the selected field over 1, 2, 3, 5 or 8 laps; **Race laps** on the main menu sets the length (3 by default). Without qualifying you start last. With **Qualifying** on, you first drive alone from the last corner for one flying lap, and your time against the rivals' times sets the grid. A lap that breaks track limits does not count, so keep going for another, or choose **Finish qualifying** in the pause menu. The gantry marks the start and finish. The results screen updates as the other cars finish. |
| Championship | Race all eleven circuits in order: Cima, Monza, Spa-Francorchamps, Suzuka, Imola, Interlagos, Silverstone, Monaco, Zandvoort, Mexico City, then Bahrain. Each round uses the Race laps and Qualifying settings. The first six places score 10, 7, 5, 3, 2 and 1 points. Points are counted when every car is classified: after you finish, the results wait for the cars still racing (at most 60 seconds, after which they do not finish) and then show the standings and the next round. Leaving a round from the pause menu, closing the game window during it, or the game ending during it (ended from Task Manager or crashed; it is scored on the next launch) retires you: you score nothing, the rivals score in their running order, and the championship moves on. A championship round has no restart. Equal points go to the driver with more wins, then more second places and so on, then to the driver ahead in the latest round. The main menu continues the championship at the next round, and the game keeps it between sessions. A championship saved when the season had four rounds continues into Imola, Interlagos, Silverstone and Monaco. |
| Time Trial | Drive solo. Timing begins when you first cross the line. Complete a clean lap to set a local personal best. Choose **Finish Time Trial** in the pause menu for the session result: your best lap's three sector times, the ideal lap from your best sectors, and, against the personal best you started with, the 200-metre stretches where you gained and lost the most time. Below that, a graph shows your speed along the session's best lap against your personal best and against the planned speed for your car, with throttle and brake underneath, so you can see where you braked earlier or carried less speed. |
| Opening-sector sprint | Race the same grid to the gold stripe. At Monza the sprint finishes after the first chicane. At Spa it finishes beyond the Raidillon crest. At Suzuka it finishes after the Esses and Dunlop. At Imola it finishes after the Villeneuve chicane, at Interlagos after Curva do Sol, and at Silverstone after Aintree. At Monaco it finishes beyond Casino Square. At Zandvoort it finishes beyond the banked Hugenholtz, at Mexico City after the first three corners, and at Bahrain after Turn 4. |
| Driving school | Three short challenges on the selected circuit, always in the dry: the first corner from a standing start, a run through the next few corners from a rolling start, and one clean lap from a rolling start. Each has a target time, about 12% slower than a lap at the planned limit. Beat it without leaving the track to pass; leaving the track ends the run. Your best time for each challenge is kept per circuit. |

Races and sprints start with five red lights above the gantry and at the top of the screen. They come on one by one, stay on for a random 0.2 to 1.2 seconds, and go out together: that is the start. Time Trial, qualifying and the school light them in a fixed 3 seconds. If you were off the throttle when the lights went out, the banner shows your reaction time. Six seconds into a race it shows how many places you gained or lost at the start.

During a race, the panel under the clock shows the gap in seconds to the car ahead and the car behind. In Time Trial and qualifying it shows the delta to your best lap, green when you are ahead of it and red when behind, and the banner shows each of the first two sector times with the difference from your best for that sector. Race results show each driver's gap to the winner, best lap and the fastest lap of the race, then your own lap times. The delta compares against your saved personal best on that circuit, or against the session's best lap until you have one.

**Weather** on the main menu sets Dry, Rain or Random for every mode. Random brings rain to about one session in three, and a session keeps its weather through restarts and from qualifying into the race. In the rain every car has 28% less grip, so braking takes longer and corners are slower. The rivals plan for it, and leave a longer gap to the car ahead. The sky is overcast with no sun shadows, mist hides the distance, the road turns dark and glossy, cars throw spray, and you hear the rain. Tyres leave no rubber marks on a wet road, and the grass throws no dust. Time Trial laps in the rain do not replace your personal best, which is set in the dry.

**Time of day** on the main menu sets Circuit, Day or Night; the row shows whether Circuit means day or night at the selected circuit. Circuit runs real night races at night and every other circuit by day; Bahrain is the night race, so Night is the way to drive the others in the dark, and Day runs Bahrain in daylight. At night floodlight masts stand along the lap, the sky is dark, the circuit is lit from high overhead with no sun shadows, and dark mist hides what lies beyond the lights. Night changes no grip, so a Time Trial lap at night can set a personal best. It combines with rain.

Each circuit's air follows its altitude in the standard atmosphere. Thinner air gives the car less downforce, so less grip in fast bends, and less drag, so a higher top speed; the engine keeps its power, as a turbocharged engine does. Mexico City, at about 2235 m, has 20% thinner air than sea level, Interlagos, at about 770 m, 7% and Spa, at about 410 m, 4%; the others are within 2%, and Cima is at sea level. The altitudes come from each circuit's height profile, or for the flat circuits from the ground height near the start line (EU-DEM for Monza and Silverstone, SRTM for Suzuka, through OpenTopoData).

The air behind a car is disturbed. Right behind another car and in line with it you have up to 30% less air drag, so you gain on a straight and can pull out to pass; the effect fades to nothing 50 m back or 2.6 m to the side. Close behind you also lose up to 25% of your downforce, gone by 25 m, so the car slides more in fast bends. Rivals use a slipstream on the straights and allow for the lost grip in bends. The downforce also depends on ride height: the nose diving under braking moves grip toward the front wheels, and a crest that lifts the car loses some downforce.

Races start on new tyres with fuel for the distance, 6 kg for each lap. Fuel burns with distance and throttle, so the car gets lighter as the race goes on. Choose **Starting tyres** before a race or championship round. Soft tyres give more cornering and braking grip. Hards start with 4% less grip and wear at half the soft rate for the same slip and distance. The setup screen estimates about four clean laps on softs or eight on hards before grip begins to fall steeply. Sliding brings that point forward. Both compounds also lose grip in rain. The panel next to the speed shows tyre life and fuel. Time Trial, qualifying and the sprint use a light fixed load and do not wear the tyres, so their lap times compare.

Every circuit has a pit lane to the right of the start straight, behind a pit wall. In a race, press **Pit stop** (P, or the left bumper) to pause and choose soft or hard tyres for the stop. **Stay out** resumes driving without booking. After booking, press Pit stop again before pit entry to cancel. The panel shows the booked compound, and once the tyres are below 45% it reminds you of the key. About 160 metres before the pit entry the car starts to drive itself: it brakes, moves across, keeps to 80 km/h in the lane, stops at your gold box for four new tyres in 2.6 seconds, and hands back control at the pit exit. There is no refuelling. A stop costs 11 seconds at Cima, where the lane is short, and 16 to 22 seconds elsewhere. Rivals plan their own stops from their tyre wear, and no car stops on the last lap. The results show each car's stops. The pit lane counts as track, so a stop is never a track-limits strike; driving onto the pit lane without stopping is.

In races, the first two times you leave the track are warnings. The third, and every one after it, adds 5 seconds to your race time. Hitting the back of the car ahead, or moving sideways into another car, also adds 5 seconds. Contact where neither car is to blame is a racing incident. Rivals get the same penalties, and the results include them.

Each rival team has its own driving style: how much of the road its line uses, whether it turns in and apexes earlier or later than the reference racing line, how late and hard it brakes, and whether it squeezes the brake on or stamps on it. A later braker carries less speed through the bend, so every style plans the same lap time; on a street circuit where a narrow line cannot keep that time, the line moves back toward the reference line. Rivals brake to their own speed plan for each corner and pass on the inside of the next bend. A car alongside keeps a car's width of room, a car behind keeps a gap that grows with speed, so it can still stop if the car ahead (or one where its own line is heading) brakes hard, and a car under attack covers the inside once a lap before a braking zone. **Rival skill** in Settings (Easy, Medium, Hard, Expert; Medium by default) sets how close the rivals drive to the car's grip and braking limits and how much their pace varies from lap to lap.

The bronze dot on the circuit map marks your car. At Cima, distance boards count down to the opening right-hander. At Pine Ridge, the Esses and Home Turn, the outside boards mark 50 and 25 metres to the named corner. The 25-metre board also shows the turn direction. Cross checkpoints in order around the circuit. Where a curb lines the road you can use it; elsewhere the grass starts at the road's edge. Leaving the road beyond the curbs invalidates a timed lap. Extended excursions return the car behind its last legal progress when there is a safe gap. The race clock continues during recovery.

## Monza

The road follows the mapped Grand Prix route in driving order through Rettifilo, Curva Grande, Roggia, both Lesmos, Serraglio, Ascari and the Alboreto curve (Parabolica). Braking boards mark the approaches to the chicanes, the Lesmos and the final curve. The game models a flat road of uniform width with simplified curbs, grandstands, pits and parkland.

The centreline uses local metre coordinates projected from Tomislav Bacinger’s Monza GeoJSON, rotated to align the main straight and smoothed between mapped points. The geometry is scaled to the published 5.793 km lap length. The MIT notice accompanies the geometry and appears in Credits. Spa, Suzuka, Imola, Interlagos, Silverstone and Monaco use maps from the same collection and revision, each scaled to its published lap length. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/it-1922.geojson) · [Published circuit length](https://www.formula1.com/en/racing/2025/italy)

## Spa-Francorchamps

The Belgian circuit follows the 7.004 km Grand Prix layout. Brake for the La Source hairpin, descend to Eau Rouge, climb through Raidillon and use the Kemmel straight to set up a pass into Les Combes. The full lap continues through Bruxelles, Pouhon, Fagnes, Stavelot and Blanchimont before the Bus Stop chicane. The sprint ends on the approach to Kemmel.

The road and its collision surface follow a smooth elevation profile interpolated from the circuit operator’s distance and altitude markers. The heights between markers, road width and surrounding scenery are approximations. The road has no banking. Spa has its own records in all the same menus as Monza and Cima. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/be-1925.geojson) · [Circuit operator’s elevation map, page 3](https://www.spa-francorchamps.be/sites/default/files/pdf/en/SF_access-organiser.pdf)

## Suzuka

Japan’s four-wheel Grand Prix layout is 5.807 km. The first part of the lap links the Esses, Dunlop and both Degner bends. Drive under the bridge on the way to the hairpin. After Spoon, the back straight takes you across the top of that same bridge toward 130R and the final chicane.

The road follows projected map coordinates. The bridge deck, approach gradients, road width and scenery are simplified. Elevation outside the crossover is flat. Quick Race and Time Trial use the full figure eight. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/jp-1962.geojson) · [Suzuka Circuit course guide](https://www.suzukacircuit.jp/eng/course_s/)

## Imola

The 4.909 km Autodromo Enzo e Dino Ferrari runs anticlockwise. From the start, Tamburello and Villeneuve are chicanes, then Tosa is a tight left-hand hairpin. The climb leads to Piratella, the drop to Acque Minerali, then Variante Alta and the two Rivazza left-handers bring you back to the pit straight.

The road follows a height profile from the EU-DEM 25 m elevation model, sampled every 20 m along the mapped trace and smoothed over about 50 m. It rises about 33 m from the start straight to Piratella. Road width, curbs, grandstands, pits and woodland are simplified. EU-DEM was produced using Copernicus data and information funded by the European Union. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/it-1953.geojson) · [EU-DEM through OpenTopoData](https://www.opentopodata.org/datasets/eudem/)

## Interlagos

The 4.309 km Autódromo José Carlos Pace runs anticlockwise. The Senna S drops into Curva do Sol and down the Reta Oposta to Descida do Lago. The twisty infield runs through Ferradura, Laranjinha, Pinheirinho, Bico de Pato and Mergulho, then Junção opens the long climb to the line.

The road follows a height profile from NASA's SRTM 30 m elevation model, sampled and smoothed the same way as Imola. It drops about 42 m from the line to Descida do Lago and climbs back to the pits. SRTM measures the surface, including trees and buildings, so single heights can be several metres off; the smoothing keeps the overall shape. Road width and scenery are simplified. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/br-1940.geojson) · [SRTM through OpenTopoData](https://www.opentopodata.org/datasets/srtm/)

## Silverstone

The 5.891 km Grand Prix circuit starts on the current grid between Club and Abbey. The lap runs Abbey, Farm, Village, The Loop, Aintree, Wellington Straight, Brooklands and Luffield, then Woodcote and Copse. Maggotts, Becketts and Chapel are a fast sequence of direction changes before the Hangar Straight, Stowe, Vale and Club.

The source map begins at the old start line, so the game starts the lap 180 m after the map point at the end of Club. The road is flat, with simplified width and scenery. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/gb-1948.geojson)

## Monaco

The 3.337 km street circuit climbs from Sainte Dévote to Casino Square, descends through the Grand Hotel Hairpin and Portier, then passes through the tunnel to the harbour chicane, Swimming Pool and La Rascasse. The hotel hairpin and surrounding streets are widened for the game’s cars. Elevation, pit lane and scenery are approximations. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/mc-1929.geojson) · [Official circuit length](https://www.formula1.com/en/racing/2026/monaco)

## Zandvoort

The 4.259 km circuit in the dunes runs clockwise. Tarzan, a hairpin at the end of the main straight, leads to Gerlach and the Hugenholtz, a left-hander banked at 19°. The lap climbs over Hunserug, sweeps down through Slotemaker and Scheivlak, and winds through the Masters bends, Bocht 9 and Bocht 10 to the Hans Ernst chicane. Kumho leads into the Arie Luyendyk, banked at 18°, onto the main straight.

Both banked bends tilt the road toward the inside of the bend, so a car carries more speed through them than through a flat bend of the same radius, and the rivals plan for it. The road follows heights from AHN, the Dutch national laser height model, sampled every 20 m along the mapped trace and smoothed over about 80 m. It dips into the Hugenholtz bowl and rises about 10 m to Hunserug and Scheivlak. AHN measures the real banked surface, so the lift the game adds for the banking was taken out of those heights first. Road width and scenery are simplified, and the corner names follow common use and were not checked against an official source. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/nl-1948.geojson) · [AHN through PDOK](https://service.pdok.nl/rws/ahn/wcs/v1_0?SERVICE=WCS&REQUEST=GetCapabilities)

## Mexico City

The 4.304 km Autódromo Hermanos Rodríguez runs clockwise at about 2235 m, where the air has about 80% of its sea-level density. The car has less downforce, so less grip in fast bends, and less drag, so a higher top speed on the long run to Curva 1. After Curvas 1 to 6 come Las Eses, then the stadium section through Foro Sol and the Estadio bends, and the last part of the Peraltada onto the main straight.

The road follows NASA SRTM heights, smoothed over about 300 m because SRTM also measures the stadium stands and roofs and the circuit is nearly flat. The lap starts at the map's first point on the main straight; its distance to Curva 1 was not checked against the real grid. Road width and scenery are simplified. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/mx-1962.geojson) · [SRTM through OpenTopoData](https://www.opentopodata.org/datasets/srtm/)

## Bahrain

The 5.412 km Grand Prix layout at Sakhir runs clockwise through 15 numbered turns. Heavy braking zones at Turns 1, 4, 8, 10, 11 and 14 follow long straights. With Time of day on Circuit it is a night race, under floodlights. The road follows NASA SRTM heights, sampled and smoothed the same way as Interlagos. It climbs about 20 m from the line to Turn 4, drops through Turn 10, and rises again at Turns 12 and 13. Road width and scenery are simplified. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/bh-2002.geojson) · [SRTM through OpenTopoData](https://www.opentopodata.org/datasets/srtm/)

## Default controls

| Action | Keyboard | Controller |
|---|---|---|
| Accelerate and brake | W/S or up/down arrows | Right/left triggers |
| Steer | A/D or left/right arrows | Left stick |
| Return to the circuit | F | Y |
| Restart session | R | X |
| Chase or nose camera | C | Right bumper |
| Pit stop this lap, or cancel it | P | Left bumper |
| Pause or resume | Escape | Start or Back |

The panel at the bottom right shows your controls for the device you last used: the driving controls before the start, then pause, return to the track and restart. When a rival is alongside, a gold marker lights at that edge of the screen until there is room to move across. Use the arrow keys and Enter, or the controller's directional controls and confirm button, to navigate menus. **Settings** includes driving control bindings, steering response, stick dead zone, engine and effects volume, fullscreen, graphics quality, rival skill, controller vibration, four driving aids, the racing line, camera shake, rival name tags, menu music volume, a frame limit (VSync, 30 FPS, 60 FPS or Unlimited) and a frame counter that shows frames per second with the average and slowest frame time over the last two seconds. The aids are on by default. The steering aid limits steering to what the front tyres can grip at the current speed. Traction control trims power when the rear wheels spin. Anti-lock brakes stop the wheels from locking. The stability aid counter-steers and brakes one front wheel when the car starts to spin. Rivals always drive with every aid. Standard graphics casts real shadows. Low graphics turns shadows off, shows a dark pad under each car, and reduces the internal 3D resolution while keeping the dashboard at the window resolution.

## Racing line

A coloured line on the road follows the racing line: red where you should brake, yellow through the slow part of a corner, and green where you can accelerate. It comes from a speed plan for your car, which allows for climbs and descents, the extra grip in a dip and the lost grip over a crest, and it moves its braking points earlier in the rain. The line is clear near the car and fades out ahead. **Racing line** in Settings chooses Full, Braking (red and yellow parts only) or Off.

## Driving feedback

The view widens as speed rises. Curbs, grass and impacts shake the camera; **Camera shake** in Settings turns this off. Hard contact with another car or a barrier throws sparks, and a heavier hit throws pieces of carbon. Rival names float over the cars near you in a race; **Rival name tags** in Settings turns them off. Sliding tyres leave skid marks on the road, and wheels on the grass or curbs throw up dust. Ten shift lights above the speed show the engine nearing the upshift point and flash at the change. The engine sound blends a loaded and an unloaded layer with the throttle, follows engine speed, and adds a sound for each gear change and pops from the exhaust when you lift at high revs. With **Controller vibration** on, curbs buzz the controller, grass and impacts shake it, and slides add to both. The crowd at the grandstands can be heard as you pass, and the rush of air grows with speed.

## Driver and menu

The main menu shows your car on the grid before the gantry, with the camera circling it, and plays music. Menu choices make a short sound at the effects volume. Menus and the dashboard use the Bahnschrift font that comes with Windows, or Segoe UI or Arial where it is missing. **Menu music** in Settings sets its volume or turns it off. The **Driver** page sets your name for results and championship standings. **Team car** lets you choose any of the eleven 2026 teams. **Cars including you** selects 2 through 11 entrants for races and sprints (default 6). Each team enters once. Championships keep the team and field selected at their start. The stylized cars share handling and use team-specific bodywork and colours.

## Local progress

The game stores the championship's points and each driver's finishing places for the tie-break, the best valid Time Trial lap with its timing at every 10 metres for the delta, latest Quick Race result, best driving-school times, the championship in progress and the last championship result, your driver name, settings (including race laps, qualifying, weather, camera view, team, field size and racing line) and bindings in Godot's per-user data directory as `driver.cfg`. It retains a previous copy for recovery. The car data along each circuit's personal-best lap, recorded every 2 metres for the Time Trial graph, is kept beside it in `driver_telemetry.bin`. Engine and third-party notices are available under **Credits**.

## Landmarks

Imola has a yellow footbridge over the approach to Tosa and a brick bell tower on its outside. Interlagos has a cluster of tower blocks beyond Descida do Lago at the end of the Reta Oposta. Silverstone has an aircraft hangar and an old control tower on the outside of the braking zone for Stowe. They are there to be recognised at speed, not as models of real buildings.

## Development and hardware

[export_presets.cfg](export_presets.cfg) holds a Windows Desktop export preset that writes `build/FormulaRacer.exe` with the game's icon. Exporting needs the Godot 4.7.2 export templates.

The track engine also supports banked bends: the road tilts toward the inside, the cars' physics and the rivals' speed plans use the slope, and a test-only oval with one banked and one flat bend checks it ([tests/banked_oval.gd](tests/banked_oval.gd)). Zandvoort's Hugenholtz and Arie Luyendyk bends are banked.

The design targets 8 GB of total system RAM. The full-circuit implementation has yet to undergo gameplay or hardware testing. The earlier opening-sector results apply to that earlier milestone.

- [Development plan](DEVELOPMENT_PLAN.md)
- [Hardware and playtest criteria](docs/hardware-and-playtests.md)
