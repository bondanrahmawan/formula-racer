# Hardware and playtest criteria

The owner requires playability on a Windows PC with **8 GB of installed system RAM**. CPU, graphics hardware and frame pacing also determine whether a race feels responsive. The thresholds below are engineering targets.

| Test configuration | Proposed target |
|---|---|
| Owner's Acer Swift 3 SF314, eighth-generation Core i5 hard-capped at 1.6 GHz, 20 GB RAM, dedicated GeForce MX150 | 1280 × 720 at 60 frames per second during 22-car racing, approximately 16.7 milliseconds per frame. Keep the CPU cap in place. |
| Physical 8 GB Windows laptop, candidate Core i5-8250U and Intel UHD 620 integrated graphics | 1280 × 720 on low settings at a stable 30 frames per second, approximately 33.3 milliseconds per frame. Higher frame rates are desirable. Record memory channel configuration because integrated graphics shares system memory. |
| Game process on both machines | Aim for at most 2 GB of peak private committed memory across launch, loading, racing and restarting. Also record available physical RAM and graphics memory usage. Lower memory use leaves more room for the system. |

The candidate Intel configuration gives the 8 GB test a reproducible graphics target. The owner's exact CPU model and a machine for the physical 8 GB test remain unverified. [Intel candidate processor specification](https://www.intel.com/content/www/us/en/products/sku/124967/intel-core-i58250u-processor-6m-cache-up-to-3-40-ghz/specifications.html) · [Windows memory measurements](https://learn.microsoft.com/en-us/windows/win32/memory/memory-performance-information)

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
2. Start last with five rivals and use the same grid order and circuit. Drive through the opening corner in traffic, complete several laps through the busiest scenery, finish, restart, then return to the menu. Include the first encounter with each major effect.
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
| The 20 GB laptop passes and the 8 GB laptop struggles | Inspect memory pressure and integrated graphics costs on the 8 GB machine. Keep its minimum specification open while it misses the target. |

For each run retain the settings, measured values, the failing scene or maneuver, and the retest outcome. Hardware support can be claimed once the physical machine completes the race and restart checks with the final assets.
