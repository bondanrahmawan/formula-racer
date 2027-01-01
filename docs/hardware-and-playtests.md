# Hardware and playtest criteria

Assume at least **16 GB of installed system RAM**. Prioritize CPU time, GPU time and frame pacing. Additional memory is available for caches that measurably reduce work without changing simulation results or image quality.

| Test configuration | Proposed target |
|---|---|
| Owner's Acer Swift 3 SF314, eighth-generation Core i5 hard-capped at 1.6 GHz, 20 GB RAM, dedicated GeForce MX150 | 1280 × 720 at 60 frames per second during 22-car racing, approximately 16.7 milliseconds per frame. Keep the CPU cap in place. |
| 16 GB Windows machine | Repeat the full-grid test with the same graphics settings. Record peak private commit, paging and GPU memory separately. System RAM cannot substitute for dedicated GPU memory. |

## Native aerodynamics and render submission, 1 January 2027

The grid contact solver now computes aerodynamic forces using the same suspension state and damage inputs. The script applies forces in the existing order. C++ also packs wheel, rim, wishbone, rear light and contact shadow data into reusable MultiMesh buffers. Each active batch gets one upload. This reduces script calls while retaining the geometry, materials, interpolation and visibility rules.

Each Windows release ran for 60 seconds after a three-second warm-up from lights out at dry Spa, Standard 1280 × 720, MX150, 60 FPS limiter, spectator camera, all 22 cars. The baseline was the preceding contact processing build. The second pair reversed the run order. Work includes catch-up through post-draw, excluding limiter sleep. Submission intervals include pacing and do not measure monitor scanout. Both use 1000/60 ms.

| Run order | FPS | Work within budget | Submissions within budget | Work p50 / p99 (ms) | Submission p99 (ms) | Multi-tick frames |
|---|---:|---:|---:|---:|---:|---:|
| Before 1 | 57.45 | 86.68% | 50.49% | 13.52 / 36.82 | 37.14 | 116 |
| After 1 | 50.64 | 70.80% | 39.91% | 13.74 / 53.78 | 54.30 | 421 |
| After 2 | 57.70 | 86.69% | 52.38% | 14.13 / 32.99 | 33.57 | 78 |
| Before 2 | 59.92 | 98.58% | 50.95% | 11.49 / 17.55 | 20.66 | 5 |
| After 3, separate repeat | 58.65 | 95.62% | 52.84% | 11.50 / 27.68 | 28.78 | 51 |

Neither pair reached 99%. Both paired updated runs missed more processing deadlines than their respective baselines. GPU p99 ranged from 9.22 to 10.73 ms. In the separate repeat, 103 of 154 late frames had only one physics tick. The first updated run also compared all active part and contact shadow buffers before warm-up (`verify-parts`). They matched exactly. Dry and wet-hybrid 22-car Monza checks reproduced the prior 600-tick state hashes.

To reduce run-to-run variation, the benchmark also alternated paths in one race before the separate repeat. Use `cars=22 circuit=spa detail=1 size=1280x720 baseline-only native-wheels rolling live=60 cap60 phases compare-grid`. Each complete 32-frame group runs the previous path for eight frames, the new path for sixteen and the previous path for eight. Both retain the native contact solver. Only aerodynamic calculations and the two render packing paths switch.

| Path | Frames | Work within budget | Work p50 / p95 / p99 (ms) | Single-tick physics p50 (ms) | Single-tick process through draw p50 (ms) |
|---|---:|---:|---:|---:|---:|
| Previous | 1,776 | 92.12% | 11.19 / 18.08 / 26.26 | 5.48 | 5.66 |
| Updated | 1,776 | 92.68% | 11.15 / 17.87 / 24.74 | 5.40 | 5.68 |

The alternating test recorded ten fewer late frames on the updated path. The median physics interval decreased slightly. There was no measurable median rendering improvement. Run-to-run variation was larger than the observed gains, so these results do not establish a repeatable speedup.

## Contact processing and the 99% target, 1 January 2027

The Windows native solver reads wheel normals and hit points directly from the current grid raycast. It projects wheel headings onto the contact plane, computes point velocities and returns the four world forces in wheel order. Dry contacts safely inside the road edge use the same bilinear rubber and loose-marble sampling in the solver. Wet, dirty and edge contacts retain the script surface classification. The prior path remains available for older extensions and unbatched rays. Rendering, input, physics frequency, substeps and the limiter are unchanged.

