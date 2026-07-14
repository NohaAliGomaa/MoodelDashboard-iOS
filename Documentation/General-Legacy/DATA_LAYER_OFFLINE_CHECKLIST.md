# Data Layer Checklist for Offline SCORM Save Implementation

## Overview
While the UI layer (LessonVideoView) now properly detects offline and queues saves, you need to verify the **data layer** is actually storing those queued requests for replay.

## Data Layer Files to Check

### 1. ScormEntryViewModel - saveTracks() Implementation

**Location**: Likely in `Presentation/ViewModels/`

**What it should do:**
```swift
func saveTracks(scoid: Int, attempt: Int, tracks: [String: String]) async {
    // CRITICAL STEP 1: Check connectivity
    let isOnline = ConnectivityMonitor.shared.isOnline
    
    // CRITICAL STEP 2: Queue to offline storage FIRST
    if !isOnline {
        // Save to offline queue (UserDefaults, Realm, SQLite, etc.)
        let queueItem = OfflineScormTrackQueue(
            cmid: cmid,
            scoid: scoid,
            attempt: attempt,
            tracks: tracks,
            timestamp: Date()
        )
        await offlineStorage.queue(queueItem)
        
        print("📝 [Offline Queue] Queued track save for scoid=\(scoid) attempt=\(attempt)")
        return
    }
    
    // STEP 3: If online, send immediately
    do {
        let response = try await apiService.saveTracks(
            scoid: scoid,
            attempt: attempt,
            tracks: tracks
        )
        print("✅ [Online Save] Successfully saved for scoid=\(scoid)")
    } catch {
        // CRITICAL: If online save fails, fall back to queue!
        await offlineStorage.queue(
            OfflineScormTrackQueue(
                cmid: cmid,
                scoid: scoid,
                attempt: attempt,
                tracks: tracks,
                timestamp: Date()
            )
        )
        print("⚠️ [Fallback] Online save failed, queued for retry: \(error)")
    }
}
```

### 2. Offline Storage Implementation

**Location**: Likely in `Data/Offline/` folder

**What it should have:**

#### A. Queue Storage Model
```swift
struct OfflineScormTrackQueue: Codable {
    let id: UUID
    let cmid: Int
    let scoid: Int
    let attempt: Int
    let tracks: [String: String]
    let timestamp: Date
    let retryCount: Int = 0
}
```

#### B. Queue Manager Class
```swift
class OfflineScormTrackQueueManager {
    private let storageKey = "scorm_track_queue"
    
    func queue(_ item: OfflineScormTrackQueue) async {
        // Save to UserDefaults or database
        var queue = await getQueue()
        queue.append(item)
        await save(queue)
    }
    
    func getQueue() async -> [OfflineScormTrackQueue] {
        // Load from UserDefaults or database
        let data = UserDefaults.standard.data(forKey: storageKey) ?? Data()
        return (try? JSONDecoder().decode([OfflineScormTrackQueue].self, from: data)) ?? []
    }
    
    func removeQueued(_ id: UUID) async {
        // Remove after successful sync
        var queue = await getQueue()
        queue.removeAll { $0.id == id }
        await save(queue)
    }
}
```

### 3. Connectivity-Aware Network Service

**Location**: Likely in `Data/Network/`

**What it should have:**

```swift
class ScormNetworkService {
    func saveTracks(...) async throws {
        // Check connectivity
        if !ConnectivityMonitor.shared.isOnline {
            throw NetworkError.offline
        }
        
        // Make API call
        let request = URLRequest(url: url)
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw NetworkError.serverError
        }
        
        return data
    }
}
```

### 4. Sync Service (Replays Queue When Online)

**Location**: Likely in `Data/Offline/` or `Data/Network/`

**What it should do:**

```swift
class ScormOfflineSyncService {
    private let apiService: ScormNetworkService
    private let queueManager: OfflineScormTrackQueueManager
    
    /// Call this when device comes back online
    func syncQueuedTracks() async {
        let queue = await queueManager.getQueue()
        
        guard !queue.isEmpty else {
            print("✅ No queued tracks to sync")
            return
        }
        
        print("🔄 Syncing \(queue.count) queued track saves...")
        
        for item in queue {
            do {
                // Try to send to server
                try await apiService.saveTracks(
                    cmid: item.cmid,
                    scoid: item.scoid,
                    attempt: item.attempt,
                    tracks: item.tracks
                )
                
                // If successful, remove from queue
                await queueManager.removeQueued(item.id)
                print("✅ Synced: cmid=\(item.cmid) scoid=\(item.scoid)")
                
            } catch {
                // Keep in queue, will retry next time
                print("❌ Failed to sync cmid=\(item.cmid): \(error)")
                // Optionally: update retry count if max retries reached
            }
        }
    }
}
```

### 5. App Lifecycle Hook

**Location**: `MoodleGovAppApp.swift` or in `SceneDelegate`

**What it should do:**

