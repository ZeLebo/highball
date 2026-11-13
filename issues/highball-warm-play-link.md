# Skip the full refresh for a known game play link

`AppState.open(url:)` calls `refresh()` before resolving a game play link. An already open Highball repeats library and store work even when it already has the requested game.

Measure from URL receipt to the Play dispatch with Highball open and closed. On a warm request, resolve a known, still-valid item from the existing library before invoking a full refresh. Refresh when the item is missing or the local record is stale. Keep the same token check and confirmation for links without a valid token.

Acceptance: a warm, valid link to an existing game dispatches without a full refresh. Cold launch, a game installed while Highball is open, an unavailable game and an invalid token still behave correctly. Measure the delay before Wine or Steam starts, so client startup does not hide the change.