The baseline was the preceding late-frame recovery build. Each release sample ran for 60 seconds after warm-up at Spa with all 22 cars, native physics, Standard 1280 × 720, the MX150 and the Windows 60 FPS option. The monitored pair also sampled Windows processor counters once per second. Two attempts interrupted by focus loss were discarded. Both percentages use 1000/60 ms. Work is measured from the first physics signal through draw submission, including catch-up ticks. Submission intervals measure consecutive post-draw callbacks and include pacing. Neither measures physical scanout.

| Build | FPS | Work within budget | Submission intervals within budget | Work p50 / p99 (ms) | Submission p99 (ms) | Multi-tick frames |
|---|---:|---:|---:|---:|---:|---:|
| Before | 53.14 | 78.29% | 49.51% | 14.07 / 65.60 | 68.07 | 235 |
| After | 57.94 | 82.19% | 51.14% | 14.50 / 30.81 | 31.15 | 107 |
| Before, monitored | 59.31 | 91.26% | 51.91% | 13.80 / 24.08 | 24.90 | 38 |
| After, monitored | 58.77 | 90.16% | 50.91% | 13.12 / 28.11 | 28.77 | 69 |

The 99% target was missed. The unmonitored pair improved on slow frames, while the monitored pair regressed. GPU p99 ranged from 10.55 to 10.65 ms. The updated monitored run showed higher overall CPU utilization during clusters of catch-up ticks. This correlation cannot distinguish background contention from the cost of extra ticks. The results do not establish a consistent frame pacing improvement.

Run `--headless --fixed-fps 60 --quit-after 1200 -s tests/vehicle_buffers.gd -- --full --interleave-contacts` for a 22-car comparison using alternating groups of four ticks (old, new, new, old). The final comparison measured median physics time of 6.832 and 6.602 ms respectively, with p99 of 14.776 and 16.573 ms. An earlier comparison measured medians of 6.281 and 6.001 ms and p99 of 10.217 and 9.531 ms. The mixed trace matched the reference dry trace in both cases. Use the separate native grid check below for contact speeds, forces and dry-map sampling at lane boundaries and the lap seam.

## Late frame recovery, 1 January 2027

The Windows 60 FPS limiter now targets 8% into the next physics tick. It resets the deadline if the predicted tick differs by more than half a period and limits extra waiting to 0.5 ms beyond that prediction. Previously, wrapping the error could treat a missed period as a small timing error. Traffic and wheel raycasts now read each car's transform together before driving. Physics still runs at 60 Hz with the original catch-up limit, tyre substeps and collision queries.

Four 60-second Windows release samples used 22 cars at Spa, Standard 1280 × 720 on the MX150. The earlier frame processing build was the baseline. The command below was identical for both releases. The benchmark recorded the time between consecutive post-draw callbacks as well as process intervals. With `phases` enabled it writes `user://race_phases.csv` after timing. Each run replaces this file. The callbacks measure submissions, which can occur at different times from physical display refreshes.

| In run order | FPS | Work p50 / p99 (ms) | Submission p99 (ms) | Process intervals >20 ms | Multi-tick frames | Max steps | Physics ticks |
|---|---:|---:|---:|---:|---:|---:|---:|
| Before 1 | 49.36 | 14.44 / 84.85 | 85.46 | 428 | 313 | 8 | 3592 |
| After 1 | 58.58 | 12.93 / 30.25 | 30.71 | 107 | 68 | 5 | 3600 |
| After 2 | 59.96 | 12.86 / 18.55 | 21.31 | 30 | 2 | 2 | 3600 |
| Before 2 | 59.84 | 13.51 / 19.14 | 21.39 | 40 | 9 | 2 | 3600 |

Both comparisons had fewer catch-up frames after the changes. In the first baseline the slow frames occurred in clusters, with both physics and draw time rising. The second pair was much closer. GPU p99 stayed between 10.69 and 10.77 ms. Processing finished within one 60 Hz period for 3298/3514 and 3453/3597 updated frames. The results still fall short of 99% within budget. System load varied between runs, so the first comparison overstates what can be attributed confidently to the code.

