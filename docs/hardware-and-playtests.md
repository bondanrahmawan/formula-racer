# Hardware and playtest criteria

The owner requires playability on a Windows PC with **8 GB of installed system RAM**. CPU, graphics hardware and frame pacing also determine whether a race feels responsive. All thresholds below are proposed engineering targets. No benchmark results have been recorded.

| Test configuration | Proposed target |
|---|---|
| Owner's Acer Swift 3 SF314, eighth-generation Core i5 hard-capped at 1.6 GHz, 20 GB RAM, dedicated GeForce MX150 | 1280 × 720 at 60 frames per second during six-car racing, approximately 16.7 milliseconds per frame. Keep the CPU cap in place. |
| Physical 8 GB Windows laptop, candidate Core i5-8250U and Intel UHD 620 integrated graphics | 1280 × 720 on low settings at a stable 30 frames per second, approximately 33.3 milliseconds per frame. Higher frame rates are desirable. Record memory channel configuration because integrated graphics shares system memory. |
| Game process on both machines | Aim for at most 2 GB of peak private committed memory across launch, loading, racing and restarting. Also record available physical RAM and graphics memory usage. Lower memory use leaves more room for the system. |

The candidate Intel configuration gives the 8 GB test a reproducible graphics target. The owner's exact CPU model and a machine for the physical 8 GB test remain unverified. [Intel candidate processor specification](https://www.intel.com/content/www/us/en/products/sku/124967/intel-core-i58250u-processor-6m-cache-up-to-3-40-ghz/specifications.html) · [Windows memory measurements](https://learn.microsoft.com/en-us/windows/win32/memory/memory-performance-information)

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
