# Formula Racer

An offline Windows open-wheel racing game with Cima Circuit, Monza, Spa-Francorchamps and Suzuka. On Windows, [Play.cmd](Play.cmd) uses the local portable Godot engine in `.tools` or `godot.exe` on PATH. For a fresh clone, install Godot 4.7.2 or open the project in that version of the editor. Developers can open [project.godot](project.godot) in Godot 4.7.2 and use the project's main scene.

## Drive

On the main menu, use **Circuit** to cycle through Cima, Monza, Spa-Francorchamps and Suzuka. Quick Race, Time Trial and the opening sprint use the selected circuit. Each circuit keeps its own best lap and latest race result.

| Mode | Objective |
|---|---|
| Quick Race | Race five rivals over 1, 2, 3, 5 or 8 laps; **Race laps** on the main menu sets the length (3 by default). Without qualifying you start sixth. With **Qualifying** on, you first drive alone from the last corner for one flying lap, and your time against the rivals' times sets the grid. A lap that breaks track limits does not count, so keep going for another, or choose **Finish qualifying** in the pause menu. The gantry marks the start and finish. The results screen updates as the other cars finish. |
| Championship | Race all four circuits in order: Cima, Monza, Spa-Francorchamps, then Suzuka. Each round uses the Race laps and Qualifying settings. Places score 10, 7, 5, 3, 2 and 1 points. Points are counted when every car is classified, or when you leave the results earlier, and the results then show the standings. A championship round has no restart. The main menu continues the championship at the next round, and the game keeps it between sessions. |
| Time Trial | Drive solo. Timing begins when you first cross the line. Complete a clean lap to set a local personal best. Choose **Finish Time Trial** in the pause menu for the session result. |
| Opening-sector sprint | Race the same grid to the gold stripe. At Monza the sprint finishes after the first chicane. At Spa it finishes beyond the Raidillon crest. At Suzuka it finishes after the Esses and Dunlop. |

Races start on new tyres with fuel for the distance, 6 kg for each lap. Fuel burns with distance and throttle, so the car gets lighter as the race goes on. The tyres lose grip as they wear, about 6% of their life on a clean lap and much more when they slide. A fully worn tyre has 14% less grip. Over a long race, the car is heavy at the start and the grip falls toward the end. The panel next to the speed shows tyre life and fuel. Time Trial, qualifying and the sprint use a light fixed load and do not wear the tyres, so their lap times compare.

In races, the first two times you leave the track are warnings. The third, and every one after it, adds 5 seconds to your race time. Hitting the back of the car ahead, or moving sideways into another car, also adds 5 seconds. Contact where neither car is to blame is a racing incident. Rivals get the same penalties, and the results include them.

Rivals follow a racing line that uses the full road width, brake to a speed plan for each corner, and pass on the inside of the next bend. A car alongside keeps a car's width of room, a car close behind holds back rather than run into the one ahead, and a car under attack covers the inside once a lap before a braking zone. **Rival skill** in Settings (Easy, Medium, Hard, Expert; Medium by default) sets how close the rivals drive to the car's grip and braking limits and how much their pace varies from lap to lap.

The bronze dot on the circuit map marks your car. At Cima, distance boards count down to the opening right-hander. At Pine Ridge, the Esses and Home Turn, the outside boards mark 50 and 25 metres to the named corner. The 25-metre board also shows the turn direction. Cross checkpoints in order around the circuit. Leaving the road beyond the curbs invalidates a timed lap. Extended excursions return the car behind its last legal progress when there is a safe gap. The race clock continues during recovery.

## Monza

The road follows the mapped Grand Prix route in driving order through Rettifilo, Curva Grande, Roggia, both Lesmos, Serraglio, Ascari and the Alboreto curve (Parabolica). Braking boards mark the approaches to the chicanes, the Lesmos and the final curve. The game models a flat road of uniform width with simplified curbs, grandstands, pits and parkland.