## Frame processing, 1 January 2027

The native solver now averages tyre forces and applies the low-speed stopping limits before returning the results. The car applies suspension support while reading grid contacts and shares the steered heading between undamaged front wheels. Hidden wheel, suspension and lamp nodes keep their local transforms without inheriting the moving car's world transform. Replay copies restore their normal hierarchy. The physics tick rate, substeps, driver decisions and graphics settings are unchanged.

The Windows release benchmark ran twice per build in the order below. Both builds used the 60 FPS limiter and three workers on the MX150 at 1280 × 720, Standard, daytime dry Spa, 22 cars. Each sample ran for 60 seconds after three seconds of warm-up. Run the benchmark with `-- cars=22 circuit=spa detail=1 size=1280x720 baseline-only native-wheels rolling live=60 cap60 phases`.

| Build | FPS | Work p50 / p95 / p99 (ms) | Work ≤13 ms | Work ≤16.67 ms | Interval p99 (ms) | Intervals >20 ms | Multi-tick frames |
|---|---:|---:|---:|---:|---:|---:|---:|
| Before 1 | 59.42 | 11.66 / 16.55 / 24.02 | 2591/3564 | 3392/3564 | 24.60 | 98 | 34 |
| After 1 | 59.47 | 12.76 / 17.53 / 23.63 | 1950/3568 | 3323/3568 | 23.74 | 101 | 32 |
| After 2 | 59.42 | 12.57 / 16.70 / 23.13 | 2165/3566 | 3385/3566 | 22.96 | 85 | 31 |
| Before 2 | 54.70 | 14.74 / 26.79 / 44.44 | 652/3282 | 2465/3282 | 43.59 | 380 | 235 |

`WORK` measures elapsed time from the first physics signal through the same frame's post-draw callback, including catch-up ticks and any stalls within that span. It excludes the limiter wait and engine work outside those signals. The last sample ends before drawing, leaving one fewer completed work sample than process intervals. GPU work overlaps CPU work. GPU p99 ranged from 10.56 to 10.74 ms. Display refresh timing was not measured.

The updated build completed 57.7% of measured frames within 13 ms and 94.0% within one 60 Hz period. Both updated runs had 3,601 physics ticks. Each baseline had 3,600. The first baseline had the fastest median, and the second had large stalls. This spread makes the size of any improvement uncertain. Stable 60 FPS remains unverified.

The dry and wet-hybrid Monza runs each reproduced the prior 600-tick physics trace on 22 cars. A separate headless comparison alternated the old and new force paths in groups of four ticks (old, new, new, old). Across 300 ticks per path, median time from physics to process was 12.115 ms with script force limits and 11.944 ms with native limits. This comparison ran under variable load and also reproduced the dry trace. It measures the whole physics interval and cannot establish a precise saving for the solver alone.

## Windows race pacing, 1 January 2027

The Windows 60 FPS option now waits after drawing, using an absolute deadline with a small correction from the physics interpolation fraction. A long stall resets the deadline. Godot still performs the same 60 Hz simulation and catch-up steps. VSync, unlimited, 30 FPS, video recording and background limits retain their existing scheduling. The Windows worker pool uses three threads on all presets. This setting was tested on the Swift 3 only.

The renderer now reads the existing hub transforms, disables duplicate interpolation on hidden source parts and updates visible batched suspension links once per rendered frame. The car and replay continue to use the hub coordinates from every physics tick.

Both releases used the same native DLL, 22 cars, dry daytime Spa, the spectator camera, Standard at 1280 × 720 and the GeForce MX150. Each measurement began three seconds after lights out. The baseline includes the earlier native buffer and steering changes described below. The final candidate ran first in each pair.

| Sample | FPS | p95 ms | p99 ms | Worst ms | Over 20 ms | Zero ticks | Multiple ticks | Physics ticks |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Before, 60 s | 56.47 | 26.31 | 38.36 | 77.89 | 263/3389 | 21 | 191 | 3601 |
| After, 60 s | 57.89 | 19.53 | 34.20 | 66.01 | 155/3475 | 0 | 107 | 3601 |
| Before, 25 s | 51.42 | 32.15 | 94.81 | 156.59 | 177/1286 | 7 | 126 | 1498 |
| After, 25 s | 51.21 | 34.77 | 68.98 | 102.40 | 176/1281 | 0 | 142 | 1500 |

