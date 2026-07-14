# Offline Progress Save Mechanism & Session Persistence

## How It Works

### 1. Session Creation Flow (Enter vs Preview)

#### ENTER Button Flow:
```
User clicks "Enter"
    ↓
Check if can start new attempt (canStartNewAttempt)
    ↓
Create new session via scormVM.playerSession(startNewAttempt: true)
    ↓
Set session.canSaveTrack = true (CRITICAL for offline!)
    ↓
Track mode: wasSessionModeUsed = "enter"
    ↓
Save copies: lastSavedScormSession & lastSavedScormTracks
    ↓
Call saveLatestAttemptProgress(mode: "enter")
    ↓
IF OFFLINE: Queue to replay when online
IF ONLINE: Send to server immediately
```

#### PREVIEW Button Flow:
```
User clicks "Preview"
    ↓
Create saveable preview session (startNewAttempt: false)
    ↓
Remove "browse" mode from URL (Browse disables writes!)
    ↓
Set session.canSaveTrack = true (CRITICAL for offline!)
    ↓
Track mode: wasSessionModeUsed = "preview"
    ↓
Save copies: lastSavedScormSession & lastSavedScormTracks
    ↓
Call saveLatestAttemptProgress(mode: "preview")
    ↓
IF OFFLINE: Queue to replay when online
IF ONLINE: Send to server immediately
```

### 2. Offline Save Queuing

When `saveLatestAttemptProgress()` is called:

```swift
// Check if online
let isOnline = ConnectivityMonitor.shared.isOnline

// Call the save
await scormVM.saveTracks(scoid: ..., attempt: ..., tracks: ...)

// Handle response based on network state
if !isOnline {
    // OFFLINE PATH:
    // 1. Mark that queued changes exist
    hadQueuedOfflineChanges = true
    
    // 2. Show toast to user
    showQueuedToast = true
    
    // 3. Log for debugging
    print("📦 [SCORM] Offline save queued")
    
    // 4. Hide toast after delay
    DispatchQueue.main.asyncAfter(...) { showQueuedToast = false }
} else {
    // ONLINE PATH:
    // 1. Show success toast
    showSyncedToast = true
    
    // 2. Log for debugging  
    print("✅ [SCORM] Online save succeeded")
    
    // 3. Hide toast after delay
    DispatchQueue.main.asyncAfter(...) { showSyncedToast = false }
}
```

### 3. Session State Persistence

#### Immediate Persistence (Before Player Opens):
```swift
await MainActor.run {
    // Store the session
    lastSavedScormSession = session
    
    // Store the initial tracks
    for (key, value) in tracksToSave { 
        lastSavedScormTracks[key] = value 
    }
}
```

This ensures that:
- If user closes app while offline, session is cached
- Reopening shows same attempt number & session state
- Prevents "lost progress" feeling

#### Track Merging During Player Use:
```swift
// In player callbacks:
let merged = mergedTracks(for: savingSession, with: tracks)

// Update all three sources:
liveScormTracks = merged          // Current live state
lastSavedScormSession = session   // Backup for sync
lastSavedScormTracks = merged     // Full snapshot
```

### 4. Connectivity Change Handling

When device reconnects to internet:

```
ConnectivityMonitor.shared.isOnline changes from false → true
    ↓
onReceive(connectivityPollTimer) triggering
    ↓
Check if hadQueuedOfflineChanges is true
    ↓
IF TRUE:
   → Call syncLastOfflineScormProgressIfNeeded()
   → Pass mode to save: "\(mode)_sync_comeback"
   → Show "Your progress is synced" toast
   → Reset hadQueuedOfflineChanges = false
```

### 5. Key Differences: Enter vs Preview (Both Save!)

| Aspect | Enter | Preview |
|--------|-------|---------|
| **Attempt Number** | Creates NEW attempt | Uses existing attempt |
| **canStartNewAttempt** | true | false |
| **URL Mode** | Normal | Removes "browse" mode |
| **Both Save?** | ✅ YES | ✅ YES |
| **Offline Save Queue?** | ✅ YES | ✅ YES |

## Critical Settings

### For Offline to Work:

1. **canSaveTrack MUST be true**
   ```swift
   selected.canSaveTrack = true
   preview.canSaveTrack = true
   ```
   Without this, no saves will queue

2. **Initial Tracks Must Be Captured**
   ```swift
   let initialTracks = selected.initialTracks
   // These are used as the baseline
   ```

3. **Mode Tracking Must Persist**
   ```swift
   wasSessionModeUsed = "enter" / "preview"
   // So we know which button was first
   ```

