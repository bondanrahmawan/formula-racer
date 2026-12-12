# Formula Racer menu assessment

The strongest part of the current design is how fast it is to drive. Keep one-button starts, the car and circuit previews, and the existing focus restoration. The biggest opportunity is to make the consequences of Select visible before the player presses it. A returning player should see which race they will enter, what configuration applies, and whether other players are involved.

## What fits at 720p

Measured in Godot 4.7.2 headless with the game scene, a disposable non-persisting profile, Monza selected, and a verified 1280 × 720 viewport. Counts include fully enclosed buttons after six frames of layout. Side-by-side buttons count individually. The returning profile simulates round two by initializing the season and advancing the round counter. No real season was played.

| Page | Fully visible / total | Content / viewport height | What the player encounters |
|---|---:|---:|---|
| Home, fresh | 10 / 15 | 718 / 589 px | Car setup is the last fully visible action. Team, Driver and the utility row are below it. |
| Home, round two | 10 / 17 | 806 / 589 px | Focus moves to Championship. Circuit is the last complete action. Race options moves below the fold. |
| Circuit | 19 / 27 | 798 / 589 px | Stats and 18 of 25 tracks fit from the top. Another selected track can change the initial scroll. |
| Settings | 10 / 22 | 1164 / 589 px | Remap is the last visible action. All audio and display controls require scrolling. |
| Controls | 22 / 28 | 786 / 589 px | Eleven pairs of bindings fit. Reset and Back are below the fold. |
| Race options | 9 / 9 | 456 / 575 px | All eight choices and Back fit. Keep this page together. |
| Car setup | 5 / 5 | 350 / 589 px | Room for a stock comparison and save scope. |
| Team car | 12 / 12 | 631 / 639 px | All eleven teams and Back fit with only 8 px spare. |

The issue is also which part of a page opens. Driver focuses Recent performance, Join focuses Connect, and Credits opens 282 px down to reveal Back. A synthetic 28-line report opened 123 px down to reveal Restart. This demonstrates how a long report can hide its summary. It does not establish how often real races produce that result.

These are layout measurements and code findings. Existing screenshots informed the visual review. No live multiplayer, physical controller, usability study or hardware performance benchmark was run.

## Fix misleading actions first

| Priority | Current behavior | Recommended behavior and acceptance check |
|---|---|---|
| 1 | A shared race says **Paused** while the race continues. The host's Main menu action ends the race for others. | Show **Race live** throughout the overlay and its Settings pages. For a driver, explain that the car brakes. For a spectator, say **Return to broadcast**. Name the host action **End race for everyone** and confirm it. Guests see **Leave race**. Verify the race clock keeps advancing only in the shared case. |
| 1 | The hosted start reuses Quick Race's “qualifying first” caption even though the host skips qualifying. The copy button can copy localhost before a public address exists. | Generate the lobby and Home start labels from the effective race rules. Show circuit, laps, occupied seats and **No qualifying**. Disable **Copy invite** until a shareable address exists. Give local testing a separately labelled action if needed. |
| 1 | Retiring an unfinished championship race awards zero and advances the season. Replacing the season drops its points. Both actions commit immediately on selection. | Use a small confirmation with **Keep racing** or **Keep season** focused. Name the round, consequence and retained history. Cancel restores the originating row. Recheck eligibility on confirmation in case the race finished. |
| 1 | Remapping appends instructions below the list. The fixed footer still offers B for Back while B can be captured as a binding. Conflict notices appear above the list. | Put capture state, conflict and cancellation instructions beside the focused binding or in the fixed footer. Show **Esc / Start cancels** during capture. Test the last binding with a duplicate, a reserved control and cancellation. Confirm or offer undo for resetting both devices. |
| 2 | Join starts on Connect even with an empty address. Submitting an invalid address sends the user to Online. Driver starts on a statistics link. | Focus the empty address field, retain rejected text and show the error inline. Offer Paste. Give the name field a stable focus key. When returning from stats restore the link. Test with keyboard only and define how gamepad users enter text. |

Evidence in [menu construction and input](../src/race/race_menu.gd), [session commands, pause and scoring](../src/race/race.gd) and [lobby actions and session end](../src/race/online.gd). In particular, compare `build_online` with `menu_command`, and `open_pause` with `shared_race`.