Stable 60 FPS remains unverified. The longer sample improved, while the shorter sample had more multi-tick frames. A separate 25-second baseline reached 60 FPS with zero catch-up frames, so system variability is substantial. In the longer comparison, median time from process to post-draw fell from 7.04 to 6.64 ms and median time from the physics signal to process on single-tick frames fell from 7.15 to 6.99 ms. GPU p99 was 10.48 and 10.66 ms respectively. Frame intervals are measured between process signals, not physical display refreshes.

Rebuild with `native/release.ps1 -Benchmark` and keep the window focused during this command.

```powershell
.\build\benchmark\FormulaRacer.exe --quit-after 5000 -- cars=22 circuit=spa detail=1 size=1280x720 baseline-only native-wheels rolling live=60 cap60 phases
```

The new limiter reports `fps=0` for the engine cap and `race_pacing=true` for the live 60 FPS schedule. The optional phase breakdown excludes zero-tick frames and reports single-tick cost separately from catch-up.

## Native buffers and paired steering, 1 January 2027

The new solver uses one reusable drivetrain buffer per car and separate grid buffers for ground contacts and traffic. The planner reads the current driver speed in grid order, reuses wrapped track coordinates and interpolates the original line. Driver preview times are cached by driver ID. The paired steering calculation evaluates both speeds with three load-transfer iterations each. Impacts, mismatched speeds or mass, and aquaplaning can force a fresh calculation. Older DLLs retain the original path.

The renderer groups more opaque boxes with unlimited visibility and keeps distance-controlled scenery on its original cells. Wheel and light batches skip off-camera parts while retaining shadow casters and cockpit mirror views. The effects pass skips distant wheel work beyond the existing skid-mark range. Replay recording allocates its 22-car backing arrays at setup. Physics stays at 60 Hz with the original catch-up settings.

### Windows live runs

Dry Spa at 1280 × 720 Standard on the MX150, 22 cars, native solver, spectator race. Each sample starts three seconds after lights out and lasts 25 seconds. The comparison uses the 60df854 release sources and original DLL with identical benchmark counters, in both run orders. The first optimized run cached preview by seat. The second and capped runs index the same values by driver ID to handle seat changes.

| Run | FPS | Median ms | p95 ms | p99 ms | Frames over budget | Multi-tick frames | Ticks |
|---|---:|---:|---:|---:|---:|---:|---:|
| A · before | 42.43 | 18.467 | 45.174 | 76.041 | 769/1061 | 369 | 1502 |
| A · after | 68.31 | 14.832 | 22.780 | 34.848 | 375/1709 | 74 | 1501 |
| B · after | 80.89 | 12.911 | 20.155 | 30.437 | 264/2023 | 57 | 1500 |
| B · before | 80.07 | 13.556 | 17.620 | 22.397 | 174/2003 | 17 | 1501 |
| After, cap 60 | 28.43 | 18.848 | 123.028 | 226.076 | 521/712 | 283 | 1372 |
| Before, cap 60 | 30.00 | 19.679 | 89.792 | 194.121 | 579/751 | 330 | 1433 |
| After repeat, cap 60 | 29.49 | 28.331 | 80.365 | 123.840 | 600/738 | 405 | 1493 |

The target was missed. In the reverse comparison the updated build had a faster median but a worse p99. None of the capped runs consistently sustained real time. GPU p99 stayed below 8 ms throughout these runs. A steady 60 FPS requires a 16.67 ms frame budget. These short runs show considerable variability. Background load, frame pacing and camera timing may affect the comparison. The two earlier uncapped baseline runs below averaged 52.08 and 51.83 FPS. An intermediate build before the paired solver averaged 45.42 FPS with a 118 ms p99. No single run establishes a sustained performance guarantee.

### Correctness checks

Full-grid 600-tick Monza traces matched the original dry and wet hybrid hashes. Run the additional checks with `--headless --fixed-fps 60 --quit-after 1200 -s tests/vehicle_buffers.gd -- --full --native-wheels --check-native-grid`. Append `--wet --hybrid` for the second case. The checks compare 1,100 native axle results against the script across the grid and verify the parts used by replay copies. In an intermediate fixed-pose comparison the dense and light sectors fell from 751 to 745 and 488 to 484 draw calls respectively. The camera captures differed in the animated environment, time display and control prompts. They are visual spot checks only. The traces cover the sampled states and circuits only.

