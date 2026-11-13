# Reuse one process snapshot per Steam watcher tick

`AppState.startSteamClientWatch` polls every eight seconds. Each environment calls `WineRunner.steamIsRunning(inPrefix:)`, which traverses the system process table through `ProcessTable.processes(ofPrefix:)`. Even environments without Windows Steam pay for a traversal.

On one Mac with 974 visible PIDs, an optimized standalone build of the current scan took a median of 10.2 ms for one prefix and 41.0 ms for four (15 samples each). Three of the four prefixes had no Windows Steam. An 18-second sample of the running Highball also caught this call path.

Take one snapshot per tick and match Steam clients to environments from it. Keep the explicit `WINEPREFIX` authoritative and preserve the working-directory fallback for processes without a readable prefix. Reuse a process's decoded command line and environment within the tick.

Acceptance: show at most one process enumeration per tick and compare its time with the baseline. Verify no Steam, one client and multiple clients in different environments, including an external game library. Keep client start and exit visible to the UI.
