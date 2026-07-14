# SCORM Track Saving - Quick Reference Guide

## TL;DR

When user clicks "Enter" or "Preview" on a SCORM activity entry screen, progress is automatically saved to disk/server before the player opens.

## What Changed

| Component | Change | Impact |
|-----------|--------|--------|
| `scormEntryScreen()` | Added `onEnter` & `onPreview` callbacks | Progress saved before player opens |
| Enter Button | Wrapped in `Task { await onEnter() }` | Executes progress save |
| Preview Button | Wrapped in `Task { await onPreview() }` | Executes progress save |
| New Method | `saveLatestAttemptProgress()` | Encapsulates save logic |

## Code Locations

```
File: LessonVideoView.swift

Line 194:   scormEntryScreen() call with callbacks
Line 258:   Updated function signature
Line 300:   Enter button with save
Line 321:   Preview button with save
Line 897:   New saveLatestAttemptProgress() method
```

## Data Flow

```swift
// User clicks button
Button { Task {
    await saveLatestAttemptProgress(session, liveScormTracks)
    // ↓ filters empty tracks
    // ↓ logs in debug
    // ↓ calls scormVM.saveTracks()
    //   ├─ online: POST to scorm_track.php
    //   └─ offline: queue to WriteQueue
} }
```

## Key Methods

### `saveLatestAttemptProgress(session:tracks:)`
**What:** Saves the current session progress
**When:** Called by Enter/Preview button actions
**How:** Filters empty tracks, then delegates to `scormVM.saveTracks()`
**Result:** 
- Merged into cache immediately
- Queued if offline
- Saved to server if online

### `scormVM.saveTracks(scoid:attempt:tracks:)`
**What:** Calls repository method
**Note:** Already exists, no changes needed
**Result:** Full online/offline handling

### `repository.saveNativeTracks(cmid:scoid:attempt:tracks:)`
**What:** Core save logic
**Note:** Already exists, no changes needed
**Does:**
1. Merges tracks into cache
2. If online: saves to server
3. If offline: queues to Core Data

## How to Debug

### Check if save is being called
```swift
// Already added - look for this in console:
💾 [SCORM] Saving latest attempt progress cmid=5 scoid=16 attempt=2 trackKeys=[...]
```

### Check if save was successful
```
Online: ✓ See network request to scorm_track.php in Network Inspector
Offline: ✓ See WriteQueue entry in Core Data (use Debug menu in Xcode)
```

### Check cache update
```
Device cache should show latest tracks immediately
Reopen lesson while offline should show latest progress
```

## Testing Workflow

```
1. Run app in simulator
2. Open SCORM lesson
3. Accumulate some progress
4. Click "Enter"
5. Look for: 💾 [SCORM] Saving latest attempt...
6. Verify new session opens
7. Repeat with "Preview"
```

## Offline Testing

```
1. Run app in simulator
2. Go offline: Xcode > Debug > Simulate Network Link Condition > Very Bad Network
3. Open SCORM lesson
4. Accumulate progress
5. Click "Enter"
6. Look for: 💾 [SCORM] Saving latest attempt...
7. Verify new session opens (no hang)
8. Come online: Xcode > Debug > Simulate Network Link Condition > Good Network
9. Check WriteQueue flushed (should see network requests)
```

## Common Issues

| Issue | Cause | Fix |
|-------|-------|-----|
| Save not happening | Tracks are empty | Check `liveScormTracks` population |
| Server error | Network failure | Check connectivity, server status |
| Offline sync fails | Invalid tracks | Verify track format in Core Data |
| Wrong attempt | Session not created correctly | Check `playerSession(startNewAttempt:)` |

## Integration Points

```
LessonVideoView
    ├─ scormVM.saveTracks() ────→ ScormEntryViewModel
    │                                 ├─ repository.saveNativeTracks()
    │                                 │   ├─ mergeTracksIntoCache()
    │                                 │   ├─ saveNativeTracksOnline() [if online]
    │                                 │   └─ enqueuePendingTracks() [if offline]
    │
    └─ liveScormTracks ───────→ from ScormPlayerView
        (passed to saveLatestAttemptProgress)
```

## Performance Notes

- **No blocking**: All work in async Tasks
- **No memory leaks**: Filtered tracks only
- **Efficient**: Only saves when tracks != empty
- **Safe**: WriteQueue handles offline persistence

## Backward Compatibility

```swift
// Old code still works:
scormEntryScreen(session: session)

// New code with callbacks:
scormEntryScreen(
    session: session,
    onEnter: { await saveLatestAttemptProgress(session, tracks) },
    onPreview: { await saveLatestAttemptProgress(session, tracks) }
)
```

Default empty implementations ensure no breaking changes.

## Files to Review

If modifying this code:

1. **ScormPlayerViewController.swift**: Understand how `liveScormTracks` are updated
2. **ScormRepository.swift**: Understand `saveNativeTracks()` flow
3. **ScormEntryViewModel.swift**: Understand `saveTracks()` & `playerSession()`
4. **OfflineStore.swift**: Understand WriteQueue persistence
5. **ConnectivityMonitor.swift**: Understand online/offline detection

## Debug Log Patterns

```
💾 [SCORM] Saving latest attempt...  ← Method called
🟣 [SCORM track] FORCE SAVE START    ← Online save started
🟢 [SCORM track] FORCE SAVE DONE     ← Online save completed
🟣 [SCORM track] POST scorm_track.php ← Network request
🟢 [SCORM track] SAVED_SCOID_FROM_SCORM_TRACK ← Server confirmed
```

## Key Concepts

- **liveScormTracks**: Dictionary of SCORM CMI tracks accumulated during session
- **scoid**: SCORM object ID
- **attempt**: Current attempt number (incremented for new attempts)
- **mergeTracksIntoCache**: Updates device cache immediately
- **WriteQueue**: Core Data-based queue for offline persistence
- **flushPendingTracks**: Replays offline saves when online

## Common Questions

**Q: Why wrap in Task?**
A: To allow `await` in SwiftUI event handlers

**Q: Why filter empty tracks?**
A: Don't persist unnecessary empty values; reduces storage/bandwidth

**Q: Does Preview save to server?**
A: No, `canSaveTrack=false` prevents server save, but cache still updates

**Q: How does it work offline?**
A: Saves queued in Core Data, automatically replayed when online

**Q: Can saves be lost?**
A: No, both online and offline saves persist to Core Data first

**Q: Multiple attempts - does order matter?**
A: Yes, WriteQueue replays in order per cmid, stops on first failure

---

## One-Minute Summary

The implementation adds automatic SCORM progress saving when users click "Enter" or "Preview" on the lesson entry screen. It works both online and offline:

- **Online**: Saves immediately to server + verify
- **Offline**: Queues to disk for automatic sync when online

The system ensures users never lose progress, and the latest attempt state is always captured and persisted.

---

## Deployment Checklist

- [ ] Changes merged to main/dev branch
- [ ] Xcode builds successfully
- [ ] Unit tests pass (if any)
- [ ] Tested Enter flow (online & offline)
- [ ] Tested Preview flow (online & offline)
- [ ] Verified debug logs appear
- [ ] Verified server receives saves
- [ ] Verified offline sync works
- [ ] No crashes on repeated enters
- [ ] Resume state correct after sync
- [ ] Code review approved
- [ ] Ready for release