## Full-grid CPU and GPU check, 1 January 2027

Windows release at 60df854 with Godot 4.7.2 and MX150 driver 582.78. Each run verified 22 cars, 1280 × 720, Standard, native wheels, traffic, scan and projection. The dry Spa spectator race ran uncapped for 25 measured seconds after a three-second rolling warm-up. The repeat includes the new catch-up counters. The middle run uses `passes=all_scenery` to hide the scenery node only in the benchmark.

| Run | FPS | p95 ms | p99 ms | Frames over 16.67 ms | Median CPU render ms | Median GPU ms | GPU p99 ms | Mean draw calls |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Full | 52.08 | 34.04 | 51.49 | 734/1303 | 5.91 | 6.19 | 7.91 | 495 |
| Scenery hidden | 75.50 | 20.10 | 46.06 | 211/1888 | 4.10 | 4.63 | 6.09 | 331 |
| Full repeat | 51.83 | 34.22 | 46.19 | 694/1297 | 5.85 | 6.18 | 7.89 | 496 |

The repeat recorded 1,502 physics ticks. All 282 frames containing multiple ticks exceeded 16.67 ms, with up to three ticks per frame. Another 412 frames missed budget without multiple ticks. Catch-up can follow an earlier stall, so these counts alone cannot establish its cause. CPU rendering reached 11.36 ms at p99. The engine's physics monitor varies with the number of ticks processed per frame. CPU and GPU measurements may overlap. Treat the scenery test as an estimate of the work involved, since run-to-run load also varies.

A separate 16-second release with temporary microsecond timers measured 961 physics ticks. The race physics callback averaged 7.34 ms per tick across the grid. Vehicle drive took 2.26 ms, rival input 2.08 ms, progress updates 0.92 ms, effects 0.49 ms and audio updates 0.22 ms. Grid raycasts took 0.11 ms and position projection 0.04 ms. These inclusive timings include instrumentation overhead and exclude engine work outside the callback.

Prioritize reducing repeated data transfers between GDScript and the native solver. Test persistent native per-car state to reduce copy-on-write output allocations and shared track and driver plan data while preserving interpolation precision, driver order and live speed updates. Compare dry and wet state traces before accepting changes. For rendering, test packing compatible static geometry by material and cell with the same visibility ranges, shadows and tree transitions. Compare matched camera frames and draw calls alongside the live benchmark.

## Windows release comparison, 31 December 2026

The baseline already had native suspension, drivetrain, tow and wake. The new build adds a separate Godot physics thread, native green-flag traffic decisions and batched track projection. Intact cars share one near body mesh per team and detail level. It has three material surfaces covering the same triangles as the seven individual shell and wing surfaces. Damage restores the individual meshes. Replays always use separate parts.

The MX150 ran Standard at 1280 × 720 in a window with the Compatibility renderer. Both releases used the same Godot 4.7.2 Windows template, dry Spa, daytime, 22 cars, spectator camera, a fixed start seed and no random faults or mistakes. Each live sample spans 25 wall-clock seconds after three seconds of racing. Frame time includes presentation and any catch-up ticks. Each row is a separate run.

| Build | Pacing | FPS | Median ms | p95 ms | p99 ms | Frames above 16.67 ms | Physics ticks |
|---|---|---:|---:|---:|---:|---:|---:|
| Before | Unlimited | 47.65 | 17.47 | 33.60 | 47.88 | 833 / 1195 | 1509 |
| Before | Unlimited | 49.41 | 17.98 | 31.48 | 38.18 | 887 / 1236 | 1500 |
| After | Unlimited | 61.39 | 16.41 | 20.82 | 28.83 | 650 / 1536 | 1501 |
| After | Unlimited | 64.39 | 15.65 | 25.18 | 32.42 | 486 / 1610 | 1500 |
| Before | VSync | 21.45 | 22.28 | 172.14 | 264.38 | 484 / 538 | 1337 |
| After | VSync | 49.29 | 16.80 | 36.38 | 104.65 | 696 / 1235 | 1498 |
| After | 60 FPS limiter | 53.51 | 16.65 | 32.48 | 48.34 | 658 / 1339 | 1501 |

