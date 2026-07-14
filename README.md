# MoodleGovApp iOS

The source tree is organized by feature using MVVM, repository protocols, and a single dependency-composition root.

## Open the project

Open `MoodleGovApp.xcodeproj` in Xcode. The project uses an Xcode synchronized root group, so the physical folders under `MoodleGovApp/` are reflected automatically in the Project Navigator.

## Source layout

```text
MoodleGovApp/
├── App/                     # App entry, navigation, DI, session
├── Core/                    # Generic networking, persistence, security, design system
├── Features/
│   ├── Authentication/
│   ├── Courses/
│   ├── Dashboard/
│   ├── LearningActivities/
│   ├── SCORM/               # Complete SCORM domain/data/presentation flow
│   └── ...
└── Shared/                  # Reusable UI and modifiers
```

Each feature follows this structure where applicable:

```text
Feature/
├── Data/
│   ├── DTOs/
│   ├── Networking/
│   └── Repositories/
├── Domain/
│   ├── Models/
│   └── Protocols/
└── Presentation/
    ├── ViewModels/
    ├── Views/
    └── Components/
```

## Dependency flow

```text
View → ViewModel → RepositoryProtocol → Repository → API/Cache
```

`App/DI/AppDependencies.swift` creates long-lived services and repositories. `App/DI/AppAssembly.swift` creates view models. Views should request view models from `AppAssembly` rather than constructing repositories or API services.

## SCORM boundary

All SCORM behavior is under `Features/SCORM/`, including:

- API calls and repository behavior
- package/HTML caching and local server support
- offline track queueing and reconnect synchronization
- attempt allocation and score/track persistence
- player controller, lifecycle, preview/enter routing, and UI

Outside the feature, SCORM appears only at integration seams: app DI/lifecycle registration, activity classification/routing, and server response metadata. `Core` contains no SCORM-specific API, queue, cache, player, or synchronization logic.

See `Documentation/ARCHITECTURE.md` and `Documentation/RESTRUCTURING_REPORT.md` for the maintenance rules and change summary.
