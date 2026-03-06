import SwiftUI

struct ContentView: View {
    @Environment(ScreenshotStore.self) private var store

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 280)
        } detail: {
            ScreenshotGridView()
        }
        .task {
            await store.scan()
            await store.loadTriage()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            // Refresh when app comes to foreground
            Task {
                await store.loadTriage()
            }
        }
    }
}
