import SwiftUI
import Foundation

private struct ReconnectionRefreshModifier: ViewModifier {
    @EnvironmentObject private var connectivityMonitor: ConnectivityMonitor
    @State private var refreshTask: Task<Void, Never>?

    let screenName: String
    let action: () async -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: connectivityMonitor.reconnectCount) { _, reconnectCount in
                guard reconnectCount > 0 else { return }
                guard connectivityMonitor.isConnected else { return }
                guard refreshTask == nil else {
                    print("[Connectivity] reconnect refresh skipped: request already running")
                    return
                }

                print("[Connectivity] reconnect refresh: \(screenName)")
                refreshTask = Task {
                    await action()
                    await MainActor.run {
                        refreshTask = nil
                    }
                }
            }
            .onDisappear {
                refreshTask?.cancel()
                refreshTask = nil
            }
    }
}

extension View {
    func refreshOnReconnect(
        screenName: String,
        perform action: @escaping () async -> Void
    ) -> some View {
        modifier(ReconnectionRefreshModifier(screenName: screenName, action: action))
    }
}