## Proposed Home

Use the existing left pane. Keep the car visible to the right. The example shows a returning driver with different free-play and championship tracks. Values are illustrative.

```text
FORMULA RACER

Quick Race                 Start now
Monza · 6 cars · 2 laps · Dry · McLaren
Change circuit  ›          Race options  ›

Continue championship      Round 2 of 25 · Spa
Championship details  ›    P4 · 3 points
Time Trial                 Monza · Best 1:24.321
More ways to drive  ›      Sprint · School · Watch
Online  ›                  Host or join
Garage  ›                  McLaren · Monza setup
Driver & records  ›        Driver name

Settings  ›                Credits  ›        Quit
Enter / A  Start race
```

The Continue row names the season track independently of the Quick Race summary. Label shared selectors **Free play** when the season is focused. The legend above illustrates Quick Race focus. On Home, remove Back if it has no effect.

**Space budget.** With the existing 78 px logo, ten 38 px rows, one 24 px summary and eleven 6 px gaps, the stack needs about 548 px before wrapping. Reserve a stable utility row and help area outside scrolling content. Test the longest circuit name, a save failure and a two-line hint. Allow scrolling at larger text sizes. Never shrink labels just to hit the count.

**Why these groups.** Keep Quick Race, Championship and Time Trial directly launchable. Keep Circuit and Race options adjacent to Quick Race. Use the same championship details slot before and after the first scored round, changing its contents from calendar and scoring to standings and history. Keep the current championship autofocus for returning players. A mismatch should say **Review season choices ›** because Select opens a decision.

The cost is one extra selection for Sprint, School, Watch and garage tools. Surface **Driving school** by name on a fresh profile, for example as the More row's first suggestion. Test whether new players find it unprompted. If one of these modes is heavily used, promote it based on playtests. Avoid reordering rows after each race.

## Follow the player through each level

| Area | Recommended structure |
|---|---|
| Quick Race and Watch | The primary verb reflects the outcome, such as **Start qualifying**, **Start race**, or **Watch AI race**. Label Watch's simulated qualifying. Keep the eight race options together, grouped by field, format and conditions. Identify which changes affect championship rounds. |
| Championship | Offer **Continue**, **Calendar**, **Standings**, **History** and **Start new season** within details. Today the replacement choice is tied to changing team or field size. Expose a deliberate restart without requiring that workaround. Show the locked team and field separately from adjustable settings. Show the next circuit's setup before starting it. |
| Time Trial, Sprint and School | Show the applicable best and power unit for Time Trial, finish marker for Sprint, and dry conditions, target, best and pass status for School. Provide a circuit shortcut from School. After a pass focus Next challenge when available. After failure focus Retry. |
| Circuit picker | Keep two columns and the outline card. Add a persistent **Selected** mark distinct from preview focus. Put the previewed circuit's Stats action on the card or a fixed strip so it remains reachable near Miami. Add alphabetic jump or a recent filter while retaining calendar order. Preview must never load a track. Commit once, show loading, restore the picker on interruption. |
| Garage | Use Team and Setup with the selected circuit named. Preserve hover preview and rollback on Back. Show current vs standard wing, gearing and brake balance. Label **Saved for this circuit**. If opening from Championship, edit the scheduled circuit's setup without silently replacing the free-play selection. |
| Driver and records | Offer Edit name, Lifetime totals, Recent performance and Circuit records. Reuse existing reports. Keep season history inside Championship with a link from Records. Distinguish career totals, recent sample size and time-trial records. Preserve the filter, page and result row after Lap details. |
| Settings | Provide direct category jumps for Driving aids, Controls, Audio, Graphics and HUD. Keep current values editable in place. Place ghost and name tags under HUD, and graphics, frame cap and fullscreen under Graphics. Explain immediate changes and keep save retry independent of the page. Return to the same category from Pause. |
| Online | Separate Host, Join, Waiting, Racing, Watching and Disconnected states. Show role, connection status, player list, next race and a clear primary action. Distinguish Back from Leave lobby. When hosting from Home, make it explicit that waiting players will join. Preserve input and provide Retry on failure. |
| Pause, pit and radio | Keep Resume first. Group replays together when both exist. Show current tyres, road conditions and the proposed compound. Offline currently defaults to Soft, online radio to Close radio. Make a repeated accept safe, for example by focusing Stay out offline. Keep live radio compact and show its actual shortcuts. |
| Results and replay | Keep result and next action visible while the classification scrolls. Qualifying leads to Start race, championship to Next round or Finale, guest to waiting status, and Time Trial to Drive again. Offer Lap details, telemetry where supported, replay and picture actions as secondary choices. Restore the invoking control after replay. Keep pending classification visible and explain why advancement is unavailable. |
| Finale and credits | Preserve the podium and both export types. Give the final table a stable header, a route to History and a visible exit. Open Credits at the beginning with separate accessible source and license sections. Avoid nested scrolling where possible. |

