# Hardware and playtest criteria

The owner requires playability on a Windows PC with **8 GB of installed system RAM**. CPU, graphics hardware and frame pacing also determine whether a race feels responsive. The thresholds below are engineering targets.

| Test configuration | Proposed target |
|---|---|
| Owner's Acer Swift 3 SF314, eighth-generation Core i5 hard-capped at 1.6 GHz, 20 GB RAM, dedicated GeForce MX150 | 1280 × 720 at 60 frames per second during six-car racing, approximately 16.7 milliseconds per frame. Keep the CPU cap in place. |
| Physical 8 GB Windows laptop, candidate Core i5-8250U and Intel UHD 620 integrated graphics | 1280 × 720 on low settings at a stable 30 frames per second, approximately 33.3 milliseconds per frame. Higher frame rates are desirable. Record memory channel configuration because integrated graphics shares system memory. |
| Game process on both machines | Aim for at most 2 GB of peak private committed memory across launch, loading, racing and restarting. Also record available physical RAM and graphics memory usage. Lower memory use leaves more room for the system. |

The candidate Intel configuration gives the 8 GB test a reproducible graphics target. The owner's exact CPU model and a machine for the physical 8 GB test remain unverified. [Intel candidate processor specification](https://www.intel.com/content/www/us/en/products/sku/124967/intel-core-i58250u-processor-6m-cache-up-to-3-40-ghz/specifications.html) · [Windows memory measurements](https://learn.microsoft.com/en-us/windows/win32/memory/memory-performance-information)

## Spa opening sector, December 2026

Godot 4.7.2, OpenGL Compatibility on the MX150 (driver 582.78), windowed 1280 × 720, Standard graphics, dry, six cars, full racing line. The driving harness steered the player from sixth on the grid. Each timing sample covers 950 rendered frames after 30 warm-up frames and excludes loading and screenshots. Audio used the dummy output driver. The CPU clock cap was unverified.

For the matched comparison the simulation advanced at 60 ticks per second of game time, one tick per rendered frame. Every run finished at track station 417.8 m. Uncapped wall-clock measurements in before/after/after/before order gave the following results.

| Build | Mean FPS on the two runs | 99th-percentile frame times | Mean draw calls per frame |
|---|---|---|---|
| Before HUD, guide and wing changes (a8597f2) | 109.6 / 94.9 | 15.54 / 20.77 ms | 674 |
| After HUD, guide and wing changes | 105.4 / 97.3 | 15.71 / 23.12 ms | 673 |

The normal real-time run with VSync enabled gave 60.1 FPS average and 19.47 ms at the 99th percentile before polish, 60.0 FPS and 19.19 ms after polish, and 60.0 FPS and 19.47 ms after the emitter change below. These three runs ended within 5 m of one another. Each missed the 16.7 ms frame-time target at the 99th percentile.

At 214 m and 223 m, two cars allocated their first dust emitters under braking. The corresponding frames took 26.94 and 21.78 ms in the first uncapped polish run. Disabling car effects for diagnosis reduced them to 8.12 and 7.46 ms. Preparing the emitters on the grid and sharing their sprite and fade texture reduced them to 10.57 and 8.60 ms with effects active. A later frame near 225 m still took 21.43 ms.

From 350 m to 418 m the camera saw an average of 1,307 draw calls per frame. Hiding the track scenery batches for diagnosis reduced that to 715 and brought median frame time from 12.24 to 8.61 ms. Halving the internal resolution kept all 1,307 calls and gave a 10.91 ms median. Scenery submission contributes to the sustained load in this view. These opening-sector samples cover only part of the full hardware acceptance test below.

### Scenery after La Source

An experimental build combined base and optional scenery sharing the same cell, mesh, material, shadow setting and visibility range. Low and Standard retained their original instance counts.

With six cars at 720p, the 350–418 m section averaged 1,307 draw calls before and 1,179 after. In two uncapped passes the median frame time in that section was 15.19 and 12.85 ms before, and 13.40 and 12.05 ms after. Across the full 950-frame sample, average draw calls fell from 673 to 625. Average submitted primitives rose from 369,473 to 375,033 because the combined batches have a larger culling bound. Whole-run 99th-percentile timings varied from 14.78 to 23.75 ms before and 15.80 to 18.30 ms after.

With normal VSync pacing, the first comparison measured 19.46 ms at the 99th percentile with the original batches and 23.44 ms with combined batches. A second combined run measured 22.23 ms. The original batching remains in the game.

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
