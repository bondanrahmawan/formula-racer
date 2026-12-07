# Network probe

Measures whether race traffic survives a Cloudflare quick tunnel to this PC. Nothing here is part of the game.

The probe sends traffic shaped like a race. Each player sends their car's state (109 bytes) 30 times a second. The host sends a snapshot of 11 cars (893 bytes) 30 times a second. The probe reports:

- **Round trip:** the time for a player's state to reach the host and its reply to come back.
- **Snapshot late:** how much later than the fastest snapshot each snapshot arrived. Its 99th percentile, plus one interval, is the delay at which remote cars would have to be drawn.
- **Stalls:** gaps of more than 100 ms or 250 ms between snapshots, where remote cars would freeze.

## Host a test

Double-click `Host test.cmd`. It opens the probe server in its own window and runs `cloudflared` in this one. Copy the `https://….trycloudflare.com` address that `cloudflared` prints. The address changes every time. Close both windows to stop.

The server listens on `127.0.0.1:8787` only. Every session is logged to `results/`, which git ignores. The log includes each tester's result.

## Test from another PC

Send the tester `probe-client.html` and the address. They open the file in a browser, paste the address, press **Start test** and keep the tab in front. Their result appears on their screen and in the host's log.

The page can also start itself from its URL: `probe-client.html?host=<address>&name=<name>&length=30&auto=1`.

## Godot client

```
.tools\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://prototypes/net-probe/probe.gd -- client wss://<address> 60 30 <name>
```

Add `nagle` at the end to leave Nagle's algorithm on, for comparison.

## What the probe found out about Godot

- With no window, Godot sleeps `OS.low_processor_usage_mode_sleep_usec` (6.9 ms) every frame, so the network is only checked that often. On Windows Godot spins rather than sleeps for the end of each wait, so shorter waits cost processor time. The probe server took this much of one core while idle: 18% at 6.9 ms, 40% at 4 ms, and all of it at 2 ms or 1 ms. The probe uses 4 ms; set `PROBE_SLEEP_US` to change it. A server for the game can keep 6.9 ms or poll the network from a thread.
- `WebSocketPeer.set_no_delay()` only works once the connection is open. For `wss://` the socket doesn't exist until the address is looked up and TLS is set up.
- When a text message and the close arrive in the same read, the server loses the message. Wait before closing.