**Stable 60 FPS remains unverified.** Both uncapped runs averaged above 60, but even the faster one missed budget on 30% of frames. The original VSync run lost simulation time. System load varied and the VSync results were single runs. An instrumented run averaged 55.57 FPS. A separate render thread crashed on this setup. Two uncapped runs with an experimental native axle solver averaged 44.59 and 46.91 FPS. Both experiments were excluded from the delivered build.

The final release reproduced the original 600-tick Monza state hashes for all 22 cars, dry and wet hybrid. The track projection check also compared 704 positions against the script, including lap boundaries and wide searches. These tests do not cover every track, multiplayer session or possible collision.

### Build and reproduce

After building the wheel extension, use the official Windows x64 release template at `.tools/templates/windows_release_x86_64.exe` or pass its location with `-Template`. Keep the DLL alongside each executable. The normal export opens the game. The benchmark export uses a separate main scene that runs the scenery test. Leave the window focused.

```powershell
.\native\release.ps1
.\native\release.ps1 -Benchmark
.\build\benchmark\FormulaRacer.exe --quit-after 5000 -- cars=22 circuit=spa detail=1 size=1280x720 baseline-only native-wheels rolling live=25
```

Append `vsync` or `cap60` to measure the corresponding pacing mode. The normal source launcher still uses the editor binary. Use `build/FormulaRacer.exe` for release performance.

## Earlier full-grid simulation, 31 December 2026

Godot 4.7.2, Windows x64, i5-8250U, MX150 driver 582.78. All race measurements in this section used 22 cars. Windows reported 1.6 GHz at the time of inspection. No clock or power settings were changed.

The native extension runs suspension, drivetrain and offline traffic calculations. Its traffic snapshot preserves grid order and distinguishes double-precision distance along the track from the single-precision wake calculation. Network races continue to read moving rivals live. The game falls back to GDScript if the DLL is absent. Build outputs in `native/bin` are local, so rebuild on a fresh checkout.

### Reproduce the comparison

Run in PowerShell at the project root with UCRT64 g++ on PATH. Alternatively supply `-Compiler .\.tools\ziglang\zig.exe` to the build command for a local Zig 0.13 installation.

```powershell
.\native\build.ps1 -Only wheels
.\native\compare.ps1 -Runs 2
$godot = ".\.tools\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --fixed-fps 60 --quit-after 1200 -s tests/vehicle_buffers.gd -- --full --interleave
& $godot --headless --fixed-fps 60 --quit-after 1200 -s tests/vehicle_buffers.gd -- --full --interleave --wet --hybrid
& $godot --quit-after 4000 -s tests/scenery_performance.gd -- cars=22 circuit=spa size=1280x720 detail=1 baseline-only live=20 script-wheels
& $godot --quit-after 4000 -s tests/scenery_performance.gd -- cars=22 circuit=spa size=1280x720 detail=1 baseline-only live=20 native-wheels
```

The comparison script alternates whole-run order and fails if traces disagree. The interleaved test alternates adjacent physics ticks in groups of four (script, native, native, script). That balances short-term changes in load across both solvers. Each path receives 300 samples after 120 warm-up ticks at Monza. Timing excludes trace hashing and includes engine work between the physics and process signals.

| Monza, same race | Script median | Native median | Script p95 | Native p95 |
|---|---:|---:|---:|---:|
| Dry | 11.782 ms | 10.486 ms | 21.789 ms | 15.898 ms |
| Wet, hybrid | 11.945 ms | 10.534 ms | 17.268 ms | 15.167 ms |

Both interleaved runs matched their respective pre-change 600-tick vehicle traces. These are short start sequences. They do not establish full-season or multiplayer parity.

### Live Spa results

Three consecutive runs on the final code used Standard graphics, dry daylight, a 1280 × 720 window and VSync off. The first three wall-clock seconds were discarded. The remaining 20 seconds include the start sequence. Use `rolling` to exclude the countdown in future tests.

