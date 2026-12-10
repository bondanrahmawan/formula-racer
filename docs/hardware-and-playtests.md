# Hardware and playtest criteria

The owner requires playability on a Windows PC with **8 GB of installed system RAM**. CPU, graphics hardware and frame pacing also determine whether a race feels responsive. The thresholds below are engineering targets.

| Test configuration | Proposed target |
|---|---|
| Owner's Acer Swift 3 SF314, eighth-generation Core i5 hard-capped at 1.6 GHz, 20 GB RAM, dedicated GeForce MX150 | 1280 × 720 at 60 frames per second during six-car racing, approximately 16.7 milliseconds per frame. Keep the CPU cap in place. |
| Physical 8 GB Windows laptop, candidate Core i5-8250U and Intel UHD 620 integrated graphics | 1280 × 720 on low settings at a stable 30 frames per second, approximately 33.3 milliseconds per frame. Higher frame rates are desirable. Record memory channel configuration because integrated graphics shares system memory. |
| Game process on both machines | Aim for at most 2 GB of peak private committed memory across launch, loading, racing and restarting. Also record available physical RAM and graphics memory usage. Lower memory use leaves more room for the system. |

The candidate Intel configuration gives the 8 GB test a reproducible graphics target. The owner's exact CPU model and a machine for the physical 8 GB test remain unverified. [Intel candidate processor specification](https://www.intel.com/content/www/us/en/products/sku/124967/intel-core-i58250u-processor-6m-cache-up-to-3-40-ghz/specifications.html) · [Windows memory measurements](https://learn.microsoft.com/en-us/windows/win32/memory/memory-performance-information)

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
