# Architecture and Contribution Guide

## 1. Layer rules

### App

`App/` is the composition root. It may know about every feature because it wires the application together. It should not contain business rules.

- `AppDependencies`: shared services and repository implementations
- `AppAssembly`: view-model factories
- `Navigation`: root routing and tab structure
- `Session`: authentication/session state

### Core

`Core/` contains feature-agnostic infrastructure only. Code here must not import or call a feature-specific player, repository, endpoint, cache format, or synchronization rule.

Examples: generic HTTP transport, Keychain access, connectivity monitoring, Core Data-backed queues, localization, design system, and reusable extensions.

### Features

Each feature owns its vertical slice:

- `Domain`: stable models and protocols
- `Data`: DTOs, mapping, repository implementations, feature services and caches
- `Presentation`: view models, screens, and UI components

A view communicates with a view model. A view model depends on a protocol. The concrete repository is selected only in `AppDependencies`.

### Shared

`Shared/` is for UI elements used by multiple features. A component used by only one feature belongs in that feature's `Presentation/Components` folder.

## 2. File rules

- One top-level SwiftUI screen or component per file.
- One top-level view model per file.
- Repository protocols and implementations use separate files.
- DTOs do not belong in views or view models.
- Do not place networking, disk I/O, track saving, or endpoint parsing inside SwiftUI views.
- Name files after their main type.
- Prefer feature folders over global `Views`, `Models`, or `Helpers` folders.

Large lifecycle-heavy types may remain in one file when splitting would hide ordering-sensitive behavior. Their supporting models, controllers, extensions, and services must still be separate.

## 3. Adding a new feature

Create:

```text
Features/NewFeature/
├── Domain/Models/
├── Domain/Protocols/NewFeatureRepositoryProtocol.swift
├── Data/DTOs/
├── Data/Repositories/NewFeatureRepository.swift
├── Presentation/ViewModels/NewFeatureViewModel.swift
├── Presentation/Views/NewFeatureView.swift
└── Presentation/Components/
```

Then register the repository in `AppDependencies`, add a view-model factory in `AppAssembly`, and route to the screen from the owning feature.

## 4. SCORM isolation contract

`Features/SCORM/` owns the entire SCORM flow.

### Domain

- `ScormRepositoryProtocol`
- SCORM API/session models
- lesson classification rule

### Data

- `ScormAPIService`
- `ScormRepository`
- package and launch-file caching
- offline local server
- pending-track ownership policy
- startup pre-caching

### Presentation

- `ScormEntryViewModel`
- `ScormActivityView`
- `ScormPlayerViewController`
- SwiftUI player wrapper and routing adapter

### Allowed integration seams

- `AppDependencies` creates the SCORM repository and registers SCORM cache/queue policies.
- `MoodleGovAppApp` starts SCORM pre-caching.
- `LessonVideoView` chooses between `ScormActivityView` and `StandardLessonActivityView`.
- Course/task rows classify a server activity for navigation.
- The shared lesson response may carry package launch metadata supplied by the backend.

### Forbidden dependencies

- `Core` must not call `ScormRepository`, `ScormAPIService`, `OfflineWebContentStore`, or the player.
- Standard activity views must not save SCORM tracks or allocate SCORM attempts.
- Other repositories must not replay or delete SCORM queue entries.
- SCORM views must not use general lesson completion as a replacement for the track/score flow.

## 5. Offline ownership

`WriteQueue` is generic storage. Each feature decides which entries it owns. The general API receives an injected matcher; SCORM receives and replays only its own entries. Lesson offline caching is also an injected pipeline whose handlers are registered in the app composition root.

This keeps storage reusable without moving feature rules into Core.