| Solver in run order | Mean FPS | Median frame | p99 frame | Median GPU | Physics ticks |
|---|---:|---:|---:|---:|---:|
| Native | 36.3 | 18.60 ms | 112.54 ms | 4.75 ms | 1198 |
| Script | 38.4 | 20.95 ms | 73.48 ms | 4.73 ms | 1201 |
| Native | 44.6 | 18.93 ms | 46.34 ms | 4.74 ms | 1201 |

Earlier wall-clock runs varied substantially, including 13.2 FPS before the changes and 15.4 FPS during development. Treat the controlled physics comparison as stronger evidence than any individual FPS result. The 60 FPS target remains open. Power draw was unavailable on this GPU. Timing alone does not establish a reduction in watts.

The fixed Spa poses retained the same draw calls and primitive counts in both sectors. Their screenshot mean absolute channel differences were 1.44 and 1.52 on a 0–255 scale. Time-driven sky, tree and crowd shaders were active. These captures cannot establish pixel identity.

## Spa opening sector findings, December 2026

Measured on the MX150 (driver 582.78), windowed 1280 × 720, Standard graphics, dry, six cars, CPU cap unverified, starting sixth and driving to 418 m.

- With VSync the run averages 60 FPS but the 99th-percentile frame takes about 19.5 ms, missing the 16.7 ms target.
- The first dust emitters a car allocates under braking caused 22–27 ms hitches. Emitters are now prepared on the grid and share their sprite and fade texture.
- After La Source the view averages about 1,300 draw calls; hiding the scenery batches halves that and cuts the median frame from 12.2 to 8.6 ms, while halving the resolution only brings it to 10.9 ms. Scenery submission is the main sustained cost.
- Merging base and optional scenery batches cut draw calls by about 10% but worsened the VSync 99th percentile to 22–23 ms, so the separate batches remain.

## Hybrid power unit baseline, December 2026

The engine-only car before the 2026 hybrid power unit ([plan](HYBRID_POWER_UNIT_PLAN.md), Phase 0). The figures were measured on the owner's Swift 3 (i5-8250U, MX150, driver 582.78) from the working tree of 11 December 2026, headless unless noted. The logs are in `.tools/logs/hybrid_baseline_*.log`.

**Car** (`tests/car_handling.gd`, all checks pass):
- 0–100 km/h in 2.68 s.
- Top speed 248.8 km/h, against the plan's 248.4 km/h.
- Braking from 249 km/h to 4 km/h in 3.17 s (mean 21.5 m/s²), against the plan's 2.95 s.
- Cornering at 20, 40 and 60 m/s: 17.8, 22.0 and 27.1 m/s², against the plan's 18.3, 21.5 and 26.9.

**Laps** (`tests/full_laps.gd`, Medium rivals, six cars, dry; all 25 circuits pass):
- The lap timed is the first, from a standing start in traffic. Compare later runs on the same terms.
- "Planned" is the plan's flying lap.
- "Rivals" is the fastest to slowest of the five rivals.
- A change was briefly in progress at the same time: distant rivals decided every other tick and used coarse tyre substeps. It was reverted, and rivals again decide every tick, so these times stand as the baseline.

