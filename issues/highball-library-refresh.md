# Refresh only the game store that changed

The shared `DirectoryWatcher` invokes `AppState.refreshInstalledGames` when a watched install directory changes. A Steam install can trigger reads for Windows Steam, Steam for Mac, Battle.net, Epic and GOG. If several results changed, the function can rebuild the library more than once on the main thread.

Measure a single install event and a burst, with the library open. Record the stores scanned, main-thread time and number of library rebuilds. Include a library on an external drive. No UI delay has been measured yet.

Use the directory event to select the affected store. Coalesce changes from the same burst and publish one library rebuild. Keep a full refresh for initial load and explicit refreshes. Directories shared by stores can invalidate more than one source.

Acceptance: a Steam-only event does not run unrelated store scans. Install and uninstall still update the library after a directory is added, recreated or reconnected. Compare main-thread time and rebuild counts before and after.