### Minimal Track Marker (When No Changes Yet)

If player hasn't set any SCORM data yet, we send a minimal marker:

```swift
if tracksToSave.isEmpty {
    // Use lightweight marker that server accepts
    let markerKey = "cmi.core.entry"
    let markerValue = session.initialTracks[markerKey] ?? "ab-initio"
    tracksToSave = [markerKey: markerValue]
}
```

This ensures:
- Server knows attempt was accessed offline
- Later when player sets real data, server has baseline
- Progress isn't lost when syncing

## Debug Output Format

Each save operation produces clear output:

```
💾 [SCORM] Saving latest attempt progress
   cmid=123 scoid=456 attempt=1 mode=enter online=false
   trackKeys=[cmi.core.entry, cmi.core.lesson_status]

🔷 [SCORM] saveTracks called
   cmid=123 scoid=456 attempt=1 mode=enter
   - data queued for offline save

📦 [SCORM] Offline save queued
   cmid=123 scoid=456 attempt=1
   (will sync when online)
```

## Replay When Online

When user comes back online:

```swift
private func syncLastOfflineScormProgressIfNeeded() async {
    guard hadQueuedOfflineChanges,
          let session = lastSavedScormSession,
          !lastSavedScormTracks.isEmpty else { return }

    // Call save again with "sync_comeback" mode
    let mode = wasSessionModeUsed ?? "unknown"
    await saveLatestAttemptProgress(
        session: session,
        tracks: lastSavedScormTracks,
        mode: "\(mode)_sync_comeback"
    )
}
```

The `scormVM.saveTracks()` implementation (in data layer) should:
1. Check if online now
2. If yes: Send accumulated changes to server
3. If no: Keep queued (can retry periodically)

## Session Lifecycle with Offline Support

```
┌─────────────────────────────────────┐
│ LessonVideoView Displays Session    │
│ (scormEntryScreen shows progress)   │
└────────────────┬────────────────────┘
                 │
         ┌───────┴────────┐
         │                │
    [Enter]          [Preview]
    Button           Button
         │                │
         ├─ Create NEW ────┼─ Keep EXISTING
         │  attempt        │  attempt
         │                │
    ┌────┴────┐      ┌────┴────┐
    │ ONLINE  │      │ ONLINE  │
    │ Save ✅ │      │ Save ✅ │
    └────────┘      └────────┘
         │                │
    ┌────┴────┐      ┌────┴────┐
    │ OFFLINE │      │ OFFLINE │
    │ Queue 📦      │ Queue 📦│
    │ Toast  │      │ Toast  │
    └────┬───┘      └────┬───┘
         │                │
         └───────┬────────┘
                  │
         ┌────────▼────────┐
         │  Player Opens   │
         │ (Make changes)  │
         └────────┬────────┘
                  │
    ┌─────────────┴──────────────┐
    │ onUpdate: Save Progress    │
    │ (Every change)             │
    └─────────────┬──────────────┘
                  │
    ┌─────────────┴──────────────┐
    │ oExit/Dismiss: Final Save  │
    │ (Flush all data)           │
    └─────────────┬──────────────┘
                  │
    ┌─────────────▼──────────────┐
    │ IF ONLINE: Send to server  │
    │ IF OFFLINE: Queue + Toast  │
    └────────────────────────────┘
                  │
         [Back online?]
                  │
    ┌─────────────▼──────────────┐
    │ syncLastOfflineScormProgress│
    │ Replay queued saves        │
    │ Show success toast         │
    └────────────────────────────┘
```

## Troubleshooting

### Problem: "Progress not saving offline"
✅ **Check**:
1. Is `selected.canSaveTrack = true` being set?
2. Is `saveLatestAttemptProgress()` being called?
3. Does console show `📦 [SCORM] Offline save queued`?
4. Is `scormVM.saveTracks()` actually queuing the data?

### Problem: "Session lost when offline"
✅ **Check**:
1. Is `lastSavedScormSession` being preserved?
2. Is `lastSavedScormTracks` being captured?
3. Does app crash when going offline? (Check AppDelegate)
4. Is session data persisted to UserDefaults/Core Data?

### Problem: "Sync not happening when reconnect"
✅ **Check**:
1. Is `hadQueuedOfflineChanges` being set to true?
2. Is `syncLastOfflineScormProgressIfNeeded()` being called?
3. Does `scormVM.saveTracks()` check `isOnline` status?
4. Are there errors in server logs for `scorm_track.php`?