| Circuit | Planned | Player | Rivals | Top speed km/h |
|---|---:|---:|---:|---:|
| Monza | 1:49.915 | 2:04.524 | 1:58.017–2:07.634 | 257 |
| Spa | 2:24.619 | 2:43.724 | 2:33.777–2:42.268 | 245 |
| Suzuka | 2:10.019 | 2:28.382 | 2:18.280–2:26.522 | 232 |
| Imola | 1:51.158 | 2:04.659 | 1:57.693–2:08.391 | 240 |
| Interlagos | 1:38.118 | 1:49.839 | 1:43.228–1:52.923 | 240 |
| Silverstone | 2:10.636 | 2:21.881 | 2:17.973–2:26.954 | 232 |
| Monaco | 1:35.200 | 1:49.091 | 1:42.550–1:53.100 | 215 |
| Zandvoort | 1:39.089 | 1:55.325 | 1:45.824–1:53.686 | 237 |
| Mexico City | 1:43.319 | 2:03.243 | 1:51.716–2:00.985 | 272 |
| Bahrain | 2:01.380 | 2:19.730 | 2:08.707–2:21.389 | 253 |
| Jeddah | 2:10.143 | 2:24.704 | 2:15.769–2:25.710 | 233 |
| Red Bull Ring | 1:28.379 | 1:42.581 | 1:35.734–1:43.963 | 253 |
| Austin | 2:17.070 | 2:30.785 | 2:24.180–2:38.297 | 259 |
| Hungaroring | 1:48.248 | 2:04.505 | 1:54.946–2:02.845 | 231 |
| Barcelona | 1:44.845 | 1:58.458 | 1:51.602–1:59.811 | 231 |
| Montreal | 1:35.733 | 1:50.667 | 1:41.558–1:52.335 | 251 |
| Albert Park | 1:55.659 | 2:08.700 | 2:02.245–2:12.426 | 228 |
| Las Vegas | 2:07.262 | 2:21.474 | 2:12.918–2:25.380 | 257 |
| Baku | 2:08.506 | 2:25.881 | 2:15.776–2:29.662 | 256 |
| Singapore | 1:56.030 | 2:09.745 | 2:01.454–2:13.360 | 227 |
| Abu Dhabi | 1:57.892 | 2:14.289 | 2:04.576–2:12.699 | 256 |
| Shanghai | 2:06.289 | 2:25.727 | 2:14.008–2:23.698 | 253 |
| Portimão | 1:52.113 | 2:08.525 | 1:59.266–2:07.101 | 232 |
| Sepang | 2:07.023 | 2:25.068 | 2:14.003–2:26.376 | 253 |
| Miami | 2:01.362 | 2:17.207 | 2:08.299–2:19.091 | 250 |

**Physics cost** (`.tools/perf_baseline.gd -- race spa cars=6`, one lap, 9,000 ticks):
- Physics processing takes 7.8 ms per tick at the 95th percentile and 8.2 ms at the 99th.
- The 12.4 ms average is pulled up by a few long ticks just after the start.
- The power unit must not move these figures measurably.

**Frame time:** not recorded. A windowed run at Spa reported about 4 fps even on the pause menu (56 draw calls). That means the window was being slowed in the background, not that rendering was slow. Rerun it with the window kept in front. The power unit adds no rendering; only the HUD in Phase 7 does.

## Repeatable test

1. Record the game version, machine, active GPU, installed RAM, driver, power mode, CPU cap, resolution and graphics preset. Use the standalone game for release measurements. Record cold launch separately from a restart.
2. Start last with 21 rivals and use the same grid order and circuit. Drive through the opening corner in traffic, complete several laps through the busiest scenery, finish, restart, then return to the menu. Include the first encounter with each major effect.
3. Capture frame times. Report median, 99th percentile and longest frame for each racing segment, plus any visible hitch and where it occurred. Aim for 99% of racing frames within the target interval, allowing for measurement precision. Lower frame times are better. Report loading transitions separately so they do not distort the racing figures.
4. Record CPU and GPU frame time, peak private commit, physical RAM available, graphics memory used and any paging that coincides with a stall. Repeat restarts and look for sustained growth. On the Swift 3, confirm the MX150 is active and check clock speeds after the laptop warms up.
5. Repeat the opening corner on keyboard and gamepad. Check predictable steering, curb strikes, overlapping cars, a blocked racing line and recovery after a spin. Record whether the player can identify the braking marker, hear nearby traffic and deliberately improve the next lap.
6. With final assets, measure compressed download size, installed size and cold load time. Record the contribution of textures, audio and circuit assets before estimating expansion costs.

## If a target is missed

| Observation | Next comparison |
|---|---|
| Lowering resolution improves frame times substantially | Inspect shadows, reflections, scenery and material cost. Preserve the legibility of track markings and braking boards. |
| Traffic slows the CPU while a solo lap is smooth | Compare physics, collisions and rival decision time on the same corner. Reduce unnecessary work before shrinking the grid. |
| The first pass stutters and the next pass is smooth | Check the timing of resource loads and first-use rendering work at that location. |
| Later laps or restarts deteriorate | Compare clocks, memory growth and disk activity over successive runs. Retest the same sequence after fixing the measured cause. |
| Performance falls on a 16 GB system | Compare CPU and GPU clocks, graphics memory and paging under the same full-grid workload. |

For each run retain the settings, measured values, the failing scene or maneuver, and the retest outcome. Hardware support can be claimed once the physical machine completes the race and restart checks with the final assets.
