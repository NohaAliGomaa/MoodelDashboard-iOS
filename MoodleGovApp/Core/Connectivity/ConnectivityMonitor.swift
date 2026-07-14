import Foundation
import Combine
import Network

final class ConnectivityMonitor: ObservableObject, @unchecked Sendable {
    static let shared = ConnectivityMonitor()

    @Published private(set) var actualIsOnline = true
    @Published private(set) var isOnline = true
    @Published private(set) var isOnWifi = false
    @Published private(set) var reconnectCount = 0

    #if DEBUG
    @Published var isOfflineSimulationEnabled = false {
        didSet {
            guard oldValue != isOfflineSimulationEnabled else { return }
            handleOfflineSimulationChange()
        }
    }
    #endif

    var isConnected: Bool { isOnline }

    var onBecameOnline: (() -> Void)?

    private let monitor: NWPathMonitor
    private let monitorQueue = DispatchQueue(label: "com.moodlegov.connectivity-monitor")
    private var statusChangeListeners: [(Bool) -> Void] = []
    private var becameOnlineListeners: [() -> Void] = []

    private init(monitor: NWPathMonitor = NWPathMonitor()) {
        self.monitor = monitor
        #if DEBUG
        #if targetEnvironment(simulator)
        isOfflineSimulationEnabled = ProcessInfo.processInfo.arguments.contains("-SimulateOffline")
        #endif
        isOnline = effectiveIsOnline
        if isOfflineSimulationEnabled {
            print("[NetworkSimulation] enabled=true")
            logEffectiveState()
        }
        #endif
        startMonitoring()
    }

    func addStatusChangeListener(_ listener: @escaping (Bool) -> Void) {
        statusChangeListeners.append(listener)
        listener(isOnline)
    }

    func addBecameOnlineListener(_ listener: @escaping () -> Void) {
        becameOnlineListeners.append(listener)
        if isOnline {
            listener()
        }
    }

    private func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.handlePathUpdate(path)
            }
        }
        monitor.start(queue: monitorQueue)
    }

    private func handlePathUpdate(_ path: NWPath) {
        let previousOnlineState = isOnline
        let currentOnlineState = path.status == .satisfied
        let currentWifiState = path.usesInterfaceType(.wifi)

        actualIsOnline = currentOnlineState
        isOnWifi = currentWifiState
        isOnline = effectiveIsOnline

        logEffectiveState()

        if previousOnlineState != isOnline {
            notifyStatusChangeListeners(isOnline: isOnline)
        }

        if !previousOnlineState, isOnline {
            reconnectCount += 1
            notifyBecameOnlineListeners()
        }
    }

    private var effectiveIsOnline: Bool {
        #if DEBUG
        actualIsOnline && !isOfflineSimulationEnabled
        #else
        actualIsOnline
        #endif
    }

    #if DEBUG
    private func handleOfflineSimulationChange() {
        let previousOnlineState = isOnline
        isOnline = effectiveIsOnline

        if isOfflineSimulationEnabled {
            print("[NetworkSimulation] enabled=true")
        } else {
            print("[NetworkSimulation] disabled")
        }
        logEffectiveState()

        if previousOnlineState != isOnline {
            notifyStatusChangeListeners(isOnline: isOnline)
        }

        if !previousOnlineState, isOnline {
            reconnectCount += 1
            print("[NetworkSimulation] reconnect event emitted")
            notifyBecameOnlineListeners()
        }
    }

    private func logEffectiveState() {
        guard isOfflineSimulationEnabled else { return }
        print("[NetworkSimulation] actualOnline=\(actualIsOnline) effectiveOnline=\(isOnline)")
    }
    #else
    private func logEffectiveState() {}
    #endif

    private func notifyStatusChangeListeners(isOnline: Bool) {
        statusChangeListeners.forEach { $0(isOnline) }
    }

    private func notifyBecameOnlineListeners() {
        onBecameOnline?()
        becameOnlineListeners.forEach { $0() }
    }
}