## Interaction and visual rules

- Use one prominent launch action per context, chevrons for destinations and paired arrows for adjustable values. Show the current selection with text or a checkmark. Orange focus, hover and saved selection must be distinguishable without color.
- Keep the existing angular style and track backdrop. Right-align short values in a reserved column. Move longer explanations to the help area. Reserve its height so focus changes do not shift the list. Keep critical conditions visible without hovering.
- Use prompts for the last device and current action. Show Change on option rows, Stats on circuits, and the actual available picture shortcuts. Respect remapped restart conflicts. Make all actions available without a shortcut.
- Specify directional neighbors for paired rows, the last unpaired circuit and the utility strip. Back closes the innermost interaction, then restores the launching row and scroll. A live session and a completed result need explicit exit labels. Do not promise Back while results are locked.
- Test long names, 125% text, reduced motion, muted audio and a disconnected pad. Keep save failures readable with an accessible Retry. Never imply a setup is on disk while a save is pending or failed.

## Engineering sequence

1. **Fix consequences and focus in place.** Centralize effective action labels and eligibility for buttons and shortcuts. Keep the race controller authoritative. Add tests for shared pause, hosted qualifying, retirement, replacement, capture cancellation and an invalid join. No page redesign is required for these fixes.
2. **Prototype only Home and Settings.** Keep the existing `open`, `close_page` and trail mechanism. Use stable keys for buttons and text fields. Treat session transitions separately from nested navigation. Update [the exact Home order assertion](../tests/polish.gd) alongside the design and retain behavioral checks for Back, choice stepping, help and focus.
3. **Separate page layout from session logic.** Start with a small page definition for title, width, default focus and builder. Move related builders out of the large `build` match incrementally. Reuse a fixed header, scrollable body and action area for long reports. Preserve picture export independently of on-screen scroll. Keep [Online](../src/race/online.gd) responsible for transport state.
4. **Protect the racing budget.** Preserve the existing 30 fps Home cap and 60 fps team preview cap where allowed. Keep hidden pages inactive. Use existing in-place choice updates and unchanged-report checks. Profile live results before pooling table rows or changing rebuild logic. Avoid more viewports, track instances or per-frame UI polling. Measure on the owner machine with six cars at 720p against the 16.7 ms frame budget.

## Release checks

| Scenario | Pass condition |
|---|---|
| Fresh and returning profiles | At default 720p all primary destinations and Settings are visible. One confirm launches the selected Quick Race or compatible active season. A new player can identify circuit, format and first action without opening a submenu. |
| Browse and return | From the last circuit, open Stats, an older result and Lap details. Back restores the exact result, pagination and preview. No circuit changes until selection. |
| Race interruptions | Offline pauses, shared racing continues with a visible warning, and leaving as host names the effect on guests. Canceling retirement preserves points and round. |
| Input and persistence | Keyboard, pad and mouse can reach every action. Remap prompts remain visible at the bottom. Rejected input stays editable. Save error and retry do not consume focus or erase text. |
| Long reports | Test full grid, long names, pending finish, DNF, telemetry and finale. Summary and next action remain visible and exported pictures contain the complete intended report. |
| Regression and performance | Exercise the existing polish, race options, circuit picker loading, season, online lobby, spectate, replay, race history, finish polish and save reliability tests. Compare frame-time spikes and node counts before and after repeated menu transitions. Use bounded Godot runs. |

For the first playtest, ask players to start a wet race at a named track, resume a season after changing teams, lower radio volume from Pause and find an older lap. Record wrong starts, backtracks and time to completion. Compare against the current build before moving additional modes behind another click.