The centreline uses local metre coordinates projected from Tomislav Bacinger’s Monza GeoJSON, rotated to align the main straight and smoothed between mapped points. The geometry is scaled to the published 5.793 km lap length. The MIT notice accompanies the geometry and appears in Credits. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/it-1922.geojson) · [Published circuit length](https://www.formula1.com/en/racing/2025/italy)

## Spa-Francorchamps

The Belgian circuit follows the 7.004 km Grand Prix layout. Brake for the La Source hairpin, descend to Eau Rouge, climb through Raidillon and use the Kemmel straight to set up a pass into Les Combes. The full lap continues through Bruxelles, Pouhon, Fagnes, Stavelot and Blanchimont before the Bus Stop chicane. The sprint ends on the approach to Kemmel.

The road and its collision surface follow a smooth elevation profile interpolated from the circuit operator’s distance and altitude markers. The heights between markers, road width and surrounding scenery are approximations. The road has no banking. Spa has its own records in all the same menus as Monza and Cima. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/be-1925.geojson) · [Circuit operator’s elevation map, page 3](https://www.spa-francorchamps.be/sites/default/files/pdf/en/SF_access-organiser.pdf)

## Suzuka

Japan’s four-wheel Grand Prix layout is 5.807 km. The first part of the lap links the Esses, Dunlop and both Degner bends. Drive under the bridge on the way to the hairpin. After Spoon, the back straight takes you across the top of that same bridge toward 130R and the final chicane.

The road follows projected map coordinates. The bridge deck, approach gradients, road width and scenery are simplified. Elevation outside the crossover is flat. Quick Race and Time Trial use the full figure eight. [Source map and revision](https://github.com/bacinger/f1-circuits/blob/fda4a2f74728fa033c81ba8d3b628966a4a095d2/circuits/jp-1962.geojson) · [Suzuka Circuit course guide](https://www.suzukacircuit.jp/eng/course_s/)

## Default controls

| Action | Keyboard | Controller |
|---|---|---|
| Accelerate and brake | W/S or up/down arrows | Right/left triggers |
| Steer | A/D or left/right arrows | Left stick |
| Return to the circuit | F | Y |
| Restart session | R | X |
| Chase or nose camera | C | Right bumper |
| Pause or resume | Escape | Back in every mode or Start in circuit modes |
| Restart the opening sprint | R | Start |

Use the arrow keys and Enter, or the controller's directional controls and confirm button, to navigate menus. **Settings** includes driving control bindings, steering response, stick dead zone, engine and effects volume, fullscreen, graphics quality, rival skill, controller vibration and four driving aids. The aids are on by default. The steering aid limits steering to what the front tyres can grip at the current speed. Traction control trims power when the rear wheels spin. Anti-lock brakes stop the wheels from locking. The stability aid counter-steers and brakes one front wheel when the car starts to spin. Rivals always drive with every aid. Standard graphics casts real shadows. Low graphics turns shadows off, shows a dark pad under each car, and reduces the internal 3D resolution while keeping the dashboard at the window resolution.

## Driving feedback

Sliding tyres leave skid marks on the road, and wheels on the grass or curbs throw up dust. Ten shift lights above the speed show the engine nearing the upshift point and flash at the change. The engine sound blends a loaded and an unloaded layer with the throttle, follows engine speed, and adds a sound for each gear change and pops from the exhaust when you lift at high revs. With **Controller vibration** on, curbs buzz the controller, grass and impacts shake it, and slides add to both.

## Local progress

The game stores the best valid Time Trial lap, latest Quick Race result, the championship in progress and the last championship result, settings (including race laps, qualifying and the camera view) and bindings in Godot's per-user data directory as `driver.cfg`. It retains a previous copy for recovery. Engine and third-party notices are available under **Credits**.

## Development and hardware

The design targets 8 GB of total system RAM. The full-circuit implementation has yet to undergo gameplay or hardware testing. The earlier opening-sector results apply to that earlier milestone.

- [Development plan](DEVELOPMENT_PLAN.md)
- [Hardware and playtest criteria](docs/hardware-and-playtests.md)