```swift
@main
struct MoodleGovAppApp: App {
    @Environment(\.scenePhase) var scenePhase
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                // Try to sync when app comes to foreground
                Task {
                    await syncService.syncQueuedTracks()
                }
            }
        }
    }
}
```

### 6. Periodic Sync (Optional but Recommended)

**Location**: In `ScormEntryViewModel` or dedicated sync service

**What it should do:**

```swift
class ScormEntryViewModel: ObservableObject {
    private var syncTimer: Timer?
    
    init(...) {
        // Start background sync every 30 seconds
        self.syncTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in
            Task {
                if ConnectivityMonitor.shared.isOnline {
                    await self.syncService.syncQueuedTracks()
                }
            }
        }
    }
    
    deinit {
        syncTimer?.invalidate()
    }
}
```

## Tests to Verify Data Layer

### Test 1: Queue When Offline
```
1. Turn off WiFi/Cellular
2. Click Enter in SCORM
3. Make changes in player
4. Check UserDefaults/Database for queued items
5. Expected: OfflineScormTrackQueue items exist
```

### Test 2: Sync When Online
```
1. Complete Test 1 (have items queued)
2. Turn WiFi/Cellular back on
3. Watch console/network logs
4. Expected: See POST to scorm_track.php within 30 seconds
```

### Test 3: Multiple Queue Items
```
1. Go offline, Enter, make changes, exit
2. Still offline, Preview, make changes, exit
3. Check queue - should have 2+ items
4. Come online - should sync all in order
5. Expected: All changes reach server
```

### Test 4: Queue Survives App Restart
```
1. Go offline, Enter, queue a save
2. Force quit app
3. Reopen app
4. Expected: Queue item still there (persisted)
5. Go online - should sync saved item
```

## Common Issues & Fixes

### Issue 1: Saves Don't Queue
**Symptom**: No queue items appear when offline

**Check**:
- [ ] Is `ConnectivityMonitor.shared.isOnline` returning correct value?
- [ ] Is `saveTracks()` calling `offlineStorage.queue()`?
- [ ] Is offline storage actually writing to disk?
- [ ] Are you looking in right place? (UserDefaults vs Database vs Keychain)

**Fix**:
```swift
// Add debug logging
print("📊 isOnline: \(ConnectivityMonitor.shared.isOnline)")
print("📝 saving to queue: \(queueItem)")
```

### Issue 2: Queue Doesn't Sync When Online
**Symptom**: Queue has items but they don't send

**Check**:
- [ ] Is `syncQueuedTracks()` actually being called?
- [ ] Is `ConnectivityMonitor.shared.isOnline` returning true?
- [ ] Is the API service properly configured?
- [ ] Are there network errors (check server logs)?

**Fix**:
```swift
// Force sync when online status changes
.onReceive(connectivityMonitor.isOnlinePublisher) { isOnline in
    if isOnline {
        Task { await syncService.syncQueuedTracks() }
    }
}
```

### Issue 3: Duplicate Saves (Save Then Queue)
**Symptom**: Same data sent both online and queued

**Check**:
- [ ] saveTracks() checking isOnline at START of function
- [ ] Not queuing AND sending simultaneously
- [ ] API retry logic not triggering

**Fix**:
```swift
// WRONG:
try await api.save(...)  // might fail after queuing
await queue.add(...)

// RIGHT:
if isOnline {
    try await api.save(...)  // send first
} else {
    await queue.add(...)  // queue if offline
}
```

### Issue 4: Queue Grows Indefinitely
**Symptom**: Items queue but never remove

**Check**:
- [ ] Is `queueManager.removeQueued()` being called?
- [ ] Is sync service handling success correctly?
- [ ] Are there persistent network errors?

**Fix**:
```swift
// After successful save:
await queueManager.removeQueued(item.id)

// Don't forget this step!
```

## Required Dependencies

Make sure these exist in your project:

- [ ] `ConnectivityMonitor` - tracks online/offline state
- [ ] `OfflineStorage`/`OfflineRepository` - persists queue
- [ ] `ScormNetworkService` - talks to API
- [ ] `OfflineSyncService` - replays queue
- [ ] Database or UserDefaults for queue persistence

## Integration Checklist

- [ ] LessonVideoView properly detects offline
- [ ] saveLatestAttemptProgress() calls scormVM.saveTracks()
- [ ] scormVM.saveTracks() queues when offline
- [ ] Queued items persist to disk
- [ ] Sync service replays queue on reconnect
- [ ] App lifecycle hook triggers sync on foreground
- [ ] Console shows all emoji indicators (📦✅📝🔄)
- [ ] Tests pass with WiFi toggle
- [ ] No data loss after app restart

## Success Criteria

When implemented correctly:

✅ User goes offline → clicks Enter → tracks show "Queued" toast
✅ User makes changes → player auto-saves with "Queued" indicator  
✅ User comes online → all changes sync automatically
✅ User restarts app → queued changes still there until synced
✅ Server shows all changes received (check Moodle activity records)
